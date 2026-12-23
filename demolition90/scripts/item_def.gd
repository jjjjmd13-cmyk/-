class_name ItemDef
extends RefCounted
## 물건 한 종류의 고정 데이터 (data/items.json). 개별 물건의 상태는 회차와 창고가 가진다.

var key := ""
var name_ko := ""
var name_en := ""
## 기준 시세(원, 정수)
var value := 0
## 0 일반, 1 고급, 2 희귀, 3 영웅, 4 전설, 5 유일
var rarity := 0
var look := "box"
var color := Color.WHITE
var size := Vector3.ONE * 0.2
var two_handed := false
var bag_slots := 1
var van_units := 1
## 1이면 잘 깨진다.
var fragile := 0.3
var fake_chance := 0.0
var parts: Array = []
var pools: Array = []
var unique_site := ""


static func from(data: Dictionary) -> ItemDef:
	var def := ItemDef.new()
	for field in data:
		match field:
			"color":
				def.color = Color(data.color)
			"size":
				def.size = Vector3(data.size[0], data.size[1], data.size[2])
			"value", "rarity", "bag_slots", "van_units":
				def.set(field, int(data[field]))
			_:
				def.set(field, data[field])
	return def


func display_name() -> String:
	return name_en if GameText.locale == "en" else name_ko
