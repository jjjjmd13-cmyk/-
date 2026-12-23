class_name Catalog
extends RefCounted
## 편집 가능한 JSON 데이터를 한 번 읽어 둔다.

static var _items := {}
static var _sites := {}
static var _upgrades := {}


static func _read(path: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func items() -> Dictionary:
	if _items.is_empty():
		for row in _read("res://data/items.json"):
			_items[row.key] = ItemDef.from(row)
	return _items


static func item(key: String) -> ItemDef:
	return items()[key]


static func sites() -> Dictionary:
	if _sites.is_empty():
		for row in _read("res://data/sites.json"):
			row.tier = int(row.tier)
			row.start_price = int(row.start_price)
			_sites[row.key] = row
	return _sites


static func upgrades() -> Dictionary:
	if _upgrades.is_empty():
		for row in _read("res://data/upgrades.json"):
			for level in row.levels:
				level.price = int(level.price)
			_upgrades[row.key] = row
	return _upgrades


## 언어에 맞는 필드. 예: text(site, "history")
static func text(row: Dictionary, field: String) -> String:
	return row[field + ("_en" if GameText.locale == "en" else "_ko")]


## 메인 현장 16곳의 순서. data/sites.json에 적힌 순서 그대로다.
static func stages() -> Array:
	return sites().values().filter(func(s): return not s.has("job"))


static func jobs() -> Array:
	return sites().values().filter(func(s): return s.has("job"))
