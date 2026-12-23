# 철거까지 90초 (가제) — 출시 후보 시험판 1.0.0-rc4

경매로 건물의 "90초 반출권"을 사고, 차에 실은 것만 감정해 팔거나 전시하는 1인칭 PC 게임입니다.
시작부터 결말, 그 뒤의 무한 경매까지 이어집니다. 같은 저장소의 크림슨 오스와는 별개인 Godot 프로젝트입니다.

- 엔진: Godot 4.3 stable 표준판, GDScript, Forward+, Windows x64, 마우스와 키보드, 한국어·영어
- 실행: Godot 4.3에서 `demolition90/project.godot`를 가져온 뒤 **F5** (첫 가져오기는 텍스처 변환 때문에 1~2분)

[20곳의 배치도와 반출 경로](docs/MAPS.md) · [장소별 3D 미리보기](docs/PLACES.md)

은하오락실은 연습 모드의 고유 구조를 유지합니다. 나머지 19곳은 현장마다 벽, 출입구, 잠긴 방과 가구 배치가 다릅니다. 저장본에 이미 있는 매물은 원래 구조로 이어집니다.

## 진행 방식

답사(보기만, 시간 정지) → 경매 → 90초 반출 → 감정·복원·판매·전시 → 장비 구매 → 다음 현장

- **메인 현장 16곳**을 은하오락실부터 크루즈까지 순서대로 한 번씩 통과합니다. 통과한 곳은 결말 전까지 다시 나오지 않습니다.
- **통과 조건:** 경매에서 따낸 뒤, 90초 안에 통과 목표만큼 차에 싣고 나옵니다. 목표는 감정 전 겉보기 시세로 셉니다.
- **경매에서 지면** 비용 없이 다음 날 같은 건물에 다시 도전합니다.
- **목표에 못 미치면** 실은 물건은 가지고, 무료로 재도전합니다. 배치가 바뀌고 가져온 만큼 물건이 줄며, 남은 금액만 채우면 됩니다.
- **작은 의뢰**는 언제든 무료로 받을 수 있고 벌이가 작습니다. 메인 현장은 넘어가지 않습니다.
- **결말:** 크루즈를 통과하면 박물관을 엽니다. 자체 경매장을 갖추고 전설·유일 진품 5점을 전시하면 특별 전시 장면이 더해집니다. 나중에 채워도 됩니다.
- 결말 뒤에는 16곳이 모두 다시 나오는 무한 경매가 이어집니다.
- 현장 도중 게임이 꺼지면 그때까지 실은 것만으로 정산하고 통과 여부를 정합니다.
- 시작 화면의 연습과 14초 시험은 저장된 사업에 영향을 주지 않습니다.
- 1.0.0-rc1 저장본은 돈, 물건, 장비를 유지한 채 첫 메인 현장부터 시작합니다. 결말을 본 저장본은 무한 경매를 이어 갑니다.

### 특별 규칙이 있는 현장

시작 화면의 "연습: 특별 규칙이 있는 현장"에서 바로 해 볼 수 있습니다. 할 때마다 배치가 바뀝니다.

| 현장 | 규칙 |
|---|---|
| 시골집 | 큰 짐을 들고 지나간 마루가 꺼진다. 꺼진 곳은 큰 짐을 들고 못 지나가고, 맨몸으로도 느려진다. |
| 편의점 | 남은 시간 75초부터 셔터가 내려온다. 약 46초부터 큰 짐은 들고 나갈 수 없다. 셔터 밑이나 열린 창으로 던질 수는 있다. |
| 세탁소 | 68초부터 바닥에 물이 차고, 54·38·22초에 천장 배관이 차례로 터진다. 젖은 물건은 상태가 계속 떨어진다. |

어떤 규칙도 빈손인 플레이어를 가두지 않습니다. 수치는 `data/run_config.tres`의 "현장 규칙", 현장 지정은 `data/sites.json`의 `rule`, 동작은 `scripts/rule_*.gd`에 있습니다.

