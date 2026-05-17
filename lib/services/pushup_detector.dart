import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// 💪 PushupDetector — ตรวจจับท่า Push-up + ตรวจฟอร์ม
class PushupDetector {
  int repCount = 0;
  bool isDown = false;
  double elbowAngle = 0.0;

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

  void detect(List<Pose> poses) {
    if (poses.isEmpty) return;

    final pose = poses.first;
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final leftElbow = pose.landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final leftAnkle = pose.landmarks[PoseLandmarkType.leftAnkle];

    if (leftShoulder == null || leftElbow == null || leftWrist == null) return;

    final angle = calculateAngle(leftShoulder, leftElbow, leftWrist);
    elbowAngle = angle;

    // 🎯 ตรวจฟอร์ม: ลำตัวตรงหรือไม่ (Shoulder-Hip-Ankle)
    _checkForm(leftShoulder, leftHip, leftAnkle);

    if (angle < 90) {
      isDown = true;
    } else if (angle > 160 && isDown) {
      repCount++;
      isDown = false;
      HapticFeedback.heavyImpact();
      _tts.speak('$repCount');
      if (repCount >= _targetReps) {
        _tts.speak('ครบเป้าหมายแล้ว');
      }
    }
  }

  /// 🎯 ตรวจฟอร์ม Push-up: ลำตัวควรตรง (Shoulder-Hip-Ankle เป็นเส้นตรง)
  void _checkForm(PoseLandmark shoulder, PoseLandmark? hip, PoseLandmark? ankle) {
    if (hip == null || ankle == null) {
      formFeedback = '';
      isFormGood = true;
      return;
    }

    final bodyAngle = calculateAngle(shoulder, hip, ankle);

    if (bodyAngle < 150) {
      formFeedback = '⚠️ สะโพกยกสูงเกินไป';
      isFormGood = false;
    } else if (bodyAngle > 190) {
      formFeedback = '⚠️ สะโพกตกลงมาก';
      isFormGood = false;
    } else if (isDown && elbowAngle < 100) {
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
    elbowAngle = 0.0;
    formFeedback = '';
    isFormGood = true;
  }
}
