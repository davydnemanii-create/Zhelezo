extends Node

# MSI PRO B650M-A WIFI, manual pp. 28–31. Local axes match the kit in tools/kit.py.
const GUIDE = "https://download.msi.com/archive/mnu_exe/mb/PROB650M-AWIFI.pdf"
const NAMES = ["A1","A2","B1","B2"]
enum { CLOSED, READY, LOOSE, SEATED }
enum { COVERED, EXPOSED, ANGLED, FLAT, LOCKED, REPLACED }
const MINT = Color("8ce9d4")
const PORT = Vector3(23,0,70)
const CAP = Vector3(-16,6.9,70)
var w
var rig = preload("res://memory.glb").instantiate()
var slots = [CLOSED,CLOSED,CLOSED,CLOSED]
var stage = COVERED
var bolts = [true,true]
var film = true
var aligned = false
var ram = false
var held_part: Node3D
var hint: Label
const CONTROLS = "ЛКМ   Взаимодействие      ·      Esc   К столу      ·      Вид в разрезе"
var holding = -1
var elapsed = 0.
var motion: Tween
var flight: Tween
var strip: Label
var advice: Label
var result: Label
var action: Button
var reset: Button

func setup(game):
	w = game
	add_child(rig)

func make_product(i,item):
	if i==w.RAM:
		for x in [-.021,.021]:
			var stick = rig.get_node("Stick").duplicate()
			item.add_child(stick)
			stick.rotation.z = PI/2
			stick.position = Vector3(x+.017,.004,0)
	else:
		var drive = rig.get_node("Drive").duplicate()
		item.add_child(drive)
		drive.position.x = .04

func finish_product(i,holder,spec):
	for part in holder.get_children():
		finish_part(i,part,spec)

func finish_rig():
	for j in 5:
		finish_part(w.RAM,rig.get_node("Stick%d"%j),w.entry(w.RAM))
	finish_part(w.SSD,rig.get_node("Drive"),w.entry(w.SSD))

func finish_part(i,part,spec):
	if part.get_meta("variant","")==spec.name:
		return
	part.set_meta("variant",spec.name)
	var colors = {}
	if i==w.RAM:
		var tint = {5200:"a0acb6",5600:"527187",6000:"865076",6400:"bd8254"}
		colors["Sandblasted aluminium"] = tint[int(spec.rate)]
		colors["Chamfer"] = "ffcc81" if spec.cl<=32 else "c5d8dc"
		var stamp = "%d GB   /   %d" % [spec.gb/2,spec.rate]
		w.marking(part,stamp,Vector3(.0036,.0225,0),3.2,Color.WHITE)
		part.get_node("Marking").basis = Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
	else:
		var samsung = spec.name.begins_with("Samsung")
		colors["NVMe solder mask"] = "222324" if samsung else ("114572" if spec.gen==4 else "164944")
		colors["Drive label"] = "35383c" if samsung else "e3ebed"
		var stamp = spec.short.replace(" · ","\n")
		w.marking(part,stamp,Vector3(-.0265,.0025,0),2.24 if stamp.length()>20 else 3.0,Color.WHITE if samsung else Color("142530"))
	for j in part.mesh.get_surface_count():
		var mat = part.mesh.surface_get_material(j)
		if colors.has(mat.resource_name):
			var copy = mat.duplicate()
			copy.albedo_color = Color(colors[mat.resource_name])
			part.set_surface_override_material(j,copy)

func attach():
	rig.reparent(w.objects[0],false)
	for key in ["Latch","Stick","Bolt"]:
		var part = rig.get_node(key)
		var total = {"Latch":8,"Stick":5,"Bolt":2}[key]
		for i in total:
			var copy = part if i==0 else part.duplicate()
			copy.name = key+str(i)
			if i>0:
				rig.add_child(copy)
	sync()
	w.stock[0].add_child(rig.duplicate(0))

