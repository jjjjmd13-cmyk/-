# 철거까지 90초 · 현장 지도

은하오락실의 원래 구조와 연습 모드를 유지하고, 메인 현장 15곳과 작은 의뢰 4곳에 각각 별도 평면도를 적용했습니다. 경매에 이미 나온 매물은 저장할 때의 배치로 열립니다. 새로 생성된 매물부터 새 도면을 사용합니다.

[실내 미리보기와 모델 교체 방법](PLACES.md) · [배치 데이터](../data/floorplans.json) · [충돌과 물건 배치](../scripts/site_layout.gd)

## 지도를 읽는 법

민트색 화살표는 금고 근처에서 차량 적재 구역까지 돌아오는 경로의 예시입니다. 금색 자물쇠는 문을 열어야 들어가는 방입니다. 편의점과 은행은 이 문을 열어야 금고에 갈 수 있습니다. 나머지 현장에서는 잠긴 방을 나중에 들러도 됩니다.

게임에서 시드 77로 생성한 모델과 좌표를 Blender에서 렌더링했습니다. 천장과 주변 거리를 제외하고 일부 벽을 낮췄습니다. 실제 플레이에서는 벽이 더 높고 조명과 시야가 다릅니다. 표시는 지도에만 나옵니다. 각 그림을 누르면 확대할 수 있습니다.

## 메인 현장

