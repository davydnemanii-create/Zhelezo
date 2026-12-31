extends RefCounted

# Port indices are stable in saves. -1 means the cable is still loose.
const PORTS = ["CPU_FAN1","PUMP_FAN1","SYS_FAN1","SYS_FAN2"]
const PINS = [Vector3(45,7,-68),Vector3(61,7,-68),Vector3(-95,7,40),Vector3(105,7,145)]
const EMPTY = {"site":0,"frame":0,"peeled":false,"bolts":0,"pump":-1,"fans":-1,"hub":-1,"light":false}
var w
var state = EMPTY.duplicate()
var selected = ""
var message
var marker: Button
var yaw = .72
var velocity = 0.
var wires = Node3D.new()
var designs = {}

func _init(game):
	w = game

func liquid():
	return w.placed[2]!=w.SHOP and w.entry(2).get("aio",false)

func valid(data):
	var s = data.get("cooling",EMPTY)
	if not s is Dictionary:
		return false
	for key in EMPTY:
		var val = s.get(key)
		if EMPTY[key] is bool:
			if not val is bool:
				return false
		elif typeof(val) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(val) or val!=int(val) or val<EMPTY[key] or val>(4 if key=="bolts" else (2 if key in ["site","frame"] else 3)):
			return false
	var ports = [s.pump,s.fans,s.hub]
	for v in ports:
		if v>=0 and ports.count(v)>1:
			return false
	var c = data.choices
	var board = w.Catalog.entry(0,int(c[0]))
	var cpu = w.Catalog.entry(1,int(c[1]))
	var cooler = w.Catalog.entry(2,int(c[2]))
	var intel = board.has("socket")
	if data.progress>=3 and w.Catalog.socket(board)!=w.Catalog.socket(cpu):
		return false
	if s.hub>=0 and not data.mounted[0]:
		return false
	if not cooler.get("aio",false) or data.items[2]==w.SHOP:
		return s.site==0 and s.pump==-1 and s.fans==-1 and s.hub!=0 and s.hub!=1 and not s.light and not (intel and cooler.get("amd_only",false) and data.progress>=9)
	if data.progress!=13 and (s.pump!=-1 or s.fans!=-1 or s.light or s.bolts>0):
		return false
	if data.progress!=13 and data.progress!=9 and (s.site>0 or s.frame>0 or s.peeled):
		return false
	var shell = w.Catalog.entry(w.CASE,int(c[w.CASE]))
	if s.site==2 and shell.layout==0:
		return false
	if s.site==1 and data.mounted[w.GPU] and w.Catalog.entry(w.GPU,int(c[w.GPU])).length>shell.limit-53:
		return false
	if data.progress==13:
		return s.site>0 and s.frame==1+int(intel) and data.items[2]==w.LOOSE and data.mounted[0]
	return data.progress<=6 or (data.progress==9 and data.items[2]==w.LOOSE and data.mounted[0])

func reset(saved=EMPTY):
	state = EMPTY.duplicate()
	for key in state:
		state[key] = saved[key] if state[key] is bool else int(saved[key])
	selected = ""
	velocity = 0.

func attach(item):
	var loop = preload("res://cooling.glb").instantiate()
	item.add_child(loop)
	loop.name = "Loop"
	for part in ["Rotor","Radiator","Pump"]:
		var alt = loop.get_node("Core"+part)
		designs[part] = [loop.get_node(part).mesh,alt.mesh]
		alt.free()
	var rad = loop.get_node("Radiator")
	for i in 2:
		var rotor = loop.get_node("Rotor") if i==0 else rad.get_child(0).duplicate()
		if i==0:
			rotor.reparent(rad,false)
		else:
			rad.add_child(rotor,true)
		rotor.position = Vector3(-.06 if i==0 else .06,.04,0)
	var hoses = Node3D.new()
	loop.add_child(hoses)
	hoses.name = "Hoses"
	hoses.scale = Vector3.ONE*.001
	if not wires.get_parent():
		w.room.add_child(wires)

