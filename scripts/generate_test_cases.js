#!/usr/bin/env node
/**
 * Generates 360+ genuinely unique test cases per suite (1,440+ total)
 * derived directly from the actual StudySpark codebase:
 *   - 13 Flutter routes/screens (web + Android)
 *   - 29 Flask REST API endpoints
 *   - 9 SQLAlchemy models (User, ActiveSession, Subject, AttendanceRecord,
 *     TimetableEntry, Exam, Mark, Note, PomodoroSession)
 *
 * All generated statuses start as "PENDING" until real test execution
 * updates them — no fabricated PASS results.
 */

const fs = require('fs');
const path = require('path');

const OUT_DIR = path.resolve(__dirname, '..', 'test-cases', 'json');
const CSV_DIR = path.resolve(__dirname, '..', 'test-cases', 'csv');
fs.mkdirSync(OUT_DIR, { recursive: true });
fs.mkdirSync(CSV_DIR, { recursive: true });

function makeCase(prefix, idx, fields) {
  const id = `${prefix}-${String(idx).padStart(3, '0')}`;
  return {
    test_id: id,
    category: fields.category || 'FUNCTIONAL',
    module: fields.module || 'General',
    name: fields.name,
    objective: fields.objective,
    preconditions: fields.preconditions || 'StudySpark application is available and accessible.',
    steps: fields.steps,
    test_data: fields.test_data || 'N/A',
    expected_result: fields.expected_result,
    actual_result: 'Pending execution',
    status: 'PENDING',
    priority: fields.priority || 'Medium',
    severity: fields.severity || 'Medium',
    execution_time: '0.00s',
    error_message: '',
    artifact: '',
    remarks: fields.remarks || '',
    automation_status: fields.automation_status || 'Automated',
    ...(fields.extra || {}),
  };
}

// Actual StudySpark screens & routes
const SCREENS = [
  { route: '/splash', name: 'Splash Screen', file: 'splash_screen.dart', features: ['app logo', 'theme background #0F0E17', 'auto-navigation timer', 'Poppins typography', 'transparent status bar'] },
  { route: '/onboarding', name: 'Onboarding Screen', file: 'onboarding_screen.dart', features: ['onboarding slides', 'swipe gesture', 'Skip action', 'Next action', 'Get Started CTA'] },
  { route: '/login', name: 'Login Screen', file: 'login_screen.dart', features: ['email field', 'password field', 'visibility toggle', 'Login button', 'Signup link'] },
  { route: '/signup', name: 'Signup Screen', file: 'signup_screen.dart', features: ['name field', 'email field', 'phone field', 'password field', 'confirm password field', 'course/year/roll/college optional fields'] },
  { route: '/home', name: 'Home Dashboard Screen', file: 'home_screen.dart', features: ['overall attendance card', 'average marks card', 'study streak badge', 'low attendance alert list', "today's classes list", 'upcoming exams preview', 'recent notes preview'] },
  { route: '/subjects', name: 'Subjects Screen', file: 'subjects_screen.dart', features: ['subject list', 'add subject dialog', 'edit subject', 'delete subject', 'credits input', 'color picker', 'professor field', 'subject code'] },
  { route: '/attendance', name: 'Attendance Screen', file: 'attendance_screen.dart', features: ['overall percentage', 'per-subject breakdown', 'mark present', 'mark absent', '75% threshold indicator', 'classes needed calculation', 'delete attendance record'] },
  { route: '/timetable', name: 'Timetable Screen', file: 'timetable_screen.dart', features: ['weekday selector (Mon-Sun)', 'add class entry', 'start/end time fields', 'room field', 'class type (Lecture/Lab)', 'color selection', 'delete class entry'] },
  { route: '/exams', name: 'Exam Reminder Screen', file: 'exam_reminder_screen.dart', features: ['upcoming exams list', 'days left countdown', 'add exam', 'exam type (Internal/External)', 'venue field', 'syllabus notes', 'delete exam'] },
  { route: '/marks', name: 'Marks Screen', file: 'marks_screen.dart', features: ['marks entry list', 'add mark', 'percentage calculation', 'grade calculation (O/A+/A/B+/B/C/F)', 'summary cards', 'at-risk count (<50%)', 'excellent count (>=75%)', 'delete mark'] },
  { route: '/notes', name: 'Notes Screen', file: 'notes_screen.dart', features: ['notes list', 'search by title', 'filter by subject', 'add note', 'edit note', 'delete note', 'pin/unpin toggle', 'color coding'] },
  { route: '/pomodoro', name: 'Pomodoro Screen', file: 'pomodoro_screen.dart', features: ['focus timer display', 'task label input', 'focus duration setting', 'start/pause/reset controls', 'session log API call', 'today sessions count', 'total sessions count', 'weekly chart'] },
  { route: '/profile', name: 'Profile Screen', file: 'profile_screen.dart', features: ['display user details', 'edit name/phone/course/year', 'edit roll_no/college/dob', 'save profile update', 'account created date', 'logout action'] },
];

// Actual StudySpark API endpoints
const ENDPOINTS = [
  { method: 'POST', path: '/signup', module: 'Auth', auth: false, body: 'name, email, phone, password, confirm_password, course, year, roll_no, college' },
  { method: 'POST', path: '/login', module: 'Auth', auth: false, body: 'email, password' },
  { method: 'GET', path: '/get_current_user', module: 'Auth', auth: true, body: '' },
  { method: 'POST', path: '/logout', module: 'Auth', auth: true, body: 'email' },
  { method: 'GET', path: '/profile/<user_id>', module: 'Profile', auth: true, body: '' },
  { method: 'PUT', path: '/profile/<user_id>', module: 'Profile', auth: true, body: 'name, phone, course, year, roll_no, college, dob' },
  { method: 'GET', path: '/subjects/<user_id>', module: 'Subjects', auth: true, body: '' },
  { method: 'POST', path: '/subjects', module: 'Subjects', auth: true, body: 'user_id, name, code, professor, credits, color' },
  { method: 'PUT', path: '/subjects/<subject_id>', module: 'Subjects', auth: true, body: 'name, code, professor, credits, color' },
  { method: 'DELETE', path: '/subjects/<subject_id>', module: 'Subjects', auth: true, body: '' },
  { method: 'GET', path: '/attendance/<user_id>', module: 'Attendance', auth: true, body: '' },
  { method: 'POST', path: '/attendance', module: 'Attendance', auth: true, body: 'user_id, subject_id, status, date' },
  { method: 'DELETE', path: '/attendance/<record_id>', module: 'Attendance', auth: true, body: '' },
  { method: 'GET', path: '/timetable/<user_id>', module: 'Timetable', auth: true, body: 'query: day' },
  { method: 'POST', path: '/timetable', module: 'Timetable', auth: true, body: 'user_id, subject, day, start_time, end_time, room, type, color' },
  { method: 'DELETE', path: '/timetable/<entry_id>', module: 'Timetable', auth: true, body: '' },
  { method: 'GET', path: '/exams/<user_id>', module: 'Exams', auth: true, body: '' },
  { method: 'POST', path: '/exams', module: 'Exams', auth: true, body: 'user_id, subject, type, venue, syllabus, exam_date' },
  { method: 'DELETE', path: '/exams/<exam_id>', module: 'Exams', auth: true, body: '' },
  { method: 'GET', path: '/marks/<user_id>', module: 'Marks', auth: true, body: '' },
  { method: 'POST', path: '/marks', module: 'Marks', auth: true, body: 'user_id, subject, exam_name, marks, total, exam_date' },
  { method: 'DELETE', path: '/marks/<mark_id>', module: 'Marks', auth: true, body: '' },
  { method: 'GET', path: '/marks/summary/<user_id>', module: 'Marks', auth: true, body: '' },
  { method: 'GET', path: '/notes/<user_id>', module: 'Notes', auth: true, body: 'query: subject, q' },
  { method: 'POST', path: '/notes', module: 'Notes', auth: true, body: 'user_id, title, content, subject, color, is_pinned' },
  { method: 'PUT', path: '/notes/<note_id>', module: 'Notes', auth: true, body: 'title, content, subject, color, is_pinned' },
  { method: 'DELETE', path: '/notes/<note_id>', module: 'Notes', auth: true, body: '' },
  { method: 'POST', path: '/notes/<note_id>/pin', module: 'Notes', auth: true, body: '' },
  { method: 'GET', path: '/pomodoro/<user_id>', module: 'Pomodoro', auth: true, body: '' },
  { method: 'POST', path: '/pomodoro', module: 'Pomodoro', auth: true, body: 'user_id, task, focus_mins' },
  { method: 'GET', path: '/dashboard/<user_id>', module: 'Dashboard', auth: true, body: '' },
];

