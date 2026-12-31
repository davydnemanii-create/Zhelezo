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
	w.save_path = "user://biosed-test.json"
	w.save_enabled = true
	check(OS.get_user_data_dir().replace("\\","/").ends_with("/Godot/app_userdata/Мастерская"),"Legacy Windows save path")
	await walk_test()
	w.studio()
	await create_timer(.34).timeout
	await snap("studio")
	w.station(3)
	w.show_product(1,27)
	await snap("intel")
	w.show_product(2,5)
	await snap("loop")
	var before = w.preview.get_node("Loop/Pump").mesh
	w.show_product(2,6)
	check(w.preview.get_node("Loop/Pump").mesh!=before,"Independent block mesh")
	await snap("core")
	w.show_product(2,5)
	check(w.preview.get_node("Loop/Pump").mesh==before,"Restore A12 mesh")
	w.desk()
	w.placed.fill(w.LOOSE)
	w.choices[0] = 2
	w.choices[1] = 0
	w.choices[2] = 5
	w.choices[3] = 1
	w.watts = 650
	for i in [0,3,4]:
		w.mounted[i] = true
	w.desk()
	w.progress = 2
	w.open_part(1)
	w.bench.turns = 0
	w.bench.snapped = true
	w.bench.end_drag()
	check(w.progress==2 and w.can_return(1),"Reject AM5 chip on B760 and allow return")
	w.back()
	w.choices[1] = 27
	w.progress = 6
	w.choices[2] = 0
	w.desk()
	w.open_part(0)
	w.bench.add_dot(Vector2.ZERO,3.)
	w.bench.release_hold()
	w.bench.act()
	check(w.progress==6 and w.can_return(2),"Missing Intel mounting kit")
	w.back()
	w.choices[2] = 5
	w.desk()
	w.open_part(0)
	w.bench.act()
	var c = w.cooling
	check(w.mode=="cooling" and w.progress==9,"Paste to loop")
	c.mount(2)
	check(c.state.site==0,"No roof radiator on Q300L")
	w.mounted[5] = true
	w.choices[5] = 1
	c.mount(1)
	check(c.state.site==0,"Reject occupied front")
	w.mounted[5] = false
	c.mount(1)
	check(not w.fits(1),"53 mm front clearance")
	c.frame(1)
	c.seat()
	check(w.progress==9,"Reject wrong bracket")
	c.frame(2)
	c.seat()
	c.tighten(3)
	check(c.state.bolts==0,"Cross pattern")
	for i in 4:
		c.tighten(i)
	check("плёнка" in c.fault(),"Forgot protective film")
	c.remove()
	check(w.bench.dots.is_empty() and w.progress==6,"Clean for remount")
	w.bench.add_dot(Vector2.ZERO,3.)
	w.bench.release_hold()
	w.bench.act()
	w.choices[4] = 1
	c.mount(2)
	c.frame(2)
	c.peel()
	c.seat()
	for i in 4:
		c.tighten(i)
	check("Помпа" in c.fault(),"Pump unplugged")
	c.choose("fans")
	c.connect_to(1)
	c.choose("pump")
	c.connect_to(1)
	check(c.state.pump==-1,"Port in use")
	c.connect_to(0)
	check("профиль" in c.fault(),"Crossed cables")
	check(w.save_game() and w.restore(),"Persist wrong wiring")
	check(c.state.pump==0 and c.state.fans==1,"Retain errors")
	w.desk()
	c.open()
	c.choose("pump")
	c.choose("fans")
	c.choose("pump")
	await snap("pins")
	point(c.tag_point(1),true)
	point(c.tag_point(1),false)
	c.choose("fans")
	c.connect_to(0)
	c.choose("hub")
	c.connect_to(2)
	c.lighting()
	await snap("liquid")
	check(c.fault()=="","Repaired")
	w.inside.connected[0] = true
	w.inside.connected[1] = true
	w.inside.connected[5] = true
	w.modules.slots = [0,w.modules.SEATED,0,w.modules.SEATED]
	w.desk()
	await snap("built")
	w.diagnostics()
	w.start_test(240)
	c.animate(.1)
	check(w.objects[2].get_node("Loop/Radiator").get_child(0).rotation.y!=0,"Radiator spins")
	check(w.objects[4].get_child(1).get_node("RearRotor1").rotation.x!=0,"Case fan spins")
	w.run_load(2.4)
	check(w.last_fault=="","Run after repair")
	await snap("cooltest")
	await heat_test()
	w.desk()
	var r = w.rear
	r.ports[r.SCREEN_AC] = r.OUT1
	r.ports[r.VIDEO] = r.MON_HDMI
	r.ports[r.DISPLAY] = r.BOARD_HDMI
	r.switches[2] = true
	check("Intel UHD" in r.bios.output() and r.signal_fault()=="","Intel onboard video")
	r.bios.start()
	r.bios.firmware()
	await snap("firmware")
	r.bios.live_view()
	await snap("live")
	r.bios.firmware()
	var os_pc = r.bios.system
	check("B760" in os_pc.package_info(0)[0] and "UHD" in os_pc.package_info(1)[0],"Intel drivers")
	os_pc.set_package(1,2)
	check(os_pc.package_state(1)==2 and os_pc.data.packages[1]==0,"Keep Radeon and UHD separate")
	w.desk()
	w.choices[1] = 26
	check("нет встроенной" in r.signal_fault(),"F chip requires discrete card")
	w.choices[1] = 27
	check(w.save_game(),"Save assembly")
	var data = w.read_save(0)
	data.thermal.profile = 9
	check(not w.thermal.valid(data.thermal),"Invalid speed rejected")
	data.thermal.profile = 0
	data.cooling.fans = 9
	var out = FileAccess.open(w.save_path,FileAccess.WRITE)
	out.store_string(JSON.stringify(data))
	out.close()
	check(not w.restore(),"Invalid port rejected")
	w.save_enabled = false
	print("BIOSed failures: ",errors)
	quit(1 if errors else 0)