func display(item,spec,preview=false):
	var aio = spec.get("aio",false)
	for child in item.get_children():
		child.visible = aio if child.name=="Loop" else not aio
	if not aio:
		w.cooler_style(item.get_node("Tower"),item.get_node("Fan"),spec)
		return
	var loop = item.get_node("Loop")
	var rad = loop.get_node("Radiator")
	var pump = loop.get_node("Pump")
	var hoses = loop.get_node("Hoses")
	var site = 0 if preview else state.site
	var seated = not preview and w.progress==13
	var lit = preview or state.light
	var key = [spec.short,site,seated,lit]
	if loop.get_meta("layout",[])==key:
		return
	loop.set_meta("layout",key)
	var core = spec.design=="Core"
	var accent = Color("988aff" if core else "2aefab") if lit else Color("81888b")
	for part in [pump,rad,rad.get_child(0),rad.get_child(1)]:
		var shape = designs["Rotor" if part.get_parent()==rad else String(part.name)][int(core)]
		if part.mesh!=shape:
			for i in part.mesh.get_surface_count():
				part.set_surface_override_material(i,null)
			part.mesh = shape
		for i in part.mesh.get_surface_count():
			var mat = part.mesh.surface_get_material(i)
			if mat.resource_name=="AIO ring":
				var led = mat.duplicate()
				led.albedo_color = accent
				led.emission_enabled = lit
				led.emission = accent
				part.set_surface_override_material(i,led)
	rad.transform = Transform3D.IDENTITY
	pump.position = Vector3(0,0,.092)
	if site==1:
		rad.basis = Basis(Vector3.BACK,Vector3.LEFT,Vector3.DOWN)
		rad.position = Vector3(.232,.111,.055)
	elif site==2:
		rad.basis = Basis(Vector3.LEFT,Vector3.BACK,Vector3.UP)
		rad.position = Vector3(.075,.124,-.105)
	else:
		rad.position = Vector3(0,0,-.041)
	if seated:
		pump.position = Vector3.ZERO
	elif site:
		pump.position = Vector3(.105,.079,.029)
	for mesh in hoses.get_children():
		mesh.free()
	for k in [-1,1]:
		var a = pump.position*1000+(Vector3(45,48,k*11) if core else Vector3(43,59,k*10))
		var b = rad.transform*Vector3(-.129,.041,k*.011)*1000
		var bend = Vector3(50,62,k*27) if site else Vector3(-65,83,45*k)
		w.rear.wire(a,b,5.9,Color("242728"),bend,hoses)

func sync():
	for cable in wires.get_children():
		cable.free()
	wires.position = w.mount_point(0)
	wires.scale = Vector3.ONE*w.SCALE
	var rad = w.objects[2].get_node("Loop/Radiator")
	for lead in ["pump","fans","hub"]:
		if state[lead]<0:
			continue
		var a = Vector3(-103,110,-38)
		if lead=="fans":
			a = rad.position*1000
		if lead=="pump":
			a = Vector3(-22,38,-14)
		w.rear.wire(a,PINS[state[lead]],1.85,Color("202424"),Vector3(15,5,-20),wires)
	if state.light:
		w.rear.wire(Vector3(0,40,20),Vector3(118,7,113),1.45,Color("494e50"),Vector3(70,90,0),wires)

func fault():
	if state.bolts<4:
		return "Защита от перегрева. Блок прижат неравномерно. Затяни все четыре винта."
	if not state.peeled:
		return "Перегрев. Под блоком осталась плёнка. Сними блок, очисти пасту и повтори монтаж."
	if state.pump<0:
		return "Перегрев. Помпа не подключена, жидкость не циркулирует."
	if state.fans<0:
		return "Вентиляторы радиатора стоят. Подключи разветвитель к CPU_FAN1."
	if state.pump!=1 or state.fans!=0:
		return "Кабели получают питание, но профиль стенда ждёт помпу на PUMP_FAN1 и вентиляторы на CPU_FAN1. Переставь штекеры."
	return ""

func animate(dt):
	var powered = w.mode=="boot" or (w.mode=="test" and (w.testing or (w.test_clock>=2.3 and w.last_fault=="")))
	velocity = move_toward(velocity,1. if powered else 0.,dt*(2.2 if powered else 1.3))
	if velocity<=0.:
		return
	# Slow visual time so blades stay legible at typical frame rates.
	var angle = dt*velocity*(3. if w.options.reduced else 12.)
	var fan_angle = angle*w.entry(2).rpm/1700.*maxf(.12 if w.thermal.profile!=3 and powered else 0.,w.thermal.speed)
	if state.hub>=0:
		for part in w.objects[w.CASE].get_child(w.choices[w.CASE]).get_children():
			if "Rotor" in part.name:
				part.rotate_x(angle*.7)
	if w.mounted[w.GPU]:
		for part in w.objects[w.GPU].get_child(w.choices[w.GPU]).get_children():
			if "Rotor" in part.name:
				part.rotate_y(angle)
	if not liquid() and w.progress==13:
		w.objects[2].get_node("Fan/AirRotor").rotate_x(fan_angle)
	if liquid() and state.fans>=0:
		for rotor in w.objects[2].get_node("Loop/Radiator").get_children():
			rotor.rotate_y(fan_angle)

