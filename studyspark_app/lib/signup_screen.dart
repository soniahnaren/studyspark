import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'api_service.dart';
import 'session.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _courseCtrl   = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  bool _obscurePass    = true;
  bool _obscureConfirm = true;
  bool _isLoading      = false;
  bool _agreed         = false;
  String? _error;
  String _selectedYear = '1st Year';
  late AnimationController _anim;

  final List<String> _years = ['1st Year','2nd Year','3rd Year','4th Year','Post Grad'];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();
    _passCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose(); _phoneCtrl.dispose();
    _courseCtrl.dispose(); _passCtrl.dispose(); _confirmCtrl.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    if (!_agreed) { setState(() => _error = 'Please agree to terms'); return; }
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final course = _courseCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    if (name.isEmpty || email.isEmpty || phone.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please fill in all required fields'); return;
    }
    if (pass != confirm) { setState(() => _error = 'Passwords do not match'); return; }
    setState(() { _isLoading = true; _error = null; });
    try {
      final res = await ApiService.signup({
        'name': name, 'email': email, 'phone': phone,
        'password': pass, 'confirm_password': confirm,
        'course': course, 'year': _selectedYear,
      });
      if (!mounted) return;
      if (res.containsKey('message')) {
        // Auto login
        final login = await ApiService.login(email, pass);
        if (login.containsKey('user')) {
          Session.set(login['user']);
          Navigator.pushReplacementNamed(context, '/home');
        } else {
          Navigator.pushReplacementNamed(context, '/login');
        }
      } else {
        setState(() => _error = res['error'] ?? 'Signup failed');
      }
    } catch (e) {
      setState(() => _error = 'Could not connect to server');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(children: [
        Positioned(top: -80, left: -80,
          child: Container(width: 280, height: 280,
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [AppTheme.secondary.withOpacity(0.2), Colors.transparent])))),
        SafeArea(child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 24),
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(width: 44, height: 44,
                  decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.07))),
                  child: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textSecondary, size: 18))),
              const SizedBox(height: 32),
              ShaderMask(
                shaderCallback: (b) => const LinearGradient(
                  colors: [Color(0xFFFF6584), Color(0xFFFFB347)]).createShader(b),
                child: const Text('Create\nAccount ✨',
                  style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800,
                    color: Colors.white, height: 1.2, fontFamily: 'Poppins'))),
              const SizedBox(height: 10),
              Text('Join thousands of smart students',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontFamily: 'Poppins')),
              const SizedBox(height: 36),

              // Progress steps
              Row(children: List.generate(3, (i) => Expanded(
                child: Container(margin: const EdgeInsets.only(right: 6), height: 4,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(2),
                    gradient: i == 0 ? const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)]) : null,
                    color: i == 0 ? null : AppTheme.bgCard))))),
              const SizedBox(height: 36),

              _label('Full Name *'), const SizedBox(height: 8),
              _field(_nameCtrl, 'Alex Johnson', Icons.person_outline_rounded),
              const SizedBox(height: 20),

              _label('Student Email *'), const SizedBox(height: 8),
              _field(_emailCtrl, 'alex@university.edu', Icons.email_outlined, type: TextInputType.emailAddress),
              const SizedBox(height: 20),

              _label('Phone Number *'), const SizedBox(height: 8),
              _field(_phoneCtrl, '9876543210', Icons.phone_outlined, type: TextInputType.phone),
              const SizedBox(height: 20),

              _label('Course / Department'), const SizedBox(height: 8),
              _field(_courseCtrl, 'e.g. Computer Science', Icons.school_outlined),
              const SizedBox(height: 20),

              _label('Year of Study'), const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.07))),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, color: AppTheme.textMuted, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedYear, dropdownColor: AppTheme.bgCardLight,
                      iconEnabledColor: AppTheme.textMuted,
                      style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 15),
                      items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                      onChanged: (v) => setState(() => _selectedYear = v!))))])),
              const SizedBox(height: 20),

              _label('Password *'), const SizedBox(height: 8),
              _field(_passCtrl, 'Create a strong password', Icons.lock_outline_rounded,
                obscure: _obscurePass,
                suffix: GestureDetector(onTap: () => setState(() => _obscurePass = !_obscurePass),
                  child: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppTheme.textMuted, size: 20))),
              const SizedBox(height: 8),
              _passwordStrength(),
              const SizedBox(height: 20),

              _label('Confirm Password *'), const SizedBox(height: 8),
              _field(_confirmCtrl, 'Re-enter password', Icons.lock_outline_rounded,
                obscure: _obscureConfirm,
                suffix: GestureDetector(onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  child: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: AppTheme.textMuted, size: 20))),
              const SizedBox(height: 24),

              // Terms
              GestureDetector(onTap: () => setState(() => _agreed = !_agreed),
                child: Row(children: [
                  AnimatedContainer(duration: const Duration(milliseconds: 200),
                    width: 22, height: 22,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(6),
                      gradient: _agreed ? AppGradients.primaryGradient : null,
                      color: _agreed ? null : AppTheme.bgCard,
                      border: Border.all(color: _agreed ? Colors.transparent : AppTheme.textMuted.withOpacity(0.4), width: 1.5)),
                    child: _agreed ? const Icon(Icons.check, size: 14, color: Colors.white) : null),
                  const SizedBox(width: 12),
                  Expanded(child: Text.rich(TextSpan(
                    text: 'I agree to the ',
                    style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'Poppins', fontSize: 13),
                    children: const [
                      TextSpan(text: 'Terms of Service', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                      TextSpan(text: ' and '),
                      TextSpan(text: 'Privacy Policy', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                    ])))])),
              const SizedBox(height: 20),

              // Error
              if (_error != null) ...[
                Container(padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppTheme.danger.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.danger.withOpacity(0.4))),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: TextStyle(color: AppTheme.danger, fontSize: 13, fontFamily: 'Poppins')))])),
                const SizedBox(height: 16),
              ],

              _isLoading ? _loadingBtn() : GradientButton(
                text: 'Create Account', onPressed: _agreed ? _signup : () {},
                gradient: _agreed
                    ? const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)])
                    : LinearGradient(colors: [AppTheme.textMuted, AppTheme.textMuted]),
                icon: Icons.person_add_rounded),
              const SizedBox(height: 24),

              Center(child: GestureDetector(onTap: () => Navigator.pop(context),
                child: Text.rich(TextSpan(
                  text: 'Already have an account? ',
                  style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'Poppins', fontSize: 14),
                  children: const [TextSpan(text: 'Sign In',
                    style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700, fontFamily: 'Poppins'))])))),
              const SizedBox(height: 40),
            ]))))
      ]),
    );
  }

  Widget _label(String t) => Text(t,
    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13,
      fontWeight: FontWeight.w600, letterSpacing: 0.5, fontFamily: 'Poppins'));

  Widget _field(TextEditingController ctrl, String hint, IconData icon,
      {bool obscure = false, TextInputType? type, Widget? suffix}) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07))),
      child: TextField(controller: ctrl, obscureText: obscure, keyboardType: type,
        style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 15),
        decoration: InputDecoration(hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
          prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 20),
          suffixIcon: suffix, border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16))));
  }

  Widget _passwordStrength() {
    final pass = _passCtrl.text;
    final s = pass.isEmpty ? 0 : pass.length < 6 ? 1 : pass.length < 10 ? 2 : 3;
    final colors = [Colors.transparent, AppTheme.danger, AppTheme.warning, AppTheme.accent];
    final labels = ['', 'Weak', 'Medium', 'Strong'];
    return Row(children: [
      ...List.generate(3, (i) => Expanded(child: Container(
        margin: const EdgeInsets.only(right: 6), height: 4,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(2),
          color: i < s ? colors[s] : AppTheme.bgCard)))),
      const SizedBox(width: 10),
      Text(labels[s], style: TextStyle(color: colors[s], fontSize: 11,
        fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
    ]);
  }

  Widget _loadingBtn() => Container(height: 56,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)]),
      borderRadius: BorderRadius.circular(16)),
    child: const Center(child: SizedBox(width: 24, height: 24,
      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))));
}
