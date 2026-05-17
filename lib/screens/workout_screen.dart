import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/foundation.dart';

import '../models/exercise_type.dart';
import '../models/workout_record.dart';
import '../services/squat_detector.dart';
import '../services/pushup_detector.dart';
import '../services/situp_detector.dart';
import '../services/workout_history.dart';
import '../services/app_settings.dart';
import '../utils/pose_smoother.dart';
import '../painters/pose_painter.dart';

/// หน้าจอเล่นท่า — รับ ExerciseType เป็น parameter
class WorkoutScreen extends StatefulWidget {
  final ExerciseType exerciseType;
  const WorkoutScreen({super.key, required this.exerciseType});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // 📷 Camera
  CameraController? _cameraController;
  bool isRunning = false;

  // 🤖 Pose Detection
  final PoseDetector _poseDetector = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
  bool _canProcess = true;
  bool _isBusy = false;
  List<Pose> _poses = [];
  Size _imageSize = Size.zero;

  // 📦 Modules
  late final SquatDetector _squatDetector;
  late final PushupDetector _pushupDetector;
  late final SitupDetector _situpDetector;
  final PoseSmoother _poseSmoother = PoseSmoother();

  // ⏱️ Timer
  DateTime? _startTime;
  Timer? _workoutTimer;
  int _elapsedSeconds = 0;

  // ⏳ Countdown
  int _countdown = 0;
  bool _isCountingDown = false;

  // 🔄 Sets
  int _targetSets = 2;
  int _currentSet = 1;
  int _totalRepsAllSets = 0; // reps รวมทุกเซ็ต
  bool _isResting = false;
  int _restCountdown = 0;

  // 🔥 Calorie
  double get _caloriesPerRep => widget.exerciseType.caloriesPerRep;
  double get _totalCalories => _totalRepsAllSets * _caloriesPerRep;

