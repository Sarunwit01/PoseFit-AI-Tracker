import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/exercise_type.dart';
import '../models/workout_record.dart';
import '../services/workout_history.dart';
import 'workout_screen.dart';
import 'stats_screen.dart';
import 'settings_screen.dart';

/// 🏠 HomeScreen — Strava + iOS 26 Liquid Glass
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<WorkoutRecord> _history = [];
  late AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _loadHistory();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final records = await WorkoutHistory.loadAll();
    setState(() => _history = records);
  }

  int get _totalReps => _history.fold(0, (s, r) => s + r.reps);
  double get _totalCalories => _history.fold(0.0, (s, r) => s + r.reps * r.exerciseType.caloriesPerRep);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
        child: Stack(
          children: [
            // 🎨 Background gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A1025), Color(0xFF0A0A0F), Color(0xFF0D1117)],
                ),
              ),
            ),
            // 🔵 Ambient glow top-right
            Positioned(
              top: -80, right: -60,
              child: Container(
                width: 200, height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [const Color(0xFFFF6B35).withOpacity(0.15), Colors.transparent],
                  ),
                ),
              ),
            ),
            // 🔵 Ambient glow bottom-left
            Positioned(
              bottom: -60, left: -40,
              child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [const Color(0xFF00E5FF).withOpacity(0.08), Colors.transparent],
                  ),
                ),
              ),
            ),

            // 📱 Content
            SafeArea(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ═══ Header ═══
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) => const LinearGradient(
                                  colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)],
                                ).createShader(bounds),
                                child: const Text('PoseFit',
                                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
                              ),
                              const SizedBox(height: 2),
                              Text('AI Fitness Tracker',
                                style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.35), letterSpacing: 1.5, fontWeight: FontWeight.w500)),
                            ],
                          ),
                          Row(children: [
                            _GlassIconButton(icon: Icons.bar_chart_rounded, color: const Color(0xFFFF6B35),
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsScreen()));
                                _loadHistory();
                              }),
                            const SizedBox(width: 8),
                            _GlassIconButton(icon: Icons.settings_rounded, color: Colors.white54,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
                          ]),
                        ],
                      ),
                    ),
                  ),

                  // ═══ Quick Stats (Strava-style) ═══
                  if (_history.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                        child: _GlassCard(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _QuickStat(value: '${_history.length}', label: 'WORKOUTS', color: const Color(0xFFFF6B35)),
                              _divider(),
                              _QuickStat(value: '$_totalReps', label: 'TOTAL REPS', color: const Color(0xFF00E5FF)),
                              _divider(),
                              _QuickStat(value: '${_totalCalories.toStringAsFixed(0)}', label: 'KCAL', color: const Color(0xFFFF6B35)),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // ═══ Exercise Section ═══
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                      child: Text('เริ่มออกกำลังกาย',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.9))),
                    ),
                  ),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          final type = ExerciseType.values[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ExerciseCard(
                              type: type,
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutScreen(exerciseType: type)));
                                _loadHistory();
                              },
                            ),
                          );
                        },
                        childCount: ExerciseType.values.length,
                      ),
                    ),
                  ),

                  // ═══ History Section ═══
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('กิจกรรมล่าสุด',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.9))),
                          if (_history.isNotEmpty)
                            GestureDetector(
                              onTap: () async { await WorkoutHistory.clearAll(); _loadHistory(); },
                              child: Text('ล้าง', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.25))),
                            ),
                        ],
                      ),
                    ),
                  ),

                  if (_history.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: Text('ยังไม่มีกิจกรรม', style: TextStyle(color: Colors.white.withOpacity(0.15), fontSize: 14))),
                      ),
                    ),

                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _HistoryTile(record: _history[i]),
                        ),
                        childCount: _history.length,
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: Colors.white.withOpacity(0.08));
}

// ═══════════════════════════════════════
// 🔘 Glass Icon Button
// ═══════════════════════════════════════
class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _GlassIconButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// 📊 Quick Stat
// ═══════════════════════════════════════
class _QuickStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _QuickStat({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.3), letterSpacing: 1.2)),
      ],
    );
  }
}

// ═══════════════════════════════════════
// 🪟 Glass Card
// ═══════════════════════════════════════
class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _GlassCard({required this.child, this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 18)});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// 🃏 Exercise Card (Strava-style)
// ═══════════════════════════════════════
class _ExerciseCard extends StatefulWidget {
  final ExerciseType type;
  final VoidCallback onTap;
  const _ExerciseCard({required this.type, required this.onTap});

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white.withOpacity(0.07), Colors.white.withOpacity(0.03)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [const Color(0xFFFF6B35).withOpacity(0.2), const Color(0xFFFF6B35).withOpacity(0.05)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(child: Text(widget.type.emoji, style: const TextStyle(fontSize: 26))),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.type.label,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -0.2)),
                      const SizedBox(height: 3),
                      Text(widget.type.description,
                        style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.35))),
                    ],
                  )),
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B35).withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFF6B35), size: 16),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// 📋 History Tile (Strava Activity Feed)
// ═══════════════════════════════════════
class _HistoryTile extends StatelessWidget {
  final WorkoutRecord record;
  const _HistoryTile({required this.record});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: record.goalReached ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Text(record.exerciseType.emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('${record.reps}/${record.targetReps}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                    Text(' reps', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.35))),
                    const SizedBox(width: 6),
                    Text('(${record.setsLabel})', style: const TextStyle(fontSize: 11, color: Color(0xFF00E5FF))),
                    if (record.goalReached) ...[
                      const SizedBox(width: 4),
                      const Text('✅', style: TextStyle(fontSize: 12)),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text('${record.formattedDuration} · ${record.avgTimePerRep}s/rep',
                    style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.25))),
                ],
              )),
              Text(record.formattedDate, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.15))),
            ],
          ),
        ),
      ),
    );
  }
}
