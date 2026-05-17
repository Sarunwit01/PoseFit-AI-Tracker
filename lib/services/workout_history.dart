import 'package:shared_preferences/shared_preferences.dart';
import '../models/workout_record.dart';

/// 📋 WorkoutHistory — บันทึก/โหลดประวัติการออกกำลังกายลง SharedPreferences
class WorkoutHistory {
  static const _key = 'workout_history';

  /// บันทึกผลลงเครื่อง
  static Future<void> save(WorkoutRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final records = await loadAll();
    records.insert(0, record); // ใหม่สุดอยู่บน
    await prefs.setString(_key, WorkoutRecord.encodeList(records));
  }

  /// โหลดประวัติทั้งหมด
  static Future<List<WorkoutRecord>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_key);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    return WorkoutRecord.decodeList(jsonStr);
  }

  /// ลบประวัติทั้งหมด
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