func aim(test=false):
	var center = w.mount_point(w.CASE)+Vector3.UP*68
	var cam = w.camera
	cam.size = 680. if test else 531.
	cam.position = center+Vector3(1000*sin(yaw),980,1000*cos(yaw))
	cam.look_at(center)
	cam.position += cam.basis.x*(349. if test else 179.)

func open():
	if w.mode=="bench":
		w.progress = 9
		w.desk()
	w.inside.leave()
	w.mode = "cooling"
	w.blend_view()
	yaw = .72
	selected = ""
	aim()
	refresh()

func orbit(delta):
	yaw += delta
	aim()
	if is_instance_valid(marker):
		marker.position = screw_point()-Vector2(23,21)
	w.layer.queue_redraw()

func screw_point():
	var i = state.bolts
	return w.camera.unproject_position(w.mount_point(0)+Vector3([-31,31,31,-31][i],32,[-29,29,-29,29][i])*w.SCALE)

func port_point(i):
	return w.camera.unproject_position(w.mount_point(0)+PINS[i]*w.SCALE)

func tag_point(i):
	var shift = [Vector2(-102,-67),Vector2(90,-69),Vector2(-104,40),Vector2(114,32)][i]
	var pos = port_point(i)+shift
	return pos.clamp(Vector2(77,38),Vector2(712,600))

func draw_ports():
	if selected=="":
		return
	for i in 4:
		var p = port_point(i)
		var q = tag_point(i)
		var col = w.GOLD if not occupied(i) else Color("ff876c")
		w.layer.draw_line(p,q,Color.BLACK,5,true)
		w.layer.draw_line(p,q,col,2,true)
		w.layer.draw_circle(p,7,Color.BLACK)
		w.layer.draw_circle(p,5,col)
		w.layer.draw_rect(Rect2(q-Vector2(69,18),Vector2(138,36)),w.SHELL)
		w.layer.draw_rect(Rect2(q-Vector2(69,18),Vector2(138,36)),col,false,1.5)
		w.layer.draw_string(ThemeDB.fallback_font,q+Vector2(-65,5),PORTS[i],HORIZONTAL_ALIGNMENT_CENTER,130,15,col)

func handle(event):
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		orbit(-event.relative.x*.009)
	if selected=="" or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT or event.position.x>=795 or event.position.y>=640:
		return
	for i in 4:
		if Rect2(tag_point(i)-Vector2(69,18),Vector2(138,36)).has_point(event.position) or port_point(i).distance_to(event.position)<10:
			connect_to(i)
			w.get_viewport().set_input_as_handled()
			return

func occupied(port):
	return port in [state.pump,state.fans,state.hub] or (port<2 and not liquid())

