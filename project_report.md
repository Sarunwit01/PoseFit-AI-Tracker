# 📋 รายงานโครงงาน PoseFit — AI Pose Tracker

---

## 1. ขั้นตอนการทำและการพัฒนา (Implementation Methodology)

### Step 1: System Setup & Hardware Interfacing

**1.1 สร้างโปรเจกต์ Flutter**
```bash
flutter create fitness_app
```

**1.2 ปรับแต่ง AndroidManifest.xml — สิทธิ์กล้อง**
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" />
<uses-feature android:name="android.hardware.camera.autofocus" />
```

**1.3 ดึงภาพสตรีมมิ่งจากกล้อง**

ใช้แพ็กเกจ `camera` เปิดกล้องหน้า (Front Camera) ด้วย `ResolutionPreset.low` เพื่อรักษา Frame Rate สูงสำหรับ Real-time Processing:

```dart
final cameras = await availableCameras();
final camera = cameras.length > 1 ? cameras[1] : cameras[0]; // กล้องหน้า

_cameraController = CameraController(camera, ResolutionPreset.low,
  enableAudio: false,
  imageFormatGroup: Platform.isAndroid
    ? ImageFormatGroup.nv21
    : ImageFormatGroup.bgra8888,
);

await _cameraController!.initialize();
_cameraController?.startImageStream(_processCameraImage);
```

ภาพจากกล้องจะถูกส่งเข้า callback `_processCameraImage` ทุกเฟรม (~30 FPS) โดยใช้ `ImageFormatGroup.nv21` สำหรับ Android เพื่อความเข้ากันได้กับ ML Kit

---

### Step 2: AI Integration (Google ML Kit Pose Detection)

**2.1 Dependencies**
```yaml
dependencies:
  camera: ^0.12.0+1
  google_mlkit_pose_detection: ^0.14.1
  flutter_tts: ^4.2.0
  shared_preferences: ^2.3.4
```

**2.2 สร้าง PoseDetector**
```dart
final PoseDetector _poseDetector = PoseDetector(
  options: PoseDetectorOptions(mode: PoseDetectionMode.stream)
);
```

- ใช้โหมด `stream` สำหรับ Real-time (ไม่ใช่ `single` ที่ประมวลผลภาพนิ่ง)
- ML Kit จะตรวจจับ **33 Landmarks** บนร่างกาย (จมูก, ตา, หู, ไหล่, ศอก, ข้อมือ, สะโพก, เข่า, ข้อเท้า ฯลฯ)

**2.3 แปลงภาพจากกล้องเป็น InputImage**
```dart
final inputImage = InputImage.fromBytes(
  bytes: bytes,
  metadata: InputImageMetadata(
    size: Size(image.width.toDouble(), image.height.toDouble()),
    rotation: rotation,
    format: Platform.isAndroid ? InputImageFormat.nv21 : InputImageFormat.bgra8888,
    bytesPerRow: image.planes[0].bytesPerRow,
  ),
);

final poses = await _poseDetector.processImage(inputImage);
```

**2.4 การจัดการ Thread Safety**
```dart
bool _isBusy = false;

Future<void> _processCameraImage(CameraImage image) async {
  if (!_canProcess || _isBusy) return;
  _isBusy = true;
  // ... ประมวลผล ...
  _isBusy = false;
}
```
ใช้ flag `_isBusy` ป้องกันการประมวลผลซ้อนกัน หากเฟรมก่อนหน้ายังประมวลผลไม่เสร็จ

---

### Step 3: UI Rendering & Mapping (CustomPaint)

**3.1 Pose Smoother (ลด Jitter)**

ใช้ Linear Interpolation (Lerp) เพื่อลดอาการกระตุกของโครงกระดูก:

```dart
class PoseSmoother {
  final double smoothFactor;       // 0.4 = 40% ค่าใหม่, 60% ค่าเก่า
  final double confidenceThreshold; // 0.5 = ข้ามจุดที่ ML Kit ไม่มั่นใจ

