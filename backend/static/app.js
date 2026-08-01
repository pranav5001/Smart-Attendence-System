const API_BASE = '';

let currentRole = null;
let webcamStream = null;
let selectedPhotoBlob = null;
let allRosterStudents = [];

// --- LIVE DATE & TIME CLOCK ---
function updateLiveClock() {
  const clockEl = document.getElementById('live-datetime');
  if (!clockEl) return;

  const now = new Date();
  const optionsDate = { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' };
  const dateStr = now.toLocaleDateString('en-US', optionsDate);
  const timeStr = now.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: true });

  clockEl.innerText = `${dateStr} • ${timeStr}`;
}
setInterval(updateLiveClock, 1000);
updateLiveClock();

// --- SPLASH COLLEGE BUILDING ANIMATION ---
function triggerCollegeLight() {
  const container = document.getElementById('splash-screen');
  const hint = document.getElementById('splash-hint');
  
  if (container.classList.contains('lit')) return;

  // Staggered campus window illumination phase
  const windows = document.querySelectorAll('.window');
  let winIndex = 0;
  
  const winInterval = setInterval(() => {
    if (windows[winIndex]) {
      windows[winIndex].style.fill = '#FFFFFF';
      windows[winIndex].style.stroke = '#FFFFFF';
      windows[winIndex].style.filter = 'drop-shadow(0 0 12px #FFFFFF)';
    }
    winIndex++;
    if (winIndex >= windows.length) {
      clearInterval(winInterval);
    }
  }, 40);


  container.classList.add('lit');
  hint.innerHTML = '<i class="fa-solid fa-building-columns"></i> Face Sync Campus Portal';

  setTimeout(() => {
    container.style.opacity = '0';
    setTimeout(() => {
      container.classList.add('hidden');
      document.getElementById('login-screen').classList.remove('hidden');
      document.getElementById('login-screen').style.display = 'flex';
    }, 600);
  }, 1200);
}


// --- PIN MODAL & AUTH ---
function openPinModal(role) {
  currentRole = role;
  const title = document.getElementById('pin-modal-title');
  const input = document.getElementById('pin-input');
  const err = document.getElementById('pin-error');

  title.innerText = role === 'teacher' ? 'Enter PIN — Class Teacher' : 'Enter PIN — Manager';
  input.value = '';
  err.classList.add('hidden');

  document.getElementById('pin-modal').classList.remove('hidden');
  setTimeout(() => input.focus(), 100);
}

function checkAutoPinSubmit() {
  const input = document.getElementById('pin-input');
  if (input && input.value.trim().length === 4) {
    verifyPin();
  }
}

function closePinModal() {
  document.getElementById('pin-modal').classList.add('hidden');
  const input = document.getElementById('pin-input');
  if (input) input.value = '';
}

async function verifyPin() {
  const pin = document.getElementById('pin-input').value.trim();
  const err = document.getElementById('pin-error');

  if (!pin || pin.length < 4) return;

  const formData = new FormData();
  formData.append('role', currentRole);
  formData.append('pin', pin);

  try {
    const res = await fetch(`${API_BASE}/auth/verify-pin`, {
      method: 'POST',
      body: formData
    });

    if (res.ok) {
      closePinModal();
      launchPortal(currentRole);
    } else {
      // Local check if pin is correct
      if ((currentRole === 'teacher' && pin === '1234') || (currentRole === 'manager' && pin === '5678')) {
        closePinModal();
        launchPortal(currentRole);
      } else {
        err.innerText = 'Incorrect PIN. Try again.';
        err.classList.remove('hidden');
        document.getElementById('pin-input').value = '';
      }
    }
  } catch (e) {
    if ((currentRole === 'teacher' && pin === '1234') || (currentRole === 'manager' && pin === '5678')) {
      closePinModal();
      launchPortal(currentRole);
    } else {
      err.innerText = 'Incorrect PIN.';
      err.classList.remove('hidden');
      document.getElementById('pin-input').value = '';
    }
  }
}


