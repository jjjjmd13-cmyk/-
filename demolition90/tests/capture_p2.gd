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
