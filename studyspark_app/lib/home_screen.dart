import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';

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

  Future<void> _loadDashboard() async {
    setState(() => _loadingDashboard = true);
    try {
      final res = await ApiService.getDashboard(Session.userId);
      if (res is Map && mounted) setState(() => _dashboard = Map<String, dynamic>.from(res));
    } catch (_) {} finally { if (mounted) setState(() => _loadingDashboard = false); }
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
      'gradient': [Color(0xFF6C63FF), Color(0xFF9B59B6)],
      'route': '/subjects',
      'count': 'Active',
    },
    {
      'title': 'Timetable',
      'icon': Icons.calendar_view_week_outlined,
      'gradient': [Color(0xFF43E97B), Color(0xFF38F9D7)],
      'route': '/timetable',
      'count': 'Check ',
    },
    {
      'title': 'Exams',
      'icon': Icons.alarm_outlined,
      'gradient': [Color(0xFFFF6584), Color(0xFFFFB347)],
      'route': '/exams',
      'count': 'Check',
    },
    {
      'title': 'Attendance',
      'icon': Icons.check_circle_outline_rounded,
      'gradient': [Color(0xFF38BDF8), Color(0xFF6C63FF)],
      'route': '/attendance',
      'count': (_dashboard['overall_attendance'] ?? 0.0).toStringAsFixed(0) + '%',
    },
    {
      'title': 'Pomodoro',
      'icon': Icons.timer_outlined,
      'gradient': [Color(0xFFA78BFA), Color(0xFFFF6584)],
      'route': '/pomodoro',
      'count': 'Start Focus',
    },
    {
      'title': 'Notes',
      'icon': Icons.sticky_note_2_outlined,
      'gradient': [Color(0xFFFFB347), Color(0xFFFFCC02)],
      'route': '/notes',
      'count': 'My Notes',
    },
    {
      'title': 'Marks',
      'icon': Icons.bar_chart_rounded,
      'gradient': [Color(0xFF34D399), Color(0xFF38BDF8)],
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

                // Feature grid
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                          (context, i) => _buildFeatureCard(_quickFeatures[i], i),
                      childCount: _quickFeatures.length,
                    ),
                    gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.1,
                    ),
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
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildScheduleItem((_dashboard['todays_classes'] as List? ?? [])[i] as Map<String, dynamic>),
                      ),
                      childCount: ((_dashboard['todays_classes'] as List?)?.length ?? 0),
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

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, User 👋',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 4),
              ShaderMask(
                shaderCallback: (bounds) =>
                    AppGradients.primaryGradient.createShader(bounds),
                child: const Text(
                  'StudySpark',
                  style: TextStyle(
                    fontSize: 26,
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
              const SizedBox(width: 12),
              _buildAvatar(),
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
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.primaryGradient,
      ),
      child: const Center(
        child: Text(
          'HI',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            fontFamily: 'Poppins',
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    final attendance = ((_dashboard['overall_attendance'] ?? 0.0) as num).toDouble();
    final avgMarks   = ((_dashboard['avg_marks'] ?? 0.0) as num).toDouble();
    final streak     = ((_dashboard['streak'] ?? 0) as num).toInt();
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
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                feature['icon'] as IconData,
                color: Colors.white,
                size: 22,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature['title'] as String,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  feature['count'] as String,
                  style: TextStyle(
                    color: gradient.first,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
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