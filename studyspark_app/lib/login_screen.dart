import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'api_service.dart';
import 'session.dart';
import 'local_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure   = true;
  bool _isLoading = false;
  String? _error;
  String? _emailError;
  String? _passwordError;
  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  static final _emailRegex = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
    _fade  = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _anim.dispose();
    super.dispose();
  }

  String? _validateEmail(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Email address is required';
    if (!_emailRegex.hasMatch(t)) return 'Enter a valid email address (e.g. name@domain.com)';
    return null;
  }

  String? _validatePassword(String v) {
    if (v.isEmpty) return 'Password is required';
    return null;
  }

  Future<void> _login() async {
    final emailErr = _validateEmail(_emailCtrl.text);
    final passErr  = _validatePassword(_passwordCtrl.text);
    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      _error = null;
    });
    if (emailErr != null || passErr != null) return;

    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    setState(() { _isLoading = true; _error = null; });
    try {
      final res = await ApiService.login(email, password);
      if (!mounted) return;
      if (res.containsKey('user')) {
        final userMap = Map<String, dynamic>.from(res['user']);
        Session.set(userMap);
        LocalStore.setActiveUser(
          (userMap['email'] ?? email).toString(),
          profile: userMap,
        );
        LocalStore.recordDailyLogin(email: Session.email);
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        setState(() => _error = res['error'] ?? 'Login failed');
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not connect to server');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(children: [
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 350,
            height: 350,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [AppTheme.primary.withOpacity(0.2), Colors.transparent]),
            ),
          ),
        ),
        Positioned(
          bottom: 50,
          left: -80,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [AppTheme.secondary.withOpacity(0.15), Colors.transparent]),
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 40),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.07)),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textSecondary, size: 18),
                    ),
                  ),
                  const SizedBox(height: 40),
                  ShaderMask(
                    shaderCallback: (b) => AppGradients.primaryGradient.createShader(b),
                    child: const Text(
                      'Welcome\nBack! 👋',
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sign in to continue your journey',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontFamily: 'Poppins'),
                  ),
                  const SizedBox(height: 48),

                  _label('Email Address'),
                  const SizedBox(height: 8),
                  _field(
                    controller: _emailCtrl,
                    hint: 'you@university.edu',
                    icon: Icons.email_outlined,
                    type: TextInputType.emailAddress,
                    errorText: _emailError,
                    onChanged: (v) => setState(() => _emailError = _validateEmail(v)),
                  ),
                  const SizedBox(height: 20),

                  _label('Password'),
                  const SizedBox(height: 8),
                  _field(
                    controller: _passwordCtrl,
                    hint: '••••••••',
                    icon: Icons.lock_outline_rounded,
                    obscure: _obscure,
                    errorText: _passwordError,
                    onChanged: (v) => setState(() => _passwordError = _validatePassword(v)),
                    suffix: GestureDetector(
                      onTap: () => setState(() => _obscure = !_obscure),
                      child: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppTheme.textMuted,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Align(
                    alignment: Alignment.centerRight,
                    child: ShaderMask(
                      shaderCallback: (b) => AppGradients.primaryGradient.createShader(b),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),

                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.danger.withOpacity(0.4)),
                      ),
                      child: Row(children: [
                        Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(color: AppTheme.danger, fontSize: 13, fontFamily: 'Poppins'),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],

                  _isLoading
                      ? _loadingBtn()
                      : GradientButton(text: 'Sign In', onPressed: _login, icon: Icons.login_rounded),
                  const SizedBox(height: 40),

                  Center(
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/signup'),
                      child: Text.rich(
                        TextSpan(
                          text: "Don't have an account? ",
                          style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'Poppins', fontSize: 14),
                          children: const [
                            TextSpan(
                              text: 'Sign Up',
                              style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _label(String t) => Text(
    t,
    style: TextStyle(
      color: AppTheme.textSecondary,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
      fontFamily: 'Poppins',
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? type,
    Widget? suffix,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    final hasError = errorText != null && errorText.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasError ? AppTheme.danger : Colors.white.withOpacity(0.07),
              width: hasError ? 1.4 : 1,
            ),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: type,
            onChanged: onChanged,
            style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
              prefixIcon: Icon(icon, color: hasError ? AppTheme.danger : AppTheme.textMuted, size: 20),
              suffixIcon: suffix,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, color: AppTheme.danger, size: 14),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    errorText,
                    style: TextStyle(color: AppTheme.danger, fontSize: 12, fontFamily: 'Poppins', fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _loadingBtn() => Container(
    height: 56,
    decoration: BoxDecoration(gradient: AppGradients.primaryGradient, borderRadius: BorderRadius.circular(16)),
    child: const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
      ),
    ),
  );
}