func mirror(parent):
	var copy = rig.duplicate(0)
	parent.add_child(copy)
	copy.scale = Vector3.ONE*1000

func snapshot():
	return {"slots":slots,"stage":stage,"bolts":bolts,"film":film,"aligned":aligned}

func valid_save(data):
	if not data is Dictionary or not data.get("aligned") is bool or not data.get("film") is bool:
		return false
	if not data.get("slots") is Array or data.slots.size()!=4 or not data.get("bolts") is Array or data.bolts.size()!=2:
		return false
	if data.get("stage") not in [0.,1.,2.,3.,4.,5.] or not data.bolts[0] is bool or not data.bolts[1] is bool:
		return false
	for slot in data.slots:
		if slot not in [0.,1.,2.,3.]:
			return false
	return data.slots.count(2.)+data.slots.count(3.)<=2

func restore(data):
	slots.fill(CLOSED)
	stage = COVERED
	bolts = [true,true]
	film = true
	aligned = false
	if data.is_empty() or not w.mounted[0]:
		return
	if w.placed[w.RAM]==w.LOOSE:
		for i in 4:
			slots[i] = int(data.slots[i])
		aligned = data.aligned
	if w.placed[w.SSD]==w.LOOSE:
		stage = int(data.stage)
		film = data.film
		for i in 2:
			bolts[i] = data.bolts[i] and stage in [COVERED,REPLACED]
	update_mounts()

func used():
	return slots.count(LOOSE)+slots.count(SEATED)

func update_mounts():
	for i in [w.RAM,w.SSD]:
		var installed = used()>0 if i==w.RAM else stage>=ANGLED
		if w.mounted[i] and not installed:
			var spot = w.free_spot(i,false,w.spots[i])
			if spot.is_finite():
				w.spots[i] = spot
		w.mounted[i] = installed

func fault():
	if LOOSE in slots:
		return "Нет запуска. Планка в %s не защёлкнута. Открой «Память» и удерживай её до щелчка." % NAMES[slots.find(LOOSE)]
	if SEATED not in slots:
		return "Нет оперативной памяти. Установи планку в A2 и нажми до щелчка."
	return ""

func capacity():
	return int(slots.count(SEATED)*w.entry(w.RAM).gb/2)

func pairing():
	if slots[1]==SEATED and slots[3]==SEATED:
		return "%d ГБ   /   A2 + B2, два канала." % capacity()
	if slots.count(SEATED)<2:
		return "%d ГБ   /   Работает одна планка." % capacity()
	if (slots[0]==SEATED and slots[1]==SEATED) or (slots[2]==SEATED and slots[3]==SEATED):
		return "Один канал. Для большей пропускной способности выбери A2 и B2."
	return "Два канала. Для этой платы MSI рекомендует A2 и B2."

func drive_status():
	if stage<ANGLED:
		return "SSD отсутствует. Для установки системы нужен накопитель."
	if stage<LOCKED:
		return "Накопитель не закреплён. Поверни защёлку M.2."
	if stage!=REPLACED or false in bolts:
		return "Проверь радиатор M.2 и оба винта."
	if film:
		return "Перегрев SSD. Скорость снижена. Сними плёнку под радиатором M.2."
	return "SSD %s   /   Охлаждение в норме." % w.entry(w.SSD).capacity

func summary():
	return pairing()+"\n"+drive_status()

func slot_pos(i):
	return Vector3(57.1+i*8.65,10,4)

func pose(key,point,angles=Vector3.ZERO,shown=true):
	var part = rig.get_node(key)
	var animate = motion and motion.is_valid() and shown and part.visible
	part.visible = shown
	if animate and part.position!=point*.001:
		motion.tween_property(part,"position",point*.001,.36)
	else:
		part.position = point*.001
	if animate and part.rotation!=angles:
		motion.tween_property(part,"rotation",angles,.36)
	else:
		part.rotation = angles

