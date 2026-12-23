// ─────────────────────────────────────────
// Session
// Holds the currently logged-in user.
// Set once on login; read anywhere.
// ─────────────────────────────────────────

class Session {
  static int    userId   = 0;
  static String name     = '';
  static String email    = '';
  static String phone    = '';
  static String course   = '';
  static String year     = '';
  static String rollNo   = '';
  static String college  = '';

  static void set(Map<String, dynamic> user) {
    userId  = user['id']       ?? 0;
    name    = user['name']     ?? '';
    email   = user['email']    ?? '';
    phone   = user['phone']    ?? '';
    course  = user['course']   ?? '';
    year    = user['year']     ?? '';
    rollNo  = user['roll_no']  ?? '';
    college = user['college']  ?? '';
  }

  static void clear() {
    userId = 0; name = ''; email = ''; phone = '';
    course = ''; year = ''; rollNo = ''; college = '';
  }
}
