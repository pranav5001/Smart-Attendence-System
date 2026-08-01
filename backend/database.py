"""
Database module for Face Sync using SQLAlchemy.
Supports PostgreSQL (default schema.sql target) with seamless SQLite fallback for development.
"""

import os
import json
from datetime import datetime, date
from typing import List, Tuple, Dict, Any, Optional
from sqlalchemy import (
    create_engine, Column, Integer, String, Text, DateTime, Date, Numeric, ForeignKey, JSON
)
from sqlalchemy.orm import declarative_base, sessionmaker, relationship, Session

# Environment variable DATABASE_URL or SQLite fallback
DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///./facesync.db")

# For SQLite compatibility with JSON
engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {}
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


class StudentDB(Base):
    __tablename__ = "students"

    student_id = Column(Integer, primary_key=True, index=True)
    roll_number = Column(String(20), unique=True, nullable=False, index=True)
    full_name = Column(String(100), nullable=False)
    class_section = Column(String(20), nullable=True)
    registered_at = Column(DateTime, default=datetime.utcnow)
    photo_path = Column(Text, nullable=True)

    embeddings = relationship("FaceEmbeddingDB", back_populates="student", cascade="all, delete-orphan")
    attendance_logs = relationship("AttendanceLogDB", back_populates="student")


class FaceEmbeddingDB(Base):
    __tablename__ = "face_embeddings"

    embedding_id = Column(Integer, primary_key=True, index=True)
    student_id = Column(Integer, ForeignKey("students.student_id", ondelete="CASCADE"), nullable=False, index=True)
    embedding = Column(JSON, nullable=False)  # 128 float list stored as JSON
    created_at = Column(DateTime, default=datetime.utcnow)

    student = relationship("StudentDB", back_populates="embeddings")


class UserDB(Base):
    __tablename__ = "users"

    user_id = Column(Integer, primary_key=True, index=True)
    role = Column(String(20), nullable=False)  # 'teacher' or 'manager'
    name = Column(String(100), nullable=False)
    pin_hash = Column(String(255), nullable=False)  # e.g., '1234' or '5678' in demo


class AttendanceSessionDB(Base):
    __tablename__ = "attendance_sessions"

    session_id = Column(Integer, primary_key=True, index=True)
    class_section = Column(String(20), nullable=True)
    taken_by = Column(Integer, ForeignKey("users.user_id"), nullable=True)
    session_date = Column(Date, default=date.today)
    created_at = Column(DateTime, default=datetime.utcnow)

    logs = relationship("AttendanceLogDB", back_populates="session", cascade="all, delete-orphan")


class AttendanceLogDB(Base):
    __tablename__ = "attendance_logs"

    log_id = Column(Integer, primary_key=True, index=True)
    session_id = Column(Integer, ForeignKey("attendance_sessions.session_id", ondelete="CASCADE"), nullable=False, index=True)
    student_id = Column(Integer, ForeignKey("students.student_id"), nullable=False, index=True)
    status = Column(String(10), nullable=False)  # 'present', 'absent'
    match_confidence = Column(Numeric(5, 4), nullable=True)
    marked_at = Column(DateTime, default=datetime.utcnow)

    session = relationship("AttendanceSessionDB", back_populates="logs")
    student = relationship("StudentDB", back_populates="attendance_logs")


# Initialize database tables
def init_db():
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        # Seed default demo users if not present
        if not db.query(UserDB).filter_by(role="teacher").first():
            db.add(UserDB(role="teacher", name="Class Teacher", pin_hash="1234"))
        if not db.query(UserDB).filter_by(role="manager").first():
            db.add(UserDB(role="manager", name="Manager", pin_hash="5678"))
        db.commit()
    finally:
        db.close()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


# --- Core DB CRUD Interface Functions ---

def get_all_known_embeddings(db: Session) -> List[Tuple[int, str, str, List[float]]]:
    """
    Returns list of tuples: (student_id, roll_number, name, embedding_floats_list)
    """
    results = db.query(
        StudentDB.student_id,
        StudentDB.roll_number,
        StudentDB.full_name,
        FaceEmbeddingDB.embedding
    ).join(FaceEmbeddingDB, StudentDB.student_id == FaceEmbeddingDB.student_id).all()

    known = []
    for r in results:
        emb = r[3]
        if isinstance(emb, str):
            emb = json.loads(emb)
        known.append((r[0], r[1], r[2], emb))
    return known


