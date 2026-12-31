extends SceneTree

var w
var r
var bios
var errors = 0

func _initialize():
	if not OS.get_cmdline_user_args().has("--test-workshop"):
		quit(2)
		return
	start.call_deferred()

func check(ok,why):
	if not ok:
		errors += 1
		push_error(why)

func snap(name):
	if DisplayServer.get_name()!="headless":
		await create_timer(.36).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/"+name+".png")

func key(code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	w._input(e)

func point(p,down=true):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = down
	w._input(e)

func click(port):
	point(r.pin(port))
	point(r.pin(port),false)

func drag(i,p):
	point(r.rows[i].get_rect().get_center())
	var e = InputEventMouseMotion.new()
	e.position = r.pin(p)
	w._input(e)
	point(e.position,false)

func exercise_system():
	var os_pc = bios.system
	await snap("usb-ready")
	os_pc.select_disk(1)
	os_pc.install()
	check(not os_pc.copying and "флешку" in os_pc.note.text,"Cannot install to media")
	os_pc.select_disk(0)
	os_pc.install()
	os_pc._process(.43)
	check(os_pc.data.step==1,"First checkpoint")
	w.save_enabled = true
	check(w.save_game(),"Save install progress")
	r.open()
	w.desk()
	w.clear_work()
	check(w.restore() and os_pc.data.step==1,"Load install checkpoint")
	w.save_enabled = false
	w.desk()
	r.open()
	r.power()
	bios._process(7.)
	os_pc.select_disk(0)
	os_pc.install()
	os_pc._process(1.4)
	check(os_pc.data.step==os_pc.FINISHED,"Installation completed")
	bios.start()
	bios._process(7.)
	check(bios.phase==bios.SYSTEM and os_pc.page==-1 and bios.usb,"Booted installer again")
	await snap("usb-again")
	bios.start()
	key(KEY_DELETE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_F10)
	key(KEY_ENTER)
	bios._process(7.)
	check(not bios.usb and bios.phase==bios.SYSTEM,"Boot installed Windows")
	await snap("desktop")
	os_pc.desktop(1)
	r.ports[r.NETWORK] = -1
	os_pc.package(0)
	check(os_pc.data.packages[0]==0 and "Ethernet" in os_pc.note.text,"Offline download")
	r.ports[r.NETWORK] = r.LAN
	for i in [0,2]:
		os_pc.package(i)
		os_pc.package(i)
	check(os_pc.data.packages[0]==2 and os_pc.data.packages[2]==2,"Drivers installed")
	await snap("drivers")
	os_pc.warning()
	os_pc.block()
	check(os_pc.data.blocked,"Reject suspicious software")
	os_pc.desktop(2)
	os_pc.update_system()
	os_pc.update_system()
	check(os_pc.data.update==2,"Updates pending")
	os_pc.update_system()
	bios._process(7.)
	check(os_pc.data.update==3,"Updates after restart")
	os_pc.desktop(3)
	os_pc.package(5)
	os_pc.package(5)
	os_pc.launch(2)
	check(w.mode=="rear" and "защита" in r.message.text,"GPU load overload shuts down the virtual system")
	w.watts = 650
	w.choices[3] = 1
	r.power()
	bios._process(7.)
	os_pc.desktop(3)
	os_pc.launch(2)
	check(os_pc.running[2],"Launch Blender")
	await snap("tasks")
	os_pc.desktop(3)
	os_pc.package(5)
	check(os_pc.data.packages[5]==2,"Running app cannot be removed")
	os_pc.finish(2)
	os_pc.desktop(3)
	os_pc.package(5)
	check(os_pc.data.packages[5]==0,"App removed")
	os_pc.open_folder()
	os_pc.document.text = "Мой первый ПК"
	os_pc.file_action("save")
	os_pc.file_action("backup")
	os_pc.file_action("delete")
	os_pc.file_action("restore")
	check(os_pc.data.file=="Мой первый ПК","Restore from USB")
	await snap("files")
	w.save_enabled = true
	check(w.save_game(2),"Separate system snapshot")
	w.desk()
	w.clear_work()
	check(os_pc.data.step==0 and os_pc.data.file=="","New build without OS")
	check(w.restore(2) and os_pc.data.file=="Мой первый ПК" and os_pc.data.packages[2]==2 and os_pc.data.update==3,"Restore virtual OS")
	w.save_enabled = false

func projects():
	var jobs = w.projects
	check(jobs.unlocked,"Desktop unlocks orders")
	var old = JSON.parse_string(JSON.stringify(r.snapshot()))
	old.system.packages.resize(6)
	check(r.valid_save(old),"Read older Windows app list")
	r.restore(old)
	check(bios.system.data.packages.size()==9,"Upgrade Windows app list")
	w.save_enabled = true
	w.desk()
	jobs.show_list(2)
	await snap("builds")
	jobs.switch_to(2,true)
	check(jobs.active==2 and w.balance()==1800 and not w.mounted[0],"Clean gaming project")
	w.buy(w.CASE)
	w.save_game(jobs.SHELF+2)
	jobs.show_list(1)
	jobs.switch_to(1,true)
	check(jobs.active==1 and w.balance()==900 and not w.mounted[0],"Office budget")
	jobs.show_list(2)
	jobs.switch_to(2)
	check(jobs.active==2 and w.balance()==1745,"Resume project")
	jobs.show_list(3)
	jobs.switch_to(3,true)
	check(jobs.exam() and not w.speak and w.bench.exam,"Independent exam")
	jobs.show_list()
	jobs.review()
	check("Проверь темы" in jobs.report.text,"Feedback for unfinished build")
	await snap("exam")
	jobs.show_list(0)
	jobs.switch_to(0)
	check(w.mounted[w.GPU] and bios.system.data.step==4,"Original desktop restored")
	jobs.set_active(5)
	w.choices[w.GPU] = 1
	w.watts = 650
	w.choices[3] = 1
	w.inside.connected[4] = true
	bios.system.data.packages[5] = 2
	check(jobs.issues().is_empty(),"Valid 3D workstation")
	jobs.show_list()
	jobs.review()
	jobs.review()
	check(jobs.earned()==240,"Order paid once")
	await snap("paid")
	jobs.style()
	check(jobs.palette==1,"Reward unlocks mat colour")
	jobs.set_active(6)
	w.choices[w.GPU] = 0
	check("Dota 2" in jobs.issues(),"Cannot deliver without requested game")
	var os_pc = bios.system
	bios.start()
	bios._process(7.)
	os_pc.desktop(5)
	os_pc.package(7)
	check(os_pc.data.packages[7]==0,"Steam required")
	os_pc.package(6)
	os_pc.package(6)
	os_pc.launch(3)
	os_pc.package(7)
	os_pc.package(7)
	check(jobs.issues().is_empty(),"Dota 2 order")
	await snap("library")
	os_pc.launch(4)
	os_pc.finish(3)
	check(os_pc.running[3] and os_pc.running[4],"Client stays while game is running")
	os_pc.finish(4)
	os_pc.finish(3)
	w.desk()
	jobs.set_active(4)
	check("Цвет корпуса" in jobs.issues(),"Wrong case for client")
	jobs.set_active(0)
	w.save_enabled = false

func start():
	w = preload("res://workshop.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.save_path = "user://rear-test.json"
	w.options.reduced = true
	check(not w.projects.unlocked,"Orders initially locked")
	r = w.rear
	bios = r.bios
	w.placed.fill(w.LOOSE)
	for i in [0,3,w.CASE,w.GPU,w.RAM,w.SSD]:
		w.mounted[i] = true
	w.progress = 13
	w.bench.add_dot(Vector2.ZERO,3.5)
	w.bench.release_hold()
	w.modules.slots = [0,3,0,3]
	w.modules.stage = w.modules.REPLACED
	w.modules.film = false
	w.inside.connected.fill(true)
	w.desk()
	w.inside.open_view()
	w.options.reduced = false
	for child in w.layer.get_children():
		if child is Button and child.text=="Периферия":
			child.pressed.emit()
			break
	await create_timer(.6).timeout
	check(w.mode=="rear","Rear view reachable")
	await snap("rear")
	r.power()
	check("оба конца" in r.message.text,"No AC cord")
	drag(r.AC,r.INLET)
	drag(r.MAINS,r.OUT1)
	check("Фильтр" in r.fault(),"Filter off")
	click(r.STRIP)
	check("Тумблер" in r.fault(),"Supply off")
	click(r.PSU)
	w.inside.connected[5] = false
	check("POWER SW" in r.fault(),"Power switch not wired")
	w.inside.connected[5] = true
	w.modules.slots[1] = 2
	check("защёлкнута" in r.fault(),"Loose DIMM")
	w.modules.slots[1] = 3
	r.power()
	check(bios.phase==bios.DARK and "вилку" in bios.notice.text,"Monitor not powered")
	key(KEY_ESCAPE)
	drag(r.SCREEN_AC,r.OUT1)
	check("занят" in r.message.text and r.ports[r.SCREEN_AC]==-1,"Occupied socket")
	click(r.OUT2)
	check("выключен" in r.signal_fault(),"Monitor off")
	click(r.MONITOR)
	r.power()
	check(bios.phase==bios.DARK and "HDMI" in bios.notice.text,"Missing HDMI")
	await snap("no-signal")
	key(KEY_ESCAPE)
	drag(r.DISPLAY,r.MON_HDMI)
	drag(r.VIDEO,r.LAN)
	check(r.ports[r.VIDEO]==-1 and "не подходит" in r.message.text,"Wrong shape")
	await snap("rear-mismatch")
	click(r.BOARD_HDMI)
	check("встроенной" in r.message.text,"Motherboard output warning")
	r.power()
	key(KEY_DELETE)
	check(bios.phase==bios.POST and "клавиатур" in bios.notice.text,"No keyboard")
	bios._process(6.)
	check(bios.phase==bios.RESULT,"Missed Delete")
	key(KEY_ESCAPE)
	drag(r.KEYBOARD,r.USB1)
	drag(r.NETWORK,r.LAN)
	r.power()
	key(KEY_DELETE)
	check(bios.phase==bios.SETUP and "Radeon" in bios.output(),"Onboard video")
	bios.clicked(0)
	check(not bios.draft_profile and "Мышь" in bios.notice.text,"No mouse")
	key(KEY_ENTER)
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_F10)
	check(bios.phase==bios.CONFIRM and not bios.usb,"No early commit")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(not bios.xmp and not bios.usb,"Discard BIOS edits")
	key(KEY_ESCAPE)
	click(r.MON_HDMI)
	drag(r.DISPLAY,r.GPU_HDMI)
	check("HDMI" in r.signal_fault(),"Both ends connected to outputs")
	click(r.BOARD_HDMI)
	drag(r.VIDEO,r.MON_HDMI)
	check(r.signal_fault()=="" and not r.onboard(),"HDMI can be reversed")
	drag(r.MOUSE,r.USB1)
	check(r.ports[r.MOUSE]==-1,"USB already in use")
	click(r.USB2)
	await snap("rear-connected")
	r.power()
	bios._process(1.9)
	await snap("post")
	key(KEY_DELETE)
	bios.clicked(0)
	bios.clicked(1)
	await snap("bios")
	key(KEY_F10)
	await snap("bios-confirm")
	key(KEY_ENTER)
	check(bios.phase==bios.POST and bios.xmp and bios.usb,"Commit and restart")
	bios._process(6.)
	await snap("no-media")
	key(KEY_ESCAPE)
	drag(r.MEDIA,r.USB4)
	w.save_enabled = true
	check(w.save_game(),"Save rear")
	var copy = r.ports.duplicate()
	var bad = r.snapshot().duplicate(true)
	bad.ports[r.MOUSE] = bad.ports[r.KEYBOARD]
	check(not r.valid_save(bad),"Reject duplicate USB")
	w.desk()
	w.clear_work()
	check(not bios.xmp and r.ports.count(-1)==9,"New work")
	check(w.restore() and r.ports==copy and bios.xmp and bios.usb and not false in r.switches,"Restore wiring, switches and BIOS")
	w.save_enabled = false
	w.desk()
	w.options.reduced = true
	r.open()
	r.power()
	key(KEY_DELETE)
	check("RTX" in bios.output() and bios.has_ssd(),"RTX output and SSD")
	await snap("bios-saved")
	key(KEY_ESCAPE)
	check(bios.phase==bios.SYSTEM,"USB boot")
	await exercise_system()
	# Back up the free project before switching to the test profiles.
	w.save_enabled = true
	w.save_game(w.projects.SHELF)
	await projects()
	w.desk()
	w.refund_gpu()
	check(r.ports[r.DISPLAY]==-1,"Card removal")
	r.open()
	drag(r.DISPLAY,r.BOARD_HDMI)
	check(r.signal_fault()=="" and "Radeon" in bios.output(),"Integrated graphics without a card")
	w.modules.stage = w.modules.ANGLED
	check(not bios.has_ssd(),"Unsecured SSD")
	w.desk()
	w.refund()
	check(r.ports[r.AC]==-1 and r.ports[r.MAINS]==-1 and not r.switches[0],"PSU removal")
	print("Rear failures: ",errors)
	quit(1 if errors else 0)