func refresh(note=""):
	w.arrange()
	w.save_game()
	w.new_layer()
	marker = null
	w.layer.draw.connect(draw_ports)
	w.panel(795,0,485,720,w.SHELL)
	w.txt(822,23,270,43,"Охлаждение",27,Color.WHITE,true)
	w.btn(1114,22,141,"К столу",w.desk)
	w.btn(26,650,136,"↶  Обзор",orbit.bind(-.55))
	w.btn(174,650,136,"Обзор  ↷",orbit.bind(.55))
	w.btn(563,650,203,"В корпус",w.inside.open_view)
	var ready = liquid() and w.progress in [9,13]
	var seated = ready and w.progress==13
	w.txt(822,79,438,43,w.product_name(2) if w.placed[2]!=w.SHOP else "Кулер ещё не куплен",16,w.GOLD,true)
	if ready:
		w.txt(822,122,432,24,"РАДИАТОР   /   240 мм",14,w.PALE,true)
		for i in 2:
			w.btn(822+222*i,151,211,["Спереди","Сверху"][i],mount.bind(i+1),state.site==i+1).disabled = seated
		if not seated:
			for i in 2:
				w.btn(822+222*i,205,211,["Рамка AM5","Рамка LGA1700"][i],frame.bind(i+1),state.frame==i+1)
			w.btn(822,259,211,"Плёнка снята" if state.peeled else "Снять плёнку",peel).disabled = state.peeled
			w.btn(1044,259,211,"Поставить блок",seat,true)
		else:
			w.txt(822,209,205,40,"Прижим   %d / 4"%state.bolts,17,w.PALE)
			w.btn(1044,205,211,"Снять и очистить",remove)
			for i in 4:
				w.btn(822+110*i,259,101,"Винт %d"%(i+1),tighten.bind(i),i<state.bolts).disabled = i<state.bolts
				if i==state.bolts and selected=="":
					var pos = screw_point()
					marker = w.btn(pos.x-23,pos.y-21,46,str(i+1),tighten.bind(i),true)
	else:
		w.txt(822,135,425,119,"Для монтажа СЖО установи процессор, открой плату и нанеси пасту. Корпусные вентиляторы подключаются отдельным кабелем." if w.progress<13 else "Вентилятор башни подключён к CPU_FAN1. Для корпусных вентиляторов выбери свободный SYS_FAN.",17,w.PALE)
		w.btn(822,257,210,"Плата и кулер",w.open_part.bind(0))
	w.txt(822,320,430,34,"КАБЕЛЬ   /   ПОВТОРНОЕ НАЖАТИЕ СНИМАЕТ",13,w.PALE,true)
	var keys = ["pump","fans","hub"]
	for i in 3:
		var key = keys[i]
		var title = ["Помпа","Радиатор","Корпус"][i]
		var row = w.btn(822+i*148,356,138,title,choose.bind(key),selected==key)
		row.disabled = not seated and i!=2
		w.txt(826+i*148,402,144,26,PORTS[state[key]] if state[key]>=0 else "—",14,w.GOLD)
	for i in 4:
		w.btn(822+222*(i%2),441+53*(i/2),211,PORTS[i],connect_to.bind(i))
	if seated:
		w.btn(822,550,433,"Подсветка 5 В   /   "+("снять с JARGB" if state.light else "подключить к JARGB"),lighting,state.light)
	elif ready:
		w.btn(822,550,433,"Отложить СЖО и очистить пасту",remove)
	message = w.txt(822,608,432,101,"",16,w.PALE)
	if note!="":
		message.text = note
	elif not w.projects.exam():
		message.text = "Выбери кабель, затем разъём. Чтобы отсоединить кабель, нажми на него ещё раз." if selected=="" else "Нажми на разъём прямо на плате или выбери его в списке."

func mount(site):
	if site==2 and w.entry(w.CASE).layout==0:
		message.text = "В этом корпусе сверху есть место для вентиляторов, но радиатор 240 мм ставится спереди."
		return
	if site==1 and w.mounted[w.GPU] and w.entry(w.GPU).length>w.entry(w.CASE).limit-53:
		message.text = "Радиатор с вентиляторами займёт 53 мм и упрётся в видеокарту. Перенеси его наверх или верни карту."
		return
	state.site = site
	refresh("Радиатор закреплён. Проверь маркировку сокета перед выбором рамки.")

func frame(index):
	state.frame = index
	refresh()

func peel():
	state.peeled = true
	refresh("Основание открыто. Не касайся медной поверхности.")

func seat():
	if state.site==0:
		message.text = "Сначала закрепи радиатор."
		return
	if state.frame!=1+int(w.intel()):
		message.text = "Отверстия не совпали. На плате сокет "+w.Catalog.socket(w.entry(0))+"."
		return
	w.progress = 13
	refresh("Затяни винты крест-накрест. На модели выделен следующий винт.")

func tighten(i):
	if i!=state.bolts:
		message.text = "Прижимай равномерно. Продолжи с винта №%d."%(state.bolts+1)
		return
	state.bolts += 1
	refresh()

func remove():
	var hub = state.hub
	reset()
	state.hub = hub
	w.bench.clear_paste()
	w.progress = 6
	w.desk()
	w.open_part(0)

func choose(key):
	if state[key]>=0:
		state[key] = -1
		selected = ""
		refresh("Кабель отсоединён.")
	else:
		selected = "" if selected==key else key
		refresh()

func connect_to(port):
	if selected=="":
		message.text = "Сначала возьми кабель."
		return
	if occupied(port):
		message.text = "Разъём занят или зарезервирован для процессора. Выбери другой."
		return
	state[selected] = port
	selected = ""
	refresh("Кабель подключён. Проверить обороты можно на нагрузочном стенде.")

func lighting():
	state.light = not state.light
	refresh("Подсветка и питание помпы подключаются отдельно.")
