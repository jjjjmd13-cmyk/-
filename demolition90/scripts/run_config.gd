class_name RunConfig
extends Resource
## 임시 수치와 장비 성능을 모아 둔 곳. data/arcade_config.tres 를 에디터에서 열어 고친다.

@export_group("돈 (원)")
@export var start_cash: int = 2_000_000
## P1은 고정 낙찰가. P2에서 실제 경매로 바꾼다.
@export var bid_price: int = 700_000

@export_group("시간 (초)")
@export var run_seconds: float = 90.0
## 남은 시간이 이 값 이하가 되면 다음 경고 단계로 간다.
@export var stage_seconds: Array[float] = [60.0, 30.0, 15.0, 5.0, 0.0]
@export var safe_seconds: float = 8.0
@export var drawer_seconds: float = 1.0
@export var load_seconds: float = 1.0
@export var leave_seconds: float = 1.0

@export_group("이동 (m/s)")
@export var walk_speed: float = 2.8
@export var run_speed: float = 4.25
@export var carry_speed: float = 2.3
@export var crouch_speed: float = 1.5
@export var acceleration: float = 40.0
@export var throw_speed: float = 6.5

@export_group("장비")
@export var bag_slots: int = 6
@export var van_capacity: int = 24
@export var reach: float = 2.3

@export_group("14초 금고 재현")
@export var repro_seconds: float = 14.0
@export var repro_rare_value: int = 300_000_000

@export_group("물건")
@export var items: Array[ItemDef] = []
## 재현 시나리오에서만 가방에 넣는 판매가 0원 검사용 물건
@export var dummy_item: ItemDef


static func load_default() -> RunConfig:
	return load("res://data/arcade_config.tres") as RunConfig
