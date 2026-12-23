# 철거까지 90초 (가제) — 출시 후보 시험판 1.0.0-rc1

경매로 건물의 "90초 반출권"을 사고, 차에 실은 것만 감정해 팔거나 전시하는 1인칭 PC 게임입니다.
시작부터 결말, 그 뒤의 무한 경매까지 이어집니다. 같은 저장소의 크림슨 오스와는 별개인 Godot 프로젝트입니다.

- 엔진: Godot 4.3 stable 표준판, GDScript, Forward+, Windows x64, 마우스와 키보드, 한국어·영어
- 실행: Godot 4.3에서 `demolition90/project.godot`를 가져온 뒤 **F5** (첫 가져오기는 텍스처 변환 때문에 1~2분)

## 한 판의 흐름

매물 선택 → 답사(보기만, 시간 정지) → 경매 → 90초 반출 → 감정·복원·판매·출품·전시 → 장비 구매 → 더 큰 현장

- 누적 판매 800만 / 6,000만 / 6억 원에 2·3·4단계 현장이 열립니다. 현장은 모두 16곳입니다.
- **결말:** 사업장을 최고 단계로 올리고 전설·유일 등급 진품 5점을 전시한 뒤, 전시관에서 개관합니다. 이후 시세가 오르는 무한 경매로 이어집니다.
- 돈과 물건이 모두 떨어지면 무료 의뢰가 열립니다.
- 현장 도중 게임이 꺼지면 그때까지 실은 것만 정산합니다.
- 시작 화면의 연습과 14초 시험은 저장된 사업에 영향을 주지 않습니다.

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
| 시간, 속도, 경매, 손상, 수수료, 단계 해금 | `data/run_config.tres` |
| 물건 90종 (검사용 1종 포함) | `data/items.json` |
| 현장 16곳 | `data/sites.json` |
| 장비와 사업장 | `data/upgrades.json` |
| 문구 | `scripts/game_text.gd` |
| 소리 | `assets/audio/*.wav` 같은 이름으로 교체 |
| 은하오락실과 물건 모델 | `EunhaArt/Parts/*.gltf` 같은 이름과 원점으로 교체 |
| 나머지 현장의 구조 / 겉모습 | `scripts/site_layout.gd` / `scripts/generic_site.gd` |

## 구조

`run_controller.gd`가 반출 판정, `profile.gd`가 돈·소유권·저장, `auction.gd`가 경매를 각각 혼자 책임집니다.
`site.gd`(공통)와 `arcade_site.gd`·`generic_site.gd`는 공간만, `office.gd`·`menus.gd`·`hud.gd`는 표시만 맡습니다.
`lot_generator.gd`와 `site_layout.gd`는 시드로 매물과 배치를 만들며, 막힌 배치는 걸러 냅니다.

저장 위치는 Windows 기준 `%APPDATA%\Demolition90`입니다. 저장할 때 직전 정상본을 `.bak`으로 남깁니다.

## 테스트

```bash
godot --headless --fixed-fps 60 --path demolition90 res://tests/p1_test.tscn   # T01~T07
godot --headless --fixed-fps 60 --path demolition90 res://tests/p2_test.tscn   # 저장, 경매, 경제, 배치
godot --headless --fixed-fps 60 --path demolition90 res://tests/p3_test.tscn   # 실제 화면 흐름
godot --headless --path demolition90 res://tests/economy.tscn                  # 가상 플레이어 경제 점검
godot --path demolition90 res://tests/capture.tscn -- 폴더
godot --path demolition90 res://tests/capture_p2.tscn -- 폴더 office            # 또는 현장 이름들
```

headless의 `Parameter "m" is null` 메시지는 화면을 그리지 않는 실행에서만 나옵니다. 결과는 [`docs/QA_20.csv`](docs/QA_20.csv)에 있습니다.

## 아직 확인하지 못한 것

- Windows 실제 PC에서의 실행과 프레임. 설정의 **성능 측정**이 평균과 하위 1%를 기록합니다.
- 사람이 느끼는 난도와 재미. 가상 플레이어는 17~38회 반출로 결말에 닿았지만 실제 플레이를 대신하지 않습니다.
- 은하오락실 외 15곳은 도형에 재질을 입힌 간단한 모습입니다. 전용 모델이 있는 곳은 은하오락실뿐입니다.
- 소리는 합성한 임시음입니다.

출시 전에 할 일은 [`docs/RELEASE.md`](docs/RELEASE.md)에 있습니다.
