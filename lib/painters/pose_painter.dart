import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../models/exercise_type.dart';

/// 📍 PosePainter — โครงกระดูก + Dynamic Highlight ตามท่า
class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final Map<PoseLandmarkType, Offset> smoothedLandmarks;
  final ExerciseType exerciseType; // 🆕 ท่าที่กำลังเล่น

  PosePainter(this.poses, this.imageSize, this.smoothedLandmarks, this.exerciseType);

  static const List<List<PoseLandmarkType>> _bodyConnections = [
    [PoseLandmarkType.leftEar, PoseLandmarkType.leftEye],
    [PoseLandmarkType.leftEye, PoseLandmarkType.nose],
    [PoseLandmarkType.nose, PoseLandmarkType.rightEye],
    [PoseLandmarkType.rightEye, PoseLandmarkType.rightEar],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  /// 🆕 จุดที่ต้อง highlight ตามท่า
  Set<PoseLandmarkType> get _highlightLandmarks {
    switch (exerciseType) {
      case ExerciseType.squat:
        return {PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle};
      case ExerciseType.pushup:
        return {PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist};
      case ExerciseType.situp:
        return {PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee};
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize == Size.zero || smoothedLandmarks.isEmpty) return;

    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    Offset? getOffset(PoseLandmarkType type) {
      final pt = smoothedLandmarks[type];
      if (pt == null) return null;
      return Offset(pt.dx * scaleX, pt.dy * scaleY);
    }

    final paintBone = Paint()..color = const Color(0xCCFFFFFF)..strokeWidth = 3.0..strokeCap = StrokeCap.round;
    final paintHighlightBone = Paint()..color = const Color(0xFF00E5FF)..strokeWidth = 5.0..strokeCap = StrokeCap.round;
    final paintJoint = Paint()..color = const Color(0xFFFF5A00)..style = PaintingStyle.fill;
    final paintHighlightJoint = Paint()..color = const Color(0xFF00E5FF)..style = PaintingStyle.fill;

    for (final connection in _bodyConnections) {
      final from = getOffset(connection[0]);
      final to = getOffset(connection[1]);
      if (from == null || to == null) continue;
      final isHighlight = _highlightLandmarks.contains(connection[0]) && _highlightLandmarks.contains(connection[1]);
      canvas.drawLine(from, to, isHighlight ? paintHighlightBone : paintBone);
    }

    for (final entry in smoothedLandmarks.entries) {
      final offset = getOffset(entry.key);
      if (offset == null) continue;
      final isHighlight = _highlightLandmarks.contains(entry.key);
      final radius = isHighlight ? 10.0 : 6.0;
      canvas.drawCircle(offset, radius, isHighlight ? paintHighlightJoint : paintJoint);
      canvas.drawCircle(offset, radius, Paint()..color = Colors.white.withOpacity(0.5)..style = PaintingStyle.stroke..strokeWidth = 2.0);
    }
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) {
    return oldDelegate.poses != poses ||
           oldDelegate.imageSize != imageSize ||
           oldDelegate.smoothedLandmarks != smoothedLandmarks ||
           oldDelegate.exerciseType != exerciseType;
  }
}
