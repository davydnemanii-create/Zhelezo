extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var game = load("res://bench.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for i in range(15):
		game.enter(i)
		if i==6:
			for p in game.TARGETS:
				game.add_dot(p)
				game._process(1.22 if p==Vector2.ZERO else .54)
				game.release_hold()
		if i==14:
			game.imprint()
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var path = "res://build/step-%02d.png" % i
		root.get_texture().get_image().save_png(path)
		print(path)
	quit()