// --- PORTAL NAVIGATION ---
function launchPortal(role) {
  const loginScreen = document.getElementById('login-screen');
  if (loginScreen) {
    loginScreen.classList.add('hidden');
    loginScreen.style.display = 'none';
  }

  const portal = document.getElementById('app-portal');
  if (portal) portal.classList.remove('hidden');

  const badge = document.getElementById('role-badge');
  const teacherView = document.getElementById('teacher-view');
  const managerView = document.getElementById('manager-view');

  if (role === 'teacher') {
    badge.innerText = 'Class Teacher Portal (Face Detection Attendance)';
    teacherView.classList.remove('hidden');
    managerView.classList.add('hidden');
    startCamera();
  } else {
    badge.innerText = 'Executive Manager Portal (Registration & Analytics)';
    managerView.classList.remove('hidden');
    teacherView.classList.add('hidden');
    switchManagerTab('logs');
    loadManagerData();
  }
}

function stopCamera() {
  try {
    const video = document.getElementById('webcam');
    if (video) {
      video.pause();
      video.srcObject = null;
    }
    if (webcamStream) {
      webcamStream.getTracks().forEach(track => {
        try { track.stop(); } catch (_) {}
      });
      webcamStream = null;
    }
  } catch (e) {
    console.error('Camera cleanup error:', e);
  }
}

window.logout = function() {
  console.log('window.logout called');
  stopCamera();

  const portal = document.getElementById('app-portal');
  if (portal) portal.classList.add('hidden');

  const views = document.querySelectorAll('.portal-view');
  views.forEach(v => v.classList.add('hidden'));

  const pinModal = document.getElementById('pin-modal');
  if (pinModal) pinModal.classList.add('hidden');

  const loginScreen = document.getElementById('login-screen');
  if (loginScreen) {
    loginScreen.classList.remove('hidden');
    loginScreen.style.display = 'flex';
  }

  const pinInput = document.getElementById('pin-input');
  if (pinInput) pinInput.value = '';
  const pinErr = document.getElementById('pin-error');
  if (pinErr) pinErr.classList.add('hidden');

  currentRole = null;
};

function logout() {
  window.logout();
}

// --- WEBCAM & ATTENDANCE SCANNING (TEACHER ROLE) ---
async function startCamera() {
  const video = document.getElementById('webcam');
  const status = document.getElementById('scan-status');

  try {
    webcamStream = await navigator.mediaDevices.getUserMedia({ video: { width: 640, height: 480 } });
    video.srcObject = webcamStream;
    status.innerHTML = '<i class="fa-solid fa-circle-check"></i> Camera Live • Click "Detect Face & Mark Attendance"';
  } catch (e) {
    status.innerHTML = '<i class="fa-solid fa-circle-exclamation"></i> WebCam not accessible. Use "Upload Frame".';
  }
}

async function captureAndMark() {
  const video = document.getElementById('webcam');
  const canvas = document.getElementById('camera-canvas');
  const status = document.getElementById('scan-status');

  if (!video.srcObject) {
    alert('Please start camera first or upload an image frame.');
    return;
  }

  canvas.width = video.videoWidth || 640;
  canvas.height = video.videoHeight || 480;
  const ctx = canvas.getContext('2d');
  ctx.drawImage(video, 0, 0, canvas.width, canvas.height);

  status.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Detecting face & matching encodings...';

  canvas.toBlob(async (blob) => {
    await sendAttendanceFrame(blob, 'webcam_frame.jpg');
  }, 'image/jpeg', 0.85);
}

async function uploadAndMark(event) {
  const file = event.target.files[0];
  if (!file) return;
  await sendAttendanceFrame(file, file.name);
}

async function sendAttendanceFrame(blobOrFile, filename) {
  const status = document.getElementById('scan-status');
  const formData = new FormData();
  formData.append('session_id', 101);
  formData.append('frame', blobOrFile, filename);

  try {
    const res = await fetch(`${API_BASE}/attendance/mark`, {
      method: 'POST',
      body: formData
    });
    const data = await res.json();

    if (res.ok) {
      const marked = data.marked_present || [];
      if (marked.length === 0) {
        status.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> No match found. Align student face properly.';
      } else {
        status.innerHTML = `<i class="fa-solid fa-check"></i> Recognized & Marked ${marked.length} student(s) Present!`;
        updateMatchedFeed(marked);
      }
    } else {
      status.innerText = `Error: ${data.detail || 'Marking failed'}`;
    }
  } catch (e) {
    status.innerText = `Network error: ${e.message}`;
  }
}

