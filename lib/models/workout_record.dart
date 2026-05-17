import 'dart:convert';
import 'exercise_type.dart';

/// 📋 WorkoutRecord — บันทึกผลการออกกำลังกาย 1 ครั้ง
class WorkoutRecord {
  final ExerciseType exerciseType;
  final int reps;
  final int targetReps;
  final int completedSets;
  final int targetSets;
  final int durationSeconds;
  final DateTime dateTime;

  WorkoutRecord({
    required this.exerciseType,
    required this.reps,
    required this.targetReps,
    this.completedSets = 1,
    this.targetSets = 1,
    required this.durationSeconds,
    required this.dateTime,
  });

  bool get goalReached => reps >= targetReps && completedSets >= targetSets;

  String get avgTimePerRep {
    if (reps == 0) return '-';
    return (durationSeconds / reps).toStringAsFixed(1);
  }

  String get formattedDuration {
    final m = (durationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (durationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get formattedDate {
    final d = dateTime;
    return '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String get setsLabel => '$completedSets/$targetSets เซ็ต';

  // JSON serialization
  Map<String, dynamic> toJson() => {
    'exerciseType': exerciseType.name,
    'reps': reps,
    'targetReps': targetReps,
    'completedSets': completedSets,
    'targetSets': targetSets,
    'durationSeconds': durationSeconds,
    'dateTime': dateTime.toIso8601String(),
  };

  factory WorkoutRecord.fromJson(Map<String, dynamic> json) => WorkoutRecord(
    exerciseType: ExerciseType.values.firstWhere((e) => e.name == json['exerciseType']),
    reps: json['reps'],
    targetReps: json['targetReps'],
    completedSets: json['completedSets'] ?? 1,
    targetSets: json['targetSets'] ?? 1,
    durationSeconds: json['durationSeconds'],
    dateTime: DateTime.parse(json['dateTime']),
  );

  static String encodeList(List<WorkoutRecord> records) =>
    jsonEncode(records.map((r) => r.toJson()).toList());

  static List<WorkoutRecord> decodeList(String jsonStr) =>
    (jsonDecode(jsonStr) as List).map((j) => WorkoutRecord.fromJson(j)).toList();
}
