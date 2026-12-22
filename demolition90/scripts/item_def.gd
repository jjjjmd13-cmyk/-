class_name ItemDef
extends Resource
## 물건 한 종류의 고정 데이터. 회차별 상태(위치 등)는 RunController가 가진다.

@export var key: String = ""
@export var name_ko: String = ""
@export var name_en: String = ""
## 판매가(원, 정수)
@export var value: int = 0
## true면 양손 운반, false면 가방에 넣는다.
@export var two_handed: bool = false
@export var bag_slots: int = 1
@export var van_units: int = 1
@export var size: Vector3 = Vector3(0.2, 0.1, 0.15)
@export var color: Color = Color.WHITE


func display_name() -> String:
	return name_en if GameText.locale == "en" else name_ko