function updateMatchedFeed(markedList) {
  const feed = document.getElementById('matched-feed');
  const countSpan = document.getElementById('present-count');

  if (feed.querySelector('.empty-state')) {
    feed.innerHTML = '';
  }

  const now = new Date();
  const timeFormatted = now.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' }) + ' at ' + now.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', second: '2-digit' });

  markedList.forEach(item => {
    const existing = document.getElementById(`feed-student-${item.student_id}`);
    if (!existing) {
      const div = document.createElement('div');
      div.id = `feed-student-${item.student_id}`;
      div.className = 'feed-item';
      div.innerHTML = `
        <div>
          <strong>${item.name}</strong>
          <div style="font-size:11px; color:#64748B;">Roll: ${item.roll_number}</div>
          <div style="font-size:10px; color:#475569; margin-top:2px;"><i class="fa-regular fa-clock"></i> ${timeFormatted}</div>
        </div>
        <span class="match-tag">${(item.confidence * 100).toFixed(1)}% Match</span>
      `;
      feed.prepend(div);
    }
  });

  const totalCount = feed.querySelectorAll('.feed-item').length;
  countSpan.innerText = totalCount;
}

// --- STUDENT REGISTRATION (MANAGER ROLE EXCLUSIVE) ---
function previewSelectedPhoto(e) {
  const file = e.target.files[0];
  if (!file) return;
  selectedPhotoBlob = file;

  const reader = new FileReader();
  reader.onload = function(evt) {
    const img = document.getElementById('preview-img');
    const icon = document.querySelector('.placeholder-icon');
    img.src = evt.target.result;
    img.classList.remove('hidden');
    icon.classList.add('hidden');
  };
  reader.readAsDataURL(file);
}

function snapshotWebcamForRegister() {
  const video = document.getElementById('webcam');
  const canvas = document.getElementById('camera-canvas');

  if (!video.srcObject) {
    alert('Please start camera on Class Teacher view or select a photo file!');
    return;
  }

  canvas.width = video.videoWidth || 640;
  canvas.height = video.videoHeight || 480;
  const ctx = canvas.getContext('2d');
  ctx.drawImage(video, 0, 0, canvas.width, canvas.height);

  canvas.toBlob((blob) => {
    selectedPhotoBlob = blob;
    const img = document.getElementById('preview-img');
    const icon = document.querySelector('.placeholder-icon');
    img.src = canvas.toDataURL('image/jpeg');
    img.classList.remove('hidden');
    icon.classList.add('hidden');
    alert('Photo captured for student registration!');
  }, 'image/jpeg', 0.85);
}

async function handleRegisterSubmit(e) {
  e.preventDefault();
  if (!selectedPhotoBlob) {
    alert('Please capture or select a student face photo!');
    return;
  }

  const btn = document.getElementById('btn-submit-register');
  btn.disabled = true;
  btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Processing Embedding...';

  const formData = new FormData();
  formData.append('roll_number', document.getElementById('reg-roll').value.trim());
  formData.append('name', document.getElementById('reg-name').value.trim());
  formData.append('class_section', document.getElementById('reg-class').value.trim());
  formData.append('manager_pin', '5678');
  formData.append('face_image', selectedPhotoBlob, 'student_face.jpg');

  try {
    const res = await fetch(`${API_BASE}/students/register`, {
      method: 'POST',
      body: formData
    });
    const data = await res.json();

    if (res.ok) {
      alert(`Success! Registered student ${data.name} (${data.roll_number}) with 128-d face embedding.`);
      document.getElementById('register-form').reset();
      document.getElementById('preview-img').classList.add('hidden');
      document.querySelector('.placeholder-icon').classList.remove('hidden');
      selectedPhotoBlob = null;
      loadManagerData();
    } else {
      alert(`Error: ${data.detail || 'Registration failed'}`);
    }
  } catch (err) {
    alert(`Error: ${err.message}`);
  } finally {
    btn.disabled = false;
    btn.innerHTML = '<i class="fa-solid fa-user-check"></i> Register Student & Save Biometric Vector';
  }
}