| 현장 | 동선 |
|---|---|
| [![은하오락실 배치도](maps/Map_arcade.jpg)](maps/Map_arcade.jpg) | **은하오락실 · 기계 사이 중앙 통로**<br><br>입구 왼쪽 카운터에서 시작해 게임기 사이를 지나면 뒤쪽 관리실에 금고가 있습니다. 연습 모드도 같은 구조입니다.<br><br>[배치도 확대](maps/Map_arcade.jpg) · [현장 시점](places/D90_arcade.jpg) |
| [![시골집 배치도](maps/Map_country_house.jpg)](maps/Map_country_house.jpg) | **시골집 · 툇마루와 안채**<br><br>바깥쪽 툇마루에서 대청으로 들어가요. 안방은 잠겨 있고 사랑방은 열려 있어요. 금고는 사랑방 문 바로 옆에 있습니다.<br><br>[배치도 확대](maps/Map_country_house.jpg) · [현장 시점](places/D90_country_house.jpg) |
| [![편의점 배치도](maps/Map_store.jpg)](maps/Map_store.jpg) | **편의점 · 두 줄 진열대와 점장 부스**<br><br>진열대 두 줄 사이로 세 갈래 길이 나요. 금고는 오른쪽 점장실에 있어요. 왼쪽 창고의 잠금을 풀고 진열대 뒤로 건너가세요.<br><br>[배치도 확대](maps/Map_store.jpg) · [현장 시점](places/D90_store.jpg) |
| [![세탁소 배치도](maps/Map_laundry.jpg)](maps/Map_laundry.jpg) | **세탁소 · 세탁 라인과 접수대**<br><br>세탁기 여덟 대 사이에 낮은 분리벽이 있어요. 양 끝에서 돌아갈 수 있고 뒤쪽에는 접수실과 잠긴 보관소가 나란히 있어요.<br><br>[배치도 확대](maps/Map_laundry.jpg) · [현장 시점](places/D90_laundry.jpg) |
| [![작은 식당 배치도](maps/Map_diner.jpg)](maps/Map_diner.jpg) | **작은 식당 · 배식구와 ㄱ자 주방**<br><br>손님석과 주방 사이에 배식 창구가 있어요. 카운터 끝으로 들어가 우측 식재료 창고와 주방 서랍을 확인하세요.<br><br>[배치도 확대](maps/Map_diner.jpg) · [현장 시점](places/D90_diner.jpg) |
| [![폐업한 PC방 배치도](maps/Map_pcroom.jpg)](maps/Map_pcroom.jpg) | **폐업한 PC방 · 두 팀석과 서버실**<br><br>낮은 칸막이 양쪽에 PC석이 마주 보고 있어요. 왼쪽 끝에는 잠긴 서버실, 오른쪽 뒤편에는 금고가 있는 운영실이 있어요.<br><br>[배치도 확대](maps/Map_pcroom.jpg) · [현장 시점](places/D90_pcroom.jpg) |
| [![모텔 배치도](maps/Map_motel.jpg)](maps/Map_motel.jpg) | **모텔 · 세 객실과 끝방**<br><br>오른쪽 복도를 따라 201호부터 203호까지 이어집니다. 가운데 객실이 잠겨 있고, 금고는 복도 끝 프런트 뒤에 있어요.<br><br>[배치도 확대](maps/Map_motel.jpg) · [현장 시점](places/D90_motel.jpg) |
| [![폐교 배치도](maps/Map_school.jpg)](maps/Map_school.jpg) | **폐교 · 중앙 복도와 과학실**<br><br>긴 교실에는 앞문과 뒷문이 있어요. 건너편 교무실은 출입구와 가깝고, 과학실은 복도 안쪽에 있습니다.<br><br>[배치도 확대](maps/Map_school.jpg) · [현장 시점](places/D90_school.jpg) |
| [![폐병원 배치도](maps/Map_hospital.jpg)](maps/Map_hospital.jpg) | **폐병원 · 십자 통로와 수술실**<br><br>중앙 교차로에서 병실과 처치실로 갈라져요. 수술실은 교차로 안쪽 왼편, 원장실은 오른편입니다.<br><br>[배치도 확대](maps/Map_hospital.jpg) · [현장 시점](places/D90_hospital.jpg) |
| [![백화점 배치도](maps/Map_department.jpg)](maps/Map_department.jpg) | **백화점 · 중앙 쇼윈도와 양쪽 매장**<br><br>가운데 쇼윈도를 한 바퀴 돌며 향수와 잡화를 둘러볼 수 있어요. 뒤쪽 직원 통로로 들어가면 금고가 보입니다.<br><br>[배치도 확대](maps/Map_department.jpg) · [현장 시점](places/D90_department.jpg) |
| [![폐업 호텔 배치도](maps/Map_hotel.jpg)](maps/Map_hotel.jpg) | **폐업 호텔 · 대연회장과 스위트룸**<br><br>로비 왼쪽으로 꺾으면 연회장이 열려요. 안쪽 스위트룸은 잠겨 있고, 카운터 뒤 프런트에서 금고를 찾을 수 있어요.<br><br>[배치도 확대](maps/Map_hotel.jpg) · [현장 시점](places/D90_hotel.jpg) |
| [![카지노 배치도](maps/Map_casino.jpg)](maps/Map_casino.jpg) | **카지노 · 칩 교환소와 VIP 살롱**<br><br>중앙 테이블 왼쪽에는 칩 교환소가 있고 오른쪽 뒤에는 잠긴 VIP 살롱이 있어요. 금고는 교환소 안쪽에 있습니다.<br><br>[배치도 확대](maps/Map_casino.jpg) · [현장 시점](places/D90_casino.jpg) |
| [![은행 배치도](maps/Map_bank.jpg)](maps/Map_bank.jpg) | **은행 · 창구 뒤의 이중 금고실**<br><br>세 개의 창구를 지나 오른쪽 끝 직원 출입문으로 들어가요. 왼쪽 잠금문 뒤에는 두꺼운 내벽으로 감싼 금고실이 있습니다.<br><br>[배치도 확대](maps/Map_bank.jpg) · [현장 시점](places/D90_bank.jpg) |
| [![수집가의 대저택 배치도](maps/Map_mansion.jpg)](maps/Map_mansion.jpg) | **수집가의 대저택 · 서재를 감싼 회랑**<br><br>응접실에서 중앙 서재를 양쪽으로 돌아갈 수 있어요. 서재는 옆문으로, 서쪽 침실은 뒤쪽 회랑에서 들어갑니다.<br><br>[배치도 확대](maps/Map_mansion.jpg) · [현장 시점](places/D90_mansion.jpg) |
| [![사설 박물관 배치도](maps/Map_museum.jpg)](maps/Map_museum.jpg) | **사설 박물관 · 엇갈린 전시벽과 수장고**<br><br>세 개의 전시벽을 지그재그로 지나갑니다. 중간 통로를 가로지르면 관장실로, 끝까지 들어가면 잠긴 수장고로 이어져요.<br><br>[배치도 확대](maps/Map_museum.jpg) · [현장 시점](places/D90_museum.jpg) |
| [![초호화 크루즈 배치도](maps/Map_cruise.jpg)](maps/Map_cruise.jpg) | **초호화 크루즈 · 바깥 갑판과 두 선실**<br><br>왼쪽은 지붕이 열린 산책 갑판이에요. 배 안쪽 복도와 갑판이 세 곳에서 만나고, 맨 뒤 선교와 잠긴 특등실로 이어져요.<br><br>[배치도 확대](maps/Map_cruise.jpg) · [현장 시점](places/D90_cruise.jpg) |

## 작은 의뢰

