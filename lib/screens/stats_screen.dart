import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/exercise_type.dart';
import '../models/workout_record.dart';
import '../models/achievement.dart';
import '../services/workout_history.dart';

/// 📊 StatsScreen — Strava + iOS 26
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<WorkoutRecord> _records = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await WorkoutHistory.loadAll();
    setState(() => _records = records);
  }

  int get _totalReps => _records.fold(0, (sum, r) => sum + r.reps);
  int get _totalSeconds => _records.fold(0, (sum, r) => sum + r.durationSeconds);
  double get _totalCalories => _records.fold(0.0, (sum, r) => sum + r.reps * r.exerciseType.caloriesPerRep);
  int get _goalReachedCount => _records.where((r) => r.goalReached).length;

  int _repsFor(ExerciseType type) => _records.where((r) => r.exerciseType == type).fold(0, (s, r) => s + r.reps);
  int _countFor(ExerciseType type) => _records.where((r) => r.exerciseType == type).length;

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    if (seconds < 3600) return '${seconds ~/ 60}m ${seconds % 60}s';
    return '${seconds ~/ 3600}h ${(seconds % 3600) ~/ 60}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF1A1025), Color(0xFF0A0A0F), Color(0xFF0D1117)],
              ),
            ),
          ),
          // Glow
          Positioned(top: -60, right: -40,
            child: Container(width: 180, height: 180,
              decoration: BoxDecoration(shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFFFF6B35).withOpacity(0.12), Colors.transparent])))),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(children: [
                    IconButton(onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20)),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]).createShader(bounds),
                      child: const Text('สถิติรวม', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ]),
                ),
                Expanded(
                  child: _records.isEmpty
                    ? Center(child: Text('ยังไม่มีข้อมูล\nลองออกกำลังกายสักครั้ง!',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.15), fontSize: 16)))
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          // Stats grid
                          Row(children: [
                            _GlassStatCard(icon: '🏋️', label: 'WORKOUTS', value: '${_records.length}', color: const Color(0xFFFF6B35)),
                            const SizedBox(width: 10),
                            _GlassStatCard(icon: '🏆', label: 'GOALS', value: '$_goalReachedCount', color: const Color(0xFF00E5FF)),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            _GlassStatCard(icon: '🔥', label: 'KCAL', value: _totalCalories.toStringAsFixed(0), color: Colors.orangeAccent),
                            const SizedBox(width: 10),
                            _GlassStatCard(icon: '⏱️', label: 'TIME', value: _formatDuration(_totalSeconds), color: Colors.greenAccent),
                          ]),

                          const SizedBox(height: 28),
                          _sectionTitle('แยกตามท่า'),
                          const SizedBox(height: 12),
                          ...ExerciseType.values.map((type) {
                            final count = _countFor(type);
                            final reps = _repsFor(type);
                            if (count == 0) return const SizedBox.shrink();
                            return _ExerciseTile(type: type, count: count, reps: reps);
                          }),

                          const SizedBox(height: 28),
                          _sectionTitle('จำนวนครั้งรวม'),
                          const SizedBox(height: 12),
                          ...ExerciseType.values.map((type) {
                            final reps = _repsFor(type);
                            final max = _totalReps > 0 ? _totalReps : 1;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Text('${type.emoji} ${type.label}', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.5))),
                                    const Spacer(),
                                    Text('$reps', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
                                  ]),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: LinearProgressIndicator(
                                      value: reps / max, minHeight: 8,
                                      backgroundColor: Colors.white.withOpacity(0.05),
                                      valueColor: const AlwaysStoppedAnimation(Color(0xFFFF6B35)),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                          const SizedBox(height: 28),
                          _sectionTitle('🏅 เหรียญรางวัล'),
                          const SizedBox(height: 12),
                          Wrap(spacing: 10, runSpacing: 10,
                            children: Achievement.all.map((a) {
                              final unlocked = a.check(_records);
                              return _AchievementBadge(achievement: a, unlocked: unlocked);
                            }).toList()),
                          const SizedBox(height: 32),
                        ],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(text,
    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.8)));
}

// ═══════════════════════════════════════
class _GlassStatCard extends StatelessWidget {
  final String icon, label, value;
  final Color color;
  const _GlassStatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.15)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 8),
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5)),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.25), letterSpacing: 1)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final ExerciseType type;
  final int count, reps;
  const _ExerciseTile({required this.type, required this.count, required this.reps});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(children: [
              Text(type.emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(type.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                Text('$count workouts · $reps reps · ${(reps * type.caloriesPerRep).toStringAsFixed(1)} kcal',
                  style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.3))),
              ])),
            ]),
          ),
        ),
      ),
    );
  }
}

class _AchievementBadge extends StatelessWidget {
  final Achievement achievement;
  final bool unlocked;
  const _AchievementBadge({required this.achievement, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: (MediaQuery.of(context).size.width - 60) / 2,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(unlocked ? 0.06 : 0.02),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: unlocked ? const Color(0xFFFF6B35).withOpacity(0.3) : Colors.white.withOpacity(0.04)),
          ),
          child: Row(children: [
            Text(unlocked ? achievement.emoji : '🔒',
              style: TextStyle(fontSize: 22, color: unlocked ? null : Colors.white.withOpacity(0.15))),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(achievement.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                color: unlocked ? Colors.white : Colors.white.withOpacity(0.15))),
              Text(achievement.description, style: TextStyle(fontSize: 9,
                color: unlocked ? Colors.white.withOpacity(0.4) : Colors.white.withOpacity(0.08))),
            ])),
          ]),
        ),
      ),
    );
  }
}
