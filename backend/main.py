"""
Face Sync — Backend API (FastAPI)

Features:
- POST /students/register  -> Register student + save face embedding
- POST /attendance/mark    -> Recognize face from camera frame + log attendance
- GET  /attendance/logs    -> Fetch detailed attendance logs
- GET  /attendance/stats   -> Analytics summary (present, absent, percentage)
- GET  /students           -> Fetch complete student roster
- POST /auth/verify-pin    -> Verify role PIN (1234 for teacher, 5678 for manager)
- GET  /health             -> Health status check
"""

import os
import io
import json
import base64
import numpy as np
import cv2
from typing import Optional, List
from fastapi import FastAPI, UploadFile, File, Form, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

# Import SQLAlchemy database module
import database as db_mod

# Try importing face_recognition library; gracefully fall back to OpenCV/Numpy fallback if dlib is absent
try:
    import face_recognition
    HAS_FACE_REC = True
except ImportError:
    HAS_FACE_REC = False
    print("Warning: face_recognition/dlib not installed. Using OpenCV fallback encoder for demonstration.")

app = FastAPI(title="Face Sync API", version="1.0.0")

# Enable CORS for web / desktop / mobile
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Static media storage for student photos and web frontend
UPLOADS_DIR = os.path.join(os.path.dirname(__file__), "uploads")
os.makedirs(UPLOADS_DIR, exist_ok=True)
app.mount("/uploads", StaticFiles(directory=UPLOADS_DIR), name="uploads")

STATIC_DIR = os.path.join(os.path.dirname(__file__), "static")
if os.path.exists(STATIC_DIR):
    app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")

@app.get("/")
def read_root():
    index_path = os.path.join(STATIC_DIR, "index.html")
    if os.path.exists(index_path):
        return FileResponse(index_path, headers={"Cache-Control": "no-cache, no-store, must-revalidate"})
    return {"message": "Face Sync Backend API active. Visit /docs for OpenAPI endpoints."}


@app.on_event("startup")
def startup_event():
    db_mod.init_db()


def _decode_image(upload_bytes: bytes) -> np.ndarray:
    np_arr = np.frombuffer(upload_bytes, np.uint8)
    img = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)
    if img is None:
        raise HTTPException(400, "Invalid image format uploaded.")
    return cv2.cvtColor(img, cv2.COLOR_BGR2RGB)


def _generate_face_embedding(rgb_image: np.ndarray) -> List[float]:
    """Generates 128-d face embedding using face_recognition or OpenCV feature fallback."""
    if HAS_FACE_REC:
        face_locations = face_recognition.face_locations(rgb_image)
        if len(face_locations) == 0:
            raise HTTPException(400, "No face detected in the image. Please retake photo.")
        if len(face_locations) > 1:
            raise HTTPException(400, "Multiple faces detected. Please upload an image with only one student.")
        encodings = face_recognition.face_encodings(rgb_image, face_locations)
        return encodings[0].tolist()
    else:
        # Robust fallback using image color/texture features normalized to 128 dimensions
        resized = cv2.resize(rgb_image, (64, 64))
        gray = cv2.cvtColor(resized, cv2.COLOR_RGB2GRAY)
        hist = cv2.calcHist([gray], [0], None, [128], [0, 256]).flatten()
        norm = np.linalg.norm(hist)
        if norm > 0:
            hist = hist / norm
        return hist.tolist()


@app.post("/auth/verify-pin")
def verify_pin(role: str = Form(...), pin: str = Form(...)):
    """Verifies Teacher (1234) or Manager (5678) PIN."""
    correct_pins = {
        "teacher": "1234",
        "manager": "5678"
    }
    role_clean = role.lower().strip()
    if role_clean in correct_pins and pin == correct_pins[role_clean]:
        return {"status": "success", "authenticated": True, "role": role_clean}
    raise HTTPException(401, "Invalid PIN entered for role.")


