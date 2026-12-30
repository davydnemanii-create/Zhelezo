extends SceneTree

var w
var errors := 0
var factory = preload("res://workshop.tscn")
var screens := false

func _initialize():
	if not OS.get_cmdline_user_args().has("--test-workshop"):
		quit(2)
		return
	screens = DisplayServer.get_name()!="headless"
	start.call_deferred()

func check(ok,why):
	if not ok:
		errors+=1
		push_error(why)

func snap(title):
	if not screens:
		return
	await create_timer(.52).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+title+".png")

func point(at,down):
	var e = InputEventMouseButton.new()
	e.position = at
	e.pressed = down
	e.button_index = MOUSE_BUTTON_LEFT
	w._input(e)

func open_box(i):
	await create_timer(.57).timeout
	var origin = w.camera.unproject_position(w.pack[i].global_position+Vector3.UP*35)
	var dest = w.camera.unproject_position(w.position_on_mat(i,true)+Vector3.UP*35)
	if i==w.CASE:
		dest.x+=42
	point(origin,true)
	var m = InputEventMouseMotion.new()
	m.position = dest
	w._input(m)
	if i==0:
		check(w.drop_guide.visible,"Show drop target")
	point(dest,false)
	check(w.placed[i]==w.BOX,"Drag from tray %d"%i)
	await create_timer(.56).timeout
	var box = w.camera.unproject_position(w.pack[i].global_position+Vector3.UP*35)
	point(box,true)
	point(box,false)
	check(w.placed[i]==w.OPEN,"Unseal %d"%i)
	if i==0:
		await create_timer(.4).timeout
		await snap("unbox")
	var target = Vector2(354,432) if i in [0,3,5] else box+Vector2(26,21)
	point(box,true)
	m.position = target
	w._input(m)
	if i==0:
		await snap("mount-target")
	point(target,false)
	check(w.placed[i]==w.LOOSE,"Unpack %d"%i)
	await create_timer(.56).timeout

func press_f11():
	for down in [true,false]:
		var event = InputEventKey.new()
		event.keycode = KEY_F11
		event.pressed = down
		Input.parse_input_event(event)
	await create_timer(.45).timeout

func patch_cable(i,port):
	var start = Vector2(960,270+(i-5 if i>=5 else mini(i,3))*68)
	point(start,true)
	var dest = w.inside.pin(port)
	var motion = InputEventMouseMotion.new()
	motion.position = dest
	w._input(motion)
	point(dest,false)

func tap(p):
	point(p,true)
	point(p,false)

func move_item(from,to):
	point(from,true)
	var motion = InputEventMouseMotion.new()
	motion.position = to
	w._input(motion)
	point(to,false)

func seat(i):
	var m = w.modules
	tap(m.latch(i,0))
	tap(m.target(i))
	point(m.target(i),true)
	m._process(.6)
	point(m.target(i),false)