func walk_test():
	var walk = w.walk
	w.placed[4] = w.TRAY
	w.desk()
	walk.enter()
	await snap("walk")
	var motion = InputEventMouseMotion.new()
	motion.screen_relative = Vector2(100,40)
	w._input(motion)
	check(walk.yaw<0 and walk.pitch<-.41,"Look with mouse")
	walk.yaw = 0.
	walk.move(Vector2(0,-2800))
	check(walk.pos.y>=830,"Collision with workbench")
	walk.pos = Vector2(1850,345)
	walk.pitch = -.2
	walk.set_pose()
	check(walk.target()==walk.BOXES,"Parcel shelf in reach")
	await snap("orders")
	walk.interact()
	check(walk.holding==4 and w.placed[4]==w.TRAY,"Pick up without consuming")
	await snap("carry")
	walk.drop()
	check(walk.holding==-1 and w.pack[4].visible and w.pack[4].position.x>1.3,"Put it back")
	walk.interact()
	walk.pos = Vector2(0,1470)
	walk.pitch = -.62
	walk.set_pose()
	walk.interact()
	check(w.mode=="desk" and w.placed[4]==w.BOX and w.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Deliver and restore camera")
	walk.enter()
	walk.pos = Vector2(800,1200)
	walk.pitch = -.24
	walk.yaw = PI
	walk.set_pose()
	await snap("air")
	walk.interact()
	check(w.thermal.vent,"Wall control")
	w.desk()
	w.clear_work()
	w.desk()

func heat_test():
	var t = w.thermal
	var c = w.cooling
	w.stop_test()
	t.restore()
	w.start_test(w.simulated_load())
	for j in 100:
		w._process(.1)
	var loaded = t.cpu
	check(t.cpu>t.sink and t.sink>t.air and t.air>t.room and not t.tripped,"Heat transfer")
	await snap("heat")
	w.stop_test()
	w._process(1.)
	check(t.cpu<loaded and t.cpu>t.room,"Cool down gradually")
	t.vent = true
	t.profile = 2
	check(w.save_game() and w.restore() and t.profile==2 and t.vent,"Retain profile and room")
	t.restore()
	t.profile = 2
	for j in 30:
		t.advance(.5,true,1.,0.)
	var fast = t.cpu
	t.restore()
	t.profile = 1
	for j in 30:
		t.advance(.5,true,1.,0.)
	check(t.cpu>fast+2.,"Quiet fan raises temperature")
	t.restore()
	w.mounted[5] = true
	for j in 40:
		t.advance(.3,true,.6,.92)
	check(t.gpu>t.air+15 and t.air>t.room,"GPU dumps heat into case")
	w.mounted[5] = false
	t.restore()
	c.state.hub = -1
	for j in 30:
		t.advance(.5,true,1.,0.)
	var stuffy = t.air
	t.restore()
	c.state.hub = 2
	for j in 30:
		t.advance(.5,true,1.,0.)
	check(t.air<stuffy,"Case exhaust helps")
	t.restore()
	c.state.pump = -1
	var throttled = false
	for j in 100:
		t.advance(.05,true,1.,0.)
		throttled = throttled or t.limit<.98
		if t.tripped:
			break
	check(throttled and t.tripped,"Lost circulation throttles then trips")
	t.restore()
	w.start_test(w.simulated_load())
	for i in 100:
		w._process(.05)
		if t.tripped:
			break
	check(t.tripped and "Помпа" in w.last_fault and not w.testing,"Thermal shutdown on broken loop")
	await snap("pump-off")
	w.stop_test()
	c.state.pump = 1
	t.restore()
	t.profile = 3
	t.advance(.5,true,1.,0.)
	check(t.rpm()==0,"Stop fans manually")
	check(not t.valid({"vent":1}),"Malformed thermal record rejected")
	t.restore()
