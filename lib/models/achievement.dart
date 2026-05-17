import '../models/workout_record.dart';

/// 🏅 Achievement — ระบบเหรียญรางวัล
class Achievement {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final bool Function(List<WorkoutRecord> records) check;

  const Achievement({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
    required this.check,
  });

  static List<Achievement> all = [
    Achievement(
      id: 'first_workout',
      emoji: '🌟',
      title: 'เริ่มต้นดี',
      description: 'ออกกำลังกายครั้งแรก',
      check: (r) => r.isNotEmpty,
    ),
    Achievement(
      id: 'five_workouts',
      emoji: '🔥',
      title: 'ติดนิสัย',
      description: 'ออกกำลังกาย 5 ครั้ง',
      check: (r) => r.length >= 5,
    ),
    Achievement(
      id: 'ten_workouts',
      emoji: '💪',
      title: 'นักกีฬาตัวจริง',
      description: 'ออกกำลังกาย 10 ครั้ง',
      check: (r) => r.length >= 10,
    ),
    Achievement(
      id: 'fifty_reps',
      emoji: '🎯',
      title: 'ครึ่งร้อย',
      description: 'ทำรวม 50 ครั้ง',
      check: (r) => r.fold<int>(0, (s, rec) => s + rec.reps) >= 50,
    ),
    Achievement(
      id: 'hundred_reps',
      emoji: '💯',
      title: 'ร้อยครั้ง!',
      description: 'ทำรวม 100 ครั้ง',
      check: (r) => r.fold<int>(0, (s, rec) => s + rec.reps) >= 100,
    ),
    Achievement(
      id: 'three_hundred_reps',
      emoji: '🏆',
      title: 'สามร้อย',
      description: 'ทำรวม 300 ครั้ง',
      check: (r) => r.fold<int>(0, (s, rec) => s + rec.reps) >= 300,
    ),
    Achievement(
      id: 'goal_master',
      emoji: '🥇',
      title: 'ครบเป้าทุกครั้ง',
      description: 'ครบเป้าหมาย 5 ครั้ง',
      check: (r) => r.where((rec) => rec.goalReached).length >= 5,
    ),
    Achievement(
      id: 'all_exercises',
      emoji: '🌈',
      title: 'ครบทุกท่า',
      description: 'ลองออกกำลังกายครบทุกท่า',
      check: (r) {
        final types = r.map((rec) => rec.exerciseType).toSet();
        return types.length >= 3;
      },
    ),
  ];
}
