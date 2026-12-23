# 철거까지 90초 · 현장과 반출품

은하오락실에 이어 메인 현장 15곳과 작은 의뢰 4곳에 전용 장식을 추가했습니다. [프로젝트](../project.godot)를 Godot에서 가져오면 모델과 재질이 연결됩니다. 별도 압축 파일을 풀 필요가 없습니다.

[20곳의 배치도와 반출 경로 보기](MAPS.md)

## 현장 둘러보기

아래 이미지는 게임에서 시드 77로 생성한 장면의 모델과 위치, 회전을 읽어 Blender에서 렌더링한 미리보기입니다. 조명과 카메라, 표면 표현이 실제 플레이와 다릅니다. HUD는 제외했고 문 위의 표지는 한글로 표시했습니다. 이미지를 누르면 크게 볼 수 있습니다.

### 메인 현장

| | |
|---|---|
| **시골집**<br>[![시골집](places/D90_country_house.jpg)](places/D90_country_house.jpg) | **편의점**<br>[![편의점](places/D90_store.jpg)](places/D90_store.jpg) |
| **세탁소**<br>[![세탁소](places/D90_laundry.jpg)](places/D90_laundry.jpg) | **작은 식당**<br>[![작은 식당](places/D90_diner.jpg)](places/D90_diner.jpg) |
| **폐업한 PC방**<br>[![폐업한 PC방](places/D90_pcroom.jpg)](places/D90_pcroom.jpg) | **모텔**<br>[![모텔](places/D90_motel.jpg)](places/D90_motel.jpg) |
| **폐교**<br>[![폐교](places/D90_school.jpg)](places/D90_school.jpg) | **폐병원**<br>[![폐병원](places/D90_hospital.jpg)](places/D90_hospital.jpg) |
| **백화점**<br>[![백화점](places/D90_department.jpg)](places/D90_department.jpg) | **폐업 호텔**<br>[![폐업 호텔](places/D90_hotel.jpg)](places/D90_hotel.jpg) |
| **카지노**<br>[![카지노](places/D90_casino.jpg)](places/D90_casino.jpg) | **은행**<br>[![은행](places/D90_bank.jpg)](places/D90_bank.jpg) |
| **수집가의 대저택**<br>[![수집가의 대저택](places/D90_mansion.jpg)](places/D90_mansion.jpg) | **사설 박물관**<br>[![사설 박물관](places/D90_museum.jpg)](places/D90_museum.jpg) |
| **초호화 크루즈**<br>[![초호화 크루즈](places/D90_cruise.jpg)](places/D90_cruise.jpg) |   |

### 작은 의뢰

| | |
|---|---|
| **빈집 정리**<br>[![빈집 정리](places/D90_job_house.jpg)](places/D90_job_house.jpg) | **임대 창고 정리**<br>[![임대 창고 정리](places/D90_job_storage.jpg)](places/D90_job_storage.jpg) |
| **사무실 정리**<br>[![사무실 정리](places/D90_job_office.jpg)](places/D90_job_office.jpg) | **별장 정리**<br>[![별장 정리](places/D90_job_villa.jpg)](places/D90_job_villa.jpg) |

## 모델을 바꿀 때

[`EunhaArt/Parts`](../EunhaArt/Parts) 안에서 각 묶음의 `.gltf`, 같은 이름의 `.bin`, `maps` 폴더를 함께 유지합니다. [Art.piece](../scripts/art.gd)는 묶음을 처음 쓸 때 모델 이름별로 메시를 저장하고 이후 인스턴스에서 공유합니다. 묶음의 각 모델은 변환이 적용된 단일 메시 노드입니다. 앞면은 +Z, 위는 +Y이고 1단위가 1m입니다.

| 묶음 | 구성과 교체 기준 |
|---|---|
| Finds · Curios · Treasures | 새 반출품 32종, 27종, 19종. 노드 이름은 `loot_<물건 키>`이며 원점은 크기 상자의 중심입니다. `items.json`의 크기를 유지합니다. 같은 키로 된 개별 glTF가 있으면 해당 모델을 우선합니다. |
| Furniture · Shops · Suites | 기본 가구 16종과 현장별 변형 57종. `prop_<현장 키>_<가구 종류>`를 먼저 찾고 없으면 `prop_<가구 종류>`를 사용합니다. 바닥 중앙에 원점을 두고 반출품이 놓이는 윗면을 비워 둡니다. |
| Fixtures | 목재, 철제, 장식형 3가지 마감으로 만든 문짝·서랍장·서랍·가벽 몰딩입니다. 기존 부모 노드가 열리고 닫힙니다. |
| RoutesA · RoutesB | 현장별 문틀·몰딩·바닥·상징물과 크루즈 갑판·부두입니다. 각 도면의 벽과 문 위치에 맞춰 뒀습니다. |
| MainStreet · City · Grand · Jobs | 건물은 출입구, 안쪽 벽, 좌우 벽, 바닥, 천장, 관리실을 나누고 복도형은 방 장식을 추가했습니다. 현장별 깊이와 문 위치에 맞춘 모델이므로 구조를 변경할 때 장식도 점검합니다. |
| maps/D90_Type.png · maps/D90_Canvas.png | 새로 제작한 간판·상품 라벨·계기판과 그림 4점을 모은 텍스처입니다. 그림에는 생성형 AI로 제작한 가상 자화상, 풍경 유화, 산수화, 선박 포스터가 들어 있습니다. |

[GenericSite](../scripts/generic_site.gd)의 `FINISH`에서 장소별 묶음, 몰딩과 조명 색을 정합니다. [Site](../scripts/site.gd)의 `_fixture`에서 문과 서랍의 마감을 고릅니다. 장식은 기존 벽과 가구에 붙으며 충돌체를 생성하지 않습니다. 기존 은하오락실과 금고, 차량은 원래 모델을 사용합니다. 새 도면과 함께 사용하는 부두는 크루즈에만 표시됩니다.

## 검증

저장소 루트에서 다음 명령으로 새 모델과 실제 현장 연결을 검사할 수 있습니다.

```bash
godot --headless --path demolition90 --import
godot --headless --fixed-fps 60 --path demolition90 res://tests/art_test.tscn
```

Linux의 Godot 4.8에서 시드 77로 반출품 78종의 크기와 원점, 현장 19곳의 장식, 가구 배치 226개, 여닫이 102개의 열림을 확인했습니다. 테스트용 한글 폰트를 사용했고 저장소의 폰트는 변경하지 않았습니다. 전용 도면 19개와 출입구 54개를 검사했습니다. P1·P2·P3 및 경제 테스트도 통과했습니다. P1과 P3 종료 시 남은 리소스 메시지는 변경 전 코드에서도 동일하게 나타났습니다.

출시 대상인 Windows Godot 4.3 Forward+에서는 직접 실행해 보지 못했습니다. 기존 성능 측정 메뉴로 진열장이 많이 배치된 백화점·박물관을 확인하고, 야외에서 실내로 들어올 때 반출품과 배경이 쉽게 구분되는지 점검하는 것을 권합니다.