  void update(List<Pose> poses) {
    for (final entry in pose.landmarks.entries) {
      if (lm.likelihood < confidenceThreshold) continue;

      final smoothedX = prev.dx + (rawOffset.dx - prev.dx) * smoothFactor;
      final smoothedY = prev.dy + (rawOffset.dy - prev.dy) * smoothFactor;
      newSmoothed[type] = Offset(smoothedX, smoothedY);
    }
  }
}
```

**สมการ Lerp:**
```
smoothed = previous + (current - previous) × smoothFactor
```

**3.2 PosePainter (CustomPaint)**

วาดโครงกระดูก 16 เส้นเชื่อม + จุด Landmark ทุกจุด โดยมี Dynamic Highlight ตามท่า:

```dart
class PosePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    Offset? getOffset(PoseLandmarkType type) {
      final pt = smoothedLandmarks[type];
      return Offset(pt.dx * scaleX, pt.dy * scaleY);
    }

    // วาดเส้นกระดูก
    for (final connection in _bodyConnections) {
      canvas.drawLine(from, to, isHighlight ? paintHighlightBone : paintBone);
    }

    // วาดจุด Landmark
    for (final entry in smoothedLandmarks.entries) {
      canvas.drawCircle(offset, radius, paint);
    }
  }
}
```

**3.3 Mirroring (กระจกกลับด้านสำหรับกล้องหน้า)**
```dart
Transform.scale(
  scaleX: -1,
  alignment: Alignment.center,
  child: CustomPaint(painter: PosePainter(...)),
)
```

---

### Step 4: Algorithm Design (State Machine + Rep Counter)

**4.1 สถาปัตยกรรม Modular Detector**

แยก Detector เป็น Service แต่ละท่า:

| Detector | Landmarks ที่ใช้ | มุมที่วัด |
|---|---|---|
| `SquatDetector` | Hip → Knee → Ankle | มุมเข่า |
| `PushupDetector` | Shoulder → Elbow → Wrist | มุมศอก |
| `SitupDetector` | Shoulder → Hip → Knee | มุมลำตัว |

**4.2 State Machine (ตรวจจับ Rep)**

```
State: STANDING ──(angle < threshold_down)──→ DOWN
State: DOWN     ──(angle > threshold_up)───→ STANDING + repCount++
```

| ท่า | เงื่อนไขลง (DOWN) | เงื่อนไขขึ้น (UP) → นับ +1 |
|---|---|---|
| Squat | มุมเข่า < 90° | มุมเข่า > 150° |
| Push-up | มุมศอก < 90° | มุมศอก > 160° |
| Sit-up | มุมลำตัว > 140° (นอน) | มุมลำตัว < 70° (ลุก) |

---

## 2. Source Code และไฟล์ Configuration

### 2.1 โครงสร้างโปรเจกต์

```
lib/
├── main.dart                    # Entry point + Theme + Routes
├── models/
│   ├── exercise_type.dart       # Enum 3 ท่า + metadata
│   ├── workout_record.dart      # Data model บันทึกผล
│   └── achievement.dart         # ระบบเหรียญรางวัล
├── screens/
│   ├── splash_screen.dart       # หน้าเปิดแอป (animated)
│   ├── onboarding_screen.dart   # แนะนำแอปครั้งแรก (3 หน้า)
│   ├── home_screen.dart         # Dashboard เลือกท่า + ประวัติ
│   ├── workout_screen.dart      # หน้าออกกำลังกาย + กล้อง AI
│   ├── stats_screen.dart        # สถิติรวม + เหรียญ
│   └── settings_screen.dart     # ตั้งค่า TTS/Haptic/Rest
├── services/
│   ├── squat_detector.dart      # AI ตรวจจับ Squat
│   ├── pushup_detector.dart     # AI ตรวจจับ Push-up
│   ├── situp_detector.dart      # AI ตรวจจับ Sit-up
│   ├── workout_history.dart     # บันทึกประวัติ (SharedPreferences)
│   └── app_settings.dart        # จัดการการตั้งค่า
├── utils/
│   └── pose_smoother.dart       # Temporal smoothing (Lerp)
└── painters/
    └── pose_painter.dart        # วาดโครงกระดูก (CustomPaint)
```

### 2.2 pubspec.yaml — Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  camera: ^0.12.0+1                       # เข้าถึงกล้อง
  google_mlkit_pose_detection: ^0.14.1     # AI ตรวจจับท่าทาง
  flutter_tts: ^4.2.0                      # Text-to-Speech
  shared_preferences: ^2.3.4              # บันทึกข้อมูลลงเครื่อง
```

### 2.3 AndroidManifest.xml — Camera Permission

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-feature android:name="android.hardware.camera" />
    <uses-feature android:name="android.hardware.camera.autofocus" />
    <application
        android:label="PoseFit"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        ...
    </application>
