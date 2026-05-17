import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// 🔄 SitupDetector — ตรวจจับท่า Sit-up + ตรวจฟอร์ม
/// ใช้มุม Shoulder → Hip → Knee (ลำตัวพับตัว)
class SitupDetector {
  int repCount = 0;
  bool isDown = false;
  double torsoAngle = 0.0;

  // 🎯 Form Feedback
  String formFeedback = '';
  bool isFormGood = true;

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

  /// 🔄 ตรวจจับท่า Sit-up จาก Shoulder → Hip → Knee
  void detect(List<Pose> poses) {
    if (poses.isEmpty) return;

    final pose = poses.first;
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee = pose.landmarks[PoseLandmarkType.leftKnee];

    if (leftShoulder == null || leftHip == null || leftKnee == null) return;

    final angle = calculateAngle(leftShoulder, leftHip, leftKnee);
    torsoAngle = angle;

    // ตรวจฟอร์ม
    _checkForm(angle);

    // นอนราบ (มุมกว้าง) → ลุกขึ้น (มุมแคบ)
    if (angle < 70) {
      // ลุกขึ้นมาแล้ว
      if (isDown) {
        repCount++;
        isDown = false;
        HapticFeedback.heavyImpact();
        _tts.speak('$repCount');
        if (repCount >= _targetReps) {
          _tts.speak('ครบเป้าหมายแล้ว');
        }
      }
    } else if (angle > 140) {
      // นอนลงแล้ว (พร้อมนับรอบใหม่)
      isDown = true;
    }
  }

  /// 🎯 ตรวจฟอร์ม Sit-up
  void _checkForm(double angle) {
    if (isDown && angle > 140) {
      formFeedback = '✅ พร้อมลุก!';
      isFormGood = true;
    } else if (angle < 40) {
      formFeedback = '⚠️ พับตัวมากเกินไป';
      isFormGood = false;
    } else if (!isDown && angle >= 50 && angle <= 80) {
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
    torsoAngle = 0.0;
    formFeedback = '';
    isFormGood = true;
  }
}
