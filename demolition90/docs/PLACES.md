# 철거까지 90초 · 현장과 반출품

은하오락실을 제외한 메인 현장 15곳과 작은 의뢰 4곳의 가구, 마감, 조명을 바꿨습니다. 시골집은 한지와 나무, 폐병원은 청자색 타일과 금속, 카지노는 자두색 벽지와 황동을 중심으로 구성했습니다. [프로젝트](../project.godot)를 Godot에서 가져오면 모델과 재질이 연결됩니다. 별도 압축 파일을 풀 필요가 없습니다.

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

[`EunhaArt/Parts`](../EunhaArt/Parts) 안에서 각 묶음의 `.gltf`, 같은 이름의 `.bin`, `maps`와 `finishes` 폴더를 함께 유지합니다. MainStreet, City, Grand, Jobs, RoutesA, RoutesB, Shops, Suites는 정점 색을 담은 `InteriorTints.bin`도 공유합니다. [Art.piece](../scripts/art.gd)는 묶음을 처음 쓸 때 모델 이름별로 메시를 저장하고 이후 인스턴스에서 공유합니다. 묶음의 각 모델은 변환이 적용된 단일 메시 노드입니다. 앞면은 +Z, 위는 +Y이고 1단위가 1m입니다.

| 묶음 | 구성과 교체 기준 |
|---|---|
| Finds · Curios · Treasures | 새 반출품 32종, 27종, 19종. 노드 이름은 `loot_<물건 키>`이며 원점은 크기 상자의 중심입니다. `items.json`의 크기를 유지합니다. 같은 키로 된 개별 glTF가 있으면 해당 모델을 우선합니다. |
| Furniture · Shops · Suites | 기본 가구 16종과 현장별 변형 57종. 전용 교체 모델이 없는 가구는 `prop_<현장 키>_<가구 종류>`를 찾고 없으면 `prop_<가구 종류>`를 사용합니다. 바닥 중앙에 원점을 두고 반출품이 놓이는 윗면을 비워 둡니다. |
| Joinery · Cabinetry · Equipment | 나무 침대, 병상, 책걸상, 소파, 진열장, 카운터, 세탁기, 카드 테이블 등입니다. 가구의 원점과 기존 충돌 범위를 유지합니다. |
| Groceries · Workshop | 편의점의 양면 상품 진열대, 창고의 철제 선반과 짐, PC방의 의자와 헤드셋입니다. |
| Luminaires · Outlook · Greenery | 조명 12종과 창가 커튼, 블라인드, 담장과 나무 등입니다. 물건을 던지는 창에는 블라인드를 달지 않습니다. |
| finishes | 벽지, 타일, 석재, 목재 등 마감 8종입니다. 기본색, 법선(`_n`), 거칠기(`_r`) 텍스처를 한 세트로 사용합니다. |
| Fixtures | 목재, 철제, 장식형 3가지 마감으로 만든 문짝·서랍장·서랍·가벽 몰딩입니다. 기존 부모 노드가 열리고 닫힙니다. |
| RoutesA · RoutesB | 현장별 문틀·몰딩·바닥·상징물과 크루즈 갑판·부두입니다. 각 도면의 벽과 문 위치에 맞춰 뒀습니다. |
| MainStreet · City · Grand · Jobs | 건물은 출입구, 안쪽 벽, 좌우 벽, 바닥, 천장, 관리실을 나누고 복도형은 방 장식을 추가했습니다. 현장별 깊이와 문 위치에 맞춘 모델이므로 구조를 변경할 때 장식도 점검합니다. |
| maps/D90_Type.png · maps/D90_Canvas.png | 새로 제작한 간판·상품 라벨·계기판과 그림 4점을 모은 텍스처입니다. 그림에는 생성형 AI로 제작한 가상 자화상, 풍경 유화, 산수화, 선박 포스터가 들어 있습니다. |

[GenericSite](../scripts/generic_site.gd)의 `FINISH`는 건물과 기존 가구 묶음을 지정합니다. [interiors.json](../data/interiors.json)에서 현장별 재료, 무늬 크기, 색, 조명 종류와 밝기를 설정합니다. [InteriorStyle](../scripts/interior_style.gd)의 `prop`이 현장과 가구 종류에 맞는 교체 모델을 선택합니다. 교체 모델이 없으면 기존 가구를 씁니다. [Site](../scripts/site.gd)의 `_fixture`는 문과 서랍 마감을 결정합니다.

장식에는 별도 충돌체가 없습니다. 은하오락실, 금고, 차량은 기존 모델을 사용합니다. 크루즈에만 부두가 붙습니다. 그림자를 표시하는 실내 점광원 수는 그래픽 품질 설정에 따라 달라집니다.

## 검증

저장소 루트에서 다음 명령으로 가져오기와 현장 검사를 실행합니다.

```bash
godot --headless --path demolition90 --import
godot --headless --fixed-fps 60 --path demolition90 res://tests/art_test.tscn
godot --headless --path demolition90 --script res://tests/interiors_test.gd
```

Linux용 Godot 4.8에서 화면 출력 없이 검사했습니다.

- 시드 77로 변경 전후 19개 현장을 비교했습니다. 가구 226개의 위치와 방향, 충돌체 1,557개의 설정이 일치했습니다.
- 신규 배치 세 가지와 구형 배치를 포함해 총 76개 배치에서 가구 873개, 교체 모델 17종, 조명 12종을 검사했습니다.
- 도면 19개와 출입구 54개를 검사했습니다. P2 검사에서 은하오락실을 제외한 19곳의 세 가지 배치에 놓인 반출 대상 1,468개를 모두 집을 수 있었습니다.
- 아트, 규칙, 도면, P1, P2, P3, 실내 검사 모두 통과했습니다. 일부 실행에서 종료 시 오디오 리소스 경고가 있었고 규칙과 P1 재검사에서는 재현되지 않았습니다.

Windows용 Godot 4.3의 Forward+ 화면, 조명 품질과 프레임 속도는 별도 확인이 필요합니다.
