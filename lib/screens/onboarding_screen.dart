import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/app_settings.dart';

/// 🎉 OnboardingScreen — iOS 26 Glass Style
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingData> _pages = const [
    _OnboardingData(emoji: '🤖', title: 'AI จับท่าทาง',
      description: 'ใช้ ML Kit ตรวจจับโครงกระดูกแบบ real-time\nแม่นยำ ไม่ต้องใช้อุปกรณ์เสริม',
      gradientColors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]),
    _OnboardingData(emoji: '🏋️', title: '3 ท่าออกกำลังกาย',
      description: 'Squat · Push-up · Sit-up\nนับจำนวนครั้ง + ตรวจฟอร์มอัตโนมัติ',
      gradientColors: [Color(0xFF00E5FF), Color(0xFF00B8D4)]),
    _OnboardingData(emoji: '📊', title: 'บันทึก & วิเคราะห์',
      description: 'เก็บประวัติ · ตั้งเป้า · ระบบเซ็ต\nสถิติรวม · เหรียญรางวัล',
      gradientColors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]),
  ];

  void _finish() {
    AppSettings.setOnboardingDone();
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A1025), Color(0xFF0A0A0F), Color(0xFF0D1117)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16, top: 8),
                    child: GestureDetector(
                      onTap: _finish,
                      child: Text('ข้าม', style: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 14)),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (ctx, i) {
                      final page = _pages[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 44),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(36),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                                child: Container(
                                  width: 120, height: 120,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [page.gradientColors[0].withOpacity(0.2), page.gradientColors[1].withOpacity(0.05)],
                                    ),
                                    borderRadius: BorderRadius.circular(36),
                                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                                  ),
                                  child: Center(child: Text(page.emoji, style: const TextStyle(fontSize: 52))),
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),
                            ShaderMask(
                              shaderCallback: (bounds) => LinearGradient(colors: page.gradientColors).createShader(bounds),
                              child: Text(page.title,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                            ),
                            const SizedBox(height: 16),
                            Text(page.description,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15, color: Colors.white.withOpacity(0.4), height: 1.7)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                // Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (i) {
                    final active = i == _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        gradient: active ? const LinearGradient(colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]) : null,
                        color: active ? null : Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 44),
                  child: SizedBox(
                    width: double.infinity, height: 54,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFF6B35), Color(0xFFFF8F65)]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ElevatedButton(
                          onPressed: _currentPage < _pages.length - 1
                            ? () => _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut)
                            : _finish,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text(
                            _currentPage < _pages.length - 1 ? 'ถัดไป' : 'เริ่มใช้งาน 💪',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingData {
  final String emoji;
  final String title;
  final String description;
  final List<Color> gradientColors;
  const _OnboardingData({required this.emoji, required this.title, required this.description, required this.gradientColors});
}