| 키 | 행동 | 키 | 행동 |
|---|---|---|---|
| WASD · 마우스 | 이동 · 시점 | F | 손전등 |
| Shift / Ctrl | 달리기 / 웅크리기 | 1~3 | 도구 전환 |
| E | 줍기, 길게 눌러 열기·적재 | Tab | 가방 (시간은 흐름) |
| Q | 가장 최근에 주운 것 내려놓기 | Esc | 일시정지 |
| 마우스 왼쪽 | 양손 짐 던지기 / 빈손으로 길게 눌러 분해 | R | 적재 구역에서 1초 유지해 귀환 |

키는 설정에서 바꿀 수 있습니다.

## 고치는 곳

| 바꿀 것 | 파일 |
|---|---|
| 시간, 속도, 경매, 손상, 수수료, 통과 목표 비율 | `data/run_config.tres` |
| 물건 90종 (검사용 1종 포함) | `data/items.json` |
| 메인 현장 16곳(적힌 순서대로 진행)과 작은 의뢰 4종 | `data/sites.json` |
| 장비와 사업장 | `data/upgrades.json` |
| 문구 | `scripts/game_text.gd` |
| 소리 | `assets/audio/*.wav` 같은 이름으로 교체 |
| 현장·가구·반출품 모델 | [현장 19곳 미리보기와 모델 교체 방법](docs/PLACES.md) · `EunhaArt/Parts` |
| 현장별 평면도와 편집법 | [배치 데이터](data/floorplans.json) · [지도와 편집법](docs/MAPS.md) |
| 현장 생성과 겉모습 | `scripts/site_layout.gd` / `scripts/generic_site.gd` |

## 구조

`run_controller.gd`가 반출 판정, `profile.gd`가 돈·소유권·저장, `auction.gd`가 경매를 각각 혼자 책임집니다.
`site.gd`(공통)와 `arcade_site.gd`·`generic_site.gd`는 공간만, `office.gd`·`menus.gd`·`hud.gd`는 표시만 맡습니다.
`lot_generator.gd`와 `site_layout.gd`는 시드로 매물과 배치를 만들며, 막힌 배치는 걸러 냅니다.

저장 위치는 Windows 기준 `%APPDATA%\Demolition90`입니다. 저장할 때 직전 정상본을 `.bak`으로 남깁니다.

## 테스트

```bash
godot --headless --fixed-fps 60 --path demolition90 res://tests/p1_test.tscn   # T01~T07
godot --headless --fixed-fps 60 --path demolition90 res://tests/p2_test.tscn   # 저장, 경매, 진행, 배치 (-- rules | sites | scene 으로 나눠 실행 가능)
godot --headless --fixed-fps 60 --path demolition90 res://tests/p3_test.tscn   # 실제 화면 흐름
godot --headless --fixed-fps 60 --path demolition90 res://tests/rules_test.tscn # 특별 규칙 3종
godot --headless --fixed-fps 60 --path demolition90 res://tests/art_test.tscn  # 새 모델, 배치와 열림 동작
godot --headless --path demolition90 res://tests/routes.tscn                   # 이동 거리까지 넣은 목표 달성 시간 추정
godot --headless --path demolition90 res://tests/economy.tscn                  # 가상 플레이어 경제 점검
godot --path demolition90 res://tests/capture.tscn -- 폴더
godot --path demolition90 res://tests/capture_p2.tscn -- 폴더 office            # 또는 현장 이름들
```

headless의 `Parameter "m" is null` 메시지는 화면을 그리지 않는 실행에서만 나옵니다. 결과는 [`docs/QA_20.csv`](docs/QA_20.csv)에 있습니다.

## 아직 확인하지 못한 것

- Windows 실제 PC에서의 실행과 프레임. 설정의 **성능 측정**이 은하오락실, 백화점, 박물관에서 평균과 하위 1%를 기록합니다.
- 사람이 느끼는 난도와 재미. 통과 목표 85%(은하오락실 50%)에서 가상 플레이어는 20~34회 반출로 결말에 닿았지만 실제 플레이를 대신하지 않습니다.
- 새 현장 19곳은 Windows에서의 조명과 글자 가독성, 다양한 배치에서의 장식 겹침을 더 살펴봐야 합니다.
- 소리는 합성한 임시음입니다.

출시 전에 할 일은 [`docs/RELEASE.md`](docs/RELEASE.md)에 있습니다.