</manifest>
```

### 2.4 build.gradle.kts — defaultConfig

```kotlin
defaultConfig {
    applicationId = "com.example.fitness_app"
    minSdk = flutter.minSdkVersion       // API 21 (Android 5.0)
    targetSdk = flutter.targetSdkVersion
    versionCode = flutter.versionCode
    versionName = flutter.versionName
}
```

### 2.5 SquatDetector (ตัวอย่างหลัก — ซอร์สโค้ดเต็ม)

```dart
import 'dart:math';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SquatDetector {
  int repCount = 0;
  bool isDown = false;
  double kneeAngle = 0.0;
  String formFeedback = '';
  bool isFormGood = true;
  double _torsoAngle = 0.0;

  final FlutterTts _tts = FlutterTts();
  int _targetReps = 10;

  double calculateAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final radians = atan2(c.y - b.y, c.x - b.x)
                  - atan2(a.y - b.y, a.x - b.x);
    double angle = (radians * 180 / pi).abs();
    if (angle > 180) angle = 360 - angle;
    return angle;
  }

  void detect(List<Pose> poses) {
    if (poses.isEmpty) return;
    final pose = poses.first;
    final leftHip    = pose.landmarks[PoseLandmarkType.leftHip];
    final leftKnee   = pose.landmarks[PoseLandmarkType.leftKnee];
    final leftAnkle  = pose.landmarks[PoseLandmarkType.leftAnkle];

    if (leftHip == null || leftKnee == null || leftAnkle == null) return;

    final angle = calculateAngle(leftHip, leftKnee, leftAnkle);
    kneeAngle = angle;

    // State Machine
    if (angle < 90) {
      isDown = true;                          // ย่อตัวลง
    } else if (angle > 150 && isDown) {
      repCount++;                              // ยืนขึ้น → นับ +1
      isDown = false;
      HapticFeedback.heavyImpact();
      _tts.speak('$repCount');
    }
  }
}
```

---

## 3. สมการคณิตศาสตร์และอัลกอริทึม

### 3.1 การจัดการภาพ (Scaling & Mirroring)

**ปัญหา:** ขนาดภาพจากกล้อง ≠ ขนาดหน้าจอ → ต้องแปลงพิกัด

**สมการ Scaling:**

```
scaleX = screenWidth / imageWidth
scaleY = screenHeight / imageHeight

displayX = landmark.x × scaleX
displayY = landmark.y × scaleY
```

**Mirroring (กล้องหน้า):**

กล้องหน้าให้ภาพกลับซ้าย-ขวา ใช้ `Transform.scale(scaleX: -1)` เพื่อกระจกภาพกลับให้ตรงกับผู้ใช้

```
mirroredX = screenWidth - displayX
```

### 3.2 สมการคำนวณมุมข้อต่อ (Joint Angle — atan2)

**หลักการ:** คำนวณมุมที่จุด B โดยใช้พิกัด 3 จุด A, B, C

```
θ = |atan2(Cy - By, Cx - Bx) - atan2(Ay - By, Ax - Bx)|

แปลงเป็นองศา:
angle = θ × (180 / π)

ถ้า angle > 180:
    angle = 360 - angle
```

**ตัวอย่าง Squat:**

```
A = leftHip      (สะโพก)
B = leftKnee     (เข่า) ← จุดที่วัดมุม
C = leftAnkle    (ข้อเท้า)

มุมเข่า = |atan2(ankle.y - knee.y, ankle.x - knee.x)
         - atan2(hip.y - knee.y, hip.x - knee.x)| × 180/π
```

### 3.3 State Machine — เงื่อนไขนับ Rep

```
┌─────────────────────────────────────────────┐
│                                             │
│   STANDING ──(angle < 90°)──→ DOWN          │
│      ↑                          │           │
│      └───(angle > 150°)─── repCount++ ──┘   │
│                                             │
└─────────────────────────────────────────────┘
```

| เงื่อนไข | ค่ามุม | การกระทำ |
|---|---|---|
| ยืนปกติ | > 150° | `isDown = false` |
| ย่อตัวลง | < 90° | `isDown = true` |
| ลุกขึ้น (จาก isDown=true) | > 150° | `repCount++` + Haptic + TTS |

### 3.4 Temporal Smoothing (Lerp)

**ปัญหา:** Landmarks จาก ML Kit กระตุก frame ต่อ frame

**สมการ:**
```
smoothed(t) = smoothed(t-1) + [raw(t) - smoothed(t-1)] × α

α = smoothFactor = 0.4
```

- `α = 0` → ใช้ค่าเก่า 100% (นิ่งมากแต่ตอบสนองช้า)
- `α = 1` → ใช้ค่าใหม่ 100% (ตอบสนองเร็วแต่กระตุก)
- `α = 0.4` → สมดุลระหว่างความนิ่งและการตอบสนอง

### 3.5 การประมาณแคลอรี่

```
calories = repCount × caloriesPerRep

caloriesPerRep:
  - Squat:   0.32 kcal/rep
  - Push-up: 0.29 kcal/rep
  - Sit-up:  0.25 kcal/rep
```

### 3.6 Form Correction — ตรวจฟอร์ม

**Squat:** ตรวจมุมลำตัว (Shoulder-Hip เทียบแนวตั้ง)
```
torsoAngle = atan2(|shoulder.x - hip.x|, |shoulder.y - hip.y|) × 180/π