// ─────────────────────────────────────────────────────────────────────────────
// 1. APPIUM MOBILE TEST CASES (360 unique cases)
// ─────────────────────────────────────────────────────────────────────────────
function generateAppiumCases() {
  const cases = [];
  let i = 1;
  const add = (f) => cases.push(makeCase('APP', i++, f));

  // A. Installation, launch, permissions, splash (15)
  const installChecks = [
    ['Install app-release.apk via adb', 'APK installs cleanly on Android emulator/device without signature errors', 'DEPLOYABILITY', 'Critical'],
    ['Verify app package name com.example.studyspark', 'Package manager lists com.example.studyspark after install', 'DEPLOYABILITY', 'Critical'],
    ['Verify launcher icon and label "studyspark"', 'Home screen displays StudySpark launcher icon and label', 'UI_UX', 'Medium'],
    ['Cold launch MainActivity', 'App launches to Splash Screen without ANR or crash', 'E2E', 'Critical'],
    ['Warm launch from background', 'App resumes last active screen preserving state', 'FUNCTIONAL', 'High'],
    ['Verify INTERNET permission declared', 'Manifest includes android.permission.INTERNET', 'DEPLOYABILITY', 'High'],
    ['Verify ACCESS_NETWORK_STATE permission declared', 'Manifest includes android.permission.ACCESS_NETWORK_STATE', 'DEPLOYABILITY', 'Medium'],
    ['Verify portrait orientation lock', 'App stays locked in portrait mode as configured in main.dart', 'UI_UX', 'Medium'],
    ['Verify transparent status bar and light icons', 'Status bar blends with dark background #0F0E17', 'UI_UX', 'Low'],
    ['Verify system navigation bar dark theme', 'System nav bar uses #0F0E17 with light icons', 'UI_UX', 'Low'],
    ['App uninstall and clean reinstall', 'App reinstalls with empty local session state', 'DEPLOYABILITY', 'Medium'],
    ['Verify launch under low memory conditions', 'App restarts gracefully after OS kills background process', 'REGRESSION', 'Medium'],
    ['Verify hardware acceleration enabled', 'Manifest hardwareAccelerated=true renders smooth animations', 'UI_UX', 'Low'],
    ['Verify windowSoftInputMode adjustResize', 'Keyboard adjusts layout without covering focused inputs', 'UI_UX', 'High'],
    ['Verify launch with existing active session', 'App handles /get_current_user response gracefully', 'INTEGRATION', 'High'],
  ];
  for (const [name, exp, cat, prio] of installChecks) {
    add({
      category: cat, module: 'Install & Launch', name,
      objective: `Verify Android mobile behavior: ${name}.`,
      steps: `1. Prepare Android emulator/device.\n2. Execute: ${name}.\n3. Capture logcat and screenshot.`,
      expected_result: exp, priority: prio, severity: prio,
    });
  }

  // B. Screen-by-screen UI/UX, Functional, Validation, Negative, Touch (13 * 12 = 156)
  const mobileAspects = [
    ['UI_UX', 'Render layout on 1080x2400 Android screen', 'All elements align inside SafeArea with dark theme #0F0E17 and Poppins font'],
    ['UI_UX', 'Verify visual hierarchy and contrast', 'Text, cards, and accent color #6C63FF meet readability standards'],
    ['FUNCTIONAL', 'Tap primary interactive control', 'Control responds immediately with tactile/visual feedback'],
    ['FUNCTIONAL', 'Vertical scroll smoothness', 'Screen scrolls smoothly without overflow or frame drops'],
    ['FUNCTIONAL', 'Hardware back button navigation', 'Back button navigates to previous route without exiting unexpectedly'],
    ['VALIDATION', 'Empty required input submission', 'Form displays clear validation error and blocks invalid request'],
    ['NEGATIVE', 'Offline mode behavior', 'Screen handles unreachable API gracefully without unhandled crash'],
    ['NEGATIVE', 'Slow 3G network timeout handling', 'Loading indicator displays and error state recovers cleanly'],
    ['INTEGRATION', 'App background/foreground resume', 'State remains intact after pressing Home and returning'],
    ['REGRESSION', 'No Flutter RenderFlex overflow warning', 'Logcat contains zero RenderFlex overflow exceptions'],
    ['UI_UX', 'Accessibility labels and tap targets', 'Interactive widgets have >=48dp touch area and readable semantics'],
    ['FUNCTIONAL', 'Touch gestures (tap, long press, swipe)', 'Gesture handlers respond predictably without double-triggering'],
  ];
  for (const scr of SCREENS) {
    for (const [cat, aspect, exp] of mobileAspects) {
      add({
        category: cat, module: scr.name,
        name: `${scr.name}: ${aspect}`,
        objective: `Verify ${aspect.toLowerCase()} on ${scr.name} (${scr.route}).`,
        preconditions: `StudySpark Android app is installed and user can navigate to ${scr.route}.`,
        steps: `1. Launch StudySpark APK.\n2. Navigate to ${scr.name} (${scr.route}).\n3. Perform: ${aspect}.\n4. Observe UI and logcat.`,
        test_data: `route=${scr.route}, file=${scr.file}`,
        expected_result: exp,
        priority: cat === 'FUNCTIONAL' || cat === 'INTEGRATION' ? 'High' : 'Medium',
        severity: cat === 'NEGATIVE' ? 'High' : 'Medium',
      });
    }
  }

  // C. Feature-specific mobile test cases across all 13 screens (65+)
  for (const scr of SCREENS) {
    for (const feat of scr.features) {
      add({
        category: 'FUNCTIONAL', module: scr.name,
        name: `${scr.name}: Verify ${feat}`,
        objective: `Validate that "${feat}" works properly on ${scr.name} in the Android app.`,
        preconditions: `User is on ${scr.name} (${scr.route}).`,
        steps: `1. Open ${scr.name}.\n2. Locate ${feat}.\n3. Interact with ${feat}.\n4. Verify expected state change.`,
        test_data: `feature=${feat}`,
        expected_result: `${feat} behaves as designed with no crash or visual glitch.`,
        priority: 'High', severity: 'Medium',
      });
    }
  }

  // D. Auth, Validation, Boundary, Special Characters & Session cases (50)
  const authInputs = [
    ['Valid email and password login', 'student@studyspark.edu / ValidPass123!', 'Redirects to /home dashboard', 'E2E', 'Critical'],
    ['Invalid password login', 'student@studyspark.edu / WrongPass', 'Shows Invalid credentials error', 'NEGATIVE', 'High'],
    ['Unregistered email login', 'nobody@studyspark.edu / Pass123!', 'Shows Invalid credentials error', 'NEGATIVE', 'High'],
    ['Malformed email format login', 'not-an-email / Pass123!', 'Shows validation error before or on submit', 'VALIDATION', 'High'],
    ['Empty email login', '"" / Pass123!', 'Blocks login and prompts for email', 'VALIDATION', 'High'],
    ['Empty password login', 'student@studyspark.edu / ""', 'Blocks login and prompts for password', 'VALIDATION', 'High'],
    ['Both login fields empty', '"" / ""', 'Blocks login and highlights required fields', 'VALIDATION', 'High'],
    ['SQL injection attempt in email', "' OR '1'='1 / pass", 'Rejected safely without auth bypass', 'SECURITY', 'Critical'],
    ['XSS payload in signup name', '<script>alert(1)</script>', 'Input stored/rendered safely without execution', 'SECURITY', 'High'],
    ['Unicode/emoji in note title', 'Physics Notes ⚡📚', 'Note saves and displays Unicode properly', 'VALIDATION', 'Low'],
    ['Whitespace-only subject name', '"   "', 'Validation rejects blank subject name', 'VALIDATION', 'Medium'],
    ['Very long note content (5000 chars)', 'A'.repeat(20) + '... (5000 chars)', 'Handles large text input without ANR', 'VALIDATION', 'Medium'],
    ['Password mismatch on signup', 'Pass123! vs Pass456!', 'API returns 400 Passwords do not match', 'NEGATIVE', 'High'],
    ['Duplicate email signup', 'existing@studyspark.edu', 'API returns 409 Email already registered', 'NEGATIVE', 'High'],
    ['Phone with non-numeric characters', 'abc-def-ghij', 'Phone validation handles invalid chars gracefully', 'VALIDATION', 'Medium'],
    ['Marks obtained greater than total', 'marks=120, total=100', 'App handles edge value clearly without crash', 'VALIDATION', 'Medium'],
    ['Marks total equal to zero', 'marks=0, total=0', 'Percentage computes as 0.0% without ZeroDivisionError', 'REGRESSION', 'High'],
    ['Negative marks input', 'marks=-5, total=100', 'Validation rejects or warns on negative marks', 'VALIDATION', 'Medium'],
    ['Attendance status invalid string', 'status="late"', 'API returns 400 status must be present or absent', 'NEGATIVE', 'High'],
    ['Attendance exactly 75.0%', 'attended=3, total=4', 'classes_needed is 0 and no low-attendance warning', 'FUNCTIONAL', 'High'],
    ['Attendance 74.9% below threshold', 'attended=299, total=400', 'Warning shown with classes_needed calculated', 'FUNCTIONAL', 'High'],
    ['Attendance zero total classes', 'attended=0, total=0', 'Percentage displays 0.0% cleanly', 'REGRESSION', 'High'],
    ['Exam date in the past', 'exam_date=2020-01-01', 'Excluded from upcoming exams query', 'FUNCTIONAL', 'Medium'],
    ['Exam date set to today', 'exam_date=today', 'Displays days_left=0', 'FUNCTIONAL', 'Medium'],
    ['Exam date 30 days ahead', 'exam_date=today+30', 'Displays days_left=30', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 90% -> O', 'marks=90, total=100', 'overall_grade returns O', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 80% -> A+', 'marks=80, total=100', 'overall_grade returns A+', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 70% -> A', 'marks=70, total=100', 'overall_grade returns A', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 60% -> B+', 'marks=60, total=100', 'overall_grade returns B+', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 50% -> B', 'marks=50, total=100', 'overall_grade returns B', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 40% -> C', 'marks=40, total=100', 'overall_grade returns C', 'FUNCTIONAL', 'Medium'],
    ['Grade boundary 39% -> F', 'marks=39, total=100', 'overall_grade returns F', 'FUNCTIONAL', 'Medium'],
    ['Note pin toggle true -> false', 'is_pinned=true -> toggle', 'Pin state persists after reload', 'FUNCTIONAL', 'High'],
    ['Note search by partial title', 'q="Algo"', 'Returns only notes whose title contains Algo', 'FUNCTIONAL', 'High'],
    ['Note filter by subject', 'subject="DBMS"', 'Returns only notes matching DBMS', 'FUNCTIONAL', 'High'],
    ['Note combined subject and search', 'subject="OS", q="Deadlock"', 'Filters accurately by both parameters', 'FUNCTIONAL', 'Medium'],
    ['Timetable filter by weekday Mon', 'day="Mon"', 'Returns Monday schedule ordered by start_time', 'FUNCTIONAL', 'High'],
    ['Timetable filter by weekday Sun', 'day="Sun"', 'Returns Sunday schedule or empty state', 'FUNCTIONAL', 'Medium'],
    ['Pomodoro log 25-min focus session', 'focus_mins=25, task="Math"', 'Session logged and today_sessions increments', 'FUNCTIONAL', 'High'],
    ['Pomodoro log custom 50-min session', 'focus_mins=50, task="Project"', 'Session logged with focus_mins=50', 'FUNCTIONAL', 'Medium'],
    ['Profile update persists across reopen', 'college="ABC Tech"', 'GET /profile/<id> returns updated college', 'E2E', 'High'],
    ['Logout clears Session fields', 'email=user@studyspark.edu', 'Session cleared and redirected to /login', 'E2E', 'Critical'],
    ['Keyboard Done action submits form', 'IME Done press', 'Triggers form submission or next field focus', 'UI_UX', 'Medium'],
    ['Copy/paste into email field', 'clipboard paste', 'Email field accepts pasted value cleanly', 'UI_UX', 'Low'],
    ['Special chars in password', 'P@$$w0rd!#%^&*()', 'Password hashes and verifies accurately', 'VALIDATION', 'High'],
    ['Special chars in subject code', 'CS-301/A', 'Subject code saved and rendered properly', 'VALIDATION', 'Low'],
    ['Rapid double tap on Add button', '2 taps in 100ms', 'Does not crash or show duplicate modal', 'REGRESSION', 'Medium'],
    ['Network drop during POST /notes', 'toggle airplane mode', 'Displays error message without losing typed content', 'NEGATIVE', 'High'],
    ['Invalid JSON response from API', 'mock HTTP 500 HTML', 'App handles parse failure gracefully', 'NEGATIVE', 'High'],
    ['Unknown route fallback to HomeScreen', 'route="/nonexistent"', 'onUnknownRoute navigates to HomeScreen', 'REGRESSION', 'Medium'],
  ];
  for (const [name, data, exp, cat, prio] of authInputs) {
    add({
      category: cat, module: 'Auth & Validation', name: `Mobile: ${name}`,
      objective: `Verify mobile app handles "${name}" correctly.`,
      steps: `1. Launch StudySpark Android app.\n2. Navigate to relevant screen.\n3. Supply test data: ${data}.\n4. Submit and verify outcome.`,
      test_data: data, expected_result: exp, priority: prio, severity: prio,
    });
  }

  // E. API Integration cases for mobile (31)
  for (const ep of ENDPOINTS) {
    add({
      category: 'INTEGRATION', module: `Mobile API - ${ep.module}`,
      name: `Mobile ApiService integration: ${ep.method} ${ep.path}`,
      objective: `Verify mobile client integrates cleanly with ${ep.method} ${ep.path}.`,
      steps: `1. Trigger corresponding action in StudySpark Android app.\n2. Intercept network call to ${ep.method} ${ep.path}.\n3. Verify JSON response parsing and UI update.`,
      test_data: ep.body || 'No request body',
      expected_result: `Mobile app handles ${ep.method} ${ep.path} response accurately without exceptions.`,
      priority: ep.module === 'Auth' || ep.module === 'Dashboard' ? 'Critical' : 'High',
      severity: 'High',
    });
  }

  // F. End-to-End Workflows + Compatibility + Regression to reach 360+
  const e2eFlows = [
    'Complete new student onboarding -> signup -> login -> dashboard flow',
    'Login -> add subject -> mark attendance -> verify 75% warning calculation -> delete subject',
    'Login -> add timetable class -> filter by day -> verify on home dashboard -> delete class',
    'Login -> add exam reminder -> verify days_left countdown on home -> delete exam',
    'Login -> add mark entry -> verify summary grade and at-risk count -> delete mark',
    'Login -> create note -> search note -> pin note -> edit note -> delete note',
    'Login -> run Pomodoro timer -> log session -> verify streak and weekly chart',
    'Login -> edit profile details -> save -> reopen profile -> verify persistence -> logout',
    'Android 12 emulator smoke and navigation regression',
    'Android 13 emulator smoke and navigation regression',
    'Android 14 emulator smoke and navigation regression',
    'Small screen (720x1280) layout verification across tabs',
    'Large screen / tablet (1200x1920) layout verification across tabs',
    'Battery/power save mode responsiveness check',
    'Repeated navigation stress test (20 route switches)',
  ];
  for (const flow of e2eFlows) {
    add({
      category: 'E2E', module: 'End-to-End Workflow', name: flow,
      objective: `Validate complete Android end-to-end journey: ${flow}.`,
      steps: `1. Install and launch StudySpark APK.\n2. Execute full workflow: ${flow}.\n3. Assert state consistency at every step.`,
      expected_result: 'Workflow completes end-to-end with zero crashes or data loss.',
      priority: 'High', severity: 'High',
    });
  }

  // Fill remaining to 360 with specific screen-size/font-scale/orientation/state checks
  const extraChecks = [
    ['Font scale 0.85x', 'UI_UX'],
    ['Font scale 1.0x', 'UI_UX'],
    ['Font scale 1.3x', 'UI_UX'],
    ['Dark mode system override', 'UI_UX'],
    ['Airplane mode toggle mid-session', 'NEGATIVE'],
    ['Wi-Fi reconnect recovery', 'REGRESSION'],
    ['App switcher preview privacy/render', 'UI_UX'],
    ['Notification shade pull-down resume', 'REGRESSION'],
    ['Recent apps swipe-kill and relaunch', 'REGRESSION'],
    ['TalkBack focus traversal order', 'UI_UX'],
  ];
  let scrIdx = 0;
  let extIdx = 0;
  while (cases.length < 360) {
    const scr = SCREENS[scrIdx % SCREENS.length];
    const [chk, cat] = extraChecks[extIdx % extraChecks.length];
    add({
      category: cat, module: scr.name,
      name: `${scr.name}: ${chk}`,
      objective: `Verify ${scr.name} behavior under "${chk}" on Android.`,
      steps: `1. Navigate to ${scr.name} (${scr.route}).\n2. Apply condition: ${chk}.\n3. Verify layout and stability.`,
      test_data: `route=${scr.route}, condition=${chk}`,
      expected_result: `${scr.name} renders cleanly and remains stable under ${chk}.`,
      priority: 'Low', severity: 'Low',
    });
    scrIdx++;
    if (scrIdx % SCREENS.length === 0) extIdx++;
  }

  return cases;
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. SELENIUM WEB TEST CASES (360 unique cases)
// ─────────────────────────────────────────────────────────────────────────────
function generateSeleniumCases() {
  const cases = [];
  let i = 1;
  const add = (f) => cases.push(makeCase('SEL', i++, f));

  // A. Website Launch, Hosting & Deployment Readiness (20)
  const webBoot = [
    ['Website loads at BASE_URL with HTTP 200', 'DEPLOYABILITY', 'Critical', 'index.html returns HTTP 200'],
    ['Document title equals "studyspark"', 'UI_UX', 'High', 'driver.title is "studyspark"'],
    ['Meta description tag present', 'DEPLOYABILITY', 'Low', 'meta[name="description"] exists'],
    ['Manifest.json loads with HTTP 200', 'DEPLOYABILITY', 'Medium', 'manifest.json returns valid JSON'],
    ['Favicon.png loads cleanly', 'DEPLOYABILITY', 'Low', 'favicon.png returns HTTP 200'],
    ['flutter_bootstrap.js loads without 404', 'DEPLOYABILITY', 'Critical', 'Script loads HTTP 200'],
    ['main.dart.js loads without 404', 'DEPLOYABILITY', 'Critical', 'Compiled Dart bundle loads HTTP 200'],
    ['flutter.js loads without 404', 'DEPLOYABILITY', 'High', 'Flutter loader script loads HTTP 200'],
    ['flutter_service_worker.js accessible', 'DEPLOYABILITY', 'Medium', 'Service worker returns HTTP 200'],
    ['Icons/Icon-192.png accessible', 'DEPLOYABILITY', 'Low', 'Icon-192.png returns HTTP 200'],
    ['Icons/Icon-512.png accessible', 'DEPLOYABILITY', 'Low', 'Icon-512.png returns HTTP 200'],
    ['Base href tag configured correctly', 'DEPLOYABILITY', 'High', '<base href="/"> present for SPA routing'],
    ['Flutter app root mounts canvas/flt-glass-pane', 'FUNCTIONAL', 'Critical', 'Flutter view renders inside body'],
    ['No severe console errors on initial load', 'REGRESSION', 'Critical', 'Browser console has zero SEVERE errors'],
    ['Page loads within acceptable CI timeout (<15s)', 'PERFORMANCE', 'High', 'Initial load completes in < 15s'],
    ['Apple touch icon meta tag present', 'UI_UX', 'Low', 'apple-touch-icon link valid'],
    ['X-UA-Compatible Edge meta tag present', 'DEPLOYABILITY', 'Low', 'IE=Edge compatibility meta exists'],
    ['mobile-web-app-capable meta tag present', 'UI_UX', 'Low', 'PWA meta tag present'],
    ['CSS/Asset fonts (Poppins) load without 404', 'UI_UX', 'Medium', 'No failed font requests'],
    ['No mixed content warnings on HTTPS/localhost', 'SECURITY', 'High', 'All assets served over matching origin/protocol'],
  ];
  for (const [name, cat, prio, exp] of webBoot) {
    add({
      category: cat, module: 'Website Launch & Hosting', name: `Web: ${name}`,
      objective: `Verify web deployment readiness check: ${name}.`,
      steps: `1. Open BASE_URL in headless Chrome via Selenium.\n2. Inspect DOM, network responses, and console.\n3. Assert: ${exp}.`,
      expected_result: exp, priority: prio, severity: prio,
    });
  }

  // B. All 13 Routes x 12 Web Aspects = 156 unique cases
  const webAspects = [
    ['UI_UX', 'Desktop 1920x1080 rendering', 'Full desktop viewport displays without clipping or overflow'],
    ['UI_UX', 'Laptop 1366x768 rendering', 'Laptop viewport renders readable layout and controls'],
    ['UI_UX', 'Tablet 768x1024 responsive rendering', 'Tablet viewport adapts cleanly without horizontal scrollbar'],
    ['UI_UX', 'Mobile 390x844 responsive rendering', 'Mobile web viewport stays usable and legible'],
    ['FUNCTIONAL', 'Direct URL route navigation', 'Navigating directly to route renders correct screen or fallback'],
    ['FUNCTIONAL', 'Browser refresh preserves stability', 'Refreshing route reloads cleanly with zero uncaught errors'],
    ['FUNCTIONAL', 'Browser Back button navigation', 'Back button returns cleanly to previous browser history entry'],
    ['FUNCTIONAL', 'Browser Forward button navigation', 'Forward button restores route without white screen'],
    ['NEGATIVE', 'Console error check after navigation', 'Zero uncaught JS/Dart runtime exceptions in console logs'],
    ['UI_UX', 'Keyboard Tab focus navigation', 'Tab key moves focus across interactive elements predictably'],
    ['UI_UX', 'Dark theme background consistency', 'Computed theme maintains #0F0E17 dark aesthetic'],
    ['REGRESSION', 'Open route in second browser tab', 'Second tab loads cleanly with no resource deadlock'],
  ];
  for (const scr of SCREENS) {
    for (const [cat, aspect, exp] of webAspects) {
      add({
        category: cat, module: scr.name,
        name: `${scr.name} (Web): ${aspect}`,
        objective: `Verify "${aspect}" on ${scr.name} (${scr.route}) in browser.`,
        preconditions: `StudySpark web app is served at BASE_URL.`,
        steps: `1. Launch Chrome WebDriver.\n2. Open BASE_URL${scr.route}.\n3. Perform: ${aspect}.\n4. Capture screenshot on failure.`,
        test_data: `url=${scr.route}`,
        expected_result: exp,
        priority: cat === 'FUNCTIONAL' ? 'High' : 'Medium',
        severity: cat === 'NEGATIVE' ? 'High' : 'Medium',
      });
    }
  }

  // C. Web feature-level checks across all 13 screens (65+)
  for (const scr of SCREENS) {
    for (const feat of scr.features) {
      add({
        category: 'FUNCTIONAL', module: scr.name,
        name: `Web ${scr.name}: Verify ${feat}`,
        objective: `Validate "${feat}" on the web version of ${scr.name}.`,
        steps: `1. Navigate to BASE_URL${scr.route}.\n2. Interact with ${feat}.\n3. Verify UI state and lack of errors.`,
        test_data: `screen=${scr.route}, feature=${feat}`,
        expected_result: `${feat} works correctly on web browsers.`,
        priority: 'High', severity: 'Medium',
      });
    }
  }

  // D. Web API / CRUD / Form / Negative / Boundary checks (50)
  const webScenarios = [
    ['Signup form valid student registration', 'POST /signup returns 201'],
    ['Signup form duplicate email rejection', 'POST /signup returns 409'],
    ['Signup form missing required fields', 'POST /signup returns 400'],
    ['Signup form password mismatch', 'POST /signup returns 400'],
    ['Login form valid credentials', 'POST /login returns 200 with user object'],
    ['Login form invalid credentials', 'POST /login returns 401'],
    ['Login form empty body', 'POST /login returns 400'],
    ['Current user lookup when logged in', 'GET /get_current_user returns 200'],
    ['Current user lookup when logged out', 'GET /get_current_user returns 404'],
    ['Logout removes active session', 'POST /logout returns 200'],
    ['Profile read returns student fields', 'GET /profile/<id> returns 200'],
    ['Profile update modifies college and course', 'PUT /profile/<id> returns 200'],
    ['Profile read for nonexistent user ID', 'GET /profile/999999 returns 404'],
    ['Create subject via API', 'POST /subjects returns 201 with id'],
    ['List subjects returns created item', 'GET /subjects/<id> includes subject'],
    ['Update subject name and credits', 'PUT /subjects/<id> returns 200'],
    ['Delete subject removes item', 'DELETE /subjects/<id> returns 200'],
    ['Mark attendance present', 'POST /attendance returns 201'],
    ['Mark attendance absent', 'POST /attendance returns 201'],
    ['Attendance percentage calculation', 'GET /attendance/<id> computes accurate pct'],
    ['Attendance invalid status value', 'POST /attendance returns 400'],
    ['Delete attendance record', 'DELETE /attendance/<id> returns 200'],
    ['Add timetable class entry', 'POST /timetable returns 201'],
    ['Filter timetable by day query param', 'GET /timetable/<id>?day=Mon filters correctly'],
    ['Delete timetable entry', 'DELETE /timetable/<id> returns 200'],
    ['Add upcoming exam reminder', 'POST /exams returns 201'],
    ['List upcoming exams with days_left', 'GET /exams/<id> returns days_left'],
    ['Delete exam reminder', 'DELETE /exams/<id> returns 200'],
    ['Add marks entry', 'POST /marks returns 201'],
    ['Marks list calculates percentage', 'GET /marks/<id> returns percentage'],
    ['Marks summary calculates overall grade', 'GET /marks/summary/<id> returns grade'],
    ['Marks summary counts at-risk subjects', 'at_risk_count matches subjects < 50%'],
    ['Delete marks entry', 'DELETE /marks/<id> returns 200'],
    ['Create new note', 'POST /notes returns 201'],
    ['Search notes by title query q', 'GET /notes/<id>?q=... returns matches'],
    ['Filter notes by subject', 'GET /notes/<id>?subject=... returns matches'],
    ['Update note title and content', 'PUT /notes/<id> returns 200'],
    ['Toggle note pin state', 'POST /notes/<id>/pin flips is_pinned'],
    ['Delete note', 'DELETE /notes/<id> returns 200'],
    ['Log Pomodoro focus session', 'POST /pomodoro returns 201'],
    ['Fetch Pomodoro stats & weekly chart', 'GET /pomodoro/<id> returns stats'],
    ['Dashboard aggregates attendance/marks/streak', 'GET /dashboard/<id> returns summary'],
    ['CORS headers present on API response', 'Access-Control-Allow-Origin allowed'],
    ['Invalid HTTP method returns 405', 'Unsupported method rejected cleanly'],
    ['Unknown API endpoint returns 404', 'Nonexistent endpoint returns 404'],
    ['Malformed JSON payload returns 400/500 safely', 'No unhandled crash'],
    ['Special characters in note title/content', 'Stored and retrieved verbatim'],
    ['Unicode/emoji in subject name', 'Stored and retrieved cleanly'],
    ['Long query string handling on notes search', 'Handled safely without timeout'],
    ['Multiple tabs concurrent read stability', 'Both tabs render without error'],
  ];
  for (const [name, exp] of webScenarios) {
    add({
      category: name.includes('invalid') || name.includes('duplicate') || name.includes('missing') ? 'NEGATIVE' : 'INTEGRATION',
      module: 'Web API & Workflows', name: `Web: ${name}`,
      objective: `Verify end-to-end web workflow: ${name}.`,
      steps: `1. Execute web flow/request against test environment.\n2. Inspect response status and UI.\n3. Verify: ${exp}.`,
      expected_result: exp, priority: 'High', severity: 'Medium',
    });
  }

  // E. Cross-browser, viewport, accessibility, SPA fallback & regression to reach 360
  const extraWeb = [
    ['Verify HTML lang or semantic title', 'UI_UX'],
    ['Verify viewport resize 1440->1024->768->375', 'UI_UX'],
    ['Verify mouse hover cursor feedback', 'UI_UX'],
    ['Verify scroll wheel behavior on canvas', 'FUNCTIONAL'],
    ['Verify copy/paste shortcut support', 'FUNCTIONAL'],
    ['Verify unknown SPA route falls back to index.html', 'DEPLOYABILITY'],
    ['Verify static asset caching headers', 'PERFORMANCE'],
    ['Verify no broken image elements on page', 'UI_UX'],
    ['Verify page source contains no raw secrets', 'SECURITY'],
    ['Verify clean shutdown of browser session', 'REGRESSION'],
  ];
  let idxS = 0;
  let idxE = 0;
  while (cases.length < 360) {
    const scr = SCREENS[idxS % SCREENS.length];
    const [chk, cat] = extraWeb[idxE % extraWeb.length];
    add({
      category: cat, module: scr.name,
      name: `Web ${scr.name}: ${chk}`,
      objective: `Validate "${chk}" on ${scr.name} (${scr.route}).`,
      steps: `1. Open BASE_URL${scr.route}.\n2. Run check: ${chk}.\n3. Assert zero errors.`,
      test_data: `route=${scr.route}`,
      expected_result: `${scr.name} passes "${chk}".`,
      priority: 'Low', severity: 'Low',
    });
    idxS++;
    if (idxS % SCREENS.length === 0) idxE++;
  }

  return cases;
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. LOAD / PERFORMANCE TEST CASES (360 unique web load cases)
//    Explicitly includes the 100 virtual users / 1 minute baseline scenario!
// ─────────────────────────────────────────────────────────────────────────────
function generateLoadCases() {
  const cases = [];
  let i = 1;
  const add = (f) => cases.push(makeCase('LOAD', i++, f));

  // Explicit Baseline: 100 virtual users for 1 minute
  const baselineScenarios = [
    ['Baseline 100 VUs / 1m: Web Homepage (index.html)', '100', '10/s', '60s', 'Avg < 250ms, Error < 1%, RPS >= 100'],
    ['Baseline 100 VUs / 1m: Static JS bundle (main.dart.js)', '100', '10/s', '60s', 'Avg < 500ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: Flutter bootstrap & manifest', '100', '10/s', '60s', 'Avg < 200ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: Mixed static assets', '100', '10/s', '60s', 'Avg < 300ms, Min < 100ms, Max < 1500ms'],
    ['Baseline 100 VUs / 1m: API GET /dashboard/<user_id>', '100', '10/s', '60s', 'Avg < 400ms, Error < 2%'],
    ['Baseline 100 VUs / 1m: API GET /subjects/<user_id>', '100', '10/s', '60s', 'Avg < 250ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: API GET /attendance/<user_id>', '100', '10/s', '60s', 'Avg < 300ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: API GET /notes/<user_id>', '100', '10/s', '60s', 'Avg < 250ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: API GET /marks/summary/<user_id>', '100', '10/s', '60s', 'Avg < 300ms, Error < 1%'],
    ['Baseline 100 VUs / 1m: API GET /timetable/<user_id>', '100', '10/s', '60s', 'Avg < 250ms, Error < 1%'],
  ];
  for (const [name, users, rate, dur, thr] of baselineScenarios) {
    add({
      category: 'PERFORMANCE', module: 'Baseline Load (100 VU / 1m)',
      name,
      objective: `Measure RPS, Min/Avg/Max response time, and error rate under ${users} concurrent users for ${dur}.`,
      steps: `1. Start StudySpark web server.\n2. Run Locust with ${users} users, spawn rate ${rate}, duration ${dur}.\n3. Record RPS, Min/Avg/Max ms, and failure rate.`,
      test_data: `users=${users}, spawn_rate=${rate}, duration=${dur}`,
      expected_result: thr, priority: 'Critical', severity: 'High',
      extra: { users, spawn_rate: rate, duration: dur, threshold: thr, rps: 0, avg_ms: 0, min_ms: 0, max_ms: 0, failures: 0 },
    });
  }

  // Every API endpoint & Web route across load profiles (31 endpoints x 8 profiles = 248)
  const profiles = [
    ['Smoke', '10', '2/s', '15s', 'Avg < 200ms, Error = 0%'],
    ['Baseline', '100', '10/s', '60s', 'Avg < 350ms, Max < 1500ms, Error < 1%'],
    ['Ramp-up', '50', '5/s', '30s', 'Avg < 300ms, Error < 1%'],
    ['Spike', '150', '50/s', '20s', 'Avg < 800ms, Error < 3%'],
    ['Stress', '200', '20/s', '45s', 'Avg < 1000ms, Error < 5%'],
    ['Sustained', '75', '10/s', '60s', 'Avg < 300ms, Error < 1%'],
    ['Low-concurrency', '25', '5/s', '20s', 'Avg < 180ms, Error = 0%'],
    ['Recovery', '10', '10/s', '15s', 'Avg < 250ms, Error = 0%'],
  ];
  for (const ep of ENDPOINTS) {
    for (const [ptype, users, rate, dur, thr] of profiles) {
      add({
        category: 'PERFORMANCE', module: `Load - ${ep.module}`,
        name: `${ptype} Load: ${ep.method} ${ep.path} (${users} VUs)`,
        objective: `Validate ${ptype.toLowerCase()} latency, throughput, and error rate for ${ep.method} ${ep.path}.`,
        steps: `1. Target ${ep.method} ${ep.path}.\n2. Execute ${ptype} profile (${users} VUs, ${rate}, ${dur}).\n4. Compare against threshold.`,
        test_data: `endpoint=${ep.path}, profile=${ptype}, users=${users}`,
        expected_result: thr,
        priority: ptype === 'Baseline' ? 'Critical' : 'Medium',
        severity: ptype === 'Baseline' || ptype === 'Stress' ? 'High' : 'Medium',
        extra: { users, spawn_rate: rate, duration: dur, threshold: thr, rps: 0, avg_ms: 0, min_ms: 0, max_ms: 0, failures: 0 },
      });
    }
  }

  // Static assets, payload sizes, pagination/filtering, timeout, endurance (fill to 360)
  const staticPaths = [
    '/', '/index.html', '/manifest.json', '/favicon.png', '/flutter.js',
    '/flutter_bootstrap.js', '/main.dart.js', '/flutter_service_worker.js',
    '/icons/Icon-192.png', '/icons/Icon-512.png', '/version.json',
  ];
  const extraProfiles = [
    ['Endurance', '50', '5/s', '120s', 'No memory leak; Avg stable within ±15%'],
    ['Burst 100 VUs', '100', '100/s', '30s', 'Max < 2000ms, Error < 2%'],
    ['Large payload', '30', '5/s', '20s', 'Avg < 600ms, Error < 1%'],
    ['Small payload', '100', '20/s', '30s', 'Avg < 150ms, RPS >= 100'],
    ['Timeout check', '50', '10/s', '20s', '0 timeouts beyond 5s'],
    ['Concurrent sessions', '100', '10/s', '60s', 'Session consistency 100%'],
    ['Cache warm hit', '100', '25/s', '30s', 'Avg < 120ms'],
    ['Cold start hit', '20', '20/s', '15s', 'First byte < 1000ms'],
    ['Throughput floor', '100', '10/s', '60s', 'RPS >= 80 req/sec'],
    ['Tail latency P95', '100', '10/s', '60s', 'P95 < 1000ms'],
  ];
  let sp = 0;
  let ep2 = 0;
  while (cases.length < 360) {
    const asset = staticPaths[sp % staticPaths.length];
    const [ptype, users, rate, dur, thr] = extraProfiles[ep2 % extraProfiles.length];
    add({
      category: 'PERFORMANCE', module: 'Static Asset & SLA',
      name: `${ptype}: GET ${asset} (${users} VUs)`,
      objective: `Evaluate ${ptype.toLowerCase()} performance on web asset ${asset}.`,
      steps: `1. Send concurrent GET requests to ${asset}.\n2. Run ${users} VUs for ${dur}.\n3. Verify SLA threshold.`,
      test_data: `path=${asset}, users=${users}, duration=${dur}`,
      expected_result: thr, priority: 'Medium', severity: 'Medium',
      extra: { users, spawn_rate: rate, duration: dur, threshold: thr, rps: 0, avg_ms: 0, min_ms: 0, max_ms: 0, failures: 0 },
    });
    sp++;
    if (sp % staticPaths.length === 0) ep2++;
  }

  return cases;
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. DAST SECURITY TEST CASES (360 unique web security cases)
// ─────────────────────────────────────────────────────────────────────────────
function generateDastCases() {
  const cases = [];
  let i = 1;
  const add = (f) => cases.push(makeCase('DAST', i++, f));

  // A. Security Headers, Cookies, TLS, Config, Exposure (50)
  const configChecks = [
    ['Content-Security-Policy (CSP) header check', 'Security Headers', 'High'],
    ['X-Frame-Options clickjacking protection', 'Security Headers', 'High'],
    ['X-Content-Type-Options: nosniff header', 'Security Headers', 'Medium'],
    ['Strict-Transport-Security (HSTS) header', 'HTTPS/TLS', 'High'],
    ['Referrer-Policy header check', 'Security Headers', 'Medium'],
    ['Permissions-Policy header check', 'Security Headers', 'Low'],
    ['X-XSS-Protection header compatibility', 'Security Headers', 'Low'],
    ['Server banner version disclosure check', 'Info Disclosure', 'Medium'],
    ['X-Powered-By header exposure check', 'Info Disclosure', 'Low'],
    ['CORS wildcard origin misconfiguration check', 'CORS', 'High'],
    ['CORS credentials with wildcard check', 'CORS', 'Critical'],
    ['Cookie HttpOnly flag inspection', 'Cookies', 'High'],
    ['Cookie Secure flag inspection', 'Cookies', 'High'],
    ['Cookie SameSite attribute inspection', 'Cookies', 'Medium'],
    ['Directory listing disabled on root /', 'Misconfiguration', 'High'],
    ['Directory listing disabled on /assets/', 'Misconfiguration', 'Medium'],
    ['Directory listing disabled on /icons/', 'Misconfiguration', 'Low'],
    ['Directory listing disabled on /canvaskit/', 'Misconfiguration', 'Low'],
    ['Exposure check: /.git/config', 'Exposed Files', 'Critical'],
    ['Exposure check: /.env', 'Exposed Files', 'Critical'],
    ['Exposure check: /app.py', 'Exposed Files', 'Critical'],
    ['Exposure check: /requirements.txt', 'Exposed Files', 'High'],
    ['Exposure check: /Procfile', 'Exposed Files', 'Medium'],
    ['Exposure check: /backup.sql', 'Exposed Files', 'Critical'],
    ['Exposure check: /web.config', 'Exposed Files', 'Medium'],
    ['Exposure check: /robots.txt', 'Info Disclosure', 'Low'],
    ['Exposure check: /sitemap.xml', 'Info Disclosure', 'Low'],
    ['Exposure check: /.well-known/security.txt', 'Info Disclosure', 'Low'],
    ['Exposure check: /flutter.js.map source map', 'Info Disclosure', 'Medium'],
    ['HTTP TRACE method disabled', 'HTTP Methods', 'Medium'],
    ['HTTP OPTIONS method safe response', 'HTTP Methods', 'Low'],
    ['HTTP PUT/DELETE disallowed on static web host', 'HTTP Methods', 'High'],
    ['Stack trace leakage check on 404 page', 'Error Leakage', 'Medium'],
    ['Stack trace leakage check on 500 response', 'Error Leakage', 'High'],
    ['Hardcoded secret scan in served JS/HTML', 'Sensitive Data', 'Critical'],
    ['Open redirect check via ?redirect=https://evil.com', 'Open Redirect', 'High'],
    ['Open redirect check via ?next=//evil.com', 'Open Redirect', 'High'],
    ['Open redirect check via ?url=javascript:alert(1)', 'Open Redirect', 'High'],
    ['Path traversal check: /../../../etc/passwd', 'Path Traversal', 'Critical'],
    ['Path traversal encoded: /..%2f..%2fetc%2fpasswd', 'Path Traversal', 'Critical'],
    ['Path traversal backslash: /..\\..\\windows\\win.ini', 'Path Traversal', 'Critical'],
    ['Cache-Control header on sensitive pages', 'Misconfiguration', 'Medium'],
    ['Pragma/Expires check on auth responses', 'Session Security', 'Medium'],
    ['Subresource Integrity (SRI) check on external scripts', 'Misconfiguration', 'Medium'],
    ['Cross-Origin-Opener-Policy header check', 'Security Headers', 'Low'],
    ['Cross-Origin-Resource-Policy header check', 'Security Headers', 'Low'],
    ['Mixed content HTTP asset check', 'HTTPS/TLS', 'High'],
    ['Weak cipher / TLS configuration guidance', 'HTTPS/TLS', 'High'],
    ['Rate limiting indicator on repeated login POST', 'Auth Security', 'High'],
    ['Password hashing check (no plaintext returned)', 'Auth Security', 'Critical'],
  ];
  for (const [name, mod, prio] of configChecks) {
    add({
      category: 'SECURITY', module: mod, name: `DAST: ${name}`,
      objective: `Check StudySpark web application for security issue: ${name}.`,
      preconditions: 'Test instance running locally in CI (non-production, non-destructive).',
      steps: `1. Run OWASP ZAP / DAST probe against BASE_URL.\n2. Inspect HTTP response headers, body, and status.\n3. Evaluate severity threshold.`,
      expected_result: 'No unacceptable High/Critical security finding detected.',
      priority: prio, severity: prio,
    });
  }

  // B. Endpoint-level DAST checks across all 31 endpoints x 10 attack classes = 310
  const attacks = [
    ['Reflected XSS probe', '<script>alert(1)</script>', 'Input is safely encoded/rejected; script never executes', 'High'],
    ['Stored XSS probe', '<img src=x onerror=alert(1)>', 'Payload not rendered unsafely in HTML responses', 'High'],
    ['SQL Injection (boolean) probe', "' OR '1'='1", 'Parameterized ORM query rejects injection safely', 'Critical'],
    ['SQL Injection (UNION) probe', "' UNION SELECT 1,2,3--", 'No SQL syntax error or data leakage returned', 'Critical'],
    ['Command Injection probe', '; whoami', 'No OS command executed or output returned', 'Critical'],
    ['Path Traversal parameter probe', '../../etc/passwd', 'Rejected safely without file disclosure', 'High'],
    ['IDOR / BOLA check', 'user_id=other_user_id', 'Flagged for review; verify authorization enforcement', 'High'],
    ['Malformed JSON / fuzz input', '{"invalid": [1,2,}', 'Handles gracefully without leaking stack trace', 'Medium'],
    ['Oversized payload resilience', '10KB string field', 'Server handles safely without crash or DoS', 'Medium'],
    ['HTTP Method Tampering check', 'PATCH / HEAD / TRACE', 'Unsupported methods return 405 Method Not Allowed', 'Low'],
  ];
  for (const ep of ENDPOINTS) {
    for (const [atkName, payload, exp, prio] of attacks) {
      add({
        category: 'SECURITY', module: `DAST - ${ep.module}`,
        name: `${ep.method} ${ep.path}: ${atkName}`,
        objective: `Verify ${ep.method} ${ep.path} resists ${atkName.toLowerCase()} safely.`,
        preconditions: 'Executed only against dedicated local CI test server (never production).',
        steps: `1. Send non-destructive ${atkName} to ${ep.method} ${ep.path}.\n2. Inspect status code, headers, and body for vulnerability indicators.`,
        test_data: `payload=${payload}`,
        expected_result: exp,
        priority: prio, severity: prio,
      });
    }
  }

  return cases;
}

function toCsv(rows) {
  if (!rows.length) return '';
  const headers = Object.keys(rows[0]);
  const esc = (v) => {
    const s = String(v ?? '').replace(/"/g, '""').replace(/\r?\n/g, ' ');
    return `"${s}"`;
  };
  return [
    headers.map(esc).join(','),
    ...rows.map((r) => headers.map((h) => esc(r[h])).join(',')),
  ].join('\n');
}

function main() {
  const suites = {
    appium: generateAppiumCases(),
    selenium: generateSeleniumCases(),
    load: generateLoadCases(),
    dast: generateDastCases(),
  };

  for (const [name, list] of Object.entries(suites)) {
    const ids = new Set(list.map((x) => x.test_id));
    const names = new Set(list.map((x) => x.name));
    if (ids.size !== list.length) {
      throw new Error(`Duplicate test IDs detected in ${name}`);
    }
    if (names.size !== list.length) {
      throw new Error(`Duplicate test names detected in ${name}: ${list.length} total vs ${names.size} unique`);
    }
    const jsonPath = path.join(OUT_DIR, `${name}_test_cases.json`);
    const csvPath = path.join(CSV_DIR, `${name}_test_cases.csv`);
    fs.writeFileSync(jsonPath, JSON.stringify(list, null, 2), 'utf8');
    fs.writeFileSync(csvPath, toCsv(list), 'utf8');
    console.log(`Generated ${name}: ${list.length} unique test cases -> ${jsonPath}`);
  }
}

main();
