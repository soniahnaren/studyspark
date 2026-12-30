import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';
import 'local_store.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animController;

  Map<String, dynamic> _dashboard = {};
  bool _loadingDashboard = false;

  int _streak = 1;
  double _localAttendance = 0.0;
  List<Map<String, dynamic>> _localTodayClasses = [];

  Future<void> _loadDashboard() async {
    // Ensure department core subjects are seeded once for the active user account
    final course = Session.course.isNotEmpty
        ? Session.course
        : (LocalStore.getUserProfile()['course']?.toString() ?? '');
    if (course.isNotEmpty) {
      LocalStore.seedDepartmentSubjectsIfNeeded(course);
    }

    // Update & persist daily login streak for the active user only (minimum 1d today)
    final localStreak = LocalStore.recordDailyLogin();
    final localAtt = LocalStore.getOverallAttendance();
    final localClasses = LocalStore.getTodaysClasses();

    if (mounted) {
      setState(() {
        _streak = localStreak;
        _localAttendance = localAtt;
        _localTodayClasses = localClasses;
        _loadingDashboard = true;
      });
    }

    if (Session.userId > 0) {
      try {
        final res = await ApiService.getDashboard(Session.userId);
        if (res is Map && mounted) {
          setState(() => _dashboard = Map<String, dynamic>.from(res));
        }
      } catch (_) {}
    }

    if (mounted) setState(() => _loadingDashboard = false);
  }

  List<Map<String, dynamic>> get _mergedTodaysClasses {
    final apiClasses = (_dashboard['todays_classes'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    // Combine local linked classes + backend classes without duplicating by subject+start_time
    final combined = <Map<String, dynamic>>[..._localTodayClasses];
    for (final c in apiClasses) {
      final exists = combined.any((x) =>
          x['subject']?.toString() == c['subject']?.toString() &&
          x['start_time']?.toString() == c['start_time']?.toString());
      if (!exists) combined.add(c);
    }
    return combined;
  }

  double get _effectiveAttendance {
    if (LocalStore.getTotalClasses() > 0) return _localAttendance;
    return ((_dashboard['overall_attendance'] ?? _localAttendance) as num).toDouble();
  }

  int get _effectiveStreak {
    final apiStreak = ((_dashboard['streak'] ?? 0) as num).toInt();
    return apiStreak > _streak ? apiStreak : _streak;
  }

  void _showAddTodayClassSheet() {
    final subjects = LocalStore.getSubjects();
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Add a subject first under Subjects to link it to Today\'s Classes.',
            style: TextStyle(fontFamily: 'Poppins'),
          ),
          action: SnackBarAction(
            label: 'Go to Subjects',
            onPressed: () => Navigator.pushNamed(context, '/subjects').then((_) => _loadDashboard()),
          ),
        ),
      );
      return;
    }

    Map<String, dynamic> selectedSubject = subjects.first;
    final startCtrl = TextEditingController(text: '09:00 AM');
    final endCtrl = TextEditingController(text: '10:00 AM');
    final roomCtrl = TextEditingController(text: 'Room 101');
    String selectedType = 'Lecture';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.bgCardLight,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textMuted.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ShaderMask(
                    shaderCallback: (b) => AppGradients.primaryGradient.createShader(b),
                    child: const Text(
                      "Add to Today's Classes",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, fontFamily: 'Poppins'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Select Subject', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        dropdownColor: AppTheme.bgCardLight,
                        value: selectedSubject['id'].toString(),
                        style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 14),
                        items: subjects
                            .map((s) => DropdownMenuItem<String>(
                                  value: s['id'].toString(),
                                  child: Text('${s['name']} (${s['code']})'),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setModalState(() {
                            selectedSubject = subjects.firstWhere((s) => s['id'].toString() == val);
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _miniField(startCtrl, 'Start Time', Icons.access_time_rounded)),
                      const SizedBox(width: 12),
                      Expanded(child: _miniField(endCtrl, 'End Time', Icons.schedule_rounded)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _miniField(roomCtrl, 'Room / Venue', Icons.location_on_outlined),
                  const SizedBox(height: 14),
                  Row(
                    children: ['Lecture', 'Lab', 'Tutorial'].map((t) {
                      final active = selectedType == t;
                      return GestureDetector(
                        onTap: () => setModalState(() => selectedType = t),
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? AppTheme.primary : AppTheme.bgCard,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            t,
                            style: TextStyle(
                              color: active ? Colors.white : AppTheme.textSecondary,
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  GradientButton(
                    text: 'Add Class',
                    icon: Icons.add_rounded,
                    onPressed: () async {
                      LocalStore.addTodayClass(
                        subjectId: selectedSubject['id'],
                        subject: selectedSubject['name'].toString(),
                        startTime: startCtrl.text,
                        endTime: endCtrl.text,
                        room: roomCtrl.text,
                        type: selectedType,
                        color: selectedSubject['color']?.toString() ?? '#6C63FF',
                      );
                      if (Session.userId > 0) {
                        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                        final day = days[DateTime.now().weekday - 1];
                        try {
                          await ApiService.addTimetableEntry({
                            'user_id': Session.userId,
                            'subject': selectedSubject['name'].toString(),
                            'day': day,
                            'start_time': startCtrl.text.trim(),
                            'end_time': endCtrl.text.trim(),
                            'room': roomCtrl.text.trim(),
                            'type': selectedType,
                            'color': selectedSubject['color']?.toString() ?? '#6C63FF',
                          });
                        } catch (_) {}
                      }
                      if (mounted) {
                        setState(() => _localTodayClasses = LocalStore.getTodaysClasses());
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniField(TextEditingController ctrl, String hint, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins', fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins', fontSize: 13),
          prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _quickFeatures => [
    {
      'title': 'Subjects',
      'icon': Icons.book_outlined,
      'gradient': [const Color(0xFF4F8FF7), const Color(0xFF2563EB)],
      'route': '/subjects',
      'count': 'Active',
    },
    {
      'title': 'Timetable',
      'icon': Icons.calendar_view_week_outlined,
      'gradient': [const Color(0xFF34D399), const Color(0xFF059669)],
      'route': '/timetable',
      'count': 'Check',
    },
    {
      'title': 'Exams',
      'icon': Icons.alarm_outlined,
      'gradient': [const Color(0xFFF472B6), const Color(0xFFDB2777)],
      'route': '/exams',
      'count': 'Check',
    },
    {
      'title': 'Attendance',
      'icon': Icons.check_circle_outline_rounded,
      'gradient': [const Color(0xFF38BDF8), const Color(0xFF0284C7)],
      'route': '/attendance',
      'count': '${_effectiveAttendance.toStringAsFixed(0)}%',
    },
    {
      'title': 'Pomodoro',
      'icon': Icons.timer_outlined,
      'gradient': [const Color(0xFF818CF8), const Color(0xFF4F46E5)],
      'route': '/pomodoro',
      'count': 'Start Focus',
    },
    {
      'title': 'Notes',
      'icon': Icons.sticky_note_2_outlined,
      'gradient': [const Color(0xFFFBBF24), const Color(0xFFD97706)],
      'route': '/notes',
      'count': 'My Notes',
    },
    {
      'title': 'Marks',
      'icon': Icons.bar_chart_rounded,
      'gradient': [const Color(0xFF2DD4BF), const Color(0xFF0D9488)],
      'route': '/marks',
      'count': 'View All',
    },
  ];

  // Today's schedule comes from _dashboard['todays_classes']

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Stack(
        children: [
          // Background decoration
          Positioned(
            top: -50,
            right: -60,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.primary.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: CustomScrollView(
              slivers: [
                // App Bar
                SliverToBoxAdapter(child: _buildHeader()),

                // Stats row
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: _buildStatsRow(),
                  ),
                ),

                // Section: Features
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: Text(
                      'Quick Access',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),

                // Feature grid (compact, responsive multi-column layout)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      final cols = width >= 960
                          ? 4
                          : width >= 620
                              ? 3
                              : 2;
                      return SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => _buildFeatureCard(_quickFeatures[i], i),
                          childCount: _quickFeatures.length,
                        ),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 102,
                        ),
                      );
                    },
                  ),
                ),

                // Today's timetable
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Today's Classes",
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: _showAddTodayClassSheet,
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.primary.withOpacity(0.45)),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.add_rounded, color: AppTheme.primary, size: 15),
                                    SizedBox(width: 4),
                                    Text(
                                      'Add Class',
                                      style: TextStyle(
                                        color: AppTheme.primary,
                                        fontSize: 12,
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () =>
                                  Navigator.pushNamed(context, '/timetable').then((_) => _loadDashboard()),
                              child: Text(
                                'See all →',
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontSize: 13,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: _mergedTodaysClasses.isEmpty
                      ? SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCard,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white.withOpacity(0.06)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.event_note_outlined, color: AppTheme.textMuted),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'No classes scheduled today. Tap "+ Add Class" to pick from your Subjects.',
                                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontFamily: 'Poppins'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildScheduleItem(_mergedTodaysClasses[i]),
                            ),
                            childCount: _mergedTodaysClasses.length,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  String get _displayName => LocalStore.getDisplayName(
        sessionName: Session.name,
        sessionEmail: Session.email,
      );

  String get _initials {
    final parts = _displayName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return _displayName.isNotEmpty ? _displayName[0].toUpperCase() : 'S';
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $_displayName 👋',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 2),
              ShaderMask(
                shaderCallback: (bounds) =>
                    AppGradients.primaryGradient.createShader(bounds),
                child: const Text(
                  'StudySpark',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              _buildHeaderIcon(Icons.notifications_none_rounded),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/profile').then((_) => _loadDashboard()),
                child: _buildAvatar(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderIcon(IconData icon) {
    return Stack(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: Icon(icon, color: AppTheme.textSecondary, size: 22),
        ),
        Positioned(
          right: 8,
          top: 8,
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.secondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.primaryGradient,
      ),
      child: Center(
        child: Text(
          _initials,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            fontFamily: 'Poppins',
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    final attendance = _effectiveAttendance;
    final avgMarks   = ((_dashboard['avg_marks'] ?? 0.0) as num).toDouble();
    final streak     = _effectiveStreak;
    final stats = [
      {
        'label': 'Attendance',
        'value': attendance.toStringAsFixed(0) + '%',
        'icon': '✅',
        'color': AppTheme.accent,
      },
      {
        'label': 'Avg Marks',
        'value': avgMarks.toStringAsFixed(0) + '%',
        'icon': '📊',
        'color': AppTheme.primary,
      },
      {
        'label': 'Streak',
        'value': streak.toString() + 'd',
        'icon': '🔥',
        'color': AppTheme.warning,
      },
    ];

    return Row(
      children: stats.map((s) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['icon'] as String, style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 8),
                Text(
                  s['value'] as String,
                  style: TextStyle(
                    color: s['color'] as Color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Poppins',
                  ),
                ),
                Text(
                  s['label'] as String,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList()
        ..last = Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.last['icon'] as String,
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  stats.last['value'] as String,
                  style: TextStyle(
                    color: stats.last['color'] as Color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Poppins',
                  ),
                ),
                Text(
                  stats.last['label'] as String,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
    );
  }



  Widget _buildFeatureCard(Map<String, dynamic> feature, int index) {
    final gradient = feature['gradient'] as List<Color>;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, feature['route'] as String).then((_) => _loadDashboard()),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: gradient.first.withOpacity(0.16),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: gradient.first.withOpacity(0.35), width: 1),
              ),
              child: Icon(
                feature['icon'] as IconData,
                color: gradient.first,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    feature['title'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feature['count'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMuted.withOpacity(0.6),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleItem(Map<String, dynamic> item) {
    final color = _colorFromHex(item['color']?.toString() ?? '#6C63FF');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['subject']?.toString() ?? '',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 13, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      (item['start_time'] ?? item['time'])?.toString() ?? '',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.location_on_outlined,
                        size: 13, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      item['room']?.toString() ?? '',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              item['type']?.toString() ?? '',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Home', 'route': ''},
      {'icon': Icons.book_rounded, 'label': 'Subjects', 'route': '/subjects'},
      {'icon': Icons.timer_rounded, 'label': 'Pomodoro', 'route': '/pomodoro'},
      {'icon': Icons.person_rounded, 'label': 'Profile', 'route': '/profile'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.06), width: 1),
        ),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final selected = _selectedIndex == i;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedIndex = i);
                final route = item['route'] as String;
                if (route.isNotEmpty) {
                  Navigator.pushNamed(context, route).then((_) => _loadDashboard());
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? AppGradients.primaryGradient
                            : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: selected
                            ? Colors.white
                            : AppTheme.textMuted,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['label'] as String,
                      style: TextStyle(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.textMuted,
                        fontSize: 10,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _colorFromHex(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }
}