func sync():
	var here = w.mode=="modules"
	var lifted = stage in [EXPOSED,ANGLED,FLAT,LOCKED]
	for i in 4:
		var center = slot_pos(i)
		for j in 2:
			var side = j*2-1
			var tilt = .83 if slots[i] in [READY,LOOSE] else 0.
			pose("Latch%d"%(i*2+j),center+Vector3(0,-4,side*69),Vector3(side*tilt,0,0 if j==0 else PI))
		if here and ram and slots[i]==LOOSE and not rig.get_node("Stick%d"%i).visible:
			var stick = rig.get_node("Stick%d"%i)
			stick.transform = rig.get_node("Stick4").transform
			stick.show()
		pose("Stick%d"%i,center+Vector3.UP*(7 if slots[i]==LOOSE else -5),Vector3.ZERO,slots[i]>=LOOSE)
	# Show the available module flat with its contact edge facing the sockets.
	pose("Stick4",Vector3(120,48,4),Vector3(0,0,-PI/2) if aligned else Vector3(0,PI,PI/2),here and ram and used()<2 and LOOSE not in slots)
	pose("Port",PORT)
	pose("Clip",PORT+Vector3(-78,3.5,0),Vector3(0,0 if stage>=LOCKED else PI,0))
	var top = CAP+Vector3(0,22,-35) if lifted else CAP
	pose("Shield",top,Vector3(PI if lifted else 0.,0,0),not lifted or (here and not ram))
	pose("Film",top+Vector3.UP*1.2,Vector3.ZERO,film and lifted and here and not ram)
	for i in 2:
		pose("Bolt%d"%i,CAP+Vector3((i*2-1)*45,3.3 if bolts[i] else 18,0),Vector3(0,0 if bolts[i] else TAU,0),bolts[i] or (here and not ram and not lifted))
	var start = PORT+Vector3(0,3.5,0)
	pose("Drive",start if stage>=ANGLED else start+Vector3(-6,10,32),Vector3(0,0,-PI/6 if stage==ANGLED else 0.),stage>=ANGLED or (here and not ram and stage==EXPOSED))

func open(i):
	if not w.mounted[0]:
		w.say("Сначала поставь плату в корпус.")
		return
	if w.placed[i]<w.OPEN:
		w.desk()
		if w.placed[i]==w.SHOP:
			w.show_product(i)
		else:
			w.say("Распакуй заказ на столе. Деталь можно перетащить прямо к плате.")
		return
	w.inside.leave()
	w.placed[i] = w.LOOSE
	w.save_game()
	w.arrange()
	w.mode = "modules"
	ram = i==w.RAM
	w.objects[i].hide()
	# Cutaway while working between the tower, memory and the top PCIe slot.
	w.objects[2].hide()
	w.objects[w.GPU].hide()
	w.inside.hide()
	sync()
	w.new_layer()
	w.layer.draw.connect(draw_targets)
	w.panel(818,0,462,720,w.SHELL)
	w.txt(846,26,258,48,"Память DDR5" if ram else "SSD M.2",26,Color.WHITE,true)
	w.btn(1113,23,140,"К столу",w.desk)
	w.txt(846,92,405,57,w.product_name(i),18,w.PALE)
	w.panel(846,149,404,1,Color("405565"))
	strip = w.txt(846,173,408,62,"",20,MINT,true)
	advice = w.txt(846,238,402,140,"",19 if w.options.large else 17,Color.WHITE)
	action = w.btn(846,393,405,"",turn,true)
	reset = w.btn(846,448,405,"",undo)
	w.panel(846,521,404,1,Color("405565"))
	if w.speak:
		w.txt(846,542,405,36,"ВИНТИК    /    Подсказка",16,w.GOLD,true)
	result = w.txt(846,583,404,121,"",17,w.PALE)
	w.panel(0,665,818,55,Color("11212af5"))
	hint = w.txt(22,681,776,36,CONTROLS,16,w.PALE)
	refresh()
	var cam = w.camera
	var before = cam.transform
	var size = cam.size
	var aim = w.mount_point(0)+(Vector3(86,18,4) if ram else Vector3(-16,12,66))*w.SCALE
	cam.size = 192. if ram else 124.
	cam.position = aim+(Vector3(48,1550,110) if ram else Vector3(40,1550,510))
	cam.look_at(aim,Vector3.FORWARD)
	cam.position += cam.basis.x*cam.size*(231./720.)
	if not w.options.reduced:
		flight = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		flight.tween_property(cam,"transform",cam.transform,.62).from(before)
		flight.tween_property(cam,"size",cam.size,.62).from(size)
		flight.chain().tween_callback(w.layer.queue_redraw)

