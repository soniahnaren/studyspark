import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'app_theme.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  String _searchQuery = '';
  String _filterSubject = 'All';
  bool _isGrid = true;
  final TextEditingController _searchController = TextEditingController();

  // Notes loaded from API into _apiNotes

  List<String> get _subjects => [
    'All',
    ..._apiNotes.map((n) => n['subject']).toSet().toList()
  ];

  List<Map<String, dynamic>> get _filteredNotes {
    return _apiNotes.where((n) {
      final matchSearch = _searchQuery.isEmpty ||
          n['title'].toLowerCase().contains(_searchQuery.toLowerCase()) ||
          n['content'].toLowerCase().contains(_searchQuery.toLowerCase());
      final matchSubject =
          _filterSubject == 'All' || n['subject'] == _filterSubject;
      return matchSearch && matchSubject;
    }).toList()
      ..sort((a, b) {
        final aPinned = (a['is_pinned'] ?? false) as bool;
        final bPinned = (b['is_pinned'] ?? false) as bool;
        if (aPinned && !bPinned) return -1;
        if (!aPinned && bPinned) return 1;
        return (b['created_at'] ?? '').compareTo(a['created_at'] ?? '');
      });
  }

  List<Map<String, dynamic>> _apiNotes = [];
  bool _loadingNotes = false;

  Future<void> _loadNotes() async {
    setState(() => _loadingNotes = true);
    try {
      final res = await ApiService.getNotes(Session.userId,
          search: _searchController.text.isEmpty ? null : _searchController.text);
      if (res is List && mounted) {
        setState(() => _apiNotes = List<Map<String, dynamic>>.from(res));
      }
    } catch (_) {} finally { if (mounted) setState(() => _loadingNotes = false); }
  }

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showAddNoteSheet({Map<String, dynamic>? existingNote}) async {
    final titleCtrl =
    TextEditingController(text: existingNote?['title'] ?? '');
    final contentCtrl =
    TextEditingController(text: existingNote?['content'] ?? '');
    String subject = existingNote?['subject'] ?? 'General';
    int colorIndex = existingNote != null
        ? AppTheme.subjectColors.indexWhere((col) => '#FF${col.value.toRadixString(16).substring(2).toUpperCase()}' == (existingNote['color'] ?? ''))
        : 0;
    if (colorIndex < 0) colorIndex = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: AppTheme.bgCardLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        AppGradients.warmGradient.createShader(b),
                    child: Text(
                      existingNote == null ? 'New Note' : 'Edit Note',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Color dot picker
                  ...AppTheme.subjectColors.take(6).toList().asMap().entries.map((e) {
                    return GestureDetector(
                      onTap: () => setSheet(() => colorIndex = e.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: colorIndex == e.key ? 28 : 22,
                        height: colorIndex == e.key ? 28 : 22,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: BoxDecoration(
                          color: e.value,
                          shape: BoxShape.circle,
                          border: colorIndex == e.key
                              ? Border.all(color: Colors.white, width: 2)
                              : null,
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),

              // Subject selector
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _subjects.skip(1).map((s) {
                    return GestureDetector(
                      onTap: () => setSheet(() => subject = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: subject == s
                              ? AppGradients.warmGradient
                              : null,
                          color: subject == s ? null : AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          s,
                          style: TextStyle(
                            color: subject == s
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
              ),

              const SizedBox(height: 16),

              // Title field
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: TextField(
                  controller: titleCtrl,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Note title...',
                    hintStyle: TextStyle(
                      color: AppTheme.textMuted,
                      fontFamily: 'Poppins',
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Content field
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.07)),
                  ),
                  child: TextField(
                    controller: contentCtrl,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      height: 1.6,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Start writing your notes...',
                      hintStyle: TextStyle(
                        color: AppTheme.textMuted,
                        fontFamily: 'Poppins',
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              GradientButton(
                text: existingNote == null ? 'Save Note' : 'Update Note',
                onPressed: () async {
                  if (titleCtrl.text.isNotEmpty) {
                    final colorHex = '#\${AppTheme.subjectColors[colorIndex].value.toRadixString(16).substring(2).toUpperCase()}';
                    try {
                      if (existingNote != null) {
                        await ApiService.updateNote(existingNote['id'], {
                          'title': titleCtrl.text, 'content': contentCtrl.text,
                          'subject': subject, 'color': colorHex,
                        });
                      } else {
                        await ApiService.addNote({
                          'user_id': Session.userId, 'title': titleCtrl.text,
                          'content': contentCtrl.text, 'subject': subject,
                          'color': colorHex,
                        });
                      }
                      _loadNotes();
                    } catch (_) {}
                    Navigator.pop(ctx);
                  }
                },
                gradient: AppGradients.warmGradient,
                icon: Icons.save_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotes;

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
          'My Notes',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: () => setState(() => _isGrid = !_isGrid),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _isGrid
                    ? Icons.view_list_rounded
                    : Icons.grid_view_rounded,
                color: AppTheme.textSecondary,
                size: 20,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _showAddNoteSheet(),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppGradients.warmGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontFamily: 'Poppins',
                ),
                decoration: InputDecoration(
                  hintText: 'Search notes...',
                  hintStyle: TextStyle(
                    color: AppTheme.textMuted,
                    fontFamily: 'Poppins',
                  ),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: AppTheme.textMuted, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Icon(Icons.close_rounded,
                        color: AppTheme.textMuted, size: 18),
                  )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Subject filter
          SizedBox(
            height: 42,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _subjects.length,
              itemBuilder: (ctx, i) {
                final sub = _subjects[i];
                final isSelected = _filterSubject == sub;
                return GestureDetector(
                  onTap: () => setState(() => _filterSubject = sub),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? AppGradients.warmGradient
                          : null,
                      color: isSelected ? null : AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.white.withOpacity(0.07),
                      ),
                    ),
                    child: Text(
                      sub,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppTheme.textSecondary,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // Notes count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  '${filtered.length} notes',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 13,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Notes grid / list
          Expanded(
            child: filtered.isEmpty
                ? _buildEmpty()
                : _isGrid
                ? GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.85,
              ),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) =>
                  _buildNoteCard(filtered[i]),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Dismissible(
                  key: Key(filtered[i]['id']?.toString() ?? i.toString()),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppTheme.danger, size: 26),
                  ),
                  onDismissed: (_) async {
                    final note = filtered[i];
                    setState(() => _apiNotes.remove(note));
                    try { await ApiService.deleteNote(note['id']); }
                    catch (_) { _loadNotes(); }
                  },
                  child: _buildNoteListItem(filtered[i]),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddNoteSheet(),
        backgroundColor: const Color(0xFFFFB347),
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }

  Widget _buildNoteCard(Map<String, dynamic> note) {
    return GestureDetector(
      onTap: () => _showAddNoteSheet(existingNote: note),
      onLongPress: () async {
        try { await ApiService.togglePin(note['id']); _loadNotes(); } catch (_) {}
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _colorFromHex(note['color'] ?? '#6C63FF').withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _colorFromHex(note['color'] ?? '#6C63FF').withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _colorFromHex(note['color'] ?? '#6C63FF').withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    note['subject'],
                    style: TextStyle(
                      color: _colorFromHex(note['color'] ?? '#6C63FF'),
                      fontSize: 9,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                if ((note['is_pinned'] ?? false) as bool)
                  Icon(Icons.push_pin_rounded,
                      size: 14, color: _colorFromHex(note['color'] ?? '#6C63FF')),
                GestureDetector(
                  onTap: () async {
                    setState(() => _apiNotes.remove(note));
                    try { await ApiService.deleteNote(note['id']); }
                    catch (_) { _loadNotes(); }
                  },
                  child: const Icon(Icons.delete_outline_rounded,
                      size: 16, color: AppTheme.danger),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              note['title'],
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                note['content'],
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  fontFamily: 'Poppins',
                  height: 1.5,
                ),
                overflow: TextOverflow.fade,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _timeAgo(note['created_at'] ?? ''),
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 10,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteListItem(Map<String, dynamic> note) {
    return GestureDetector(
      onTap: () => _showAddNoteSheet(existingNote: note),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _colorFromHex(note['color'] ?? '#6C63FF').withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 50,
              decoration: BoxDecoration(
                color: _colorFromHex(note['color'] ?? '#6C63FF'),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note['title'],
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note['content'],
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontFamily: 'Poppins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _timeAgo(note['created_at'] ?? ''),
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10,
                    fontFamily: 'Poppins',
                  ),
                ),
                if ((note['is_pinned'] ?? false) as bool) ...[
                  const SizedBox(height: 4),
                  Icon(Icons.push_pin_rounded,
                      size: 14, color: _colorFromHex(note['color'] ?? '#6C63FF')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📝', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          Text(
            'No notes yet',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
            ),
          ),
          Text(
            'Tap + to add your first note',
            style: TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
          ),
        ],
      ),
    );
  }

  String _timeAgo(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return dateStr;
    }
  }

  Color _colorFromHex(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }
}