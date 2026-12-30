extends SceneTree

var game
var failures := 0

func _initialize():
	run.call_deferred()

func expect(ok, message):
	if not ok:
		failures += 1
		push_error(message)

func target(i=0):
	var screen = game.cam.unproject_position(game.targets()[i])
	expect(Rect2(16,16,855,615).has_point(screen), "Offscreen marker at %d: %s" % [game.step,screen])
	return screen

func mouse(pos,down):
	var e = InputEventMouseButton.new()
	e.position = pos
	e.pressed = down
	e.button_index = MOUSE_BUTTON_LEFT
	game._input(e)

func click_and_wait(index):
	var p = target()
	mouse(p,true)
	mouse(p,false)
	await create_timer(1.05).timeout
	expect(game.step==index+1,"Failed action at %d" % index)

func drag_to(dest):
	mouse(target(),true)
	var motion = InputEventMouseMotion.new()
	motion.position = dest
	game._input(motion)
	mouse(dest,false)
	await create_timer(.92).timeout

func run():
	game = load("res://bench.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await click_and_wait(0)
	expect(game.parts.Lever.to_global(Vector3(.034,0,-.055)).y>50,"Lever went through the board")
	await click_and_wait(1)
	await drag_to(target(1))
	expect(game.step==2,"Accepted chip in wrong orientation")
	for i in 3:
		game.act()
	await drag_to(Vector2(55,550))
	expect(game.step==2,"Accepted chip away from socket")
	await drag_to(target(1))
	expect(game.step==3,"No socket drop")
	for index in [3,4,5]:
		await click_and_wait(index)
	game.act()
	expect(game.step==6,"Accepted empty CPU")
	for i in 5:
		var p = target(i)
		mouse(p,true)
		game._process(1.23 if i==0 else .55)
		mouse(p,false)
		expect(game.matched(i),"Failed paste dot %d" % i)
	game.act()
	await create_timer(.63).timeout
	await click_and_wait(7)
	await click_and_wait(8)
	await drag_to(target(1))
	expect(game.step==10,"No tower")
	for i in [0,0,1,0,1]:
		var p = target(i)
		var repeat = game.last==i
		mouse(p,true)
		if repeat:
			expect(game.holding==-1,"Allowed uneven screw pressure")
		game._process(.61)
		mouse(p,false)
	await create_timer(.55).timeout
	expect(game.step==11,"Failed to fasten")
	await drag_to(target(1))
	expect(game.step==12,"Failed fan placement")
	await click_and_wait(12)
	expect(game.parts.Cable.visible,"Missing cable")
	game.act()
	expect(game.step==14 and game.print_mesh.visible and game.dots.size()==5,"No imprint")
	game.act()
	expect(game.step==6 and game.dots.is_empty(),"No cleanup")
	game.restart()
	expect(game.step==0 and game.parts.Cover.visible,"Reset failed")
	print("Lesson failures: ",failures)
	quit(1 if failures else 0)
