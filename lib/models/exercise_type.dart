/// ประเภทท่าออกกำลังกายที่รองรับ
enum ExerciseType {
  squat,
  pushup,
  situp,
}

extension ExerciseTypeExtension on ExerciseType {
  String get label {
    switch (this) {
      case ExerciseType.squat:
        return 'Squat';
      case ExerciseType.pushup:
        return 'Push-up';
      case ExerciseType.situp:
        return 'Sit-up';
    }
  }

  String get emoji {
    switch (this) {
      case ExerciseType.squat:
        return '🏋️';
      case ExerciseType.pushup:
        return '💪';
      case ExerciseType.situp:
        return '🔄';
    }
  }

  String get description {
    switch (this) {
      case ExerciseType.squat:
        return 'ฝึกขา — วัดมุมเข่าซ้าย';
      case ExerciseType.pushup:
        return 'ฝึกอก/แขน — วัดมุมข้อศอกซ้าย';
      case ExerciseType.situp:
        return 'ฝึกหน้าท้อง — วัดมุมลำตัว';
    }
  }

  /// 🔥 แคลอรี่ต่อครั้ง (kcal โดยประมาณ)
  double get caloriesPerRep {
    switch (this) {
      case ExerciseType.squat:
        return 0.32;
      case ExerciseType.pushup:
        return 0.29;
      case ExerciseType.situp:
        return 0.25;
    }
  }
}
