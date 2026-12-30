import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'local_store.dart';
import 'app_theme.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  final Map<String, String> _studentInfo = {
    'name': 'Student',
    'email': '',
    'course': '',
    'year': '1st Year',
    'phone': '',
  };

  final List<String> _years = ['1st Year', '2nd Year', '3rd Year', '4th Year', 'Post Grad'];

  // Avatar color — user can pick from these
  int _selectedColorIndex = 0;
  final List<Color> _avatarColors = [
    const Color(0xFF3B82F6),
    const Color(0xFF38BDF8),
    const Color(0xFF34D399),
    const Color(0xFFFBBF24),
    const Color(0xFF818CF8),
    const Color(0xFF2DD4BF),
  ];

  Future<void> _loadProfile() async {
    final stored = LocalStore.getUserProfile();
    if (mounted) {
      setState(() {
        _studentInfo['name'] = (Session.name.isNotEmpty ? Session.name : (stored['name']?.toString() ?? '')).trim();
        _studentInfo['email'] = (Session.email.isNotEmpty ? Session.email : (stored['email']?.toString() ?? '')).trim();
        _studentInfo['phone'] = (Session.phone.isNotEmpty ? Session.phone : (stored['phone']?.toString() ?? '')).trim();
        _studentInfo['course'] = (Session.course.isNotEmpty ? Session.course : (stored['course']?.toString() ?? '')).trim();
        final yr = (Session.year.isNotEmpty ? Session.year : (stored['year']?.toString() ?? '1st Year')).trim();
        _studentInfo['year'] = _years.contains(yr) ? yr : '1st Year';
      });
    }
    if (Session.userId > 0) {
      try {
        final res = await ApiService.getProfile(Session.userId);
        if (res is Map && res.containsKey('name') && mounted) {
          final updated = {
            'name': (res['name'] ?? _studentInfo['name'] ?? '').toString(),
            'email': (res['email'] ?? _studentInfo['email'] ?? '').toString(),
            'phone': (res['phone'] ?? _studentInfo['phone'] ?? '').toString(),
            'course': (res['course'] ?? _studentInfo['course'] ?? '').toString(),
            'year': (res['year'] ?? _studentInfo['year'] ?? '1st Year').toString(),
          };
          LocalStore.saveUserProfile(updated);
          setState(() => _studentInfo.addAll(updated));
        }
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String get _initials {
    final display = LocalStore.getDisplayName(
      sessionName: _studentInfo['name'],
      sessionEmail: _studentInfo['email'],
    );
    final parts = display.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return display.isNotEmpty ? display[0].toUpperCase() : 'S';
  }

  Color get _avatarColor => _avatarColors[_selectedColorIndex];

  // ── Logout ──────────────────────────────────────────────────────────────────

  void _confirmLogout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        decoration: const BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded,
                  color: Colors.redAccent, size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'Log Out',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Are you sure you want to log out?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.white.withOpacity(0.15)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context); // close sheet
                      await _performLogout(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Log Out',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _performLogout(BuildContext context) async {
    final email = Session.email;
    if (email.isNotEmpty) {
      try { await ApiService.logout(email); } catch (_) {}
    }
    Session.clear();
    LocalStore.clearActiveUser();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: AppTheme.primary),
            onPressed: () => _showEditSheet(context),
          ),
          // ── Logout icon in app bar ──
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            tooltip: 'Log out',
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildAvatarCard(),
                const SizedBox(height: 20),
                _buildInfoCard(),
                const SizedBox(height: 24),
                // ── Logout button at the bottom ──
                _buildLogoutButton(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _confirmLogout(context),
        icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
        label: const Text(
          'Log Out',
          style: TextStyle(
            color: Colors.redAccent,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _buildAvatarCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          // Avatar
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: _avatarColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _avatarColor.withOpacity(0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showColorPicker(context),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.bgDark,
                    shape: BoxShape.circle,
                    border: Border.all(color: _avatarColor, width: 2),
                  ),
                  child: const Icon(Icons.color_lens_rounded,
                      color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _studentInfo['name']!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _studentInfo['course']!,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _avatarColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _studentInfo['year'] ?? '',
              style: TextStyle(
                color: _avatarColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Color strip
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _avatarColors.asMap().entries.map((e) {
              final selected = _selectedColorIndex == e.key;
              return GestureDetector(
                onTap: () => setState(() => _selectedColorIndex = e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: selected ? 22 : 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: e.value,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: selected
                        ? [BoxShadow(color: e.value.withOpacity(0.5), blurRadius: 8)]
                        : [],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    final fields = [
      {'icon': Icons.person_rounded,        'label': 'Full Name', 'key': 'name'},
      {'icon': Icons.email_rounded,          'label': 'Email',     'key': 'email'},
      {'icon': Icons.phone_rounded,          'label': 'Phone',     'key': 'phone'},
      {'icon': Icons.school_rounded,         'label': 'Course',    'key': 'course'},
      {'icon': Icons.calendar_month_rounded, 'label': 'Year',      'key': 'year'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: fields.asMap().entries.map((entry) {
          final i = entry.key;
          final f = entry.value;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: _avatarColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(f['icon'] as IconData,
                          color: _avatarColor, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                f['label'] as String,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              if (f['key'] == 'email') ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.lock_outline_rounded, size: 12, color: AppTheme.textMuted),
                                const SizedBox(width: 3),
                                const Text(
                                  'Read-only',
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 10, fontFamily: 'Poppins'),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (_studentInfo[f['key']] ?? '').isNotEmpty ? _studentInfo[f['key']]! : 'Not set',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < fields.length - 1)
                Divider(
                    height: 1,
                    color: Colors.white.withOpacity(0.05),
                    indent: 16,
                    endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }

  void _showColorPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text('Choose Avatar Color',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins')),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _avatarColors.asMap().entries.map((e) {
                final selected = _selectedColorIndex == e.key;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedColorIndex = e.key);
                    Navigator.pop(context);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: e.value,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                      boxShadow: [
                        BoxShadow(
                            color: e.value.withOpacity(0.5), blurRadius: 12)
                      ],
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 22)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showEditSheet(BuildContext context) async {
    final nameCtrl = TextEditingController(text: _studentInfo['name']);
    final emailCtrl = TextEditingController(text: _studentInfo['email']);
    final phoneCtrl = TextEditingController(text: _studentInfo['phone']);
    final courseCtrl = TextEditingController(text: _studentInfo['course']);
    String selectedYear = _years.contains(_studentInfo['year']) ? _studentInfo['year']! : '1st Year';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            decoration: const BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Edit Profile',
                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                  const SizedBox(height: 20),
                  _field(nameCtrl, 'Full Name', Icons.person_rounded),
                  const SizedBox(height: 12),
                  // Email is the immutable unique account identifier — strictly read-only
                  _field(emailCtrl, 'Email (cannot be changed)', Icons.lock_outline_rounded, readOnly: true),
                  const SizedBox(height: 12),
                  _field(phoneCtrl, 'Phone', Icons.phone_rounded),
                  const SizedBox(height: 12),
                  _field(courseCtrl, 'Course', Icons.school_rounded),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        dropdownColor: AppTheme.bgCardLight,
                        value: selectedYear,
                        style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 14),
                        items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedYear = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GradientButton(
                    text: 'Save Changes',
                    onPressed: () async {
                      final newName = nameCtrl.text.trim();
                      final newPhone = phoneCtrl.text.trim();
                      final newCourse = courseCtrl.text.trim();
                      final immutableEmail = _studentInfo['email'] ?? '';

                      if (Session.userId > 0) {
                        try {
                          // Never send email in profile update — email is immutable
                          await ApiService.updateProfile(Session.userId, {
                            'name': newName,
                            'phone': newPhone,
                            'course': newCourse,
                            'year': selectedYear,
                          });
                        } catch (_) {}
                      }
                      Session.name = newName;
                      Session.phone = newPhone;
                      Session.course = newCourse;
                      Session.year = selectedYear;
                      LocalStore.saveUserProfile({
                        'name': newName,
                        'email': immutableEmail,
                        'phone': newPhone,
                        'course': newCourse,
                        'year': selectedYear,
                      });
                      if (mounted) {
                        setState(() {
                          _studentInfo['name'] = newName;
                          _studentInfo['phone'] = newPhone;
                          _studentInfo['course'] = newCourse;
                          _studentInfo['year'] = selectedYear;
                        });
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    gradient: AppGradients.primaryGradient,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon, {bool readOnly = false}) {
    return TextField(
      controller: ctrl,
      readOnly: readOnly,
      enabled: !readOnly,
      style: TextStyle(
        color: readOnly ? AppTheme.textMuted : AppTheme.textPrimary,
        fontFamily: 'Poppins',
      ),
      decoration: InputDecoration(
        hintText: hint,
        labelText: readOnly ? 'Email (Read-only · Unique ID)' : null,
        labelStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12, fontFamily: 'Poppins'),
        hintStyle: const TextStyle(color: Colors.white38, fontFamily: 'Poppins'),
        prefixIcon: Icon(icon, color: readOnly ? AppTheme.textMuted : AppTheme.primary, size: 20),
        filled: true,
        fillColor: readOnly ? AppTheme.bgDark : AppTheme.bgCardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderSubtle),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
        ),
      ),
    );
  }
}