import 'dart:convert';
import 'local_store_stub.dart'
    if (dart.library.html) 'local_store_web.dart';

/// Persistent local store (uses browser localStorage on Web).
/// Keeps subjects, attendance counts, Today's Classes, and daily streak
/// synchronized across /subjects, /attendance, and /home.
class LocalStore {
  static const _kSubjects = 'studyspark_subjects_v1';
  static const _kTodayClasses = 'studyspark_today_classes_v1';
  static const _kStreak = 'studyspark_streak_v1';
  static const _kLastLoginDate = 'studyspark_last_login_date_v1';
  static const _kUserProfile = 'studyspark_user_profile_v1';

  // ── User Profile (Email is immutable unique identifier) ──────────
  static void saveUserProfile(Map<String, dynamic> profile) {
    final existing = getUserProfile();
    final immutableEmail = (existing['email']?.toString().isNotEmpty ?? false)
        ? existing['email'].toString()
        : (profile['email']?.toString() ?? '');
    final merged = <String, dynamic>{
      ...existing,
      ...profile,
      if (immutableEmail.isNotEmpty) 'email': immutableEmail,
    };
    storageWrite(_kUserProfile, jsonEncode(merged));
  }

  static Map<String, dynamic> getUserProfile() {
    final raw = storageRead(_kUserProfile);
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
    final stored = getUserProfile();
    final savedName = (stored['name'] ?? '').toString().trim();
    if (savedName.isNotEmpty) return savedName;
    final email = ((sessionEmail ?? '').trim().isNotEmpty)
        ? sessionEmail!.trim()
        : (stored['email'] ?? '').toString().trim();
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

  // ── Daily Streak ─────────────────────────────────────────────────
  static int recordDailyLogin() {
    final now = DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));

    final lastDate = storageRead(_kLastLoginDate);
    final rawStreak = int.tryParse(storageRead(_kStreak) ?? '') ?? 0;

    int nextStreak;
    if (lastDate == today) {
      nextStreak = rawStreak < 1 ? 1 : rawStreak;
    } else if (lastDate == yesterday) {
      nextStreak = (rawStreak < 1 ? 0 : rawStreak) + 1;
    } else {
      nextStreak = 1;
    }

    storageWrite(_kLastLoginDate, today);
    storageWrite(_kStreak, nextStreak.toString());
    return nextStreak;
  }

  static int getStreak() {
    final raw = int.tryParse(storageRead(_kStreak) ?? '') ?? 0;
    return raw < 1 ? recordDailyLogin() : raw;
  }

  static String? getLastLoginDate() => storageRead(_kLastLoginDate);

  // ── Subjects & Attendance ────────────────────────────────────────
  static List<Map<String, dynamic>> getSubjects() {
    final raw = storageRead(_kSubjects);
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

  static void saveSubjects(List<Map<String, dynamic>> subjects) {
    storageWrite(_kSubjects, jsonEncode(subjects));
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
  }) {
    final subjects = getSubjects();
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
    saveSubjects(subjects);
    return entry;
  }

  static void deleteSubject(dynamic id) {
    final subjects = getSubjects();
    final target = subjects.where((s) => s['id'].toString() == id.toString()).toList();
    subjects.removeWhere((s) => s['id'].toString() == id.toString());
    saveSubjects(subjects);

    // Keep Today's Classes in sync when a subject is removed
    if (target.isNotEmpty) {
      final removedName = (target.first['name'] ?? '').toString();
      final classes = getTodaysClasses();
      classes.removeWhere(
        (c) =>
            c['subject_id']?.toString() == id.toString() ||
            (removedName.isNotEmpty && c['subject']?.toString() == removedName),
      );
      saveTodaysClasses(classes);
    }
  }

  static Map<String, dynamic>? markAttendance(dynamic subjectId, bool present) {
    final subjects = getSubjects();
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
    saveSubjects(subjects);
    return s;
  }

  static double getOverallAttendance() {
    final subjects = getSubjects();
    if (subjects.isEmpty) return 0.0;
    final attended = subjects.fold<int>(0, (sum, s) => sum + ((s['attended'] ?? 0) as num).toInt());
    final total = subjects.fold<int>(0, (sum, s) => sum + ((s['total'] ?? 0) as num).toInt());
    return total == 0 ? 0.0 : (attended / total) * 100.0;
  }

  static int getTotalAttendedClasses() {
    return getSubjects().fold<int>(0, (sum, s) => sum + ((s['attended'] ?? 0) as num).toInt());
  }

  static int getTotalClasses() {
    return getSubjects().fold<int>(0, (sum, s) => sum + ((s['total'] ?? 0) as num).toInt());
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

  // ── Today's Classes (linked to Subjects) ─────────────────────────
  static List<Map<String, dynamic>> getTodaysClasses() {
    final raw = storageRead(_kTodayClasses);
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

  static void saveTodaysClasses(List<Map<String, dynamic>> classes) {
    storageWrite(_kTodayClasses, jsonEncode(classes));
  }

  static Map<String, dynamic> addTodayClass({
    required dynamic subjectId,
    required String subject,
    required String startTime,
    required String endTime,
    required String room,
    required String type,
    required String color,
  }) {
    final classes = getTodaysClasses();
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
    saveTodaysClasses(classes);
    return entry;
  }

  static void removeTodayClass(dynamic id) {
    final classes = getTodaysClasses();
    classes.removeWhere((c) => c['id'].toString() == id.toString());
    saveTodaysClasses(classes);
  }
}
