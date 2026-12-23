import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';


class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  int _selectedColorIndex = 0;
  List<Map<String, dynamic>> _subjects = [];
  bool _loading = true;

  Future<void> _loadSubjects() async {
    setState(() => _loading = true);
    try {
      final subRes  = await ApiService.getSubjects(Session.userId);
      final attRes  = await ApiService.getAttendance(Session.userId);
      if (mounted) {
        final subjects = subRes is List
            ? List<Map<String, dynamic>>.from(subRes)
            : <Map<String, dynamic>>[];
        // Build attendance map: subject name -> percentage
        final attMap = <String, double>{};
        if (attRes is Map && attRes['subjects'] is List) {
          for (final a in attRes['subjects']) {
            attMap[a['subject'] as String] = ((a['percentage'] ?? 0.0) as num).toDouble();
          }
        }
        // Merge attendance into subjects
        for (final s in subjects) {
          s['attendance'] = attMap[s['name']] ?? 0.0;
        }
        setState(() { _subjects = subjects; _loading = false; });
      }
    } catch (_) {
      if (mounted) setState(() { _subjects = []; _loading = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _loadSubjects();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _showAddSubjectSheet() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final profCtrl = TextEditingController();
    int creditCount = 3;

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
                  // Handle bar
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

                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (b) =>
                            AppGradients.primaryGradient.createShader(b),
                        child: const Text(
                          'Add New Subject',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  _sheetTextField(nameCtrl, 'Subject Name', Icons.book_outlined),
                  const SizedBox(height: 14),
                  _sheetTextField(codeCtrl, 'Subject Code', Icons.tag_rounded),
                  const SizedBox(height: 14),
                  _sheetTextField(
                    profCtrl,
                    'Professor Name',
                    Icons.person_outline_rounded,
                  ),

                  const SizedBox(height: 20),

                  // Credits picker
                  Row(
                    children: [
                      Text(
                        'Credits',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [1, 2, 3, 4, 5].map((n) {
                          return GestureDetector(
                            onTap: () => setModalState(() => creditCount = n),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 36,
                              height: 36,
                              margin: const EdgeInsets.only(left: 8),
                              decoration: BoxDecoration(
                                color: creditCount == n
                                    ? AppTheme.primary
                                    : AppTheme.bgCard,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  '$n',
                                  style: TextStyle(
                                    color: creditCount == n
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Color picker
                  Text(
                    'Subject Color',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10, runSpacing: 10,
                    children: AppTheme.subjectColors.asMap().entries.map((e) {
                      final selected = _selectedColorIndex == e.key;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedColorIndex = e.key);
                          setModalState(() {});
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: selected ? 36 : 30,
                          height: selected ? 36 : 30,
                          decoration: BoxDecoration(
                            color: e.value,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(color: Colors.white, width: 2.5)
                                : null,
                            boxShadow: selected
                                ? [
                              BoxShadow(
                                color: e.value.withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 28),

                  GradientButton(
                    text: 'Add Subject',
                    onPressed: () async {
                      if (nameCtrl.text.isNotEmpty) {
                        final colorHex = '#' + AppTheme.subjectColors[_selectedColorIndex].value.toRadixString(16).substring(2).toUpperCase();
                        try {
                          await ApiService.addSubject({
                            'user_id': Session.userId,
                            'name': nameCtrl.text,
                            'code': codeCtrl.text.isEmpty ? 'N/A' : codeCtrl.text,
                            'professor': profCtrl.text.isEmpty ? 'TBA' : profCtrl.text,
                            'credits': creditCount,
                            'color': colorHex,
                          });
                        } catch (_) {}
                        Navigator.pop(ctx);
                        _loadSubjects();
                      }
                    },
                    icon: Icons.add_rounded,
                  ),
                ],
              ),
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
          'My Subjects',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _showAddSubjectSheet,
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppGradients.primaryGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Summary bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppGradients.primaryGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _summaryItem('${_subjects.length}', 'Subjects'),
                  _verticalDivider(),
                  _summaryItem(
                    '${_subjects.fold<int>(0, (s, e) => s + ((e['credits'] ?? 0) as int))}',
                    'Credits',
                  ),
                  _verticalDivider(),
                  _summaryItem(
                    '${_subjects.isEmpty ? 0 : (_subjects.fold<double>(0.0, (s, e) => s + ((e['attendance'] ?? 0.0) as num).toDouble()) / _subjects.length).toStringAsFixed(0)}%',
                    'Avg Attend.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Subject list
            Expanded(
              child: ListView.separated(
                itemCount: _subjects.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (ctx, i) {
                  return _buildSubjectCard(_subjects[i], i);
                },
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSubjectSheet,
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Subject',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _summaryItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            fontFamily: 'Poppins',
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 12,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withOpacity(0.25),
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject, int index) {
    final isLowAttendance = (subject['attendance'] ?? 0.0).toDouble() < 75;
    return Dismissible(
      key: Key(subject['code'] + index.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.danger.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_outline_rounded, color: AppTheme.danger),
      ),
      onDismissed: (_) async {
        final id = _subjects[index]['id'];
        setState(() => _subjects.removeAt(index));
        try { await ApiService.deleteSubject(id); } catch (_) { _loadSubjects(); }
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isLowAttendance
                ? AppTheme.danger.withOpacity(0.3)
                : _colorFromHex(subject['color'] ?? '#6C63FF').withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Color indicator
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _colorFromHex(subject['color'] ?? '#6C63FF').withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      subject['name'].substring(0, 1),
                      style: TextStyle(
                        color: _colorFromHex(subject['color'] ?? '#6C63FF'),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject['name'],
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${subject['code']} • ${subject['professor']}',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _colorFromHex(subject['color'] ?? '#6C63FF').withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${subject['credits']} cr',
                    style: TextStyle(
                      color: _colorFromHex(subject['color'] ?? '#6C63FF'),
                      fontSize: 12,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Attendance bar
            Row(
              children: [
                Text(
                  'Attendance',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                  ),
                ),
                const Spacer(),
                Text(
                  '${(subject['attendance'] ?? 0.0).toDouble().toInt()}%',
                  style: TextStyle(
                    color: isLowAttendance ? AppTheme.danger : AppTheme.accent,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (isLowAttendance) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 14,
                    color: AppTheme.danger,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (subject['attendance'] ?? 0.0).toDouble() / 100,
                backgroundColor: AppTheme.surface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isLowAttendance ? AppTheme.danger : _colorFromHex(subject['color'] ?? '#6C63FF'),
                ),
                minHeight: 6,
              ),
            ),
          ],
        ),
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