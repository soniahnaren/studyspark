import 'dart:convert';
import 'session.dart';
import 'department_subjects.dart';
import 'local_store_stub.dart'
    if (dart.library.html) 'local_store_web.dart';

/// Per-user isolated persistent local store (uses browser localStorage on Web).
/// Every data key is strictly namespaced by the active user's normalized email
/// (`studyspark_v2::<email>::<key>`) so accounts NEVER leak subjects, classes,
/// attendance, profile, or streak data into each other.
class LocalStore {
  static const _kActiveUser = 'studyspark_active_user_v2';

  static String _normalizeEmail(String? email) =>
      (email ?? '').trim().toLowerCase();

  /// Returns the currently active user's normalized email (or '' if guest).
  static String get activeEmail {
    final fromSession = _normalizeEmail(Session.email);
    if (fromSession.isNotEmpty) return fromSession;
    return _normalizeEmail(storageRead(_kActiveUser));
  }

  /// Namespaced key for the current user account.
  static String _userKey(String suffix, {String? email}) {
    final user = _normalizeEmail(email).isNotEmpty ? _normalizeEmail(email) : activeEmail;
    final scope = user.isNotEmpty ? user : '__guest__';
    return 'studyspark_v2::$scope::$suffix';
  }

  /// Sets the active user on login/signup and switches storage scope.
  static void setActiveUser(String email, {Map<String, dynamic>? profile}) {
    final norm = _normalizeEmail(email);
    if (norm.isNotEmpty) {
      storageWrite(_kActiveUser, norm);
    }
    if (profile != null) {
      saveUserProfile({...profile, 'email': norm.isNotEmpty ? norm : (profile['email'] ?? '')}, email: norm);
      final course = (profile['course'] ?? '').toString();
      if (course.trim().isNotEmpty) {
        seedDepartmentSubjectsIfNeeded(course, email: norm);
      }
    }
  }

  /// Clears only the active-user pointer on logout (preserves each user's saved data).
  static void clearActiveUser() {
    storageRemove(_kActiveUser);
  }

  // ── User Profile (Email is immutable unique identifier) ──────────
  static void saveUserProfile(Map<String, dynamic> profile, {String? email}) {
    final norm = _normalizeEmail(email).isNotEmpty
        ? _normalizeEmail(email)
        : _normalizeEmail(profile['email']?.toString()).isNotEmpty
            ? _normalizeEmail(profile['email']?.toString())
            : activeEmail;
    if (norm.isNotEmpty) {
      storageWrite(_kActiveUser, norm);
    }
    final existing = getUserProfile(email: norm);
    final immutableEmail = (existing['email']?.toString().isNotEmpty ?? false)
        ? existing['email'].toString()
        : norm;
    final merged = <String, dynamic>{
      ...existing,
      ...profile,
      if (immutableEmail.isNotEmpty) 'email': immutableEmail,
    };
    storageWrite(_userKey('profile', email: norm), jsonEncode(merged));
  }

  static Map<String, dynamic> getUserProfile({String? email}) {
    final raw = storageRead(_userKey('profile', email: email));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return {};
  }

  static String getDisplayName({String? sessionName, String? sessionEmail}) {
    final sName = (sessionName ?? '').trim();
    if (sName.isNotEmpty) return sName;
    final stored = getUserProfile(email: sessionEmail);
    final savedName = (stored['name'] ?? '').toString().trim();
    if (savedName.isNotEmpty) return savedName;
    final email = ((sessionEmail ?? '').trim().isNotEmpty)
        ? sessionEmail!.trim()
        : (stored['email'] ?? activeEmail).toString().trim();
    if (email.contains('@')) {
      return email.split('@').first;
    }
    return 'Student';
  }

  // ── Date helper (YYYY-MM-DD local) ───────────────────────────────
  static String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ── Daily Streak (scoped per user email) ─────────────────────────
  static int recordDailyLogin({String? email}) {
    final now = DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    final lastDate = storageRead(_userKey('last_login_date', email: email));
    final rawStreak = int.tryParse(storageRead(_userKey('streak', email: email)) ?? '') ?? 0;

    int nextStreak;
    if (lastDate == today) {
      nextStreak = rawStreak < 1 ? 1 : rawStreak;
    } else if (lastDate == yesterday) {
      nextStreak = (rawStreak < 1 ? 0 : rawStreak) + 1;
    } else {
      nextStreak = 1;
    }

    storageWrite(_userKey('last_login_date', email: email), today);
    storageWrite(_userKey('streak', email: email), nextStreak.toString());
    return nextStreak;
  }

  static int getStreak({String? email}) {
    final raw = int.tryParse(storageRead(_userKey('streak', email: email)) ?? '') ?? 0;
    return raw < 1 ? recordDailyLogin(email: email) : raw;
  }

  static String? getLastLoginDate({String? email}) =>
      storageRead(_userKey('last_login_date', email: email));

  // ── Department Subject Auto-Seeding (runs once per account) ──────
  static void seedDepartmentSubjectsIfNeeded(String? course, {String? email}) {
    final seededKey = _userKey('subjects_seeded', email: email);
    if (storageRead(seededKey) == 'true') return;

    final existing = getSubjects(email: email);
    if (existing.isNotEmpty) {
      storageWrite(seededKey, 'true');
      return;
    }

    final defaults = DepartmentSubjects.forDepartment(course);
    if (defaults.isEmpty) return;

    final baseId = DateTime.now().millisecondsSinceEpoch;
    final seeded = <Map<String, dynamic>>[];
    for (int i = 0; i < defaults.length; i++) {
      final d = defaults[i];
      seeded.add({
        'id': baseId + i,
        'name': d['name'],
        'code': d['code'],
        'professor': d['professor'] ?? 'Faculty TBA',
        'credits': d['credits'] ?? 3,
        'color': d['color'] ?? '#4F8FF7',
        'attended': 0,
        'total': 0,
        'attendance': 0.0,
      });
    }
    saveSubjects(seeded, email: email);
    storageWrite(seededKey, 'true');
  }