  // Helpers — เข้าถึงค่าจาก detector ที่ active
  int get _repCount {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.repCount;
      case ExerciseType.pushup: return _pushupDetector.repCount;
      case ExerciseType.situp: return _situpDetector.repCount;
    }
  }
  bool get _isDown {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.isDown;
      case ExerciseType.pushup: return _pushupDetector.isDown;
      case ExerciseType.situp: return _situpDetector.isDown;
    }
  }
  double get _angle {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.kneeAngle;
      case ExerciseType.pushup: return _pushupDetector.elbowAngle;
      case ExerciseType.situp: return _situpDetector.torsoAngle;
    }
  }
  int get _targetReps {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.targetReps;
      case ExerciseType.pushup: return _pushupDetector.targetReps;
      case ExerciseType.situp: return _situpDetector.targetReps;
    }
  }
  set _targetReps(int v) {
    switch (widget.exerciseType) {
      case ExerciseType.squat: _squatDetector.targetReps = v; break;
      case ExerciseType.pushup: _pushupDetector.targetReps = v; break;
      case ExerciseType.situp: _situpDetector.targetReps = v; break;
    }
  }
  String get _angleLabel {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return 'มุมเข่า';
      case ExerciseType.pushup: return 'มุมศอก';
      case ExerciseType.situp: return 'มุมลำตัว';
    }
  }
  String get _formFeedback {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.formFeedback;
      case ExerciseType.pushup: return _pushupDetector.formFeedback;
      case ExerciseType.situp: return _situpDetector.formFeedback;
    }
  }
  bool get _isFormGood {
    switch (widget.exerciseType) {
      case ExerciseType.squat: return _squatDetector.isFormGood;
      case ExerciseType.pushup: return _pushupDetector.isFormGood;
      case ExerciseType.situp: return _situpDetector.isFormGood;
    }
  }

  @override
  void initState() {
    super.initState();
    _squatDetector = SquatDetector();
    _pushupDetector = PushupDetector();
    _situpDetector = SitupDetector();
    _squatDetector.initTts();
    _pushupDetector.initTts();
    _situpDetector.initTts();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final rest = await AppSettings.getRestDuration();
    setState(() => _restDuration = rest);
  }

  int _restDuration = 15;

  // ═══════════════════════════════════════
  // 🎯 Goal Dialog
  // ═══════════════════════════════════════
  void _showGoalDialog() {
    int tempTarget = _targetReps;
    int tempSets = _targetSets;
    final label = widget.exerciseType.label;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('🎯 ตั้งเป้าหมาย $label',
            style: const TextStyle(color: Color(0xFFFF5A00), fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // จำนวนครั้ง
              const Text('จำนวนครั้ง/เซ็ต', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () { if (tempTarget > 1) setDialogState(() => tempTarget--); },
                    icon: const Icon(Icons.remove_circle, color: Color(0xFFFF5A00), size: 32),
                  ),
                  Text('$tempTarget', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
                  IconButton(
                    onPressed: () { setDialogState(() => tempTarget++); },
                    icon: const Icon(Icons.add_circle, color: Color(0xFFFF5A00), size: 32),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // จำนวนเซ็ต
              const Text('จำนวนเซ็ต', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () { if (tempSets > 1) setDialogState(() => tempSets--); },
                    icon: const Icon(Icons.remove_circle, color: Color(0xFF00E5FF), size: 32),
                  ),
                  Text('$tempSets', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF00E5FF))),
                  IconButton(
                    onPressed: () { setDialogState(() => tempSets++); },
                    icon: const Icon(Icons.add_circle, color: Color(0xFF00E5FF), size: 32),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('รวม ${tempTarget * tempSets} ครั้ง · พัก 15 วินาทีระหว่างเซ็ต',
                style: const TextStyle(fontSize: 12, color: Colors.white38),
                textAlign: TextAlign.center),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ยกเลิก', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _targetReps = tempTarget;
                  _targetSets = tempSets;
                  _currentSet = 1;
                  _totalRepsAllSets = 0;
                });
                _startCamera();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5A00),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('เริ่มเลย! 💪', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════
  // 📷 Camera
  // ═══════════════════════════════════════
  Future<void> _startCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;
    final camera = cameras.length > 1 ? cameras[1] : cameras[0];

    _cameraController = CameraController(camera, ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
    );

    try {
      _canProcess = true;
      _isBusy = false;
      await _cameraController!.initialize();
      setState(() {
        isRunning = true;
        _isCountingDown = true;
        _countdown = 3;
      });

      // ⏳ Countdown 3-2-1
      for (int i = 3; i >= 1; i--) {
        if (!mounted) return;
        setState(() => _countdown = i);
        await Future.delayed(const Duration(seconds: 1));
      }
      if (!mounted) return;
      setState(() {
        _isCountingDown = false;
        _countdown = 0;
      });

      // ⏱️ เริ่มจับเวลาหลัง countdown จบ
      _startTime = DateTime.now();
      _elapsedSeconds = 0;
      _workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsedSeconds = DateTime.now().difference(_startTime!).inSeconds);
      });

      _cameraController?.startImageStream(_processCameraImage);
    } catch (e) {
      print('เปิดกล้องไม่ได้: $e');
    }
  }

  /// 🏆 เมื่อครบ reps ของเซ็ตนี้
  Future<void> _onSetCompleted() async {
    _totalRepsAllSets += _repCount;

    if (_currentSet >= _targetSets) {
      // ✅ ครบทุกเซ็ต → หยุด
      _stopCamera();
      return;
    }

    // 🔄 ยังมีเซ็ตถัดไป → พัก 15 วินาที
    setState(() {
      _isResting = true;
      _restCountdown = _restDuration;
    });

    // Reset detector reps
    switch (widget.exerciseType) {
      case ExerciseType.squat: _squatDetector.reset(); break;
      case ExerciseType.pushup: _pushupDetector.reset(); break;
      case ExerciseType.situp: _situpDetector.reset(); break;
    }

    // ⏳ Rest countdown
    for (int i = _restDuration; i >= 1; i--) {
      if (!mounted || !isRunning) return;
      setState(() => _restCountdown = i);
      await Future.delayed(const Duration(seconds: 1));
    }

    if (!mounted || !isRunning) return;
    setState(() {
      _isResting = false;
      _restCountdown = 0;
      _currentSet++;
    });

    // เริ่มเซ็ตถัดไป
    _canProcess = true;
    _isBusy = false;
  }

  void _stopCamera() async {
    _workoutTimer?.cancel();
    _workoutTimer = null;

    final totalReps = _repCount;
    final totalSeconds = _elapsedSeconds;
    final target = _targetReps;

    await _cameraController?.stopImageStream();
    await _cameraController?.dispose();
    setState(() {
      _cameraController = null;
      isRunning = false;
      _poses = [];
      _elapsedSeconds = 0;
      _squatDetector.reset();
      _pushupDetector.reset();
      _situpDetector.reset();
      _poseSmoother.reset();
    });

    final totalAllReps = _totalRepsAllSets + totalReps;
    final completedSets = totalReps >= target ? _currentSet : _currentSet - 1;

    if (totalAllReps > 0) {
      WorkoutHistory.save(WorkoutRecord(
        exerciseType: widget.exerciseType,
        reps: totalAllReps,
        targetReps: target * _targetSets,
        completedSets: completedSets.clamp(0, _targetSets),
        targetSets: _targetSets,
        durationSeconds: totalSeconds,
        dateTime: DateTime.now(),
      ));
      _showSummaryDialog(totalAllReps, totalSeconds, target * _targetSets, completedSets.clamp(0, _targetSets));
    }
  }

  // ═══════════════════════════════════════
  // 📊 Summary
  // ═══════════════════════════════════════
  void _showSummaryDialog(int reps, int seconds, int totalTarget, int completedSets) {
    final goalReached = reps >= totalTarget;
    final avgTime = reps > 0 ? (seconds / reps).toStringAsFixed(1) : '-';
    final label = widget.exerciseType.label;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Icon(goalReached ? Icons.emoji_events : Icons.fitness_center, color: const Color(0xFFFF5A00), size: 28),
          const SizedBox(width: 8),
          Text('สรุปผล $label', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (goalReached) ...[
              const Text('🎉 ครบเป้าหมาย!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00E5FF))),
              const SizedBox(height: 12),
            ],
            _summaryRow('${widget.exerciseType.emoji} จำนวนครั้ง', '$reps / $totalTarget'),
            _summaryRow('🔄 เซ็ต', '$completedSets / $_targetSets'),
            _summaryRow('⏱️ เวลาทั้งหมด', _formatTime(seconds)),
            _summaryRow('⚡ เฉลี่ย/ครั้ง', '$avgTime วินาที'),
            _summaryRow('🔥 แคลอรี่', '${(reps * _caloriesPerRep).toStringAsFixed(1)} kcal'),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (reps / totalTarget).clamp(0.0, 1.0), minHeight: 10,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(goalReached ? const Color(0xFF00E5FF) : const Color(0xFFFF5A00)),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5A00),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('ปิด', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 15)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  String _formatTime(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  // ═══════════════════════════════════════
  // 🤖 Image Processing
  // ═══════════════════════════════════════
  Future<void> _processCameraImage(CameraImage image) async {
    if (!_canProcess || _isBusy) return;
    _isBusy = true;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) { allBytes.putUint8List(plane.bytes); }
    final bytes = allBytes.done().buffer.asUint8List();

    final camera = _cameraController!.description;
    final rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation) ?? InputImageRotation.rotation270deg;

    Size imgSize = Size(image.width.toDouble(), image.height.toDouble());
    if (Platform.isAndroid) imgSize = Size(image.height.toDouble(), image.width.toDouble());

    final inputImage = InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );

    try {
      final poses = await _poseDetector.processImage(inputImage);
      if (mounted) {
        // 🦵💪🔄 เรียก detector ตามท่าที่เลือก
        switch (widget.exerciseType) {
          case ExerciseType.squat: _squatDetector.detect(poses); break;
          case ExerciseType.pushup: _pushupDetector.detect(poses); break;
          case ExerciseType.situp: _situpDetector.detect(poses); break;
        }
        _poseSmoother.update(poses);
        setState(() { _poses = poses; _imageSize = imgSize; });

        // 🏆 ครบ reps ของเซ็ตนี้
        if (_repCount >= _targetReps && _targetReps > 0) {
          _canProcess = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _onSetCompleted();
          });
          return;
        }
      }
    } catch (e) { print('AI Error: $e'); }
    _isBusy = false;
  }

  @override
  void dispose() {
    _canProcess = false;
    _poseDetector.close();
    _cameraController?.dispose();
    _workoutTimer?.cancel();
    _squatDetector.stopTts();
    _pushupDetector.stopTts();
    _situpDetector.stopTts();
    super.dispose();
  }

  // ═══════════════════════════════════════
  // 🖥️ UI
  // ═══════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final reps = _repCount;
    final target = _targetReps;
    final progress = target > 0 ? (reps / target).clamp(0.0, 1.0) : 0.0;
    final exType = widget.exerciseType;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header with back button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: isRunning ? null : () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_ios, color: isRunning ? Colors.white24 : Colors.white),
                  ),
                  Text('${exType.emoji} ${exType.label}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            // Camera preview
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (isRunning && _cameraController != null)
                        CameraPreview(_cameraController!),

                      if (isRunning && _poses.isNotEmpty)
                        Transform.scale(
                          scaleX: -1, alignment: Alignment.center,
                          child: CustomPaint(painter: PosePainter(_poses, _imageSize, _poseSmoother.smoothedLandmarks, widget.exerciseType)),
                        ),

                      // HUD
                      if (isRunning)
                        Positioned(
                          top: 16, left: 16, right: 16,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFFF5A00), width: 1.5),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${exType.emoji} ${exType.label.toUpperCase()}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFFF5A00))),
                                    Text('เซ็ต $_currentSet/$_targetSets',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF00E5FF))),
                                    const SizedBox(height: 2),
                                    Text('$reps / $target', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                                    const SizedBox(height: 4),
                                    SizedBox(width: 100, child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(value: progress, minHeight: 6, backgroundColor: Colors.white12,
                                        valueColor: AlwaysStoppedAnimation<Color>(reps >= target ? const Color(0xFF00E5FF) : const Color(0xFFFF5A00))),
                                    )),
                                    const SizedBox(height: 4),
                                    Text(_isDown ? '⬇️ ลง' : '⬆️ ขึ้น',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                                        color: _isDown ? Colors.orangeAccent : Colors.greenAccent)),
                                    // 🎯 Form Feedback
                                    if (_formFeedback.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(_formFeedback,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                                          color: _isFormGood ? const Color(0xFF00E5FF) : Colors.redAccent)),
                                    ],
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white24, width: 1),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('⏱️ ${_formatTime(_elapsedSeconds)}',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                                    const SizedBox(height: 4),
                                    Text('$_angleLabel: ${_angle.toStringAsFixed(0)}°',
                                      style: const TextStyle(fontSize: 14, color: Colors.white70)),
                                    const SizedBox(height: 2),
                                    Text('🔥 ${_totalCalories.toStringAsFixed(1)} kcal',
                                      style: const TextStyle(fontSize: 13, color: Color(0xFFFF5A00), fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      // ⏳ Countdown Overlay
                      if (_isCountingDown)
                        Container(
                          color: Colors.black.withOpacity(0.7),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('$_countdown', style: const TextStyle(
                                  fontSize: 120, fontWeight: FontWeight.bold, color: Color(0xFFFF5A00))),
                                const SizedBox(height: 8),
                                const Text('เตรียมตัว...', style: TextStyle(
                                  fontSize: 20, color: Colors.white54)),
                              ],
                            ),
                          ),
                        ),

                      // 💤 Rest Timer Overlay
                      if (_isResting)
                        Container(
                          color: Colors.black.withOpacity(0.8),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('☕ พักระหว่างเซ็ต', style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00E5FF))),
                                const SizedBox(height: 8),
                                Text('เซ็ต $_currentSet/$_targetSets เสร็จ!', style: const TextStyle(
                                  fontSize: 16, color: Colors.white54)),
                                const SizedBox(height: 20),
                                Text('$_restCountdown', style: const TextStyle(
                                  fontSize: 100, fontWeight: FontWeight.bold, color: Color(0xFFFF5A00))),
                                const SizedBox(height: 8),
                                const Text('เตรียมตัวเซ็ตถัดไป...', style: TextStyle(
                                  fontSize: 16, color: Colors.white38)),
                              ],
                            ),
                          ),
                        ),

                      if (!isRunning)
                        const Center(child: Text('กด "เริ่ม" เพื่อเปิดกล้องจับท่าทาง', style: TextStyle(color: Colors.white54))),
                    ],
                  ),
                ),
              ),
            ),

            // Start/Stop button
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity, height: 56,
                child: ElevatedButton(
                  onPressed: isRunning ? _stopCamera : _showGoalDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF5A00),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(isRunning ? '⏹️ หยุด' : '${exType.emoji} เริ่ม ${exType.label}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
