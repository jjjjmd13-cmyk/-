extends "res://tests/capture.gd"
## 사무실·경매·다른 현장 캡처. 인자: 저장폴더 부분(office | 현장 이름들)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0]
	main = Main.new()
	add_child(main)
	await get_tree().process_frame
	if args[1] == "office":
		await office()
	elif args[1] == "flow":
		await flow()
	elif args[1] == "rules":
		await rules()
	elif args[1] == "bench":
		var bench := Benchmark.new()
		add_child(bench)
		print("gd: ", await bench.measure(main, 0.2))
	else:
		for key in args.slice(1):
			await one_site(key)
	main._clear_run()
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()


## 메인 현장 진행 화면
func flow() -> void:
	var p := Profile.create(main.config, 4)
	p.d.seed = 7
	p.d.main_lot = {}
	p.new_day_lots()
	main.profile = p
	main.enter_office()
	await shot("40_first_stage")
	p.win_lot(p.d.lots[0], 900000)
	main.start_career_run()
	main.start_clock()
	for id in main.run.items:
		if main.run.items[id].container == "" and main.run.cargo_units() < 1 and main.run.worth(id) < main.hud.goal * 0.6:
			main.run._move(id, RunController.Loc.CARGO)
	await shot("41_hud_goal")
	main.run.abandon()
	await shot("42_result_fail")
	main._on_menu("to_office")
	await shot("43_retry")
	p.take_retry()
	main.start_career_run()
	main.start_clock()
	for id in main.run.items:
		main.run._move(id, RunController.Loc.CARGO)
	main.run.abandon()
	await shot("44_result_pass")
	p.d.stage = 9
	p.d.cash = 41_000_000
	p.d.main_lot = {}
	p.new_day_lots()
	main._on_menu("to_office")
	main.enter_office()
	GameText.locale = "en"
	main.office.refresh(true)
	await shot("45_stage10_en")
	GameText.locale = "ko"
	p.d.stage = 16
	p.d.grand = true
	main.show_ending()
	await shot("46_ending")
	for ext in ["", ".bak"]:
		if FileAccess.file_exists(Profile.path(4) + ext):
			DirAccess.remove_absolute(Profile.path(4) + ext)


func office() -> void:
	main.menus._open_sub("settings")
	await shot("20_settings")
	main.menus._swap("keys")
	await shot("21_keys")
	var p := Profile.create(main.config, 9)
	p.d.cash = 60_000_000
	p.d.total_sales = 70_000_000
	p.d.lots.clear()
	p.skip_day()
	main.profile = p
	main.enter_office()
	await shot("22_lots")
	main.office.start_auction(p.d.lots[0], 5)
	main.office.auction.bid(p.cash())
	for i in 40:
		main.office._process(0.05)
	await shot("23_auction")
	main.office.auction = null
	p.d.active = {lot = LotGenerator.practice_lot(), price = 700000, state = "running", cargo = [], run_id = "RUN-C"}
	var list := []
	for k in ["u_galaxy", "celadon", "rare_pack", "neon_sign", "handheld", "board", "necklace"]:
		list.append({id = "c/" + k, key = k, value = Catalog.item(k).value, condition = 0.72, authentic = k != "celadon"})
	var ids := p.settle(list)
	for i in 5:
		p.appraise(ids[i])
	p.exhibit(ids[0])
	p.buy_upgrade("bag")
	for tab in Office.TABS.slice(1):
		main.enter_office(tab)
		await shot("24_" + tab)
	main.office.hide()
	main.menus.open("ending", p)
	await shot("25_ending")
	for ext in ["", ".bak"]:
		if FileAccess.file_exists(Profile.path(9) + ext):
			DirAccess.remove_absolute(Profile.path(9) + ext)


## 특별 규칙 현장과 연습 메뉴
func rules() -> void:
	await shot("50_title")
	main.practice("country_house", 77)
	await shot("51_ready")
	main.start_clock()
	for z in range(-6, 0):
		main.site.rule._break(Vector2i(1 if z > -4 else 0, z))
	await at(55, Vector3(1.6, 0, -5.4), Vector3(1.8, 0.2, 0))
	await shot("52_floor")
	main.practice("store", 77)
	main.start_clock()
	await at(62, Vector3(1.0, 0, -4.2), Vector3(1.9, 1.5, 0))
	await shot("53_shutter_high")
	await at(22, Vector3(1.8, 0, -3.4), Vector3(1.8, 1.2, 0))
	await shot("54_shutter_low")
	main.practice("laundry", 77)
	main.start_clock()
	await at(50, Vector3(1.9, 0, -0.6), Vector3(-1.4, 0.7, -7))
	await get_tree().create_timer(1.2).timeout
	await shot("55_flood")
	await at(20, Vector3(3.4, 0, -7.4), Vector3(0.5, 0.7, -1))
	await get_tree().create_timer(1.2).timeout
	await shot("56_flood_late")
	main.run.abandon()
	await shot("57_result")


func one_site(key: String) -> void:
	var lot := LotGenerator.make_lot(key, 77)
	main._build(lot, main.config, 0)
	main.mode = Main.Mode.PRACTICE
	main._enter_site()
	main.start_clock()
	await at(80, Vector3(2.4, 0, 0.6), Vector3(-1.2, 0.9, -6))
	await shot("30_%s_a" % key)
	await at(29, Vector3(3.9, 0, main.site.layout.back_z + 0.8), Vector3(-2.0, 0.8, -1))
	await shot("30_%s_b" % key)
