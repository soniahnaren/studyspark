import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'api_service.dart';
import 'session.dart';

class MarksScreen extends StatefulWidget {
  const MarksScreen({super.key});
  @override
  State<MarksScreen> createState() => _MarksScreenState();
}

class _MarksScreenState extends State<MarksScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _barController;
  late Animation<double>   _barAnimation;

  List<Map<String, dynamic>> _marks = [];
  bool _loading = true;

  Future<void> _loadMarks() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getMarks(Session.userId);
      if (mounted) setState(() {
        _marks  = res is List ? List<Map<String, dynamic>>.from(res) : [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _barController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _barAnimation  = CurvedAnimation(parent: _barController, curve: Curves.easeOutCubic);
    _barController.forward();
    _loadMarks();
  }

  @override
  void dispose() {
    _barController.dispose();
    super.dispose();
  }

  double get _overallPct {
    if (_marks.isEmpty) return 0;
    final total   = _marks.fold<int>(0, (s, m) => s + ((m['marks'] ?? 0) as num).toInt());
    final max     = _marks.fold<int>(0, (s, m) => s + ((m['total'] ?? 0) as num).toInt());
    return max == 0 ? 0 : (total / max) * 100;
  }

  Color _gradeColor(double pct) {
    if (pct >= 75) return const Color(0xFF43E97B);
    if (pct >= 50) return const Color(0xFFFFBE0B);
    return const Color(0xFFFF6584);
  }

  String _grade(double pct) {
    if (pct >= 90) return 'O';
    if (pct >= 80) return 'A+';
    if (pct >= 70) return 'A';
    if (pct >= 60) return 'B+';
    if (pct >= 50) return 'B';
    if (pct >= 40) return 'C';
    return 'F';
  }

  @override
  Widget build(BuildContext context) {
    final overall = _overallPct;
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.bgDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Marks & Grades',
            style: TextStyle(color: Colors.white, fontSize: 20,
                fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: AppTheme.primary),
            onPressed: () => _showAddSheet(context),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _marks.isEmpty
          ? _emptyState()
          : Column(
        children: [
          _buildOverallCard(overall),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: _marks.length,
              itemBuilder: (_, i) => _buildMarkCard(_marks[i], i),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildOverallCard(double pct) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppGradients.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.4),
            blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Overall Performance',
                    style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Poppins')),
                const SizedBox(height: 6),
                Text('${pct.toStringAsFixed(1)}%',
                    style: const TextStyle(color: Colors.white, fontSize: 36,
                        fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                const SizedBox(height: 4),
                Text('${_marks.length} exam${_marks.length == 1 ? '' : 's'} recorded',
                    style: const TextStyle(color: Colors.white60, fontSize: 12, fontFamily: 'Poppins')),
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: _barAnimation,
                  builder: (_, __) => ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (pct / 100) * _barAnimation.value,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_grade(pct),
                  style: const TextStyle(color: Colors.white, fontSize: 28,
                      fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              const Text('Grade',
                  style: TextStyle(color: Colors.white70, fontSize: 11, fontFamily: 'Poppins')),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkCard(Map<String, dynamic> mark, int index) {
    final marks  = ((mark['marks'] ?? 0) as num).toInt();
    final total  = ((mark['total'] ?? 0) as num).toInt();
    final pct    = total == 0 ? 0.0 : marks / total;
    final color  = _gradeColor(pct * 100);

    return Dismissible(
      key: Key(mark['id']?.toString() ?? index.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.danger.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.danger, size: 26),
      ),
      onDismissed: (_) async {
        setState(() => _marks.removeAt(index));
        try { await ApiService.deleteMark(mark['id']); }
        catch (_) { _loadMarks(); }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(_grade(pct * 100),
                    style: TextStyle(color: color, fontSize: 16,
                        fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mark['exam_name']?.toString() ?? '',
                      style: const TextStyle(color: Colors.white, fontSize: 15,
                          fontWeight: FontWeight.w600, fontFamily: 'Poppins')),
                  const SizedBox(height: 4),
                  AnimatedBuilder(
                    animation: _barAnimation,
                    builder: (_, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct * _barAnimation.value,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$marks / $total',
                    style: TextStyle(color: color, fontSize: 15,
                        fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
                Text('${(pct * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.white54, fontSize: 11,
                        fontFamily: 'Poppins')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('📊', style: TextStyle(fontSize: 56)),
        const SizedBox(height: 16),
        const Text('No marks yet', style: TextStyle(color: Colors.white,
            fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
        const SizedBox(height: 8),
        Text('Tap + to add your first exam marks',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 13, fontFamily: 'Poppins')),
      ]),
    );
  }

  void _showAddSheet(BuildContext context) {
    final examCtrl   = TextEditingController();
    final marksCtrl  = TextEditingController();
    final totalCtrl  = TextEditingController(text: '100');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: Colors.white24,
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              const Text('Add Marks', style: TextStyle(color: Colors.white,
                  fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Poppins')),
              const SizedBox(height: 20),
              _field(examCtrl,  'Exam Name (e.g. Mid Sem, Quiz 1)', Icons.edit_outlined),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _field(marksCtrl, 'Marks Scored', Icons.star_outline_rounded,
                    type: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _field(totalCtrl, 'Out of', Icons.flag_outlined,
                    type: TextInputType.number)),
              ]),
              const SizedBox(height: 24),
              GradientButton(
                text: 'Save',
                gradient: AppGradients.primaryGradient,
                icon: Icons.save_outlined,
                onPressed: () async {
                  if (examCtrl.text.trim().isEmpty) return;
                  try {
                    await ApiService.addMark({
                      'user_id':   Session.userId,
                      'subject':   'General',
                      'exam_name': examCtrl.text.trim(),
                      'marks':     int.tryParse(marksCtrl.text) ?? 0,
                      'total':     int.tryParse(totalCtrl.text) ?? 100,
                    });
                    _loadMarks();
                  } catch (_) {}
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon,
      {TextInputType? type}) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.bgCardLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        style: const TextStyle(color: Colors.white, fontFamily: 'Poppins'),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontFamily: 'Poppins'),
          prefixIcon: Icon(icon, color: AppTheme.primary, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
      ),
    );
  }
}