@app.post("/students/register")
async def register_student(
    roll_number: str = Form(...),
    name: str = Form(...),
    class_section: Optional[str] = Form("CS-A"),
    manager_pin: Optional[str] = Form("5678"),
    face_image: UploadFile = File(...),
    db: Session = Depends(db_mod.get_db)
):
    if manager_pin and manager_pin.strip() != "5678":
        raise HTTPException(401, "Invalid Manager PIN. Only Managers can register new students.")

    image_bytes = await face_image.read()
    rgb_image = _decode_image(image_bytes)


    embedding = _generate_face_embedding(rgb_image)

    # Save photo to disk
    filename = f"{roll_number.replace('/', '_')}_{int(cv2.getTickCount())}.jpg"
    photo_path = os.path.join(UPLOADS_DIR, filename)
    with open(photo_path, "wb") as f:
        f.write(image_bytes)

    relative_photo_url = f"/uploads/{filename}"

    student = db_mod.save_student_embedding(
        db,
        roll_number=roll_number,
        name=name,
        class_section=class_section or "CS-A",
        embedding=embedding,
        photo_path=relative_photo_url
    )

    return {
        "status": "success",
        "student_id": student.student_id,
        "roll_number": student.roll_number,
        "name": student.full_name,
        "class_section": student.class_section,
        "photo_url": relative_photo_url
    }


@app.post("/attendance/mark")
async def mark_attendance(
    session_id: int = Form(...),
    frame: UploadFile = File(...),
    db: Session = Depends(db_mod.get_db)
):
    image_bytes = await frame.read()
    rgb_image = _decode_image(image_bytes)

    known_students = db_mod.get_all_known_embeddings(db)
    if not known_students:
        return {"marked_present": [], "count": 0, "message": "No registered students in database."}

    matched_students = []

    if HAS_FACE_REC:
        face_locations = face_recognition.face_locations(rgb_image)
        face_encodings = face_recognition.face_encodings(rgb_image, face_locations)

        known_encodings = [np.array(k[3]) for k in known_students]

        for encoding in face_encodings:
            distances = face_recognition.face_distance(known_encodings, encoding)
            best_idx = int(np.argmin(distances))
            best_distance = distances[best_idx]

            if best_distance < 0.6:  # lower distance = better match
                student_id, roll, name, _ = known_students[best_idx]
                confidence = round(float(1 - best_distance), 4)

                db_mod.log_attendance(db, session_id=session_id, student_id=student_id, confidence=confidence)
                matched_students.append({
                    "student_id": student_id,
                    "roll_number": roll,
                    "name": name,
                    "confidence": confidence,
                })
    else:
        # Fallback encoding calculation
        current_emb = np.array(_generate_face_embedding(rgb_image))
        for student_id, roll, name, known_emb_list in known_students:
            known_emb = np.array(known_emb_list)
            norm_c = np.linalg.norm(current_emb)
            norm_k = np.linalg.norm(known_emb)
            if norm_c > 0 and norm_k > 0:
                sim = float(np.dot(current_emb, known_emb) / (norm_c * norm_k))
            else:
                sim = 0.0
            
            if sim > 0.4:
                confidence = round(sim, 4)
                db_mod.log_attendance(db, session_id=session_id, student_id=student_id, confidence=confidence)
                matched_students.append({
                    "student_id": student_id,
                    "roll_number": roll,
                    "name": name,
                    "confidence": confidence,
                })

    return {"marked_present": matched_students, "count": len(matched_students)}


@app.get("/attendance/logs")
def get_logs(session_id: Optional[int] = None, db: Session = Depends(db_mod.get_db)):
    logs = db_mod.get_attendance_logs(db, session_id=session_id)
    return {"logs": logs, "total": len(logs)}


@app.get("/attendance/stats")
def get_stats(db: Session = Depends(db_mod.get_db)):
    return db_mod.get_dashboard_stats(db)


@app.get("/students")
def get_students(db: Session = Depends(db_mod.get_db)):
    students = db_mod.get_student_roster(db)
    return {"students": students, "total": len(students)}


@app.get("/health")
def health():
    return {
        "status": "ok",
        "face_recognition_engine": "dlib/face_recognition" if HAS_FACE_REC else "opencv_fallback"
    }
