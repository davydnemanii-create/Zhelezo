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

func start():
	w = preload("res://workshop.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.save_path = "user://rear-test.json"
	w.options.reduced = true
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
	check(bios.phase==bios.RESULT,"USB boot")
	await snap("usb-ready")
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