  // ── Subjects & Attendance (scoped per user email) ────────────────
  static List<Map<String, dynamic>> getSubjects({String? email}) {
    final raw = storageRead(_userKey('subjects', email: email));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static void saveSubjects(List<Map<String, dynamic>> subjects, {String? email}) {
    storageWrite(_userKey('subjects', email: email), jsonEncode(subjects));
  }

  static Map<String, dynamic> addSubject({
    int? id,
    required String name,
    required String code,
    required String professor,
    required int credits,
    required String color,
    int attended = 0,
    int total = 0,
    String? email,
  }) {
    final subjects = getSubjects(email: email);
    final pct = total == 0 ? 0.0 : double.parse(((attended / total) * 100).toStringAsFixed(1));
    final entry = <String, dynamic>{
      'id': id ?? DateTime.now().millisecondsSinceEpoch,
      'name': name.trim(),
      'code': code.trim().isEmpty ? 'N/A' : code.trim(),
      'professor': professor.trim().isEmpty ? 'TBA' : professor.trim(),
      'credits': credits,
      'color': color,
      'attended': attended,
      'total': total,
      'attendance': pct,
    };
    subjects.add(entry);
    saveSubjects(subjects, email: email);
    storageWrite(_userKey('subjects_seeded', email: email), 'true');
    return entry;
  }

  static void deleteSubject(dynamic id, {String? email}) {
    final subjects = getSubjects(email: email);
    final target = subjects.where((s) => s['id'].toString() == id.toString()).toList();
    subjects.removeWhere((s) => s['id'].toString() == id.toString());
    saveSubjects(subjects, email: email);

    // Keep THIS user's Today's Classes in sync when a subject is removed
    if (target.isNotEmpty) {
      final removedName = (target.first['name'] ?? '').toString();
      final classes = getTodaysClasses(email: email);
      classes.removeWhere(
        (c) =>
            c['subject_id']?.toString() == id.toString() ||
            (removedName.isNotEmpty && c['subject']?.toString() == removedName),
      );
      saveTodaysClasses(classes, email: email);
    }
  }

  static Map<String, dynamic>? markAttendance(dynamic subjectId, bool present, {String? email}) {
    final subjects = getSubjects(email: email);
    final idx = subjects.indexWhere((s) => s['id'].toString() == subjectId.toString());
    if (idx == -1) return null;

    final s = Map<String, dynamic>.from(subjects[idx]);
    final attended = ((s['attended'] ?? 0) as num).toInt() + (present ? 1 : 0);
    final total = ((s['total'] ?? 0) as num).toInt() + 1;
    final pct = total == 0 ? 0.0 : double.parse(((attended / total) * 100).toStringAsFixed(1));
    s['attended'] = attended;
    s['total'] = total;
    s['attendance'] = pct;
    subjects[idx] = s;
    saveSubjects(subjects, email: email);
    return s;
  }

  static double getOverallAttendance({String? email}) {
    final subjects = getSubjects(email: email);
    if (subjects.isEmpty) return 0.0;
    final attended = subjects.fold<int>(0, (sum, s) => sum + ((s['attended'] ?? 0) as num).toInt());
    final total = subjects.fold<int>(0, (sum, s) => sum + ((s['total'] ?? 0) as num).toInt());
    return total == 0 ? 0.0 : (attended / total) * 100.0;
  }

  static int getTotalAttendedClasses({String? email}) {
    return getSubjects(email: email).fold<int>(0, (sum, s) => sum + ((s['attended'] ?? 0) as num).toInt());
  }

  static int getTotalClasses({String? email}) {
    return getSubjects(email: email).fold<int>(0, (sum, s) => sum + ((s['total'] ?? 0) as num).toInt());
  }

  static int classesNeededFor75(int attended, int total) {
    if (total == 0) return 0;
    if ((attended / total) * 100 >= 75) return 0;
    int needed = 0;
    while (((attended + needed) / (total + needed)) * 100 < 75) {
      needed++;
    }
    return needed;
  }

  // ── Today's Classes (strictly scoped per user email) ─────────────
  static List<Map<String, dynamic>> getTodaysClasses({String? email}) {
    final raw = storageRead(_userKey('today_classes', email: email));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static void saveTodaysClasses(List<Map<String, dynamic>> classes, {String? email}) {
    storageWrite(_userKey('today_classes', email: email), jsonEncode(classes));
  }

  static Map<String, dynamic> addTodayClass({
    required dynamic subjectId,
    required String subject,
    required String startTime,
    required String endTime,
    required String room,
    required String type,
    required String color,
    String? email,
  }) {
    final classes = getTodaysClasses(email: email);
    final entry = <String, dynamic>{
      'id': DateTime.now().millisecondsSinceEpoch,
      'subject_id': subjectId,
      'subject': subject,
      'start_time': startTime.trim().isEmpty ? '09:00 AM' : startTime.trim(),
      'end_time': endTime.trim().isEmpty ? '10:00 AM' : endTime.trim(),
      'room': room.trim().isEmpty ? 'Room TBA' : room.trim(),
      'type': type,
      'color': color,
    };
    classes.add(entry);
    saveTodaysClasses(classes, email: email);
    return entry;
  }

  static void removeTodayClass(dynamic id, {String? email}) {
    final classes = getTodaysClasses(email: email);
    classes.removeWhere((c) => c['id'].toString() == id.toString());
    saveTodaysClasses(classes, email: email);
  }
}
