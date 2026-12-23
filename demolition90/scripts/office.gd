class_name Office
extends CanvasLayer
## 사무실: 매물, 경매, 창고와 감정, 전시관, 장비, 도감, 장부. 돈과 소유권은 Profile만 바꾼다.

signal survey_requested(lot: Dictionary)
signal depart_requested
signal title_requested
signal sound(name: String)

const TABS := ["lots", "storage", "museum", "gear", "codex", "ledger"]

var profile: Profile
var tab := "lots"
var auction: Auction
var note := ""

var _root := ColorRect.new()
var _head: HBoxContainer
var _tabs: HBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer
var _bid := {}


func _init() -> void:
	layer = 5
	_root.color = Color("121213")
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	add_child(_root)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 70)
	pad.add_theme_constant_override("margin_top", 34)
	pad.add_theme_constant_override("margin_bottom", 34)
	_root.add_child(pad)
	var col := UiKit.column(pad, 16)
	_head = UiKit.row(col, 40)
	_tabs = UiKit.row(col, 8)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_body = UiKit.column(_scroll, 12)
	hide()


func open(p: Profile, p_tab := "lots", p_note := "") -> void:
	profile = p
	tab = p_tab
	note = p_note
	auction = null
	refresh(true)
	show()


func refresh(top := false) -> void:
	var keep := 0 if top else _scroll.scroll_vertical
	UiKit.clear(_head)
	UiKit.clear(_tabs)
	UiKit.clear(_body)
	var d := profile.d
	UiKit.label(_head, GameText.t("day") % d.day, 34, UiKit.AMBER)
	UiKit.label(_head, "%s  %s" % [GameText.t("cash"), GameText.won(d.cash)], 34)
	UiKit.label(_head, "%s  %s" % [GameText.t("sales_total"), GameText.short(d.total_sales)], 24, UiKit.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if auction:
		_draw_auction()
		return
	for key in TABS:
		var b := UiKit.button(_tabs, GameText.t("tab_" + key), func():
			tab = key
			note = ""
			refresh(true))
		b.toggle_mode = true
		b.button_pressed = key == tab
	UiKit.button(_tabs, GameText.t("to_menu"), func(): title_requested.emit())
	if note:
		UiKit.label(_body, note, 24, UiKit.AMBER)
	for line in d.last_report:
		var item_name: String = Catalog.item(line.item).display_name() if line.item else ""
		match line.kind:
			"sold":
				UiKit.label(_body, GameText.t("rep_sold") % [item_name, GameText.short(line.amount)], 22, UiKit.GOOD)
			"unsold":
				UiKit.label(_body, GameText.t("rep_unsold") % item_name, 22, UiKit.DIM)
			"exhibit":
				UiKit.label(_body, GameText.t("rep_exhibit") % GameText.short(line.amount), 22, UiKit.GOOD)
	call("_tab_" + tab)
	await get_tree().process_frame
	_scroll.scroll_vertical = keep


func _act(ok: bool, sound_name := "cash") -> void:
	sound.emit(sound_name if ok else "deny")
	note = ""
	refresh()


# --- 매물 -------------------------------------------------------------------

func _tab_lots() -> void:
	var d := profile.d
	if d.active:
		_draw_won()
		return
	if d.runs == 0:
		UiKit.label(_body, GameText.t("help"), 22, UiKit.DIM)
	var full := profile.storage_full()
	if full:
		UiKit.label(_body, GameText.t("storage_over"), 24, UiKit.BAD)
	if d.ending:
		UiKit.label(_body, GameText.t("endless") % profile.market_scale(), 20, UiKit.AMBER)
	else:
		_draw_stages()
	if profile.can_end():
		var c := UiKit.card(_body, UiKit.GOOD)
		UiKit.label(c, GameText.t("res_last"), 32, UiKit.GOOD)
		UiKit.button(UiKit.row(c), GameText.t("to_ending"), func(): ending_requested.emit())
	for lot in d.lots:
		var site: Dictionary = Catalog.sites()[lot.site]
		var c := UiKit.card(_body, UiKit.RARITY[site.tier])
		var top := UiKit.row(c, 24)
		UiKit.label(top, Catalog.text(site, "name"), 32)
		if lot.get("kind") == "main":
			UiKit.label(top, GameText.t("stage_no") % [d.stage + 1, Catalog.stages().size()], 20, UiKit.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UiKit.label(c, Catalog.text(site, "history"), 22, Color("d6d0c0"))
		UiKit.label(c, GameText.t("lot_look") % Catalog.text(site, "clue"), 20, UiKit.DIM)
		if lot.get("goal", 0) > 0:
			UiKit.label(c, GameText.t("pass_goal") % GameText.short(lot.goal), 24, UiKit.GOOD)
		if site.has("rule"):
			UiKit.label(c, GameText.t("rule_" + site.rule), 21, UiKit.AMBER)
		if lot.get("retry", 0) > 0:
			UiKit.label(c, GameText.t("retry_note"), 21, UiKit.AMBER)
			var again := UiKit.row(c, 24)
			UiKit.button(again, GameText.t("retry_go"), func(): _act(profile.take_retry(), "gavel"), not full)
			UiKit.button(again, GameText.t("survey"), func(): survey_requested.emit(lot))
			continue
		var info := UiKit.row(c, 24)
		UiKit.label(info, GameText.t("lot_price") % GameText.short(lot.start_price), 24, UiKit.AMBER if lot.start_price <= d.cash else UiKit.BAD)
		UiKit.label(info, GameText.t("lot_unknown") if site.range_hidden else GameText.t("lot_range") % [GameText.short(lot.range_low), GameText.short(lot.range_high)], 22)
		UiKit.button(info, GameText.t("survey"), func(): survey_requested.emit(lot))
		UiKit.button(info, GameText.t("go_bid"), func(): start_auction(lot), lot.start_price <= d.cash and not full)
		if lot.start_price > d.cash:
			UiKit.label(c, GameText.t("not_enough_cash"), 19, UiKit.BAD)
	if d.lots.is_empty() and not profile.can_end():
		UiKit.label(_body, GameText.t("no_lots"))
	UiKit.label(_body, GameText.t("job_head"), 24, UiKit.DIM)
	for site in profile.jobs():
		var c := UiKit.card(_body)
		var row := UiKit.row(c, 24)
		UiKit.label(row, Catalog.text(site, "name"), 26)
		UiKit.label(row, Catalog.text(site, "history"), 20, UiKit.DIM).size_flags_stretch_ratio = 3
		UiKit.button(row, GameText.t("job_go"), func(): _act(profile.take_job(site.key), "gavel"), not full)
	UiKit.button(UiKit.row(_body), GameText.t("skip_day"), func():
		profile.skip_day()
		note = ""
		refresh(true))


## 메인 현장 16곳의 진행 상황
func _draw_stages() -> void:
	var grid := GridContainer.new()
	grid.columns = 8
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	var all := Catalog.stages()
	for i in all.size():
		var state := "done" if i < profile.d.stage else ("now" if i == profile.d.stage else "locked")
		var color: Color = {done = UiKit.GOOD, now = UiKit.AMBER, locked = Color("4a4945")}[state]
		var c := UiKit.card(grid, color)
		UiKit.label(c, "%d. %s" % [i + 1, Catalog.text(all[i], "name")], 18, Color.WHITE if state != "locked" else UiKit.DIM)
		UiKit.label(c, GameText.t("stage_" + state), 16, color if state != "locked" else UiKit.DIM)


func _draw_won() -> void:
	var a: Dictionary = profile.d.active
	var site: Dictionary = Catalog.sites()[a.lot.site]
	var cfg := profile.run_config()
	var c := UiKit.card(_body, UiKit.GOOD)
	UiKit.label(c, GameText.t("won_title") % Catalog.text(site, "name") if a.price > 0 else Catalog.text(site, "name"), 40, UiKit.GOOD)
	UiKit.label(c, GameText.t("won_info") % [GameText.short(a.price), GameText.won(profile.cash()), cfg.bag_slots, cfg.van_capacity], 26)
	if a.lot.get("goal", 0) > 0:
		UiKit.label(c, GameText.t("pass_goal") % GameText.short(a.lot.goal), 26, UiKit.GOOD)
	if site.has("rule"):
		UiKit.label(c, GameText.t("rule_" + site.rule), 22, UiKit.AMBER)
	UiKit.label(c, GameText.t("lot_look") % Catalog.text(site, "clue"), 22, UiKit.DIM)
	var row := UiKit.row(c)
	UiKit.button(row, GameText.t("depart"), func(): depart_requested.emit())
	UiKit.button(row, GameText.t("survey"), func(): survey_requested.emit(a.lot))


# --- 경매 -------------------------------------------------------------------

func start_auction(lot: Dictionary, seed_value := -1) -> void:
	if profile.d.active or lot not in profile.d.lots:
		return
	auction = Auction.new(lot, profile.config, seed_value if seed_value >= 0 else hash("%s/%d" % [lot.id, profile.d.day]))
	auction.bid_placed.connect(func(_who, _price): sound.emit("bid"))
	auction.ended.connect(_on_auction_end)
	refresh(true)


func _draw_auction() -> void:
	var site: Dictionary = Catalog.sites()[auction.lot.site]
	var c := UiKit.card(_body, UiKit.AMBER)
	UiKit.label(c, GameText.t("auction") % Catalog.text(site, "name"), 40, UiKit.AMBER)
	UiKit.label(c, GameText.t("lot_unknown") if site.range_hidden else GameText.t("lot_range") % [GameText.short(auction.lot.range_low), GameText.short(auction.lot.range_high)], 22, UiKit.DIM)
	_bid = {}
	_bid.price = UiKit.label(c, "", 48)
	_bid.timer = UiKit.label(c, "", 26)
	var people := UiKit.row(c, 16)
	_bid.people = {}
	for npc in auction.npcs + [{key = "player"}]:
		_bid.people[npc.key] = UiKit.label(people, _bidder(npc.key), 24, UiKit.DIM, true)
	_bid.after = UiKit.label(c, "", 24)
	var row := UiKit.row(c, 14)
	_bid.button = UiKit.button(row, "", func():
		if not auction.bid(profile.cash()):
			sound.emit("deny"))
	_bid.fold = UiKit.button(row, GameText.t("fold"), func(): auction.fold())
	_bid.button.grab_focus()
	_update_auction()


static func _bidder(key: String) -> String:
	return GameText.t("you" if key == "player" else "npc_" + key)


func _process(delta: float) -> void:
	if visible and auction and not auction.outcome:
		auction.tick(delta)
		if auction and not auction.outcome:
			_update_auction()


func _update_auction() -> void:
	var a := auction
	_bid.price.text = "%s   %s" % [GameText.t("bid_now"), GameText.won(a.price) if a.leader else GameText.t("bid_none")]
	var limit := profile.config.bid_close_seconds if a.leader else profile.config.bid_open_seconds
	_bid.timer.text = GameText.t("bid_timer") % maxf(0, limit - a.idle)
	for key in _bid.people:
		_bid.people[key].add_theme_color_override("font_color", UiKit.AMBER if key == a.leader else UiKit.DIM)
	var why := a.block_reason(profile.cash())
	_bid.button.text = GameText.t("bid_next") % GameText.won(a.next_price())
	_bid.button.disabled = why != ""
	_bid.fold.disabled = a.leader == "player"
	_bid.after.text = GameText.t(why) if why else GameText.t("bid_after") % GameText.won(profile.cash() - a.next_price())


func _on_auction_end(outcome: String) -> void:
	sound.emit("gavel")
	var lot := auction.lot
	var ok := true
	if outcome == "won":
		ok = profile.win_lot(lot, auction.price)
	else:
		profile.lose_lot(lot)
	auction = null
	tab = "lots"
	note = GameText.t("out_" + outcome) if ok else GameText.t("not_enough_cash")
	refresh.call_deferred(true)


# --- 창고 -------------------------------------------------------------------

func _tab_storage() -> void:
	var p := profile
	var ids: Array = p.d.items.keys().filter(func(id): return p.d.items[id].state != "exhibit")
	var top := UiKit.row(_body, 14)
	UiKit.label(top, GameText.t("storage_count") % [p.d.items.size(), int(p.level_value("business"))], 24, UiKit.BAD if p.storage_full() else UiKit.DIM)
	UiKit.button(top, GameText.t("appraise_all"), func():
		var any := false
		for id in p.storage_ids():
			if p.appraise_fee(id) == 0:
				any = p.appraise(id) or any
		_act(any, "pick"))
	UiKit.button(top, GameText.t("sell_junk"), func():
		var any := false
		for id in p.storage_ids():
			if p.d.items[id].appraised and Catalog.item(p.d.items[id].key).rarity <= 1:
				any = p.sell(id) or any
		_act(any))
	if ids.is_empty():
		UiKit.label(_body, GameText.t("storage_empty"))
	ids.sort_custom(func(a, b): return p.look_value(a) > p.look_value(b))
	for id in ids:
		_draw_item(id)


func _draw_item(id: String) -> void:
	var p := profile
	var it: Dictionary = p.d.items[id]
	var def := Catalog.item(it.key)
	var c := UiKit.card(_body, UiKit.RARITY[def.rarity] if it.appraised else Color("55534c"))
	var top := UiKit.row(c, 20)
	UiKit.label(top, def.display_name(), 27)
	UiKit.label(top, GameText.t("r_%d" % def.rarity) if it.appraised else GameText.t("unknown"), 21, UiKit.RARITY[def.rarity] if it.appraised else UiKit.DIM)
	UiKit.label(top, GameText.t("cond") % roundi(it.condition * 100), 21)
	if it.appraised:
		UiKit.label(top, GameText.t("genuine" if it.authentic else "fake"), 21, UiKit.GOOD if it.authentic else UiKit.BAD)
		UiKit.label(top, GameText.t("worth") % GameText.won(p.true_value(id)), 23, UiKit.AMBER)
	else:
		var e := p.estimate(id)
		UiKit.label(top, GameText.t("est") % [GameText.short(e[0]), GameText.short(e[1])], 21)
	var row := UiKit.row(c)
	match it.state:
		"listed":
			UiKit.label(row, GameText.t("listed") % it.due, 21, UiKit.AMBER)
		"exhibit":
			UiKit.button(row, GameText.t("do_unexhibit"), func(): _act(p.unexhibit(id), "pick"))
		_:
			if not it.appraised:
				var fee := p.appraise_fee(id)
				UiKit.button(row, GameText.t("do_appraise") % (GameText.short(fee) if fee else "(%s)" % GameText.t("free")), func(): _act(p.appraise(id), "pick"), fee <= p.cash())
			elif p.can_repair(id):
				var cost := p.repair_cost(id)
				var gain := roundi(it.value * (p.repair_target(id) - it.condition) * (1.0 if it.authentic else Profile.FAKE_RATIO))
				UiKit.button(row, GameText.t("do_repair") % [GameText.short(cost), roundi(p.repair_target(id) * 100), GameText.short(gain)], func(): _act(p.repair(id), "work"), cost <= p.cash())
			UiKit.button(row, GameText.t("do_sell") % GameText.won(p.offer(id)), func(): _act(p.sell(id)))
			if it.appraised and it.authentic:
				if def.rarity >= 2:
					UiKit.button(row, GameText.t("do_list"), func(): _act(p.list_item(id), "gavel"))
				UiKit.button(row, GameText.t("do_exhibit"), func(): _act(p.exhibit(id), "load"))


func _tab_museum() -> void:
	var p := profile
	var g := p.grand_progress()
	if p.d.grand:
		UiKit.label(_body, GameText.t("grand_done"), 28, UiKit.AMBER)
	else:
		UiKit.label(_body, GameText.t("goal") % [g.need, g.exhibits, g.need, "○" if g.house else "×"], 24, UiKit.AMBER)
		if p.d.ending and p.grand_ready():
			UiKit.button(_body, GameText.t("grand_open"), func():
				if p.open_grand():
					sound.emit("cash")
					ending_requested.emit())
	UiKit.label(_body, GameText.t("museum_income") % GameText.won(p.exhibit_income()), 22, UiKit.DIM)
	if p.exhibit_ids().is_empty():
		UiKit.label(_body, GameText.t("museum_empty"))
	for id in p.exhibit_ids():
		_draw_item(id)


signal ending_requested


func _tab_gear() -> void:
	for key in Catalog.upgrades():
		var row_data: Dictionary = Catalog.upgrades()[key]
		var now: Dictionary = row_data.levels[profile.level(key)]
		var next := profile.next_level(key)
		var c := UiKit.card(_body, UiKit.RARITY[profile.level(key) * 2])
		var top := UiKit.row(c, 20)
		UiKit.label(top, Catalog.text(row_data, "name"), 27)
		UiKit.label(top, "%s  %s  ·  %s" % [GameText.t("now"), Catalog.text(now, "name"), Catalog.text(now, "effect")], 21)
		var row := UiKit.row(c)
		if next:
			UiKit.label(row, "%s  %s  ·  %s" % [GameText.t("next"), Catalog.text(next, "name"), Catalog.text(next, "effect")], 21, UiKit.AMBER)
			UiKit.button(row, GameText.t("buy") % GameText.short(next.price), func(): _act(profile.buy_upgrade(key)), next.price <= profile.cash())
		else:
			UiKit.label(row, GameText.t("max_level"), 21, UiKit.GOOD)


func _tab_codex() -> void:
	var known: Dictionary = profile.d.codex
	var all := Catalog.items().values().filter(func(def): return def.key != "dummy")
	UiKit.label(_body, GameText.t("codex_count") % [known.size(), all.size()], 26, UiKit.AMBER)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	all.sort_custom(func(a, b): return a.rarity * 1e9 + a.value * 1e-3 > b.rarity * 1e9 + b.value * 1e-3)
	for def: ItemDef in all:
		var found := known.has(def.key)
		var c := UiKit.card(grid, UiKit.RARITY[def.rarity] if found else Color("2c2c2d"))
		UiKit.label(c, def.display_name() if found else "???", 22, Color.WHITE if found else UiKit.DIM)
		UiKit.label(c, "%s   %s" % [GameText.t("r_%d" % def.rarity), GameText.t("codex_best") % GameText.short(known[def.key]) if found else ""], 17, UiKit.RARITY[def.rarity])


func _tab_ledger() -> void:
	var rows: Array = profile.d.ledger.duplicate()
	rows.reverse()
	for e in rows:
		var row := UiKit.row(_body, 20)
		UiKit.label(row, GameText.t("day") % e.day, 20, UiKit.DIM)
		var what := ""
		if e.kind == "upgrade":
			what = Catalog.text(Catalog.upgrades()[e.item], "name")
		elif Catalog.items().has(e.item):
			what = Catalog.item(e.item).display_name()
		elif Catalog.sites().has(e.item):
			what = Catalog.text(Catalog.sites()[e.item], "name")
		UiKit.label(row, GameText.t("l_" + e.kind), 20)
		UiKit.label(row, what, 20)
		UiKit.label(row, ("+" if e.amount > 0 else "") + GameText.won(e.amount), 20, UiKit.GOOD if e.amount > 0 else UiKit.BAD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UiKit.label(row, GameText.won(e.balance), 20, UiKit.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
