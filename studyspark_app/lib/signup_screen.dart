import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_theme.dart';
import 'api_service.dart';
import 'session.dart';
import 'local_store.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscurePass    = true;
  bool _obscureConfirm = true;
  bool _isLoading      = false;
  bool _agreed         = false;
  String? _error;
  String _selectedYear = '1st Year';
  String _selectedCourse = _courses.first;
  late AnimationController _anim;

  // Per-field inline validation errors
  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _courseError;
  String? _passError;
  String? _confirmError;

  static const List<String> _courses = [
    'BTECH COMPUTER SCIENCE',
    'BTECH INFORMATION TECHNOLOGY',
    'BTECH CYBERSECURITY',
    'BTECH ECE',
    'BTECH EEE',
    'BTECH BIOTECHNOLOGY',
    'BTECH BIOMEDICAL',
    'BTECH BIOINFORMATICS',
    'BTECH MECHANICAL ENGINEERING',
    'BTECH AUTOMOBILE ENGINEERING',
  ];

  final List<String> _years = ['1st Year', '2nd Year', '3rd Year', '4th Year', 'Post Grad'];

  static final _nameRegex   = RegExp(r'^[A-Za-z\s]+$');
  static final _emailRegex  = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
  static final _phoneRegex  = RegExp(r'^\d{10}$');
  static final _courseRegex = RegExp(r'^[A-Za-z\s&\-\./()]+$');
  static final _letterRegex = RegExp(r'[A-Za-z]');
  static final _upperRegex  = RegExp(r'[A-Z]');
  static final _lowerRegex  = RegExp(r'[a-z]');
  static final _digitRegex  = RegExp(r'[0-9]');
  static final _specRegex   = RegExp(r'[^A-Za-z0-9]');

  static const _commonWeak = {
    '123456', '12345678', '123456789', '1234567890',
    'password', 'password1', 'password123', 'qwerty', 'qwerty123',
    'abc123', 'admin123', 'letmein', 'welcome', 'studyspark',
  };

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();
    _passCtrl.addListener(() {
      if (mounted) {
        setState(() {
          if (_passError != null) _passError = _validatePassword(_passCtrl.text);
          if (_confirmError != null) _confirmError = _validateConfirm(_passCtrl.text, _confirmCtrl.text);
        });
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _anim.dispose();
    super.dispose();
  }

  /// Returns 0 = empty, 1 = Weak, 2 = Medium, 3 = Strong
  int _passwordScore(String pass) {
    if (pass.isEmpty) return 0;
    final lower = pass.toLowerCase();
    if (_commonWeak.contains(lower) || pass.length < 8) return 1;

    int criteria = 0;
    if (pass.length >= 8) criteria++;
    if (_upperRegex.hasMatch(pass)) criteria++;
    if (_lowerRegex.hasMatch(pass)) criteria++;
    if (_digitRegex.hasMatch(pass)) criteria++;
    if (_specRegex.hasMatch(pass)) criteria++;

    if (criteria == 5) return 3; // Strong: 8+ with upper, lower, digit, special
    if (criteria >= 3) return 2; // Medium
    return 1; // Weak
  }

  String? _validateName(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Full name is required';
    if (t.length < 2) return 'Name must be at least 2 characters';
    if (!_nameRegex.hasMatch(t)) return 'Name can only contain letters and spaces (no numbers)';
    return null;
  }

  String? _validateEmail(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Student email is required';
    if (!_emailRegex.hasMatch(t)) return 'Enter a valid email address (e.g. name@domain.com)';
    return null;
  }

  String? _validatePhone(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Phone number is required';
    if (!_phoneRegex.hasMatch(t)) return 'Phone number must be exactly 10 digits';
    return null;
  }

  String? _validateCourse(String v) {
    final t = v.trim();
    if (t.isEmpty) return null; // Optional field
    if (!_courseRegex.hasMatch(t) || !_letterRegex.hasMatch(t)) {
      return 'Use letters, spaces, & or - (cannot be numbers only)';
    }
    return null;
  }

  String? _validatePassword(String v) {
    if (v.isEmpty) return 'Password is required';
    final score = _passwordScore(v);
    if (score < 3) {
      return 'Use 8+ chars with uppercase, lowercase, number, and special character';
    }
    return null;
  }

  String? _validateConfirm(String pass, String confirm) {
    if (confirm.isEmpty) return 'Please confirm your password';
    if (pass != confirm) return 'Passwords do not match';
    return null;
  }

  bool _validateAllFields() {
    final nameErr    = _validateName(_nameCtrl.text);
    final emailErr   = _validateEmail(_emailCtrl.text);
    final phoneErr   = _validatePhone(_phoneCtrl.text);
    final courseErr  = _courses.contains(_selectedCourse) ? null : 'Please select a course';
    final passErr    = _validatePassword(_passCtrl.text);
    final confirmErr = _validateConfirm(_passCtrl.text, _confirmCtrl.text);

    setState(() {
      _nameError    = nameErr;
      _emailError   = emailErr;
      _phoneError   = phoneErr;
      _courseError  = courseErr;
      _passError    = passErr;
      _confirmError = confirmErr;
      _error        = null;
    });

    return nameErr == null &&
        emailErr == null &&
        phoneErr == null &&
        courseErr == null &&
        passErr == null &&
        confirmErr == null;
  }

  Future<void> _signup() async {
    final valid = _validateAllFields();
    if (!valid) {
      setState(() => _error = 'Please fix the highlighted fields above before continuing');
      return;
    }
    if (!_agreed) {
      setState(() => _error = 'Please agree to the Terms of Service and Privacy Policy');
      return;
    }

    final name    = _nameCtrl.text.trim();
    final email   = _emailCtrl.text.trim();
    final phone   = _phoneCtrl.text.trim();
    final course  = _selectedCourse;
    final pass    = _passCtrl.text;
    final confirm = _confirmCtrl.text;

    setState(() { _isLoading = true; _error = null; });
    try {
      final res = await ApiService.signup({
        'name': name,
        'email': email,
        'phone': phone,
        'password': pass,
        'confirm_password': confirm,
        'course': course,
        'year': _selectedYear,
      });
      if (!mounted) return;
      if (res.containsKey('message')) {
        final profileData = {
          'name': name,
          'email': email,
          'phone': phone,
          'course': course,
          'year': _selectedYear,
        };
        // Set isolated per-email active user & seed department subjects once
        LocalStore.setActiveUser(email, profile: profileData);
        LocalStore.recordDailyLogin(email: email);
        // Auto login
        final login = await ApiService.login(email, pass);
        if (!mounted) return;
        if (login.containsKey('user')) {
          final userMap = Map<String, dynamic>.from(login['user']);
          Session.set(userMap);
          LocalStore.setActiveUser((userMap['email'] ?? email).toString(), profile: userMap);
          Navigator.pushReplacementNamed(context, '/home');
        } else {
          Navigator.pushReplacementNamed(context, '/login');
        }
      } else {
        setState(() => _error = res['error'] ?? 'Signup failed');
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
          top: -80,
          left: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [AppTheme.secondary.withOpacity(0.2), Colors.transparent],
              ),
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 24),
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
                const SizedBox(height: 32),
                ShaderMask(
                  shaderCallback: (b) => const LinearGradient(
                    colors: [Color(0xFFFF6584), Color(0xFFFFB347)],
                  ).createShader(b),
                  child: const Text(
                    'Create\nAccount ✨',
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
                  'Join thousands of smart students',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontFamily: 'Poppins'),
                ),
                const SizedBox(height: 36),

                // Progress steps
                Row(
                  children: List.generate(
                    3,
                    (i) => Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        height: 4,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: i == 0
                              ? const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)])
                              : null,
                          color: i == 0 ? null : AppTheme.bgCard,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),

                _label('Full Name *'),
                const SizedBox(height: 8),
                _field(
                  _nameCtrl,
                  'Alex Johnson',
                  Icons.person_outline_rounded,
                  errorText: _nameError,
                  onChanged: (v) => setState(() => _nameError = _validateName(v)),
                ),
                const SizedBox(height: 20),

                _label('Student Email *'),
                const SizedBox(height: 8),
                _field(
                  _emailCtrl,
                  'alex@university.edu',
                  Icons.email_outlined,
                  type: TextInputType.emailAddress,
                  errorText: _emailError,
                  onChanged: (v) => setState(() => _emailError = _validateEmail(v)),
                ),
                const SizedBox(height: 20),

                _label('Phone Number *'),
                const SizedBox(height: 8),
                _field(
                  _phoneCtrl,
                  '9876543210',
                  Icons.phone_outlined,
                  type: TextInputType.phone,
                  errorText: _phoneError,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (v) => setState(() => _phoneError = _validatePhone(v)),
                ),
                const SizedBox(height: 20),

                _label('Course / Department'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.07)),
                  ),
                  child: Row(children: [
                    Icon(Icons.school_outlined, color: AppTheme.textMuted, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          menuMaxHeight: 280,
                          value: _selectedCourse,
                          dropdownColor: AppTheme.bgCardLight,
                          iconEnabledColor: AppTheme.textMuted,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontFamily: 'Poppins',
                            fontSize: 14,
                          ),
                          items: _courses
                              .map((c) => DropdownMenuItem<String>(
                                    value: c,
                                    child: Text(c, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                _selectedCourse = v;
                                _courseError = null;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),

                _label('Year of Study'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.07)),
                  ),
                  child: Row(children: [
                    Icon(Icons.calendar_today_outlined, color: AppTheme.textMuted, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedYear,
                          dropdownColor: AppTheme.bgCardLight,
                          iconEnabledColor: AppTheme.textMuted,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontFamily: 'Poppins',
                            fontSize: 15,
                          ),
                          items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                          onChanged: (v) => setState(() => _selectedYear = v!),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),

                _label('Password *'),
                const SizedBox(height: 8),
                _field(
                  _passCtrl,
                  'Create a strong password',
                  Icons.lock_outline_rounded,
                  obscure: _obscurePass,
                  errorText: _passError,
                  onChanged: (v) => setState(() {
                    _passError = _validatePassword(v);
                    if (_confirmCtrl.text.isNotEmpty) {
                      _confirmError = _validateConfirm(v, _confirmCtrl.text);
                    }
                  }),
                  suffix: GestureDetector(
                    onTap: () => setState(() => _obscurePass = !_obscurePass),
                    child: Icon(
                      _obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _passwordStrength(),
                const SizedBox(height: 20),

                _label('Confirm Password *'),
                const SizedBox(height: 8),
                _field(
                  _confirmCtrl,
                  'Re-enter password',
                  Icons.lock_outline_rounded,
                  obscure: _obscureConfirm,
                  errorText: _confirmError,
                  onChanged: (v) => setState(() => _confirmError = _validateConfirm(_passCtrl.text, v)),
                  suffix: GestureDetector(
                    onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    child: Icon(
                      _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Terms
                GestureDetector(
                  onTap: () => setState(() => _agreed = !_agreed),
                  child: Row(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: _agreed ? AppGradients.primaryGradient : null,
                        color: _agreed ? null : AppTheme.bgCard,
                        border: Border.all(
                          color: _agreed ? Colors.transparent : AppTheme.textMuted.withOpacity(0.4),
                          width: 1.5,
                        ),
                      ),
                      child: _agreed ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: 'I agree to the ',
                          style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'Poppins', fontSize: 13),
                          children: const [
                            TextSpan(text: 'Terms of Service', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                            TextSpan(text: ' and '),
                            TextSpan(text: 'Privacy Policy', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),

                // Form-level error banner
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
                    : GradientButton(
                        text: 'Create Account',
                        onPressed: _signup,
                        gradient: _agreed
                            ? const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)])
                            : LinearGradient(colors: [AppTheme.textMuted, AppTheme.textMuted]),
                        icon: Icons.person_add_rounded,
                      ),
                const SizedBox(height: 24),

                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text.rich(
                      TextSpan(
                        text: 'Already have an account? ',
                        style: TextStyle(color: AppTheme.textSecondary, fontFamily: 'Poppins', fontSize: 14),
                        children: const [
                          TextSpan(
                            text: 'Sign In',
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

  Widget _field(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
    TextInputType? type,
    Widget? suffix,
    String? errorText,
    List<TextInputFormatter>? inputFormatters,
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
            controller: ctrl,
            obscureText: obscure,
            keyboardType: type,
            inputFormatters: inputFormatters,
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
                    style: TextStyle(
                      color: AppTheme.danger,
                      fontSize: 12,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _passwordStrength() {
    final pass = _passCtrl.text;
    final s = _passwordScore(pass);
    final colors = [Colors.transparent, AppTheme.danger, AppTheme.warning, AppTheme.accent];
    final labels = ['', 'Weak', 'Medium', 'Strong'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          ...List.generate(
            3,
            (i) => Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: i < s ? colors[s] : AppTheme.bgCard,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            labels[s],
            style: TextStyle(
              color: colors[s],
              fontSize: 11,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ]),
        if (pass.isNotEmpty && s < 3) ...[
          const SizedBox(height: 6),
          Text(
            'Need: 8+ chars, uppercase, lowercase, number, and special char (!@#\$...)',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontFamily: 'Poppins'),
          ),
        ],
      ],
    );
  }

  Widget _loadingBtn() => Container(
    height: 56,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFF6584), Color(0xFFFFB347)]),
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
      ),
    ),
  );
}
