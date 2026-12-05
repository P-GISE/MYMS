# 테스트 실행 안내

현재 앱의 검증은 **Xcode XCTest**, **순수 Swift 모델 검사**, **Arduino 컴파일**로 나눕니다. 실제 운동 정확도와 하드웨어 배치 검증은 별도입니다. 결과는 [검증 문서](../docs/VALIDATION.md)에 기록합니다.

## 1. 실제 iPad XCTest

1. `MYMS.xcodeproj`를 열고 `MYMS` 타깃의 Team을 설정합니다.
2. 연결한 iPad를 실행 대상으로 선택하고 잠금을 해제합니다.
3. `MYMS` 스킴에서 **Product → Test**를 실행합니다.

CLI로 실행하려면 `-showdestinations`에서 기기 ID를 확인하고 아래 예시의 `기기ID`를 바꿉니다. 서명 팀이 CLI에 필요하면 `DEVELOPMENT_TEAM=본인팀ID`도 지정합니다.

```sh
xcodebuild -project MYMS.xcodeproj -scheme MYMS -showdestinations
xcodebuild -project MYMS.xcodeproj -scheme MYMS \
  -destination 'id=기기ID' -derivedDataPath build/validation \
  -allowProvisioningUpdates test
```

| 파일 | 검사 대상 |
|---|---|
| `MoveNetInferenceTests.swift` | 전신 기준 이미지, 유효 관절·빈 프레임 처리, 기준 스쿼트 사진의 무릎 각도 |
| `HandInferenceTests.swift` | 손 기준 이미지·좌표·시간 순서 및 전신 동시 사용 |
| `CloudSecurityTests.swift` | 네트워크 주소 제한, Keychain, 로그아웃·기기 파일 보호 |
| `WorkoutPreparationTests.swift` | 계획 선택·시작 조건, 개인별 보정, 지원 운동, 화면 경고와 직접 연결 해제 예외 |
| `SimulationHistoryTests.swift` | 시연 저장·중복 방지·재시도, 통계 분리, 레그레이즈 로컬 데이터 보존 |

`MYMSPoseTests`는 테스트 번들 이름이며 카메라 검사뿐 아니라 위 회귀 검사도 포함합니다. 실제 사용자 계정을 생성·탈퇴하는 테스트는 아닙니다.

## 2. 순수 Swift 거리 보정 검사

Mac에서 저장소 루트를 기준으로 실행합니다. iPad나 센서 연결은 필요하지 않습니다.

```sh
mkdir -p build/validation
swiftc MYMS.swiftpm/Sources/AppModule/Models/*.swift \
  Tests/DistanceCalibrationChecks.swift -o build/validation/distance-checks
./build/validation/distance-checks
```

시작·목표 임계값, 두 거리 방향, 너무 작은 보정 범위, 흔들림·잘못된 값·데이터 공백, 중복 방지, 얕은 동작·빠른 동작을 검사합니다.

추가 순수 검사:

```sh
swiftc MYMS.swiftpm/Sources/AppModule/Models/SensorData.swift \
  Tests/SensorDataChecks.swift -o build/validation/sensor-checks
./build/validation/sensor-checks
```

관절 좌표 변환과 운동별 관절 각도 검사:

```sh
swiftc MYMS.swiftpm/Sources/AppModule/Models/*.swift \
  Tests/PoseLandmarkChecks.swift -o build/validation/pose-checks
./build/validation/pose-checks
```

다른 `*Checks.swift`는 계정·저장·복구·손 관절 데이터에 관한 보조 검사 소스입니다. `@main` 실행 파일이므로 모두 하나의 앱 타깃에 함께 넣지 않습니다. `ConnectionStatusChecks.swift`는 Coach를 포함한 별도 실행 환경이 필요합니다.

## 3. Arduino 컴파일

보드 코어와 라이브러리를 설치한 Mac에서:

```sh
python3 Arduino/build.py
```

이 명령은 컴파일만 합니다. 실제 보드 업로드는 `--upload --port`를 명시해야 합니다. 자세한 BLE 보정 범위는 [Arduino 안내](../Arduino/BLE-BUILD.md)를 참고하세요.

## 4. 수동 확인과 검증 한계

- 정상·얕은 동작 각각 10회 이상의 측면 영상과 거리값을 대조해 누락·오인정을 기록합니다.
- 센서 끊김 → 빨간 경고·일시정지 → 재연결·재보정 → 재개를 확인합니다.
- 앱의 직접 연결 해제 버튼에서는 경고가 없는지 확인합니다.
- 실제 운동/시연 탭의 그래프·최근 기록, 종료·재실행 후 보존을 확인합니다.
- 레그레이즈는 센서가 허벅지를 계속 읽는지 우선 확인합니다.

`ble/`에는 이전 BLE 안정성 실험 도구가 남아 있습니다. LED 제어를 포함한 과거 실험은 현재 펌웨어의 지원 기능이 아니므로 현 버전의 합격 기준으로 사용하지 않습니다.

기준 이미지와 라이선스는 [Fixtures/README.md](Fixtures/README.md)에 보존했습니다. 이미지 추론 성공을 실제 운동 자세의 정확도 비율로 해석하지 않습니다.
