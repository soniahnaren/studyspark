import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';

class ExamReminderScreen extends StatefulWidget {
  const ExamReminderScreen({super.key});

  @override
  State<ExamReminderScreen> createState() => _ExamReminderScreenState();
}

class _ExamReminderScreenState extends State<ExamReminderScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  // Exams loaded from API into _apiExams

  List<Map<String, dynamic>> _apiExams = [];
  bool _loadingExams = false;

  Future<void> _loadExams() async {
    setState(() => _loadingExams = true);
    try {
      final res = await ApiService.getExams(Session.userId);
      if (res is List && mounted) {
        setState(() => _apiExams = List<Map<String, dynamic>>.from(res));
      }
    } catch (_) {} finally { if (mounted) setState(() => _loadingExams = false); }
  }

  @override
  void initState() {
    super.initState();
    _loadExams();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();


  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _daysUntil(int daysLeft) {
    if (daysLeft == 0) return 'Today!';
    if (daysLeft == 1) return 'Tomorrow';
    if (daysLeft < 0) return 'Passed';
    return '$daysLeft days';
  }

  Color _urgencyColor(int daysLeft) {
    if (daysLeft <= 2) return AppTheme.danger;
    if (daysLeft <= 7) return AppTheme.warning;
    return AppTheme.accent;
  }

  Color _colorFromHex(String hex) {
    try { return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16)); }
    catch (_) { return AppTheme.primary; }
  }

  String _typeIcon(String type) {
    switch (type) {
      case 'Quiz':    return '📝';
      case 'Mid Sem': return '📘';
      case 'End Sem': return '🎓';
      default:        return '📋';
    }
  }

  void _showAddExamSheet() async {
    final subjectCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final syllabusCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 7));
    String type = 'Mid Semester';
    int colorIndex = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 32,
          ),
          decoration: BoxDecoration(
            color: AppTheme.bgCardLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                    decoration: BoxDecoration(
                      color: AppTheme.textMuted.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ShaderMask(
                  shaderCallback: (b) =>
                      AppGradients.dangerGradient.createShader(b),
                  child: const Text(
                    'Add Exam',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                _sheetTextField(subjectCtrl, 'Subject Name', Icons.book_outlined),
                const SizedBox(height: 12),
                _sheetTextField(venueCtrl, 'Exam Venue', Icons.location_on_outlined),
                const SizedBox(height: 12),
                _sheetTextField(
                  syllabusCtrl,
                  'Syllabus (optional)',
                  Icons.list_alt_rounded,
                ),

                const SizedBox(height: 16),

                // Type selector
                Text(
                  'Exam Type',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ['Quiz', 'Internal', 'Mid Semester', 'End Semester']
                      .map((t) {
                    return GestureDetector(
                      onTap: () => setSheet(() => type = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: type == t
                              ? AppGradients.dangerGradient
                              : null,
                          color: type == t ? null : AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          t,
                          style: TextStyle(
                            color: type == t
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Date picker
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 365),
                      ),
                      builder: (context, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: AppTheme.primary,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (d != null) setSheet(() => selectedDate = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.07)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          color: AppTheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                GradientButton(
                  text: 'Add Exam',
                  onPressed: () async {
                    if (subjectCtrl.text.isNotEmpty && selectedDate != null) {
                      try {
                        await ApiService.addExam({
                          'user_id': Session.userId,
                          'subject': subjectCtrl.text,
                          'type': type,
                          'venue': venueCtrl.text,
                          'syllabus': syllabusCtrl.text,
                          'exam_date':
                          selectedDate.year.toString() + '-' +
                              selectedDate.month.toString().padLeft(2, '0') + '-' +
                              selectedDate.day.toString().padLeft(2, '0'),
                        });
                      } catch (_) {}
                      Navigator.pop(ctx);
                      _loadExams();
                    }
                  },
                  gradient: AppGradients.dangerGradient,
                  icon: Icons.alarm_add_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetTextField(
      TextEditingController ctrl,
      String hint,
      IconData icon,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontFamily: 'Poppins',
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
          TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
          prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nextExam = _apiExams.isNotEmpty ? _apiExams.first : null;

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
          'Exam Reminders',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _showAddExamSheet,
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppGradients.dangerGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Next exam spotlight
            if (nextExam != null) _buildNextExamCard(nextExam),

            const SizedBox(height: 28),

            Text(
              'All Upcoming Exams',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 16),

            ..._apiExams.map((exam) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _buildExamCard(exam),
            )),

            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExamSheet,
        backgroundColor: AppTheme.danger,
        icon: const Icon(Icons.alarm_add_rounded, color: Colors.white),
        label: const Text(
          'Add Exam',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildNextExamCard(Map<String, dynamic> exam) {
    final color = AppTheme.danger;
    final days = (exam['days_left'] ?? 0) as int;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color.withOpacity(0.4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'NEXT EXAM',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              const Spacer(),
              Text(
                _typeIcon(exam['type']?.toString() ?? ''),
                style: const TextStyle(fontSize: 28),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            exam['subject']?.toString() ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            exam['type']?.toString() ?? '',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _infoChip(Icons.calendar_today_outlined,
                  exam['exam_date']?.toString() ?? ''),
              const SizedBox(width: 10),
              _infoChip(Icons.location_on_outlined,
                  exam['venue']?.toString() ?? ''),
            ],
          ),
          const SizedBox(height: 16),
          // Countdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer_outlined, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  days == 0
                      ? '🚨 Exam is TODAY!'
                      : days == 1
                      ? '⚡ Only 1 day left!'
                      : '⏳ $days days remaining',
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    final daysLeft = (exam['days_left'] ?? 0) as int;
    final color = _urgencyColor(daysLeft);
    final urgency = color;
    final daysText = _daysUntil(daysLeft);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          // Color tag
          Container(
            width: 4,
            height: 60,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _typeIcon(exam['type']?.toString() ?? ''),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      exam['subject']?.toString() ?? '',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: urgency.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        daysText,
                        style: TextStyle(
                          color: urgency,
                          fontSize: 11,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.event_outlined,
                        size: 13, color: AppTheme.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      exam['exam_date']?.toString() ?? '',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        exam['type']?.toString() ?? '',
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((exam['syllabus']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    exam['syllabus']?.toString() ?? '',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                      fontFamily: 'Poppins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}