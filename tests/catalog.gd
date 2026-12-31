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

func start():
	w = factory.instantiate()
	root.add_child(w)
	await process_frame
	w.save_path = "user://catalog-test.json"
	var total = 0
	var names = {}
	for i in w.TITLE.size():
		for v in w.Catalog.count(i):
			var p = w.Catalog.entry(i,v)
			check(not names.has(p.name) and p.price>0,p.name)
			names[p.name] = true
			check(p.source.begins_with("https://") or p.name.begins_with("Учебный"),p.name)
			for row in w.Catalog.notes(i,p):
				check(row.size()==3 and not row[2].is_empty(),p.name)
			if i==w.GPU:
				var mesh = w.stock[i].get_child(v).get_child(0)
				check(abs(mesh.get_aabb().size.x*1000-p.length)<5,p.name+" length")
				w.mounted[i] = true
				w.choices[i] = v
				check(w.inside.available(4)==(p.plug==16) and w.inside.available(3)==(p.plug==8),p.name+" connector")
			total+=1
	w.clear_work()
	w.desk()
	for v in w.Catalog.count(w.CASE):
		w.show_product(w.CASE,v)
		check(w.preview.get_child(v).visible,"Case preview")
		w.choices[w.CASE] = v
		w.arrange()
		check(w.fits(1)==(v in [0,2]),"Case clearance")
	w.buy(w.CASE,1)
	w.show_product(w.GPU,1)
	check(not w.fits(1) and w.fits(13),"RTX 5070 Trio versus Ventus")
	w.models.listing()
	await snap("catalog-list")
	w.models.toggle(2)
	w.models.search("5070")
	for child in w.layer.get_children():
		if child is Button:
			check(child.text!=w.Catalog.entry(5,1).name,"Hide long GPU")
			check(child.text!=w.Catalog.entry(5,0).name,"Filter by model")
	w.models.compare(13)
	await snap("catalog-compare")
	w.models.back()
	w.models.back()
	check(w.viewing==1 and w.choices[5]==0,"Compare without buying")
	for i in w.TITLE.size():
		w.show_product(i,w.Catalog.count(i)-1)
		await process_frame
		if i in [1,2,w.RAM,w.GPU,w.SSD]:
			await snap("product-%d"%i)
		if w.Catalog.count(i)>1:
			w.models.listing(99)
			w.models.toggle(0)
			w.models.toggle(0)
			w.models.toggle(1)
			w.models.compare(0)
			await process_frame
	w.buy(1,8)
	w.buy(3,8)
	w.buy(5,13)
	w.buy(6,11)
	w.buy(7,16)
	w.buy(2,3)
	w.buy(0)
	w.mounted.fill(true)
	w.placed.fill(w.LOOSE)
	w.modules.slots = [0,w.modules.SEATED,0,w.modules.SEATED]
	check(w.modules.capacity()==128 and w.entry(6).rate==5600,"Selected memory")
	check(w.rear.bios.system.free_space()==int(8192*.931)-41,"Large drive")
	check(w.watts==1000 and w.simulated_load()==460,"Power draw")
	var pc = w.rear.bios.system
	w.rear.bios.start()
	w.rear.bios.phase = w.rear.bios.SYSTEM
	w.rear.ports[w.rear.MOUSE] = w.rear.USB1
	pc.desktop(2)
	w.choices[0] = 1
	pc.toggle_wifi()
	check(not pc.online(),"Wired-only board")
	w.choices[0] = 0
	pc.toggle_wifi()
	check(pc.online(),"Wireless enabled")
	await snap("wifi")
	w.save_enabled = true
	var original = w.choices.duplicate()
	check(w.save_game() and w.restore() and w.choices==original and w.watts==1000,"New save round trip")
	check(pc.online() and w.modules.capacity()==128,"Restore Wi-Fi and both DIMMs")
	var data = w.read_save(0)
	for invalid in [-1,0.5,w.Catalog.count(1),99999]:
		data.choices[1] = invalid
		var out = FileAccess.open(w.save_path,FileAccess.WRITE)
		out.store_string(JSON.stringify(data))
		out.close()
		check(not w.restore() and w.choices==original,"Invalid variant rejected")
	w.save_enabled = false
	var r = w.rear
	r.ports[r.SCREEN_AC] = r.OUT1
	r.ports[r.VIDEO] = r.MON_HDMI
	r.ports[r.DISPLAY] = r.BOARD_HDMI
	r.switches[2] = true
	check("нет встроенной" in r.signal_fault(),"No iGPU")
	r.ports[r.DISPLAY] = r.GPU_HDMI
	check(r.signal_fault()=="","Use discrete output")
	w.choices[w.GPU] = 27
	w.rear.bios.start()
	w.rear.bios.phase = w.rear.bios.SYSTEM
	pc.desktop(1)
	check(pc.graphics_driver()==1 and w.radeon_card(),"Discrete Radeon uses AMD driver")
	pc.package(2)
	pc.package(2)
	check(pc.data.packages[2]!=2,"Nvidia installer rejects Radeon")
	pc.package(1)
	pc.package(1)
	check(pc.data.packages[1]==2,"Install AMD driver without integrated graphics")
	w.projects.set_active(6)
	check("Заказчик выбрал GeForce RTX" in w.projects.issues(),"Respect requested GPU brand")
	w.projects.set_active(0)
	w.desk()
	await snap("catalog-rig")
	print("Catalog products: ",total," / failures: ",errors)
	quit(1 if errors else 0)
