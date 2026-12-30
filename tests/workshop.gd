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
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+title+".png")

func point(at,down):
	var e = InputEventMouseButton.new()
	e.position = at
	e.pressed = down
	e.button_index = MOUSE_BUTTON_LEFT
	w._input(e)

func open_box(i):
	var origin = w.camera.unproject_position(w.pack[i].global_position+Vector3.UP*35)
	var dest = w.camera.unproject_position(w.position_on_mat(i,true)+Vector3.UP*35)
	point(origin,true)
	var m = InputEventMouseMotion.new()
	m.position = dest
	w._input(m)
	point(dest,false)
	check(w.placed[i]==w.BOX,"Drag from tray %d"%i)
	var box = w.camera.unproject_position(w.pack[i].global_position+Vector3.UP*35)
	point(box,true)
	point(box,false)
	check(w.placed[i]==w.OPEN,"Unseal %d"%i)
	if i==0:
		await create_timer(.4).timeout
		await snap("unbox")
	var target = box+Vector2(26,21)
	point(box,true)
	m.position = target
	w._input(m)
	point(target,false)
	check(w.placed[i]==w.LOOSE,"Unpack %d"%i)

func start():
	w = factory.instantiate()
	root.add_child(w)
	await process_frame
	await snap("desk")
	point(Vector2(250,85),true)
	check(w.mode=="shop","Click monitor")
	await snap("catalog")
	w.buy(0)
	w.buy(0)
	check(w.balance()==720,"Duplicate purchase")
	w.arrival[0] = 0
	w.deliver()
	await open_box(0)
	w.open_part(0)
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
	w.save_enabled = false
	var resumed = factory.instantiate()
	root.add_child(resumed)
	resumed.save_enabled = true
	resumed.save_path = w.save_path
	resumed.restore()
	resumed.desk()
	check(resumed.progress==6 and resumed.prep==2 and resumed.bench.dots.size()==1 and resumed.placed==w.placed,"Restore workbench")
	resumed.queue_free()
	await process_frame
	w.bench.cam.make_current()
	w.bench.act()
	check(w.progress==9,"Reuse prepared cooler")
	w.bench.enter(13)
	w.back()
	w.open_part(3)
	w.start_test(240)
	w.run_load(2.4)
	check(w.last_fault.is_empty(),"Office load should work on 300W")
	w.start_test(500)
	w.run_load(2.4)
	check("300" in w.last_fault,"Overload")
	await create_timer(.95).timeout
	await snap("fault")
	w.chat()
	w.submit("Почему не работает?")
	check("300" in w.answer.text,"Offline advice")
	await snap("vintik")
	w.settings()
	await snap("settings")
	w.close_chat()
	w.refund()
	check(w.placed[3]==w.SHOP and w.balance()==420,"Refund")
	w.select_power(650)
	w.buy(3)
	w.arrival[3]=0
	w.deliver()
	await open_box(3)
	w.open_part(3)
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
	var result = {"reply":"Тест","part_ids":["cpu"],"highlight_id":"cpu"}
	for ok in [true,false]:
		if not ok:
			result.part_ids=["fake"]
		var body = JSON.stringify({"candidates":[{"finishReason":"STOP","content":{"parts":[{"text":JSON.stringify(result)}]}}]})
		check(w.bot.parse_reply(body).is_empty()!=ok,"Gemini validation")
	print("Workshop failures: ",errors)
	quit(1 if errors else 0)