func memory_build():
	var m = w.modules
	w.inside.open_view()
	m.open(w.RAM)
	check(w.mode=="shop" and w.product==w.RAM,"RAM from case")
	await snap("ram-shop")
	for i in [w.RAM,w.SSD]:
		w.show_product(i)
		if i==w.SSD:
			await snap("ssd-shop")
		w.buy(i)
		w.arrival[i] = 0
		w.deliver()
	await snap("memory-tray")
	for i in [w.RAM,w.SSD]:
		await open_box(i)
	tap(w.camera.unproject_position(w.objects[w.RAM].position))
	await create_timer(.74).timeout
	check(w.mode=="modules" and m.ram,"RAM on desk")
	await snap("ram")
	tap(m.latch(1,0))
	await create_timer(.45).timeout
	tap(m.target(1))
	check("Вырез" in m.advice.text,"DIMM key mismatch")
	m.turn()
	await create_timer(.46).timeout
	move_item(m.screen(Vector3(137,48,4)),m.target(1))
	await create_timer(.47).timeout
	tap(m.target(1))
	check("защёлкнута" in w.fault(),"No boot if not latched")
	await snap("ram-loose")
	w.save_enabled = true
	w.save_game()
	w.desk()
	check(w.restore() and w.bench.dots[0].diameter>3 and m.slots[1]==m.LOOSE,"Restore loose RAM")
	w.save_enabled = false
	w.options.reduced = true
	m.open(w.RAM)
	point(m.target(1),true)
	m._process(.6)
	point(m.target(1),false)
	seat(0)
	check(w.fault()=="" and "Один канал" in m.pairing(),"Adjacent same channel")
	m.undo()
	m.turn()
	seat(1)
	seat(3)
	check("32 ГБ" in m.pairing(),"Dual channel")
	await snap("ram-pair")
	w.desk()
	w.options.reduced = false
	w.inside.open_view()
	m.open(w.SSD)
	await create_timer(.76).timeout
	await snap("ssd")
	for i in 2:
		tap(m.bolt_point(i))
		await create_timer(.46).timeout
	tap(m.drive_point())
	await create_timer(.47).timeout
	await snap("ssd-film")
	move_item(m.screen(m.PORT+Vector3(-46,14,32)),m.drive_point())
	await create_timer(.47).timeout
	check(m.stage==m.ANGLED,"M.2 inserted at angle")
	await snap("ssd-angle")
	w.options.reduced = true
	for i in 3:
		tap(m.drive_point())
	for i in 2:
		tap(m.bolt_point(i))
	check("Перегрев" in m.summary(),"M.2 protective film")
	w.desk()
	w.open_part(3)
	w.start_test(240)
	w.run_load(2.4)
	check("Перегрев SSD" in w.report.text and w.last_fault=="","Thermal throttling")
	await snap("throttle")
	w.desk()
	m.open(w.SSD)
	for i in 2:
		tap(m.bolt_point(i))
	tap(m.drive_point())
	w.options.reduced = false
	tap(m.screen(m.CAP+Vector3(-42,23,-35)))
	await create_timer(.8).timeout
	w.options.reduced = true
	tap(m.drive_point())
	for i in 2:
		tap(m.bolt_point(i))
	check("в норме" in m.summary(),"Repair M.2 cooling")
	w.desk()
	w.options.reduced = false

