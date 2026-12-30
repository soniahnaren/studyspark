import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';
import 'local_store.dart';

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
    // Seed department core subjects once for this user account if not yet seeded
    final course = Session.course.isNotEmpty
        ? Session.course
        : (LocalStore.getUserProfile()['course']?.toString() ?? '');
    if (course.isNotEmpty) {
      LocalStore.seedDepartmentSubjectsIfNeeded(course);
    }
    // Load persisted local subjects for the active user only
    final local = LocalStore.getSubjects();
    if (mounted) {
      setState(() {
        _subjects = local;
        _loading = false;
      });
    }

    // Attempt to sync with backend API if a user is logged in
    if (Session.userId > 0) {
      try {
        final subRes = await ApiService.getSubjects(Session.userId);
        final attRes = await ApiService.getAttendance(Session.userId);
        if (!mounted) return;

        if (subRes is List && subRes.isNotEmpty) {
          final attMap = <String, Map<String, dynamic>>{};
          if (attRes is Map && attRes['subjects'] is List) {
            for (final a in attRes['subjects']) {
              attMap[a['subject'].toString()] = Map<String, dynamic>.from(a as Map);
            }
          }
          final merged = <Map<String, dynamic>>[];
          for (final raw in subRes) {
            final s = Map<String, dynamic>.from(raw as Map);
            final a = attMap[s['name'].toString()];
            final localMatch = local.where((l) => l['id'].toString() == s['id'].toString()).toList();
            final localAttended = localMatch.isNotEmpty ? ((localMatch.first['attended'] ?? 0) as num).toInt() : 0;
            final localTotal = localMatch.isNotEmpty ? ((localMatch.first['total'] ?? 0) as num).toInt() : 0;
            final apiAttended = a != null ? ((a['attended'] ?? 0) as num).toInt() : 0;
            final apiTotal = a != null ? ((a['total'] ?? 0) as num).toInt() : 0;
            final attended = apiTotal >= localTotal ? apiAttended : localAttended;
            final total = apiTotal >= localTotal ? apiTotal : localTotal;
            s['attended'] = attended;
            s['total'] = total;
            s['attendance'] = total == 0 ? 0.0 : double.parse(((attended / total) * 100).toStringAsFixed(1));
            merged.add(s);
          }
          // Preserve any local-only subjects not yet synced to backend
          for (final l in local) {
            if (!merged.any((m) => m['name'].toString().toLowerCase() == l['name'].toString().toLowerCase())) {
              merged.add(l);
            }
          }
          LocalStore.saveSubjects(merged);
          setState(() => _subjects = merged);
        }
      } catch (_) {
        // Keep local persisted data cleanly on network error
      }
    }
  }

  Future<void> _markAttendance(Map<String, dynamic> subject, bool present) async {
    final id = subject['id'];
    final updated = LocalStore.markAttendance(id, present);
    if (updated != null && mounted) {
      setState(() => _subjects = LocalStore.getSubjects());
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${subject['name']}: Marked ${present ? "Present" : "Absent"} (${updated['attended']}/${updated['total']} • ${(updated['attendance'] as num).toStringAsFixed(0)}%)',
            style: const TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: present ? AppTheme.accent : AppTheme.danger,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    // Best-effort sync to backend API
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

  void _showAddSubjectSheet() {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final profCtrl = TextEditingController();
    int creditCount = 3;
    String? nameError;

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
                  const SizedBox(height: 20),
                  ShaderMask(
                    shaderCallback: (b) => AppGradients.primaryGradient.createShader(b),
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
                  const SizedBox(height: 24),

                  _sheetTextField(nameCtrl, 'Subject Name *', Icons.book_outlined),
                  if (nameError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      nameError!,
                      style: TextStyle(color: AppTheme.danger, fontSize: 12, fontFamily: 'Poppins'),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _sheetTextField(codeCtrl, 'Subject Code', Icons.tag_rounded),
                  const SizedBox(height: 14),
                  _sheetTextField(profCtrl, 'Professor Name', Icons.person_outline_rounded),
                  const SizedBox(height: 20),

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
                                color: creditCount == n ? AppTheme.primary : AppTheme.bgCard,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  '$n',
                                  style: TextStyle(
                                    color: creditCount == n ? Colors.white : AppTheme.textSecondary,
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
                    spacing: 10,
                    runSpacing: 10,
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
                            border: selected ? Border.all(color: Colors.white, width: 2.5) : null,
                            boxShadow: selected
                                ? [BoxShadow(color: e.value.withOpacity(0.5), blurRadius: 8, spreadRadius: 2)]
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
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) {
                        setModalState(() => nameError = 'Please enter a subject name');
                        return;
                      }
                      final colorHex = '#${AppTheme.subjectColors[_selectedColorIndex].value.toRadixString(16).substring(2).toUpperCase()}';
                      int? apiId;
                      if (Session.userId > 0) {
                        try {
                          final res = await ApiService.addSubject({
                            'user_id': Session.userId,
                            'name': name,
                            'code': codeCtrl.text.trim().isEmpty ? 'N/A' : codeCtrl.text.trim(),
                            'professor': profCtrl.text.trim().isEmpty ? 'TBA' : profCtrl.text.trim(),
                            'credits': creditCount,
                            'color': colorHex,
                          });
                          if (res['id'] is int) apiId = res['id'] as int;
                        } catch (_) {}
                      }
                      LocalStore.addSubject(
                        id: apiId,
                        name: name,
                        code: codeCtrl.text,
                        professor: profCtrl.text,
                        credits: creditCount,
                        color: colorHex,
                      );
                      if (mounted) {
                        setState(() => _subjects = LocalStore.getSubjects());
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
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

  Widget _sheetTextField(TextEditingController ctrl, String hint, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: AppTheme.textPrimary, fontFamily: 'Poppins'),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
          prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalCredits = _subjects.fold<int>(0, (s, e) => s + ((e['credits'] ?? 0) as num).toInt());
    final overallAtt = LocalStore.getOverallAttendance();

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDark,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textSecondary, size: 20),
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
                  _summaryItem('$totalCredits', 'Credits'),
                  _verticalDivider(),
                  _summaryItem('${overallAtt.toStringAsFixed(0)}%', 'Avg Attend.'),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Subject list
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _subjects.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.menu_book_outlined, size: 52, color: AppTheme.textMuted),
                              const SizedBox(height: 12),
                              Text(
                                'No subjects added yet',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap "+ Add Subject" to get started',
                                style: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins', fontSize: 13),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 100),
                          itemCount: _subjects.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 14),
                          itemBuilder: (ctx, i) => _buildSubjectCard(_subjects[i], i),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSubjectSheet,
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Subject',
          style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _summaryItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, fontFamily: 'Poppins'),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12, fontFamily: 'Poppins'),
        ),
      ],
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 40, color: Colors.white.withOpacity(0.25));
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject, int index) {
    final attended = ((subject['attended'] ?? 0) as num).toInt();
    final total = ((subject['total'] ?? 0) as num).toInt();
    final pct = total == 0 ? 0.0 : ((attended / total) * 100);
    final isLowAttendance = total > 0 && pct < 75;
    final cardColor = _colorFromHex(subject['color']?.toString() ?? '#6C63FF');

    return Dismissible(
      key: Key('${subject['id']}_$index'),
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
        final id = subject['id'];
        LocalStore.deleteSubject(id);
        setState(() => _subjects = LocalStore.getSubjects());
        if (Session.userId > 0 && id is int) {
          try { await ApiService.deleteSubject(id); } catch (_) {}
        }
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isLowAttendance ? AppTheme.danger.withOpacity(0.3) : cardColor.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cardColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      subject['name'].toString().isNotEmpty
                          ? subject['name'].toString().substring(0, 1).toUpperCase()
                          : '?',
                      style: TextStyle(color: cardColor, fontSize: 20, fontWeight: FontWeight.w800, fontFamily: 'Poppins'),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject['name'].toString(),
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
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontFamily: 'Poppins'),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: cardColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${subject['credits']} cr',
                    style: TextStyle(color: cardColor, fontSize: 12, fontFamily: 'Poppins', fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Text(
                  'Attendance ($attended / $total classes)',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontFamily: 'Poppins'),
                ),
                const Spacer(),
                Text(
                  '${pct.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: isLowAttendance ? AppTheme.danger : AppTheme.accent,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (isLowAttendance) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.warning_amber_rounded, size: 14, color: AppTheme.danger),
                ],
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct / 100,
                backgroundColor: AppTheme.surface,
                valueColor: AlwaysStoppedAnimation<Color>(isLowAttendance ? AppTheme.danger : cardColor),
                minHeight: 6,
              ),
            ),

            const SizedBox(height: 14),

            // Mark Present / Absent buttons directly on each subject card
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _markAttendance(subject, true),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: AppGradients.accentGradient,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Present',
                            style: TextStyle(color: Colors.white, fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _markAttendance(subject, false),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppTheme.danger.withOpacity(0.35)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cancel_outlined, color: AppTheme.danger, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Absent',
                            style: TextStyle(color: AppTheme.danger, fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 13),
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