ถ้า torsoAngle > 45° → "หลังเอนไปข้างหน้ามาก"
ถ้า kneeAngle < 70°  → "ย่อลึกเกินไป ระวังเข่า"
ถ้า 70° ≤ kneeAngle ≤ 100° → "ฟอร์มดีมาก!"
```

**Push-up:** ตรวจแนวลำตัว (Shoulder-Hip-Ankle ควรเป็นเส้นตรง)
```
bodyAngle = angle(Shoulder, Hip, Ankle)

ถ้า bodyAngle < 150° → "สะโพกยกสูงเกินไป"
ถ้า bodyAngle > 190° → "สะโพกตกลงมาก"
```

---

## 4. สภาพแวดล้อมการทำงาน (System Environment)

### 4.1 เทคโนโลยีที่ใช้

| รายการ | เวอร์ชัน/รายละเอียด |
|---|---|
| **Framework** | Flutter 3.41.9 (Stable Channel) |
| **ภาษา** | Dart 3.11.5 |
| **DevTools** | 2.54.2 |
| **AI Engine** | Google ML Kit Pose Detection v0.14.1 |
| **Camera** | camera v0.12.0+1 |
| **TTS** | flutter_tts v4.2.0 |
| **Storage** | shared_preferences v2.3.4 |
| **Target Platform** | Android (minSdk = API 21 / Android 5.0+) |
| **Camera Resolution** | `ResolutionPreset.low` (เพื่อ real-time performance) |
| **IDE** | VS Code + Flutter Extension |
| **Version Control** | Git |

### 4.2 สถาปัตยกรรมระบบ

```mermaid
graph TD
    A["📷 Camera Stream<br/>(30 FPS, NV21)"] --> B["🤖 ML Kit<br/>Pose Detection"]
    B --> C["33 Landmarks<br/>(x, y, likelihood)"]
    C --> D["🎯 Pose Smoother<br/>(Lerp α=0.4)"]
    D --> E["📐 Angle Calculator<br/>(atan2)"]
    E --> F["🔄 State Machine<br/>(UP ↔ DOWN)"]
    F --> G["📊 Rep Counter<br/>+ Form Check"]
    D --> H["🎨 PosePainter<br/>(CustomPaint)"]
    G --> I["🔊 TTS + Haptic<br/>Feedback"]
    G --> J["💾 SharedPreferences<br/>History"]
```

### 4.3 Data Flow (ขั้นตอนการประมวลผลต่อ 1 เฟรม)

1. **Camera** → ส่งภาพ `CameraImage` (NV21 format)
2. **แปลงเป็น** `InputImage` (พร้อม rotation metadata)
3. **ML Kit** → ประมวลผลได้ `List<Pose>` (33 landmarks แต่ละจุด)
4. **Smoother** → Lerp กับเฟรมก่อนหน้า ลด jitter
5. **Detector** → คำนวณมุม → ตรวจ State Machine → นับ Rep
6. **Painter** → แปลงพิกัด (Scale + Mirror) → วาดบนหน้าจอ
7. **Feedback** → TTS พูดจำนวนครั้ง + สั่นมือถือ

### 4.4 ฟีเจอร์ทั้งหมดที่พัฒนาเสร็จ

| # | ฟีเจอร์ | รายละเอียด |
|---|---|---|
| 1 | Real-time Pose Detection | กล้อง → ML Kit → โครงกระดูก 33 จุด |
| 2 | 3 ท่าออกกำลังกาย | Squat, Push-up, Sit-up |
| 3 | Rep Counter (State Machine) | นับอัตโนมัติด้วย atan2 + threshold |
| 4 | Form Correction | ตรวจฟอร์มแบบ real-time + แนะนำ |
| 5 | Skeleton Smoothing | Lerp + Confidence Filter |
| 6 | Dynamic Joint Highlight | ไฮไลท์ข้อต่อที่ใช้ตามท่า (สีฟ้า) |
| 7 | Audio + Haptic Feedback | TTS อ่านจำนวนครั้ง + สั่น |
| 8 | Goal Setting + Sets | ตั้งเป้า X ครั้ง × Y เซ็ต |
| 9 | Rest Timer | พัก 10-30 วินาทีระหว่างเซ็ต |
| 10 | Auto-stop | หยุดอัตโนมัติเมื่อครบเป้า |
| 11 | 3-2-1 Countdown | นับถอยหลังก่อนเริ่ม |
| 12 | Calorie Estimation | คำนวณแคลอรี่ตาม rep |
| 13 | Workout History | บันทึกประวัติลง SharedPreferences |
| 14 | Statistics Dashboard | สถิติรวม + กราฟ + แยกตามท่า |
| 15 | Achievement System | 8 เหรียญรางวัล |
| 16 | Settings | TTS on/off, Haptic on/off, Rest duration |
| 17 | Splash + Onboarding | แนะนำแอปครั้งแรก (3 หน้า) |
| 18 | UI Design | iOS 26 Glassmorphism + Strava-style |