def save_student_embedding(db: Session, roll_number: str, name: str, class_section: str, embedding: List[float], photo_path: str = "") -> StudentDB:
    student = db.query(StudentDB).filter(StudentDB.roll_number == roll_number).first()
    if not student:
        student = StudentDB(
            roll_number=roll_number,
            full_name=name,
            class_section=class_section,
            photo_path=photo_path
        )
        db.add(student)
        db.commit()
        db.refresh(student)
    else:
        student.full_name = name
        student.class_section = class_section
        if photo_path:
            student.photo_path = photo_path
        db.commit()

    # Add or update face embedding
    existing_emb = db.query(FaceEmbeddingDB).filter(FaceEmbeddingDB.student_id == student.student_id).first()
    if existing_emb:
        existing_emb.embedding = embedding
    else:
        db.add(FaceEmbeddingDB(student_id=student.student_id, embedding=embedding))
    db.commit()
    return student


def log_attendance(db: Session, session_id: int, student_id: int, confidence: float) -> AttendanceLogDB:
    # Ensure session exists
    sess = db.query(AttendanceSessionDB).filter_by(session_id=session_id).first()
    if not sess:
        sess = AttendanceSessionDB(session_id=session_id, class_section="CS-A")
        db.add(sess)
        db.commit()

    # Check if already logged for this session
    existing = db.query(AttendanceLogDB).filter_by(session_id=session_id, student_id=student_id).first()
    if existing:
        existing.match_confidence = confidence
        existing.status = "present"
        existing.marked_at = datetime.utcnow()
        db.commit()
        return existing

    log = AttendanceLogDB(
        session_id=session_id,
        student_id=student_id,
        status="present",
        match_confidence=confidence,
        marked_at=datetime.utcnow()
    )
    db.add(log)
    db.commit()
    db.refresh(log)
    return log


def get_attendance_logs(db: Session, session_id: Optional[int] = None) -> List[Dict[str, Any]]:
    query = db.query(AttendanceLogDB).join(StudentDB)
    if session_id:
        query = query.filter(AttendanceLogDB.session_id == session_id)
    
    logs = query.order_by(AttendanceLogDB.marked_at.desc()).all()
    output = []
    for l in logs:
        dt_val = l.marked_at or datetime.utcnow()
        output.append({
            "log_id": l.log_id,
            "session_id": l.session_id,
            "student_id": l.student_id,
            "roll_number": l.student.roll_number,
            "full_name": l.student.full_name,
            "class_section": l.student.class_section,
            "status": l.status,
            "confidence": float(l.match_confidence) if l.match_confidence is not None else 1.0,
            "marked_at": dt_val.isoformat()
        })
    return output



def get_student_roster(db: Session) -> List[Dict[str, Any]]:
    students = db.query(StudentDB).order_by(StudentDB.roll_number).all()
    output = []
    for s in students:
        has_emb = len(s.embeddings) > 0
        output.append({
            "student_id": s.student_id,
            "roll_number": s.roll_number,
            "full_name": s.full_name,
            "class_section": s.class_section or "CS-A",
            "registered_at": s.registered_at.isoformat() if s.registered_at else None,
            "photo_path": s.photo_path or "",
            "has_face_registered": has_emb
        })
    return output


def get_dashboard_stats(db: Session) -> Dict[str, Any]:
    total_students = db.query(StudentDB).count()
    total_present_today = db.query(AttendanceLogDB).filter(
        AttendanceLogDB.status == "present"
    ).distinct(AttendanceLogDB.student_id).count()

    total_sessions = db.query(AttendanceSessionDB).count()
    absent_count = max(0, total_students - total_present_today)

    rate = (total_present_today / total_students * 100) if total_students > 0 else 0.0

    return {
        "total_students": total_students,
        "present_today": total_present_today,
        "absent_today": absent_count,
        "attendance_rate": round(rate, 1),
        "total_sessions": total_sessions
    }