| 현장 | 동선 |
|---|---|
| [![빈집 정리 배치도](maps/Map_job_house.jpg)](maps/Map_job_house.jpg) | **빈집 정리 · 원룸 속 꺾인 이삿길**<br><br>현관 옆 상자 더미를 지나면 거실에서 길이 갈려요. 왼쪽 안방은 잠겨 있고 금고는 오른쪽 작업실에 있어요.<br><br>[배치도 확대](maps/Map_job_house.jpg) · [현장 시점](places/D90_job_house.jpg) |
| [![임대 창고 정리 배치도](maps/Map_job_storage.jpg)](maps/Map_job_storage.jpg) | **임대 창고 정리 · 엇갈린 창고 선반**<br><br>검수실 금고는 입구 가까이에 있어요. 창고 안쪽의 잠긴 보관함으로 가려면 높은 선반을 오른쪽, 왼쪽 순서로 돌아야 합니다.<br><br>[배치도 확대](maps/Map_job_storage.jpg) · [현장 시점](places/D90_job_storage.jpg) |
| [![사무실 정리 배치도](maps/Map_job_office.jpg)](maps/Map_job_office.jpg) | **사무실 정리 · 십자형 좌석과 회의실**<br><br>십자 모양의 낮은 칸막이가 좌석을 네 구역으로 나눠요. 오른쪽 회의실은 측면으로, 왼쪽 대표실은 복도 끝에서 들어가요.<br><br>[배치도 확대](maps/Map_job_office.jpg) · [현장 시점](places/D90_job_office.jpg) |
| [![별장 정리 배치도](maps/Map_job_villa.jpg)](maps/Map_job_villa.jpg) | **별장 정리 · 테라스와 별채**<br><br>거실과 별채 사이에 테라스가 있어요. 낮은 난간을 따라 테이블을 돌아볼 수 있고 잠긴 침실은 거실에서 들어가요.<br><br>[배치도 확대](maps/Map_job_villa.jpg) · [현장 시점](places/D90_job_villa.jpg) |


## 구조를 편집할 때

[도면](../data/floorplans.json)의 단위는 m입니다. 입구 중앙은 (1.8, 0)입니다. 오른쪽으로 갈수록 x가 커지고 안으로 갈수록 깊이 d가 커집니다. Godot에서 (x, d)는 (x, 0, −d)입니다. 방향 q가 0이면 입구 쪽인 +Z를 향합니다. q가 1 증가할 때마다 Y축으로 90도 회전합니다.

| 항목 | 한 줄의 의미 |
|---|---|
| `walls` | 시작 x, 시작 d, 끝 x, 끝 d, 높이. 두께는 0.16m이며 낮은 벽도 통행을 막습니다. |
| `gates` | 중심 x, d, 방향 q, 폭, 한글 이름, 영어 이름, 잠금 여부. 벽 사이 공간을 비워 두고 문 위에 높이 2.2m부터 벽을 세웁니다. 한 도면에 잠금문 한 개를 둡니다. |
| `props` | 종류, x, d, 방향 q, 선택적인 고가품 표시. 여러 종류를 /로 구분하면 시드로 하나를 선택합니다. `chest`는 서랍으로 열립니다. |
| `safe`, `secret` | 금고 중심과 가벽 중심의 x, d. 금고는 안쪽에서 열고 가벽은 입구 쪽에서 엽니다. |
| `lamps`, `freight` | 조명에는 x, d를, 큰 짐에는 x, d와 방향 q를 사용합니다. |
| `deck` | 크루즈의 열린 지붕, 서쪽 난간과 부두 배경을 켭니다. |

벽과 가구의 충돌은 [SiteLayout](../scripts/site_layout.gd)에서 정합니다. 문틀·바닥·벽장식은 `RoutesA`와 `RoutesB`에 같은 좌표로 제작되어 있으므로 벽을 옮길 때 해당 메시도 함께 수정합니다. 입구와 차량의 위치는 모든 현장에서 같습니다. 반출 시간, 잠금 해제 시간, 목표액 계산식은 그대로 사용합니다.

새 매물에는 `plan_version = 1`이 기록됩니다. 이 필드가 없는 저장 매물은 기존 `hall`, `rooms`, `house` 생성기를 사용합니다. 답사·본게임·물건 추첨 모두 `SiteLayout.for_lot`을 사용합니다. 내보내기에서 `*.json`을 포함한 기존 프리셋을 유지합니다.

## 확인 방법

저장소 루트에서 다음 명령을 실행합니다. P2를 실행하면 테스트용 저장 슬롯을 사용하므로 개인 저장본과 분리한 환경에서 검사하는 것이 좋습니다.

```bash
godot --headless --path demolition90 --import
godot --headless --fixed-fps 60 --path demolition90 res://tests/floorplans_test.tscn
godot --headless --fixed-fps 60 --path demolition90 res://tests/art_test.tscn
godot --headless --fixed-fps 60 --path demolition90 res://tests/p2_test.tscn
```

도면 검사는 벽 구조가 중복되는지, 잠긴 방의 안팎이 나뉘는지, 문과 금고 앞에 설 수 있는지, 큰 짐이 벽에 묻히는지 확인합니다. P2는 물건이 놓이는 자리와 실제 충돌체까지 시야가 닿는지 검사합니다. 90초 안에 목표를 달성하는 난이도는 별도 플레이 검증이 필요합니다.