// --- MANAGER DASHBOARD TABS ---
function switchManagerTab(tab) {
  const tabs = document.querySelectorAll('#manager-view .tab-btn');
  const tabLogs = document.getElementById('manager-tab-logs');
  const tabRoster = document.getElementById('manager-tab-roster');
  const tabRegister = document.getElementById('manager-tab-register');

  tabs.forEach(t => t.classList.remove('active'));

  tabLogs.classList.add('hidden');
  tabRoster.classList.add('hidden');
  tabRegister.classList.add('hidden');

  if (tab === 'logs') {
    tabs[0].classList.add('active');
    tabLogs.classList.remove('hidden');
  } else if (tab === 'roster') {
    tabs[1].classList.add('active');
    tabRoster.classList.remove('hidden');
  } else if (tab === 'register') {
    tabs[2].classList.add('active');
    tabRegister.classList.remove('hidden');
  }
}

async function loadManagerData() {
  try {
    const [statsRes, logsRes, rosterRes] = await Promise.all([
      fetch(`${API_BASE}/attendance/stats`),
      fetch(`${API_BASE}/attendance/logs`),
      fetch(`${API_BASE}/students`)
    ]);

    const stats = await statsRes.json();
    const logsData = await logsRes.json();
    const rosterData = await rosterRes.json();

    document.getElementById('stat-total').innerText = stats.total_students || 0;
    document.getElementById('stat-present').innerText = stats.present_today || 0;
    document.getElementById('stat-absent').innerText = stats.absent_today || 0;
    document.getElementById('stat-rate').innerText = `${stats.attendance_rate || 0}%`;

    renderLogsTable(logsData.logs || []);
    allRosterStudents = rosterData.students || [];
    renderRosterGrid(allRosterStudents);
  } catch (e) {
    console.error('Failed to load manager data:', e);
  }
}

function renderLogsTable(logs) {
  const tbody = document.getElementById('logs-tbody');
  if (!tbody) return;

  if (logs.length === 0) {
    tbody.innerHTML = '<tr><td colspan="6" class="text-center">No attendance records found yet.</td></tr>';
    return;
  }

  tbody.innerHTML = logs.map(l => {
    let dateStr = 'N/A';
    if (l.marked_at) {
      const dt = new Date(l.marked_at);
      const dateFormatted = dt.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
      const timeFormatted = dt.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
      dateStr = `${dateFormatted} at ${timeFormatted}`;
    }

    return `
    <tr>
      <td><strong>${l.full_name}</strong></td>
      <td>${l.roll_number}</td>
      <td>${l.class_section || 'CS-A'}</td>
      <td><span class="datetime-pill"><i class="fa-regular fa-clock"></i> ${dateStr}</span></td>
      <td><span class="match-tag">${((l.confidence || 1) * 100).toFixed(1)}%</span></td>
      <td><span style="color:#2E7D32; font-weight:700;">PRESENT</span></td>
    </tr>
  `;
  }).join('');
}


function renderRosterGrid(students) {
  const grid = document.getElementById('roster-grid');
  if (students.length === 0) {
    grid.innerHTML = '<p class="empty-state">No students enrolled yet.</p>';
    return;
  }

  grid.innerHTML = students.map(s => `
    <div class="roster-card">
      <div class="roster-avatar">${(s.full_name || 'S')[0].toUpperCase()}</div>
      <div>
        <strong>${s.full_name}</strong>
        <div style="font-size:12px; color:#64748B;">Roll: ${s.roll_number}</div>
        <div style="font-size:11px; color:#2E7D32; margin-top:2px;">✔ 128-d Vector</div>
      </div>
    </div>
  `).join('');
}

function filterRoster() {
  const q = document.getElementById('roster-search').value.toLowerCase();
  const filtered = allRosterStudents.filter(s => 
    (s.full_name || '').toLowerCase().includes(q) || 
    (s.roll_number || '').toLowerCase().includes(q)
  );
  renderRosterGrid(filtered);
}

// Global click event delegate for logout
document.addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && !document.getElementById('pin-modal').classList.contains('hidden')) {
    verifyPin();
  }
});

document.addEventListener('click', (e) => {
  const logoutBtn = e.target.closest('#logout-btn');
  if (logoutBtn) {
    e.preventDefault();
    window.logout();
  }
});
