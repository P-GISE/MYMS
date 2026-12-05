# 소스 코드 읽는 순서

앱 소스는 `MYMS.swiftpm/Sources/AppModule/`에 있습니다. 폴더 이름에 `.swiftpm`이 포함되어 있지만 현재 확인한 실행 경로는 `MYMS.xcodeproj`의 iPad 앱입니다.

## 1. 진입점과 화면 구성

- `App/MYMSApp.swift`: 앱 진입, 계정 상태에 따른 첫 화면 구성
- `Views/WorkoutHome.swift`: 계획·운동·기록·센서·설정 탭, Coach와 WorkoutStore 연결
- `Views/Plans/`: 운동 계획 생성·편집, 운동 방법과 동작 애니메이션
- `Views/Workout/WorkoutSessionView.swift`: 카메라·진행 상태·시작/정지 버튼과 실시간 화면
- `Views/Workout/DistanceReferenceSheet.swift`: 5초 준비 후 두 자세 보정 UI
- `Views/Workout/WorkoutWarningOverlay.swift`: 빨간 화면 효과와 경고 배너
- `Views/Workout/SensorDashboard.swift`: 보드 선택·연결, 측정 방식·시연·환경 측정
- `Views/History/`: 실제 운동/시연 통계, 최근 기록과 메모

## 2. 데이터와 횟수 판정

- `Models/Workout.swift`: 운동 종류·계획·완료 기록. `availableCases`가 현재 선택 가능한 세 운동을 정의합니다.
- `Models/DistanceCalibration.swift`: UI·Bluetooth와 독립적인 거리 판정 모델
  - `DistanceCalibration`: `startMM`, `targetMM`, `toleranceMM`과 거리 방향
  - `DistanceReferenceCapture`: 안정된 샘플 수집·누락·흔들림 검사
  - `CalibratedDistanceCounter`: 시작 위치 → 이동 → 목표 도달 → 시작 위치 복귀 판정
- `Models/WorkoutProgress.swift`: 실제 운동의 중단 복구 데이터
- `Models/SensorData.swift`: BLE 센서 데이터 해석·IMU·밝기·상대 경사 관련 모델

힙 브리지·앉아서 무릎 들기 enum 값은 과거 JSON·서버 기록을 읽기 위해 남겨 두었습니다. 선택·실행에서는 차단합니다. `isLocalOnly`는 전송 여부, `isIMUTest`·`isSimulation`은 운동 통계 분류에 사용합니다. 기기에만 저장하는 실제 레그레이즈도 실제 운동 통계에 포함합니다.

## 3. 연결과 운동 상태

`Services/Coach.swift`가 BLE 연결 상태와 운동 상태를 관리합니다.

1. 보드 선택 → 서비스 검색 → 고유 ID 확인 → 센서 알림 구독
2. 유효한 거리 수신 → 개인별 두 자세 보정
3. `ready → calibrating → training`
4. 목표 횟수 충족 시 `resting`, 마지막 세트 완료 시 `finished`
5. 센서 끊김·데이터 중단 시 일시정지, 재연결·재보정 후 사용자가 재개
6. 저장 콜백을 통해 WorkoutStore에 진행 상태와 완료 결과 전달

실제 ToF 운동은 거리 보정 모델을 사용하고, 시연·IMU는 별도 경로로 처리합니다. 직접 연결 해제와 보드 전환은 예상된 종료로 구분해 끊김 경고를 억제합니다. 화면 경고는 LED·부저 없이 iPad에 표시합니다.

## 4. 저장과 서버

- `Services/WorkoutStore.swift`: 계정별 로컬 파일, 저장 트랜잭션, 중복 완료 방지, 전송 대기열, 원격 결과 병합
- `Services/Accounts.swift`, `TokenVault.swift`: 로그인 상태와 Keychain
- `Services/MYMSCloud.swift`: 허용된 Supabase 요청과 네트워크 처리
- `supabase/migrations/`: 서버 구조 참고 자료. 로컬 모드 시연에는 적용하지 않아도 됩니다.

새 레그레이즈는 서버 카탈로그 등록 확인 전까지 계획·기록을 기기에만 저장합니다. 다른 운동의 서버 갱신이 이 로컬 데이터를 덮어쓰지 않도록 병합합니다. 운영 서버 변경과 다중 기기 복구 검증은 별도 범위입니다.

## 5. 카메라와 Arduino

카메라 입력·미리보기는 WorkoutSessionView, 전신 추론은 `Services/MoveNetPoseEstimator.swift`, 손 추론은 `HandGestureEstimator.swift`입니다. 운동별 관절 각도와 기준 각도는 `Models/PoseLandmarks.swift`의 `FormAngle`이 계산하고 WorkoutSessionView가 그립니다. 추론 결과와 각도는 자세 보조 표시이며 운동 횟수는 Arduino 거리값으로 판정합니다.

`Arduino/MYMS/MYMS.ino`는 VL53L0X와 내장 센서를 읽어 BLE로 전송합니다. 운동 계획·세트·기록은 Arduino가 아니라 앱이 관리합니다. LED·부저 핀 출력은 제거했습니다. `Arduino/build.py`는 검증한 BLE 소스 사본에만 보정을 적용한 뒤 컴파일·선택적 업로드를 수행합니다.

## 6. 변경·검증 시 주의점

- Xcode 프로젝트는 새 Swift 파일을 자동 검색하지 않습니다. 새 파일은 앱 Sources 빌드 단계에도 등록해야 합니다.
- 모델·라이브러리·기준 이미지의 출처와 라이선스를 유지합니다.
- 순수 거리 검사와 iPad XCTest는 동작 로직의 회귀 검사입니다. 실제 사람의 자세 정확도 실험을 대체하지 않습니다.
- 실행·시연 방법은 [README](../README.md), 검증 명령은 [Tests](../Tests/README.md), 확인 결과는 [VALIDATION](VALIDATION.md)을 참고하세요.

이전 작업 메모는 `docs/development/`, 설계 이력은 `docs/superpowers/`에 분리했습니다. 현재 기능 판단은 최상위 README를 기준으로 합니다.
