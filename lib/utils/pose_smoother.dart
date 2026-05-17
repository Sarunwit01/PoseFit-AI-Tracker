import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// 🎯 PoseSmoother — ลด jitter ของ landmarks ด้วย temporal smoothing (Lerp)
class PoseSmoother {
  Map<PoseLandmarkType, Offset> _prevLandmarks = {};
  Map<PoseLandmarkType, Offset> smoothedLandmarks = {};

  /// smoothFactor: 0 = ใช้ค่าเก่าทั้งหมด (นิ่งมาก), 1 = ใช้ค่าใหม่ทั้งหมด (ไม่ smooth)
  final double smoothFactor;

  /// confidenceThreshold: ข้ามจุดที่ ML Kit ไม่มั่นใจ
  final double confidenceThreshold;

  PoseSmoother({this.smoothFactor = 0.4, this.confidenceThreshold = 0.5});

  /// อัปเดต landmarks ด้วย smoothing
  void update(List<Pose> poses) {
    if (poses.isEmpty) return;
    final pose = poses.first;
    final Map<PoseLandmarkType, Offset> newSmoothed = {};

    for (final entry in pose.landmarks.entries) {
      final type = entry.key;
      final lm = entry.value;

      if (lm.likelihood < confidenceThreshold) continue;

      final rawOffset = Offset(lm.x, lm.y);

      if (_prevLandmarks.containsKey(type)) {
        final prev = _prevLandmarks[type]!;
        final smoothedX = prev.dx + (rawOffset.dx - prev.dx) * smoothFactor;
        final smoothedY = prev.dy + (rawOffset.dy - prev.dy) * smoothFactor;
        newSmoothed[type] = Offset(smoothedX, smoothedY);
      } else {
        newSmoothed[type] = rawOffset;
      }
    }

    _prevLandmarks = newSmoothed;
    smoothedLandmarks = newSmoothed;
  }

  /// รีเซ็ต smoothing state
  void reset() {
    _prevLandmarks = {};
    smoothedLandmarks = {};
  }
}