func start():
	w = factory.instantiate()
	root.add_child(w)
	await process_frame
	await snap("desk")
	if screens:
		var initial = root.mode
		await press_f11()
		check(root.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN],"F11 enters fullscreen")
		await press_f11()
		check(root.mode==initial,"F11 restores window")
	var edge = w.free_spot(3,true,Vector2(474,340))
	check(edge==Vector2(474,340),"Outer mat accepts a parcel")
	check(w.pick(w.camera.unproject_position(w.set3d.Vintik.global_position))==w.ROBOT,"Robot hotspot")
	var esc = InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	w._input(esc)
	check(w.mode=="settings","Settings via Escape")
	await snap("options")
	w.options.choose("reduced",1)
	w.options.close()
	check(w.mode=="desk" and w.bench.reduced,"Reduced motion")
	w.options.open()
	w.options.choose("reduced",0)
	await w.options.close()
	point(Vector2(250,85),true)
	await create_timer(.63).timeout
	check(w.mode=="shop","Click monitor")
	await snap("catalog")
	w.buy(0)
	check(w.placed[0]==w.SHOP,"Case first")
	w.buy(4)
	w.arrival[4] = 0
	w.deliver()
	await open_box(4)
	check(w.mounted[4],"Case on mat")
	await snap("case")
	w.show_product(5)
	point(Vector2(460,565),true)
	check(w.viewing==1 and w.choices[5]==0,"Browse without buying")
	await snap("gpu")
	w.buy(0)
	w.buy(0)
	check(w.balance()==w.BUDGET-55-180,"Duplicate purchase")
	w.arrival[0] = 0
	w.deliver()
	await open_box(0)
	check(w.mounted[0],"Mounted board")
	check(w.pick(w.camera.unproject_position(w.mount_point(0)))==0,"Board hotspot")
	point(w.camera.unproject_position(w.mount_point(0)),true)
	check(w.mode=="inspect","Inspect from desk")
	await create_timer(.75).timeout
	await snap("look")
	w.inside.work_on_board()
	await create_timer(.72).timeout
	w.bench.enter(2)
	check(w.bench.missing==1 and not w.bench.parts.CPU.visible,"Absent CPU")
	await snap("waiting")
	w.back()
	for i in [2,3,1]:
		w.show_product(i)
		w.buy(i)
		w.arrival[i] = 0
		w.deliver()
	await snap("delivery")
	for i in [2,3,1]:
		await open_box(i)
	await snap("unpacked")
	w.open_part(2)
	w.bench.enter(8)
	w.bench.enter(9)
	check(w.mode=="desk" and w.progress==2 and w.prep==2,"Independent preparation")
	w.open_part(0)
	check(w.bench.step==2 and w.bench.missing==-1,"Resume socket")
	w.bench.enter(6)
	w.bench.add_dot(Vector2.ZERO)
	w.bench._process(1.2)
	w.bench.release_hold()
	w.save_path = "user://workshop-test.json"
	w.save_enabled = true
	w.save_game()
	check(w.save_game(1),"Write first snapshot")
	w.save_enabled = false
	var resumed = factory.instantiate()
	root.add_child(resumed)
	resumed.save_enabled = true
	resumed.save_path = w.save_path
	resumed.restore()
	resumed.desk()
	check(resumed.progress==6 and resumed.prep==2 and resumed.bench.dots.size()==1 and resumed.placed==w.placed and resumed.mounted==w.mounted,"Restore workbench")
	var legacy = JSON.parse_string(FileAccess.get_file_as_string(w.save_path))
	legacy.modules.slots = [3,3,3,3]
	var invalid = FileAccess.open(w.save_path,FileAccess.WRITE)
	invalid.store_string(JSON.stringify(legacy))
	invalid.close()
	check(not resumed.restore() and resumed.progress==6,"Reject corrupt RAM without replacing work")
	legacy.erase("modules")
	for key in ["items","eta","spots","choices","mounted"]:
		legacy[key].resize(6)
	var six = FileAccess.open(w.save_path,FileAccess.WRITE)
	six.store_string(JSON.stringify(legacy))
	six.close()
	check(resumed.restore() and resumed.mounted[0] and resumed.placed[w.RAM]==w.SHOP,"Six-part save migration")
	for key in ["items","eta","spots"]:
		legacy[key].resize(4)
	legacy.erase("choices")
	legacy.erase("mounted")
	var file = FileAccess.open(w.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	resumed.save_enabled = false
	resumed.clear_work()
	resumed.save_enabled = true
	resumed.restore()
	check(resumed.placed[4]==w.SHOP and resumed.progress==6 and resumed.placed[0]==w.LOOSE,"Older save migration")
	check(resumed.restore(1) and resumed.restore(1) and resumed.bench.dots.size()==1,"Reload paste without duplication")
	resumed.queue_free()
	await process_frame
	w.bench.cam.make_current()
	w.bench.act()
	check(w.progress==9,"Reuse prepared cooler")
	w.bench.enter(13)
	await snap("inside")
	w.back()
	w.buy(5,1)
	w.arrival[5] = 0
	w.deliver()
	await open_box(5)
	check(w.mounted[5],"GPU mount")
	await snap("assembled")
	point(w.camera.unproject_position(w.objects[3].get_node("Rating").global_position),true)
	check(w.mode=="test","Click installed PSU")
	check("ATX" in w.fault(),"Missing ATX")
	w.start_test(240)
	check(not w.testing and "ATX" in w.report.text,"No start without power")
	w.inside.open_view()
	await create_timer(.8).timeout
	await snap("cables")
	patch_cable(0,0)
	check("Чёрный" in w.fault(),"Missing EPS")
	patch_cable(4,1)
	check(not w.inside.connected[1] and "16 контактов" in w.inside.message.text,"Wrong cable")
	for i in [1,2,4]:
		patch_cable(i,i)
	check("Кнопка" in w.inside.fault(),"Missing power switch")
	await snap("wired")
	w.inside.open_view(true)
	await create_timer(.76).timeout
	await snap("front")
	patch_cable(5,5)
	check(w.inside.fault()=="","Wire up machine")
	w.inside.take(6)
	w.inside.rotate_plug()
	w.inside.connect_at(w.inside.pin(6))
	check(w.inside.flipped[0] and "загорится" in w.inside.message.text,"LED polarity")
	w.inside.take(6)
	for i in [6,7,8]:
		patch_cable(i,i)
	check(not w.inside.flipped[0],"Correct LED")
	await snap("front-done")
	w.inside.test_or_shop()
	w.start_test(240)
	check(not w.testing and "памяти" in w.report.text,"RAM absent")
	w.desk()
	await memory_build()
	w.open_part(3)
	w.start_test(240)
	w.run_load(2.4)
	check(w.last_fault.is_empty(),"Office load should work on 300W")
	check("горит" in w.power_led.text and "горит" in w.disk_led.text,"Front panel indicators")
	await snap("leds")
	w.start_test(500)
	w.run_load(2.4)
	check("300" in w.last_fault,"Overload")
	await create_timer(.95).timeout
	await snap("fault")
	w.chat()
	w.submit("Почему не работает?")
	check("300" in w.answer.text,"Offline advice")
	await snap("vintik")
	w.close_chat()
	w.refund()
	check(w.placed[3]==w.SHOP and w.balance()==w.BUDGET-55-480-560-75-59,"Refund")
	w.show_product(3,1)
	w.buy(3,1)
	w.arrival[3]=0
	w.deliver()
	await open_box(3)
	w.open_part(3)
	check("ATX" in w.fault(),"Rewire replacement power supply")
	w.inside.open_view()
	await create_timer(.8).timeout
	for i in [0,1,2,4]:
		patch_cable(i,i)
	w.inside.test_or_shop()
	w.start_test(500)
	w.run_load(2.4)
	check(w.last_fault.is_empty(),"New power supply")
	w.progress=12
	check("Вентилятор" in w.fault(),"No fan")
	w.progress=13
	w.bench.clear_paste()
	check("пасты" in w.fault(),"No paste")
	w.desk()
	w.chat()
	w.submit("Как нанести пасту?")
	w.close_chat()
	check(w.beacon.visible,"Vintik could not point to the part")
	w.bench.enter(6)
	w.bench.act()
	w.bench.act()
	check(w.bench.step==9,"Allow deliberately skipping paste")
	w.save_enabled = true
	w.saves()
	w.apply_slot("save",1)
	w.confirm_slot("new",0)
	w.apply_slot("new",0)
	check(w.balance()==w.BUDGET and w.bench.dots.is_empty(),"New game")
	w.buy(4,1)
	w.arrival[4] = 0
	w.deliver()
	await open_box(4)
	w.buy(5,1)
	w.placed[5] = w.OPEN
	w.mount(5)
	check(not w.mounted[5] and "338" in w.message,"Oversize graphics card")
	w.chat()
	w.submit("Влезет ли видеокарта?")
	check("Не войдёт" in w.answer.text,"Vintik length advice")
	w.close_chat()
	w.refund_gpu()
	check(w.balance()==w.BUDGET-75,"Card refund")
	w.buy(5,0)
	w.placed[5] = w.OPEN
	w.mount(5)
	check(not w.mounted[5] and "плату" in w.message,"Missing board")
	w.placed[0] = w.OPEN
	w.mount(0)
	w.mount(5)
	check(w.mounted[5],"Short GPU fits")
	await snap("white")
	w.placed[3] = w.LOOSE
	w.mount(3)
	w.inside.open_view()
	await create_timer(.74).timeout
	patch_cable(3,1)
	check("разводка" in w.inside.message.text and not w.inside.connected[1],"PCIe vs EPS")
	w.inside.test_or_shop()
	w.refund()
	w.apply_slot("save",2)
	await snap("saves")
	w.confirm_slot("load",1)
	w.apply_slot("load",1)
	check(w.choices[4]==0 and w.choices[5]==1 and w.mounted[5] and w.watts==650 and w.progress==13 and w.inside.connected[4] and w.modules.stage==w.modules.REPLACED and not w.modules.film and w.modules.slots.count(w.modules.SEATED)==2,"Load first build")
	w.apply_slot("load",2)
	check(w.choices[4]==1 and w.choices[5]==0 and w.mounted[5] and w.placed[3]==w.SHOP and w.modules.stage==0 and not w.mounted[w.RAM],"Load second build")
	w.confirm_slot("save",1)
	w.saves()
	check(w.read_save(1).progress==13,"Cancel overwrite")
	w.save_enabled = false
	print("Workshop failures: ",errors)
	quit(1 if errors else 0)