func leave():
	held_part = null
	holding = -1
	if flight:
		flight.kill()
	if motion:
		motion.kill()
		motion = null

func change(note=""):
	update_mounts()
	w.save_game()
	if not w.options.reduced:
		motion = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		motion.tween_interval(.36)
	sync()
	if motion and motion.is_running():
		motion.chain().tween_callback(w.layer.queue_redraw)
	w.options.click()
	refresh(note)

func refresh(note=""):
	advice.visible = not w.projects.exam()
	w.layer.queue_redraw()
	if ram:
		strip.text = "Защёлкнуто   /   %d из 2" % slots.count(SEATED)
		action.text = "Развернуть планку   (R)"
		action.disabled = used()==2 or LOOSE in slots
		reset.text = "Вынуть планки"
		reset.disabled = used()==0
		if LOOSE in slots:
			advice.text = "Удерживай левую кнопку на планке в %s, пока защёлки не закроются."%NAMES[slots.find(LOOSE)]
		elif used()==2:
			advice.text = pairing()
		elif READY in slots:
			advice.text = "Сверь вырез с выступом. Перетащи планку на открытый слот или нажми в его центре."
		else:
			advice.text = "Нажми на защёлку у края выбранного слота. Свободная планка справа."
		result.text = "A2 и B2 — второй и четвёртый слоты от процессора. Так обе планки работают в разных каналах." if w.speak else ""
	else:
		strip.text = ["Радиатор M2_1","Разъём открыт","Угол вставки   /   30°","Крепление 2280","Защёлка закрыта","Радиатор M2_1"][stage]
		action.visible = stage in [EXPOSED,ANGLED,FLAT,LOCKED] and film
		action.text = "Снять плёнку"
		reset.visible = stage in [ANGLED,FLAT,LOCKED]
		reset.text = "Извлечь SSD"
		advice.text = ["Нажми на оба винта по краям радиатора. Затем подними его за середину.",
			"Перетащи SSD к разъёму справа или нажми на разъём. Сверху лежит снятый радиатор.",
			"Прижми свободный левый край накопителя к стойке.",
			"Поверни маленькую защёлку на левом краю SSD.",
			"Нажми на снятый радиатор сверху, чтобы вернуть его на место.",
			"Закрути оба винта. Чтобы снова снять радиатор, ослабь винты и нажми в центре."][stage]
		if stage==REPLACED and false not in bolts:
			advice.text = drive_status()+" Чтобы снять радиатор, открути оба винта."
		if stage in [COVERED,REPLACED] and true not in bolts:
			advice.text = "Винты свободны. Нажми в центре радиатора, чтобы поднять его."
		result.text = "Плёнка мешает отводу тепла. Удали её с термопрокладки перед сборкой." if film else "Термопрокладка передаёт тепло от чипов накопителя к радиатору."
		result.visible = w.speak
	if note!="":
		advice.text = note

func busy():
	return held_part!=null or (flight and flight.is_running()) or (motion and motion.is_running())

