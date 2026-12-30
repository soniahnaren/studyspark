import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'local_store.dart';
import 'dart:math' as math;
import 'app_theme.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  // Subjects loaded from API into _apiSubjects

  List<Map<String, dynamic>> _apiSubjects = [];
  bool _loadingAttendance = false;

  Future<void> _loadAttendance() async {
    setState(() => _loadingAttendance = true);
    // Load local persisted subjects immediately so /attendance stays in sync with /subjects
    final local = LocalStore.getSubjects();
    final mappedLocal = local.map((s) {
      final attended = ((s['attended'] ?? 0) as num).toInt();
      final total = ((s['total'] ?? 0) as num).toInt();
      final pct = total == 0 ? 0.0 : double.parse(((attended / total) * 100).toStringAsFixed(1));
      return <String, dynamic>{
        'subject_id': s['id'],
        'subject': s['name'],
        'color': s['color'] ?? '#6C63FF',
        'attended': attended,
        'total': total,
        'percentage': pct,
        'classes_needed': LocalStore.classesNeededFor75(attended, total),
      };
    }).toList();
    if (mounted) {
      setState(() {
        _apiSubjects = mappedLocal;
        _loadingAttendance = false;
      });
    }

    if (Session.userId > 0) {
      try {
        final res = await ApiService.getAttendance(Session.userId);
        if (res is Map && res.containsKey('subjects') && mounted) {
          final apiList = List<Map<String, dynamic>>.from(res['subjects']);
          if (apiList.isNotEmpty) {
            setState(() => _apiSubjects = apiList);
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _markViaApi(int index, bool present) async {
    final subj = _apiSubjects[index];
    final id = subj['subject_id'];
    final updated = LocalStore.markAttendance(id, present);
    if (updated != null && mounted) {
      final attended = ((updated['attended'] ?? 0) as num).toInt();
      final total = ((updated['total'] ?? 0) as num).toInt();
      final pct = total == 0 ? 0.0 : double.parse(((attended / total) * 100).toStringAsFixed(1));
      setState(() {
        _apiSubjects[index] = {
          ...subj,
          'attended': attended,
          'total': total,
          'percentage': pct,
          'classes_needed': LocalStore.classesNeededFor75(attended, total),
        };
      });
    }
    if (Session.userId > 0 && id is int) {
      try {
        await ApiService.markAttendance({
          'user_id': Session.userId,
          'subject_id': id,
          'status': present ? 'present' : 'absent',
        });
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    _loadAttendance();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  double get _overallAttendance {
    if (_apiSubjects.isEmpty) return 0;
    final totalAttended = _apiSubjects.fold<int>(0, (s, e) => s + ((e['attended'] ?? 0) as int));
    final totalClasses  = _apiSubjects.fold<int>(0, (s, e) => s + ((e['total']    ?? 0) as int));
    return totalClasses == 0 ? 0 : (totalAttended / totalClasses) * 100;
  }

  // Attendance marking handled by _markViaApi

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDark,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textSecondary,
            size: 20,
          ),
        ),
        title: const Text(
          'Attendance',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Overall ring chart
            _buildOverallCard(),

            const SizedBox(height: 24),

            // Low attendance warning
            if (_apiSubjects.any((s) => ((s['percentage'] ?? 0.0) as num).toDouble() < 75)) _buildWarningBanner(),

            const SizedBox(height: 20),

            // Subject cards
            ..._apiSubjects.asMap().entries.map(
                  (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildSubjectCard(entry.key, entry.value),
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B35), Color(0xFF16132A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          // Ring chart
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) => SizedBox(
              width: 110,
              height: 110,
              child: CustomPaint(
                painter: _AttendanceRingPainter(
                  progress: _animController.value * (_overallAttendance / 100),
                  color: _overallAttendance >= 75
                      ? AppTheme.accent
                      : AppTheme.danger,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${(_animController.value * _overallAttendance).toInt()}%',
                        style: TextStyle(
                          color: _overallAttendance >= 75
                              ? AppTheme.accent
                              : AppTheme.danger,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Attendance',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 8),
                _statRow(
                  'Classes Attended',
                  '${_apiSubjects.fold<int>(0, (s, e) => s + ((e["attended"] ?? 0) as int))}',
                  AppTheme.accent,
                ),
                const SizedBox(height: 6),
                _statRow(
                  'Total Classes',
                  '${_apiSubjects.fold<int>(0, (s, e) => s + ((e["total"] ?? 0) as int))}',
                  AppTheme.primary,
                ),
                const SizedBox(height: 6),
                _statRow(
                  'Subjects Low',
                  '${_apiSubjects.where((s) => ((s["percentage"] ?? 0.0) as num).toDouble() < 75).length}',
                  AppTheme.danger,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, Color color) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textMuted,
            fontSize: 12,
            fontFamily: 'Poppins',
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }

  Widget _buildWarningBanner() {
    final lowSubjects = _apiSubjects.where((s) => ((s['percentage'] ?? 0.0) as num).toDouble() < 75).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${lowSubjects.length} subject${lowSubjects.length > 1 ? 's' : ''} below 75% attendance threshold',
              style: TextStyle(
                color: AppTheme.danger,
                fontSize: 13,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(int index, Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ((data['percentage'] ?? 0.0) as num).toDouble() < 75
              ? AppTheme.danger.withOpacity(0.3)
              : _colorFromHex(data['color'] ?? '#6C63FF').withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _colorFromHex(data['color'] ?? '#6C63FF').withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    (data['subject'] ?? '').substring(0, 1),
                    style: TextStyle(
                      color: _colorFromHex(data['color'] ?? '#6C63FF'),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (data['subject'] ?? ''),
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      '${((data['attended'] ?? 0) as int)} / ${((data['total'] ?? 0) as int)} classes',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
              ),
              // Percentage circle
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ((data['percentage'] ?? 0.0) as num).toDouble() < 75 ? AppTheme.danger : _colorFromHex(data['color'] ?? '#6C63FF'),
                    width: 2.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${((data['percentage'] ?? 0.0) as num).toInt()}%',
                    style: TextStyle(
                      color: ((data['percentage'] ?? 0.0) as num).toDouble() < 75 ? AppTheme.danger : _colorFromHex(data['color'] ?? '#6C63FF'),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Progress bar
          AnimatedBuilder(
            animation: _animController,
            builder: (ctx, _) => ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _animController.value * (((data['percentage'] ?? 0.0) as num).toDouble() / 100),
                backgroundColor: AppTheme.surface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  ((data['percentage'] ?? 0.0) as num).toDouble() < 75 ? AppTheme.danger : _colorFromHex(data['color'] ?? '#6C63FF'),
                ),
                minHeight: 8,
              ),
            ),
          ),

          // Warning message
          if (((data['percentage'] ?? 0.0) as num).toDouble() < 75) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.danger.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 14, color: AppTheme.danger),
                  const SizedBox(width: 8),
                  Text(
                    'Need ${((data['classes_needed'] ?? 0) as int)} more classes to reach 75%',
                    style: TextStyle(
                      color: AppTheme.danger,
                      fontSize: 11,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Mark buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _markViaApi(index, true),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppGradients.accentGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.check_circle_outline_rounded,
                            color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Present',
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => _markViaApi(index, false),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.danger.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.cancel_outlined,
                            color: AppTheme.danger, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Absent',
                          style: TextStyle(
                            color: AppTheme.danger,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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

class _AttendanceRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _AttendanceRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final bgPaint = Paint()
      ..color = AppTheme.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [color, color.withOpacity(0.6)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, bgPaint);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_AttendanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}