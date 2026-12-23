import 'package:flutter/material.dart';
import 'api_service.dart';
import 'session.dart';
import 'dart:async';
import 'dart:math' as math;
import 'app_theme.dart';

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

enum PomodoroPhase { focus, shortBreak, longBreak }

class _PomodoroScreenState extends State<PomodoroScreen>
    with TickerProviderStateMixin {
  PomodoroPhase _phase = PomodoroPhase.focus;
  bool _isRunning = false;
  int _secondsLeft = 25 * 60;
  int _completedPomodoros = 0;
  Timer? _timer;
  late AnimationController _pulseController;
  late AnimationController _progressController;
  late Animation<double> _pulseAnim;

  final Map<PomodoroPhase, int> _durations = {
    PomodoroPhase.focus: 25 * 60,
    PomodoroPhase.shortBreak: 5 * 60,
    PomodoroPhase.longBreak: 15 * 60,
  };

  final Map<PomodoroPhase, String> _labels = {
    PomodoroPhase.focus: 'Focus Time',
    PomodoroPhase.shortBreak: 'Short Break',
    PomodoroPhase.longBreak: 'Long Break',
  };

  final Map<PomodoroPhase, List<Color>> _gradients = {
    PomodoroPhase.focus: [Color(0xFF6C63FF), Color(0xFF9B59B6)],
    PomodoroPhase.shortBreak: [Color(0xFF43E97B), Color(0xFF38F9D7)],
    PomodoroPhase.longBreak: [Color(0xFF38BDF8), Color(0xFF6C63FF)],
  };

  String _currentTask = 'Study Session';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _progressController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  double get _progress {
    final total = _durations[_phase]!;
    return (_secondsLeft / total);
  }

  void _toggleTimer() {
    setState(() => _isRunning = !_isRunning);
    if (_isRunning) {
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_secondsLeft > 0) {
          setState(() => _secondsLeft--);
        } else {
          _timer?.cancel();
          setState(() {
            _isRunning = false;
            if (_phase == PomodoroPhase.focus) _completedPomodoros++;
            _nextPhase();
          });
        }
      });
    } else {
      _timer?.cancel();
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _secondsLeft = _durations[_phase]!;
    });
  }

  void _switchPhase(PomodoroPhase phase) {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _phase = phase;
      _secondsLeft = _durations[phase]!;
    });
  }

  void _nextPhase() {
    if (_phase == PomodoroPhase.focus) {
      if (_completedPomodoros % 4 == 0 && _completedPomodoros > 0) {
        _switchPhase(PomodoroPhase.longBreak);
      } else {
        _switchPhase(PomodoroPhase.shortBreak);
      }
    } else {
      _switchPhase(PomodoroPhase.focus);
    }
  }

  String get _formattedTime {
    final mins = _secondsLeft ~/ 60;
    final secs = _secondsLeft % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final gradient = _gradients[_phase]!;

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
          'Pomodoro Timer',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🔥', style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 4),
                Text(
                  '$_completedPomodoros',
                  style: TextStyle(
                    color: AppTheme.warning,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),

          // Phase selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: Row(
                children: PomodoroPhase.values.map((phase) {
                  final selected = _phase == phase;
                  final g = _gradients[phase]!;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _switchPhase(phase),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? LinearGradient(colors: g)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: g.first.withOpacity(0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          children: [
                            Text(
                              phase == PomodoroPhase.focus
                                  ? '🎯'
                                  : phase == PomodoroPhase.shortBreak
                                      ? '☕'
                                      : '🌙',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              phase == PomodoroPhase.focus
                                  ? 'Focus'
                                  : phase == PomodoroPhase.shortBreak
                                      ? 'Short'
                                      : 'Long',
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : AppTheme.textMuted,
                                fontSize: 11,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Current task
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: _showTaskPicker,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.task_alt_rounded,
                        color: gradient.first, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      _currentTask,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.edit_outlined,
                        color: AppTheme.textMuted, size: 16),
                  ],
                ),
              ),
            ),
          ),

          // Main timer area
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Phase label
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      _labels[_phase]!,
                      key: ValueKey(_phase),
                      style: TextStyle(
                        color: gradient.first,
                        fontSize: 16,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Timer ring
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _isRunning ? _pulseAnim.value : 1.0,
                        child: SizedBox(
                          width: 240,
                          height: 240,
                          child: CustomPaint(
                            painter: _TimerRingPainter(
                              progress: _progress,
                              colors: gradient,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _formattedTime,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 52,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'Poppins',
                                      letterSpacing: -2,
                                    ),
                                  ),
                                  Text(
                                    _isRunning ? 'Running...' : 'Paused',
                                    style: TextStyle(
                                      color: _isRunning
                                          ? gradient.first
                                          : AppTheme.textMuted,
                                      fontSize: 13,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 40),

                  // Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Reset
                      GestureDetector(
                        onTap: _resetTimer,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppTheme.bgCard,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.07),
                            ),
                          ),
                          child: Icon(
                            Icons.replay_rounded,
                            color: AppTheme.textSecondary,
                            size: 24,
                          ),
                        ),
                      ),

                      const SizedBox(width: 24),

                      // Play/Pause
                      GestureDetector(
                        onTap: _toggleTimer,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: gradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: gradient.first.withOpacity(0.5),
                                blurRadius: 24,
                                spreadRadius: 4,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(
                            _isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),

                      const SizedBox(width: 24),

                      // Skip
                      GestureDetector(
                        onTap: _nextPhase,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppTheme.bgCard,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.07),
                            ),
                          ),
                          child: Icon(
                            Icons.skip_next_rounded,
                            color: AppTheme.textSecondary,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Session dots
          Padding(
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              children: [
                Text(
                  'Session Progress',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final completed = i < (_completedPomodoros % 4) ||
                        (_completedPomodoros % 4 == 0 &&
                            _completedPomodoros > 0 &&
                            i < 4);
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: completed ? 28 : 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        gradient: completed
                            ? LinearGradient(colors: gradient)
                            : null,
                        color: completed ? null : AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(7),
                        border: completed
                            ? null
                            : Border.all(
                                color: Colors.white.withOpacity(0.1),
                              ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTaskPicker() {
    final ctrl = TextEditingController(text: _currentTask);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgCardLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Current Task',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Container(
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: ctrl,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontFamily: 'Poppins',
            ),
            decoration: InputDecoration(
              hintText: 'What are you studying?',
              hintStyle:
                  TextStyle(color: AppTheme.textMuted, fontFamily: 'Poppins'),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontFamily: 'Poppins',
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _currentTask = ctrl.text.isEmpty
                  ? 'Study Session'
                  : ctrl.text);
              Navigator.pop(ctx);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: AppGradients.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  _TimerRingPainter({required this.progress, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    // Background ring
    final bgPaint = Paint()
      ..color = AppTheme.bgCard
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress ring
    final fgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [...colors, colors.first],
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );

    // Glow dots at end of progress
    if (progress > 0.02) {
      final angle = -math.pi / 2 + 2 * math.pi * progress;
      final dotX = center.dx + radius * math.cos(angle);
      final dotY = center.dy + radius * math.sin(angle);
      final glowPaint = Paint()
        ..color = colors.first
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(Offset(dotX, dotY), 8, glowPaint);
      canvas.drawCircle(
          Offset(dotX, dotY),
          6,
          Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_TimerRingPainter old) => old.progress != progress;
}
