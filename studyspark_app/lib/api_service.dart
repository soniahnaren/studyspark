import 'dart:convert';
import 'package:http/http.dart' as http;
import 'url.dart';

// ─────────────────────────────────────────
// API Service
// All backend calls go through this class.
// ─────────────────────────────────────────

class ApiService {
  static const _headers = {'Content-Type': 'application/json'};

  // ── helpers ──────────────────────────────

  static Uri _uri(String path) => Uri.parse('${Url.base}$path');

  static Future<dynamic> _get(String path) async {
    final res = await http.get(_uri(path), headers: _headers);
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final res = await http.post(_uri(path),
        headers: _headers, body: jsonEncode(body));
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> _put(
      String path, Map<String, dynamic> body) async {
    final res = await http.put(_uri(path),
        headers: _headers, body: jsonEncode(body));
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> _delete(String path) async {
    final res = await http.delete(_uri(path), headers: _headers);
    return jsonDecode(res.body);
  }

  // ── AUTH ─────────────────────────────────

  static Future<Map<String, dynamic>> login(
      String email, String password) =>
      _post('/login', {'email': email, 'password': password});

  static Future<Map<String, dynamic>> signup(Map<String, dynamic> data) =>
      _post('/signup', data);

  static Future<Map<String, dynamic>> logout(String email) =>
      _post('/logout', {'email': email});

  static Future<dynamic> getCurrentUser() =>
      _get('/get_current_user');

  // ── PROFILE ──────────────────────────────

  static Future<dynamic> getProfile(int userId) =>
      _get('/profile/$userId');

  static Future<Map<String, dynamic>> updateProfile(
      int userId, Map<String, dynamic> data) =>
      _put('/profile/$userId', data);

  // ── DASHBOARD ────────────────────────────

  static Future<dynamic> getDashboard(int userId) =>
      _get('/dashboard/$userId');

  // ── SUBJECTS ─────────────────────────────

  static Future<dynamic> getSubjects(int userId) =>
      _get('/subjects/$userId');

  static Future<Map<String, dynamic>> addSubject(
      Map<String, dynamic> data) =>
      _post('/subjects', data);

  static Future<Map<String, dynamic>> updateSubject(
      int id, Map<String, dynamic> data) =>
      _put('/subjects/$id', data);

  static Future<Map<String, dynamic>> deleteSubject(int id) =>
      _delete('/subjects/$id');

  // ── ATTENDANCE ───────────────────────────

  static Future<dynamic> getAttendance(int userId) =>
      _get('/attendance/$userId');

  static Future<Map<String, dynamic>> markAttendance(
      Map<String, dynamic> data) =>
      _post('/attendance', data);

  // ── TIMETABLE ────────────────────────────

  static Future<dynamic> getTimetable(int userId, {String? day}) =>
      _get('/timetable/$userId${day != null ? '?day=$day' : ''}');

  static Future<Map<String, dynamic>> addTimetableEntry(
      Map<String, dynamic> data) =>
      _post('/timetable', data);

  static Future<Map<String, dynamic>> deleteTimetableEntry(int id) =>
      _delete('/timetable/$id');

  // ── EXAMS ────────────────────────────────

  static Future<dynamic> getExams(int userId) =>
      _get('/exams/$userId');

  static Future<Map<String, dynamic>> addExam(
      Map<String, dynamic> data) =>
      _post('/exams', data);

  static Future<Map<String, dynamic>> deleteExam(int id) =>
      _delete('/exams/$id');

  // ── MARKS ────────────────────────────────

  static Future<dynamic> getMarks(int userId) =>
      _get('/marks/$userId');

  static Future<dynamic> getMarksSummary(int userId) =>
      _get('/marks/summary/$userId');

  static Future<Map<String, dynamic>> addMark(
      Map<String, dynamic> data) =>
      _post('/marks', data);

  static Future<Map<String, dynamic>> deleteMark(int id) =>
      _delete('/marks/$id');

  // ── NOTES ────────────────────────────────

  static Future<dynamic> getNotes(int userId, {String? subject, String? search}) {
    String path = '/notes/$userId';
    final params = <String>[];
    if (subject != null) params.add('subject=$subject');
    if (search != null) params.add('q=$search');
    if (params.isNotEmpty) path += '?${params.join('&')}';
    return _get(path);
  }

  static Future<Map<String, dynamic>> addNote(
      Map<String, dynamic> data) =>
      _post('/notes', data);

  static Future<Map<String, dynamic>> updateNote(
      int id, Map<String, dynamic> data) =>
      _put('/notes/$id', data);

  static Future<Map<String, dynamic>> deleteNote(int id) =>
      _delete('/notes/$id');

  static Future<Map<String, dynamic>> togglePin(int id) =>
      _post('/notes/$id/pin', {});

  // ── POMODORO ─────────────────────────────

  static Future<dynamic> getPomodoroStats(int userId) =>
      _get('/pomodoro/$userId');

  static Future<Map<String, dynamic>> logPomodoro(
      Map<String, dynamic> data) =>
      _post('/pomodoro', data);
}