func turn():
	if busy():
		return
	if ram and not action.disabled:
		aligned = not aligned
		change()
	elif not ram and action.visible:
		film = false
		var foil = rig.get_node("Film")
		change()
		if not w.options.reduced:
			foil.show()
			motion.parallel().tween_property(foil,"position",foil.position+Vector3(-.117,.016,0),.33)
			motion.parallel().tween_property(foil,"rotation:z",-.32,.33)
			motion.chain().tween_callback(foil.hide)

func undo():
	if busy():
		return
	holding = -1
	if ram:
		slots.fill(CLOSED)
		aligned = false
	else:
		stage = EXPOSED
	change()

func screen(local):
	return w.camera.unproject_position(w.mount_point(0)+local*w.SCALE)

func target(i):
	return screen(slot_pos(i)+Vector3.UP*42) if slots[i]==LOOSE else screen(slot_pos(i))

func mark(p,color,r=10.):
	if w.projects.exam():
		return
	w.layer.draw_circle(p,r+2,Color("10212bbe"))
	w.layer.draw_arc(p,r,0,TAU,32,color,2.,true)
	w.layer.draw_circle(p,2.5,color)

func latch(i,j):
	return screen(slot_pos(i)+Vector3(0,3,(2*j-1)*70))

func drive_point():
	match stage:
		EXPOSED: return screen(PORT+Vector3.UP*5)
		ANGLED: return screen(PORT+Vector3(-62,40,0))
		FLAT: return screen(PORT+Vector3(-78,5,0))
		LOCKED: return screen(CAP+Vector3(0,22,-35))
	return screen(CAP)

func draw_targets():
	if w.mode!="modules" or (flight and flight.is_running()):
		return
	if ram:
		for i in 4:
			var p = latch(i,0)
			var color = MINT if slots[i] in [SEATED,READY] else w.GOLD
			var base = p+Vector2(0,-29)
			w.layer.draw_circle(base,14,Color("10212bee"))
			w.layer.draw_string(ThemeDB.fallback_font,base+Vector2(-10,5),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,20,14,color)
			if slots[i]==CLOSED and used()<2 and LOOSE not in slots:
				for j in 2:
					mark(latch(i,j),color,8)
			elif slots[i] in [READY,LOOSE]:
				mark(target(i),color)
		if holding>=0:
			w.layer.draw_arc(target(holding),17,-PI/2,-PI/2+TAU*elapsed/.55,48,MINT,4.,true)
	else:
		if stage in [COVERED,REPLACED]:
			for i in 2:
				mark(bolt_point(i),MINT if bolts[i] and stage==REPLACED else w.GOLD,20)
		if stage not in [COVERED,REPLACED] or true not in bolts:
			mark(drive_point(),w.GOLD,16)

func bolt_point(i):
	return screen(CAP+Vector3((i*2-1)*45,5,0))

func press_ram(p):
	if LOOSE in slots:
		var i = slots.find(LOOSE)
		if absf(p.x-target(i).x)<19 and absf(p.y-target(i).y)<230:
			holding = i
			elapsed = 0.
		return
	if used()==2:
		return
	for i in 4:
		if slots[i]==SEATED:
			continue
		if minf(p.distance_to(latch(i,0)),p.distance_to(latch(i,1)))<15:
			slots[i] = READY if slots[i]==CLOSED else CLOSED
			change()
			return
		if absf(p.x-target(i).x)<14.5 and absf(p.y-target(i).y)<208:
			if slots[i]!=READY:
				refresh("Сначала открой защёлки слота "+NAMES[i]+".")
			elif not aligned:
				refresh("Вырез смещён. Не дави на контакты. Нажми R, чтобы развернуть планку.")
			else:
				slots[i] = LOOSE
				change()
			return

