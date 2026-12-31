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

func start():
	w = factory.instantiate()
	root.add_child(w)
	await process_frame
	var t = w.terminal
	check(t.region(Vector2(250,85))==t.STORE,"Monitor catalog in original spot")
	await snap("terminal")
	var uvs = [Vector2(.5,.42), Vector2(.25,.8),Vector2(.75,.8),Vector2(.93,.1)]
	for yaw in [.14,-.31,.31]:
		t.rotation.y = yaw
		for j in uvs.size():
			var xy = (uvs[j]-Vector2(.5,.5))*t.SIZE
			var p = w.camera.unproject_position(t.face.to_global(Vector3(xy.x,-xy.y,0)))
			check(t.region(p)==j,"Screen hit at %s / %d"%[yaw,j])
			if yaw==.14 and j>0:
				point(p,true)
				point(p,false)
				if j==t.PARCELS:
					check("пуст" in w.message,"Tray shortcut")
				elif j==t.PROJECTS:
					check(w.mode=="projects","Project shortcut")
					w.desk()
				else:
					check(not t.powered,"Power off")
					point(p,true)
					check(t.powered,"Power on")
	await snap("swivel")
	t.rotation.y = .14
	point(Vector2(250,85),true)
	await create_timer(.65).timeout
	check(w.mode=="shop","Click the monitor")
	for i in w.Catalog.count(w.CASE):
		w.show_product(w.CASE,i)
		await snap("design-%d"%i)
	for pair in [[1,9],[3,8],[6,5],[7,21],[5,0],[5,15],[5,27]]:
		w.show_product(pair[0],pair[1])
		await snap("detail-%d-%d"%pair)
	print("Desk failures: ",errors)
	quit(1 if errors else 0)
