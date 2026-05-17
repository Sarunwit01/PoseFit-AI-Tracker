import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/app_settings.dart';

/// ⚙️ SettingsScreen — iOS 26 Glass Style
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _ttsEnabled = true;
  bool _hapticEnabled = true;
  int _restDuration = 15;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _ttsEnabled = await AppSettings.getTtsEnabled();
    _hapticEnabled = await AppSettings.getHapticEnabled();
    _restDuration = await AppSettings.getRestDuration();
    setState(() {});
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
                      child: const Text('ตั้งค่า', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ]),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      const SizedBox(height: 8),
                      _sectionTitle('เสียงและการสั่น'),
                      const SizedBox(height: 10),
                      _GlassSwitch(
                        icon: Icons.record_voice_over_rounded,
                        title: 'เสียงพูด (TTS)',
                        subtitle: 'อ่านจำนวนครั้งเมื่อนับ rep สำเร็จ',
                        value: _ttsEnabled,
                        onChanged: (v) { setState(() => _ttsEnabled = v); AppSettings.setTtsEnabled(v); },
                      ),
                      const SizedBox(height: 8),
                      _GlassSwitch(
                        icon: Icons.vibration_rounded,
                        title: 'สั่น (Haptic)',
                        subtitle: 'สั่นเมื่อนับ rep สำเร็จ',
                        value: _hapticEnabled,
                        onChanged: (v) { setState(() => _hapticEnabled = v); AppSettings.setHapticEnabled(v); },
                      ),
                      const SizedBox(height: 24),
                      _sectionTitle('เวลาพักระหว่างเซ็ต'),
                      const SizedBox(height: 12),
                      Row(
                        children: [10, 15, 20, 30].map((sec) {
                          final selected = _restDuration == sec;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: GestureDetector(
                                onTap: () { setState(() => _restDuration = sec); AppSettings.setRestDuration(sec); },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      height: 52,
                                      decoration: BoxDecoration(
                                        gradient: selected
                                          ? const LinearGradient(colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)])
                                          : null,
                                        color: selected ? null : Colors.white.withOpacity(0.04),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: selected ? Colors.transparent : Colors.white.withOpacity(0.06)),
                                      ),
                                      child: Center(child: Text('${sec}s',
                                        style: TextStyle(
                                          fontSize: 15, fontWeight: FontWeight.w700,
                                          color: selected ? Colors.white : Colors.white.withOpacity(0.35)))),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 32),
                      _sectionTitle('เกี่ยวกับ'),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.white.withOpacity(0.06)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ShaderMask(
                                  shaderCallback: (bounds) => const LinearGradient(
                                    colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]).createShader(bounds),
                                  child: const Text('PoseFit', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                                ),
                                const SizedBox(height: 4),
                                Text('AI Fitness Tracker v1.0', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3))),
                                const SizedBox(height: 8),
                                Text('ใช้ ML Kit Pose Detection ตรวจจับท่าทาง\nนับ rep, ตรวจฟอร์ม, บันทึกประวัติ',
                                  style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.2))),
                              ],
                            ),
                          ),
                        ),
                      ),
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
    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.6), letterSpacing: 0.5));
}

class _GlassSwitch extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _GlassSwitch({required this.icon, required this.title, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B35).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: const Color(0xFFFF6B35), size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                  Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.25))),
                ],
              )),
              Switch(
                value: value,
                onChanged: onChanged,
                activeColor: const Color(0xFFFF6B35),
                inactiveThumbColor: Colors.white24,
                inactiveTrackColor: Colors.white.withOpacity(0.06),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
