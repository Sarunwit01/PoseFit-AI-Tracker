import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// 🦵 SquatDetector — ตรวจจับท่า Squat + นับจำนวนครั้ง + ตรวจฟอร์ม
class SquatDetector {
  int repCount = 0;
  bool isDown = false;
  double kneeAngle = 0.0;

  // 🎯 Form Feedback
  String formFeedback = '';   // ข้อความแนะนำฟอร์ม
  bool isFormGood = true;     // ฟอร์มถูกต้องหรือไม่
  double _torsoAngle = 0.0;  // มุมลำตัว (Shoulder-Hip เทียบแนวตั้ง)

  final FlutterTts _tts = FlutterTts();
  int _targetReps = 10;

  int get targetReps => _targetReps;
  set targetReps(int value) => _targetReps = value;

  Future<void> initTts() async {
    await _tts.setLanguage('th-TH');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
  }

  void stopTts() => _tts.stop();

  double calculateAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final radians = atan2(c.y - b.y, c.x - b.x) - atan2(a.y - b.y, a.x - b.x);
    double angle = (radians * 180 / pi).abs();
    if (angle > 180) angle = 360 - angle;
    return angle;
  }

  void detect(List<Pose> poses) {
    if (poses.isEmpty) return;

    final pose = poses.first;
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];

    if (leftHip == null || leftKnee == null || leftAnkle == null) return;

    final angle = calculateAngle(leftHip, leftKnee, leftAnkle);
    kneeAngle = angle;

    // 🎯 ตรวจฟอร์ม: มุมลำตัว (ไหล่-สะโพก เทียบแนวตั้ง)
    _checkForm(leftShoulder, leftHip, leftKnee);

    if (angle < 90) {
      isDown = true;
    } else if (angle > 150 && isDown) {
      repCount++;
      isDown = false;
      HapticFeedback.heavyImpact();
      _tts.speak('$repCount');
      if (repCount >= _targetReps) {
        _tts.speak('ครบเป้าหมายแล้ว');
      }
    }
  }

  /// 🎯 ตรวจฟอร์ม Squat
  void _checkForm(PoseLandmark? shoulder, PoseLandmark hip, PoseLandmark knee) {
    if (shoulder == null) {
      formFeedback = '';
      isFormGood = true;
      return;
    }

    // คำนวณมุมลำตัว: Shoulder → Hip เทียบกับแนวตั้ง
    final dx = (shoulder.x - hip.x).abs();
    final dy = (shoulder.y - hip.y).abs();
    _torsoAngle = atan2(dx, dy) * 180 / pi; // 0° = ตั้งตรง, 90° = นอน

    // ตรวจว่าเข่าเลยปลายเท้าหรือไม่ (Knee ไม่ควรอยู่หน้า Ankle มาก)
    if (_torsoAngle > 45) {
      formFeedback = '⚠️ หลังเอนไปข้างหน้ามาก';
      isFormGood = false;
    } else if (kneeAngle < 70) {
      formFeedback = '⚠️ ย่อลึกเกินไป ระวังเข่า';
      isFormGood = false;
    } else if (isDown && kneeAngle >= 70 && kneeAngle <= 100) {
      formFeedback = '✅ ฟอร์มดีมาก!';
      isFormGood = true;
    } else {
      formFeedback = '';
      isFormGood = true;
    }
  }

  void reset() {
    repCount = 0;
    isDown = false;
    kneeAngle = 0.0;
    formFeedback = '';
    isFormGood = true;
  }
}
