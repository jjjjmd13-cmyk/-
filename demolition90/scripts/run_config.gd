class_name RunConfig
extends Resource
## 규칙과 경제의 임시 수치를 모아 둔 곳. data/run_config.tres 를 에디터에서 열어 고친다.
## 물건·현장·장비는 data/*.json 에 있다.

@export_group("돈 (원)")
@export var start_cash: int = 2_000_000
## 연습과 14초 재현에서만 쓰는 고정 낙찰가
@export var practice_bid: int = 700_000

@export_group("시간 (초)")
@export var run_seconds: float = 90.0
## 남은 시간이 이 값 이하가 되면 다음 경고 단계로 간다.
@export var stage_seconds: Array[float] = [60.0, 30.0, 15.0, 5.0, 0.0]
@export var load_seconds: float = 1.0
@export var leave_seconds: float = 1.0
@export var dismantle_seconds: float = 5.0
@export var worker_seconds: float = 4.0
## 도구가 줄여 주는 작업 시간 배율. 서랍에는 적용하지 않는다.
@export var tool_factor: float = 1.0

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
@export var light_level: int = 0
@export var worker: bool = false

@export_group("파손")
@export var damage_speed: float = 2.5
@export var damage_scale: float = 0.12

@export_group("현장 규칙")
## 시골집: 꺼진 마루를 건널 때의 속도 배율
@export var broken_floor_speed: float = 0.45
## 편의점: 셔터가 내려오기 시작하고 멈추는 남은 시간, 멈춘 높이(m)
@export var shutter_from: float = 75.0
@export var shutter_to: float = 20.0
@export var shutter_low: float = 1.15
## 세탁소: 물이 차기 시작하고 다 차는 남은 시간, 깊이(m), 배관이 터지는 남은 시간
@export var flood_from: float = 68.0
@export var flood_to: float = 40.0
@export var flood_depth: float = 0.16
@export var flood_bursts: Array[float] = [54.0, 38.0, 22.0]
@export var water_speed: float = 0.9
## 젖은 물건이 1초에 잃는 상태와, 젖기만 해서는 더 떨어지지 않는 하한 비율
@export var soak_rate: float = 0.03
@export var soak_floor: float = 0.4

@export_group("경매")
@export var bid_close_seconds: float = 3.0
@export var bid_open_seconds: float = 10.0
@export var bid_step_min: int = 50_000
@export var bid_step_ratio: float = 0.05

@export_group("사업")
@export var lots_per_day: int = 4
## 통과 목표: 금고와 가벽을 뺀 값진 물건 goal_items개의 겉보기 시세 합 × goal_ratio
@export var goal_items: int = 8
@export var goal_ratio: float = 0.85
## 첫 메인 현장은 연습 삼아 낮게 둔다.
@export var first_goal_ratio: float = 0.5
@export var repair_cost_ratio: float = 0.35
@export var appraise_fee_ratio: float = 0.03
@export var listing_fee_ratio: float = 0.1
@export var listing_days: int = 2
@export var exhibit_income_ratio: float = 0.004
@export var ending_exhibits: int = 5

@export_group("14초 금고 재현")
@export var repro_seconds: float = 14.0
@export var repro_rare_value: int = 300_000_000


static func load_default() -> RunConfig:
	return load("res://data/run_config.tres") as RunConfig