func press_drive(p):
	if stage in [COVERED,REPLACED]:
		for i in 2:
			if p.distance_to(bolt_point(i))<36:
				bolts[i] = not bolts[i]
				change()
				return
		if true in bolts:
			refresh("Оба винта должны быть свободны, чтобы поднять радиатор.")
			return
	var delta = (p-drive_point()).abs()
	var half = [Vector2(192,64),Vector2(39,62),Vector2(70,60),Vector2(36,36),Vector2(230,60),Vector2(192,64)][stage]
	if delta.x<=half.x and delta.y<=half.y:
		stage = LOCKED if stage==REPLACED else stage+1
		change()

func movable(p):
	if ram and rig.get_node("Stick4").visible:
		var delta = (p-screen(Vector3(137,48,4))).abs()
		if delta.x<63 and delta.y<230:
			return rig.get_node("Stick4")
	elif not ram and stage==EXPOSED:
		if over_drive(p):
			return rig.get_node("Drive")
	return null

func over_drive(p):
	var delta = (p-screen(PORT+Vector3(-46,14,32))).abs()
	return delta.x<216 and delta.y<60

func over_tab(p):
	return not ram and action.visible and p.distance_to(screen(CAP+Vector3(-42,23,-35)))<34

func describe(p):
	if movable(p):
		return "Планка DDR5   /   Совмести вырез с ключом слота" if ram else "SSD 2280   /   Золотые контакты входят в разъём справа"
	if over_tab(p):
		return "Транспортировочная плёнка   /   Нажми на язычок, чтобы снять"
	if ram:
		for i in 4:
			if minf(p.distance_to(latch(i,0)),p.distance_to(latch(i,1)))<16:
				return "Защёлка   /   Фиксирует планку в слоте "+NAMES[i]
			if absf(p.x-target(i).x)<14.5 and absf(p.y-target(i).y)<212:
				return "DIMM%s   /   Канал %s, слот %s" % [NAMES[i],NAMES[i][0],NAMES[i][1]]
	elif stage in [COVERED,REPLACED]:
		if minf(p.distance_to(bolt_point(0)),p.distance_to(bolt_point(1)))<36:
			return "Винт   /   Прижимает радиатор к накопителю"
	elif p.distance_to(drive_point())<46:
		return ["","M2_1   /   Разъём для накопителя","SSD   /   Опусти край к стойке","EZ M.2 Clip   /   Удерживает SSD на стойке","Радиатор   /   Отводит тепло от чипов"][stage]
	return CONTROLS

func handle(e):
	if e is InputEventMouseMotion:
		if held_part:
			var cam = w.camera
			var plane = Plane(Vector3.UP,w.mount_point(0).y+48*w.SCALE)
			var point = plane.intersects_ray(cam.project_ray_origin(e.position),cam.project_ray_normal(e.position))
			if point:
				held_part.global_position = point
				if ram:
					held_part.rotation = Vector3.ZERO if aligned else Vector3(0,PI,0)
				else:
					held_part.rotation.z = -PI/6
		elif not busy():
			hint.text = describe(e.position)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R and ram:
		turn()
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:
		return
	if not e.pressed and held_part:
		held_part = null
		if ram:
			press_ram(e.position)
		elif e.position.distance_to(drive_point())<72:
			press_drive(drive_point())
		if not busy():
			sync()
		hint.text = CONTROLS
	elif not e.pressed and holding>=0:
		holding = -1
		refresh("Планка не защёлкнулась. Удерживай её чуть дольше.")
	elif e.pressed and not busy() and e.position.x<818 and e.position.y<665:
		if over_tab(e.position):
			turn()
			return
		held_part = movable(e.position)
		if held_part:
			hint.text = "Отпусти над открытым слотом" if ram else "Отпусти над разъёмом M2_1"
		elif ram:
			press_ram(e.position)
		else:
			press_drive(e.position)

func _process(dt):
	if holding<0 or w.mode!="modules":
		return
	elapsed += dt
	w.layer.queue_redraw()
	if elapsed>=.55:
		slots[holding] = SEATED
		holding = -1
		change()
