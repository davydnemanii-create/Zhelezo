extends Node3D

# Local XY in the Blender generator becomes X, -Z in the workshop.
const SOURCES = [
	"https://download.msi.com/archive/mnu_exe/mb/PROB650M-AWIFI.pdf#page=24",
	"https://www.amd.com/en/support/downloads/drivers.html/processors/ryzen/ryzen-7000-series/amd-ryzen-5-7600x.html",
	"https://help.corsair.com/hc/en-us/articles/19653486491789-PSU-Corsair-PSU-FAQ",
	"https://www.corsair.com/ww/en/explorer/diy-builder/power-supply-units/are-psu-cables-universal/",
	"https://www.corsair.com/ca/en/explorer/diy-builder/power-supply-units/can-i-open-up-my-power-supply/"
]
enum { VIDEO, DISPLAY, KEYBOARD, MOUSE, NETWORK, AC, MAINS, SCREEN_AC, MEDIA }
enum { BOARD_HDMI, GPU_HDMI, MON_HDMI, USB1, USB2, USB3, USB4, USB5, USB6, LAN, INLET, OUT1, OUT2, OUT3, PSU, STRIP, MONITOR }
const POINTS = [
	Vector2(-161,147),Vector2(-143,-14),Vector2(90,92),
	Vector2(-174,115),Vector2(-149,115),Vector2(-174,91),Vector2(-149,91),Vector2(-174,67),Vector2(-149,67),
	Vector2(-161,41),Vector2(-69,-143),Vector2(76,-134),Vector2(126,-134),Vector2(176,-134),
	Vector2(-36,-143),Vector2(225,-134),Vector2(207,92)]
const PORTS = ["HDMI платы","HDMI карты","HDMI IN","USB 1","USB 2","USB 3","USB 4","USB 5","USB 6","LAN","AC IN","Розетка 1","Розетка 2","Розетка 3","Блок питания","Фильтр","Монитор"]
const NAMES = ["HDMI   /   конец A","HDMI   /   конец B","Клавиатура","Мышь","Сеть   /   Ethernet","Питание   /   к БП","Вилка компьютера","Вилка монитора","Загрузочная флешка"]
const MESHES = ["HDMI","HDMI","USB","USB","LAN","IEC","Plug","Plug","Stick"]
const SWITCHES = ["Switch","Filter","Screen"]
const MINT = Color("74eabb")
const GUIDE = "Выбери штекер и нажми на разъём или перетащи его. Нажми на занятый порт, чтобы вынуть кабель."
var w
var kit = preload("res://rear.glb").instantiate()
var bios = preload("res://bios.gd").new()
var plugs = []
var ports = [-1,-1,-1,-1,-1,-1,-1,-1,-1]
var switches = [false,false,false]
var lines = Node3D.new()
var rows = []
var labels = []
var selected = -1
var dragging = false
var hover = -1
var message: Label
var summary: Label
var tip: Label
var flight: Tween
var zoom = 490.
var pan = Vector3.ZERO

func setup(game):
	w = game
	position = Vector3(2800,0,0)
	add_child(kit)
	kit.scale = Vector3.ONE*1000
	add_child(lines)
	add_child(bios)
	bios.setup(game,self)
	for key in MESHES:
		var model = kit.get_node(key)
		model.hide()
		var plug = model.duplicate()
		kit.add_child(plug)
		plugs.append(plug)
	hide()

func available(p):
	if p in [PSU,INLET]:
		return w.mounted[3]
	if p==GPU_HDMI:
		return w.mounted[w.GPU]
	if p==BOARD_HDMI or (p>=USB1 and p<=LAN):
		return w.mounted[0]
	return true

func fits(i,p):
	match i:
		VIDEO,DISPLAY: return p in [BOARD_HDMI,GPU_HDMI,MON_HDMI]
		KEYBOARD,MOUSE,MEDIA: return p>=USB1 and p<=USB6
		NETWORK: return p==LAN
		AC: return p==INLET
		MAINS,SCREEN_AC: return p>=OUT1 and p<=OUT3
	return false

func onboard():
	return BOARD_HDMI in ports

func snapshot():
	return {"ports":ports,"switches":switches,"xmp":bios.xmp,"usb":bios.usb,"system":bios.system.data}

func valid_save(data):
	if data is Dictionary and data.has("system") and not bios.system.valid_save(data.system):
		return false
	if not data is Dictionary or not data.get("xmp") is bool or not data.get("usb") is bool:
		return false
	if not data.get("ports") is Array or data.ports.size()!=ports.size() or not data.get("switches") is Array or data.switches.size()!=3:
		return false
	for flag in data.switches:
		if not flag is bool:
			return false
	for i in ports.size():
		var p = data.ports[i]
		if typeof(p) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(p) or p!=floorf(p):
			return false
		if p!=-1 and (p<0 or p>=PSU or not fits(i,int(p)) or data.ports.count(p)>1):
			return false
	return true

func restore(data):
	bios.system.restore(data.get("system",{}))
	ports.fill(-1)
	switches.fill(false)
	bios.xmp = data.get("xmp",false)
	bios.usb = data.get("usb",false)
	if not data.is_empty() and w.mounted[w.CASE]:
		for i in ports.size():
			var p = int(data.ports[i])
			if p>=0 and available(p):
				ports[i] = p
		switches = data.switches.duplicate()
		if not w.mounted[3]:
			remove_supply()

func remove_supply():
	ports[AC] = -1
	ports[MAINS] = -1
	switches[0] = false

func local_point(p):
	return Vector3(POINTS[p].x,9,-POINTS[p].y)

func pin(p):
	return w.camera.unproject_position(position+local_point(p))

func camera_pose():
	var aim = position+pan+Vector3(0,0,21)
	var cam = w.camera
	cam.size = zoom
	cam.position = aim+Vector3(98,1530,115)
	cam.look_at(aim,Vector3.FORWARD)
	cam.position += cam.basis.x*zoom*(231./720.)

func open(note=""):
	if not w.mounted[w.CASE]:
		return
	w.inside.leave()
	if w.mode=="boot":
		bios.system.stop()
		w.blend_view()
	w.mode = "rear"
	w.new_layer()
	show()
	selected = -1
	dragging = false
	hover = -1
	zoom = 490.
	pan = Vector3.ZERO
	w.layer.draw.connect(draw_ports)
	w.panel(818,0,462,720,w.SHELL)
	w.txt(845,22,258,48,"Периферия",26,Color.WHITE,true)
	w.btn(1113,20,140,"К столу",w.desk)
	summary = w.txt(846,76,408,35,"",15,w.PALE)
	rows.clear()
	labels.clear()
	for i in NAMES.size():
		var y = 111+i*48
		var row = w.btn(846,y,406,NAMES[i],take.bind(i))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.focus_mode = Control.FOCUS_NONE
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rows.append(row)
		var status = w.txt(1077,y+10,156,28,"",15,MINT,true)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		labels.append(status)
	w.panel(846,556,406,1,Color("414b47"))
	message = w.txt(846,572,406,127,GUIDE if note=="" else note,17 if w.options.large else 16,w.PALE)
	w.panel(0,648,818,72,Color("121414fa"))
	w.btn(16,663,155,"В корпус",inside)
	tip = w.txt(193,661,366,55,"",16,w.PALE)
	w.btn(570,663,229,"Включить ПК",power,true)
	var old = w.camera.transform
	camera_pose()
	sync()
	if not w.options.reduced and old.origin.x<1800:
		w.blend_view()
		flight = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		flight.tween_property(w.camera,"size",zoom,.44).from(zoom+115)
		flight.tween_property(w.camera,"position",w.camera.position,.44).from(w.camera.position+Vector3(35,0,17))
		flight.chain().tween_callback(w.layer.queue_redraw)

func leave():
	if flight:
		flight.kill()
	hide()
	dragging = false
	selected = -1

func inside():
	w.desk()
	w.inside.open_view()

# Sweep a circular cross-section along the slack cable. Rebuild only on a connection change.
func wire(a,b,r,tint,bend,parent=lines):
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid = (a+b)*.5+Vector3.UP*65+bend
	var side = Vector3.RIGHT
	for k in 33:
		var t = k/32.
		var u = 1.-t
		var pos = a*u*u + mid*2.*u*t + b*t*t
		var tangent = ((mid-a)*u+(b-mid)*t).normalized()
		var normal = tangent.cross(side).normalized()
		side = normal.cross(tangent).normalized()
		for j in 10:
			var angle = j*TAU/10.
			mesh.add_vertex(pos+(cos(angle)*side+sin(angle)*normal)*r)
			if k>0:
				var n = k*10+j
				var m = k*10+(j+1)%10
				for index in [n-10,m-10,m,n-10,m,n]:
					mesh.add_index(index)
	mesh.generate_normals()
	var cable = MeshInstance3D.new()
	cable.mesh = mesh.commit()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cable.material_override = mat
	parent.add_child(cable)

func end_at(i,park):
	return local_point(ports[i])+Vector3.UP*31 if ports[i]>=0 else park

func cables():
	for child in lines.get_children():
		child.free()
	var black = Color("282e37")
	if ports[VIDEO]>=0 or ports[DISPLAY]>=0:
		var first = DISPLAY if ports[VIDEO]==MON_HDMI or ports[DISPLAY] in [BOARD_HDMI,GPU_HDMI] else VIDEO
		wire(end_at(first,Vector3(-315,0,36)),end_at(1-first,Vector3(348,4,-84)),3,black,Vector3(0,0,-105))
	if ports[AC]>=0 or ports[MAINS]>=0:
		wire(end_at(AC,Vector3(-79,0,285)),end_at(MAINS,Vector3(95,5,290)),3.7,black,Vector3(0,0,96))
	if ports[SCREEN_AC]>=0:
		wire(end_at(SCREEN_AC,Vector3.ZERO),Vector3(207,8,-64),3.,black,Vector3(118,0,0))
	for i in [KEYBOARD,MOUSE,NETWORK]:
		if ports[i]>=0:
			wire(end_at(i,Vector3.ZERO),Vector3(-373,12,-148+(i-2)*140),2.7 if i==NETWORK else 2.,Color("3063b5") if i==NETWORK else black,Vector3(-35,0,22))

func sync():
	kit.get_node("Board").visible = w.mounted[0]
	kit.get_node("Graphics").visible = w.mounted[w.GPU]
	kit.get_node("Supply").visible = w.mounted[3]
	for j in 2:
		kit.get_node("Shell%d"%j).visible = j==int(w.choices[w.CASE]==1)
	for k in 3:
		var rocker = kit.get_node(SWITCHES[k])
		rocker.visible = available(PSU+k)
		rocker.position = local_point(PSU+k)*.001
		rocker.rotation.x = -.29 if switches[k] else .29
	for i in ports.size():
		var p = ports[i]
		plugs[i].visible = p>=0
		plugs[i].rotation.x = 0.
		if p>=0:
			plugs[i].position = local_point(p)*.001
		labels[i].text = PORTS[p] if p>=0 else ("В руке" if selected==i else "—")
		labels[i].add_theme_color_override("font_color",w.GOLD if selected==i or (p==BOARD_HDMI and available(GPU_HDMI)) else MINT)
		rows[i].modulate = Color.WHITE if selected in [-1,i] or p>=0 else Color("c1ccc7")
	summary.text = "БП   %s      ·      Фильтр   %s      ·      Монитор   %s" % ["I" if switches[0] else "O","I" if switches[1] else "O","I" if switches[2] else "O"]
	cables()
	refresh_tip()
	w.layer.queue_redraw()

func refresh_tip():
	tip.text = "Колесо   Приблизить     F   Сброс\nI   Вкл.      O   Выкл."
	if hover>=0:
		var i = ports.find(hover)
		tip.text = PORTS[hover]
		if hover>=PSU:
			tip.text += "   /   "+("Включено" if switches[hover-PSU] else "Выключено")
		elif i>=0:
			tip.text += "   /   "+NAMES[i]
		else:
			tip.text += "   /   Свободно"

func draw_ports():
	if w.mode!="rear" or (flight and flight.is_running()):
		return
	for p in POINTS.size():
		if not available(p):
			continue
		var pos = pin(p)
		if pos.x<15 or pos.x>804 or pos.y<16 or pos.y>620:
			continue
		if p>=PSU:
			var enabled = switches[p-PSU]
			var dot = pos+Vector2(0,clampf(12600./zoom,22,40)+17)
			w.layer.draw_circle(dot,12,Color("111414"))
			w.layer.draw_string(ThemeDB.fallback_font,dot+Vector2(-10,5),"I" if enabled else "O",HORIZONTAL_ALIGNMENT_CENTER,20,15,MINT if enabled else w.GOLD)
		if hover==p or (selected>=0 and w.speak and fits(selected,p)) or p>=PSU:
			var color = w.GOLD if hover==p else MINT
			if selected>=0 and (not fits(selected,p) or p in ports):
				color = Color("ff9173")
			var radius = clampf((6800. if p<INLET else 11000.)/zoom,12,40)
			w.layer.draw_arc(pos,radius,0,TAU,48,Color("111414"),4,true)
			w.layer.draw_arc(pos,radius,0,TAU,48,color,1.8,true)

func locate(point):
	var best = -1
	var dist = INF
	for p in POINTS.size():
		if not available(p):
			continue
		var d = pin(p).distance_to(point)
		if d<dist and d<maxf(16.,(8500. if p<INLET else 13300.)/zoom):
			dist = d
			best = p
	return best

func take(i):
	w.options.click()
	selected = i if selected!=i else -1
	if ports[i]>=0:
		ports[i] = -1
		selected = -1
		message.text = "Отключено. "+NAMES[i]+"."
		w.save_game()
	elif selected>=0:
		message.text = ["Один конец HDMI идёт на вход монитора, другой на выход компьютера. Видеокарта находится ниже разъёмов платы.",
			"Оба штекера HDMI одинаковые. Соедини монитор с видеовыходом ПК.",
			"Клавиатура нужна для входа в BIOS по Delete. Подойдёт любой свободный USB.",
			"С мышью можно менять настройки BIOS щелчком. Без неё используй стрелки и Enter.",
			"Разъём LAN шире USB. Сеть для входа в BIOS необязательна.",
			"Подключи кабель к AC IN. Блок питания не вскрывают. Используй только совместимые модульные кабели из комплекта БП.",
			"Подключи другой конец кабеля БП к сетевому фильтру.",
			"У монитора отдельная вилка. Выбери свободную розетку фильтра.",
			"Это учебная установочная флешка. Если выберешь загрузку с USB, компьютер будет искать её здесь."][i] if w.speak else NAMES[i]
	else:
		message.text = GUIDE
	sync()

func connect_at(p):
	if p<0 or not available(p):
		message.text = "Мимо разъёма. Попробуй приблизить панель колёсиком."
	elif selected>=0:
		if p in ports:
			message.text = "Разъём занят. Сначала отключи устройство или выбери свободный порт."
		elif not fits(selected,p):
			message.text = "Сюда не подходит. %s и %s не соединяются. Сверь форму штекера." % [NAMES[selected],PORTS[p]]
		else:
			var i = selected
			ports[i] = p
			selected = -1
			message.text = NAMES[i]+"   /   "+PORTS[p]+"."
			if i in [VIDEO,DISPLAY] and ports[VIDEO]>=0 and ports[DISPLAY]>=0 and MON_HDMI not in ports:
				message.text = "Оба конца HDMI в компьютере. Вход монитора остался свободным."
			elif p==BOARD_HDMI and available(GPU_HDMI):
				message.text += " Сигнал пойдёт со встроенной графики процессора. Для вывода через видеокарту переставь HDMI в разъём ниже."
			w.save_game()
			sync()
			if not w.options.reduced:
				var plug = plugs[i]
				plug.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(plug,"position:y",.009,.25).from(.048)
	elif p>=PSU:
		switches[p-PSU] = not switches[p-PSU]
		message.text = PORTS[p]+"   /   "+("I   Включено" if switches[p-PSU] else "O   Выключено")
		w.save_game()
		sync()
	elif p in ports:
		take(ports.find(p))
	else:
		message.text = PORTS[p]+" свободен. Выбери кабель справа."
	w.options.click()

func handle(e):
	if flight and flight.is_running():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F:
			zoom = 490.
			pan = Vector3.ZERO
			camera_pose()
			w.layer.queue_redraw()
		elif e.keycode==KEY_ESCAPE:
			if selected>=0:
				dragging = false
				take(selected)
			else:
				w.desk()
		return
	if e is InputEventMouseMotion:
		hover = locate(e.position) if e.position.x<818 and e.position.y<648 else -1
		refresh_tip()
		w.layer.queue_redraw()
		if selected>=0:
			var end = plugs[selected]
			end.visible = e.position.x<818 and e.position.y<648
			end.rotation.x = -.84 if hover<0 else -.27
			if end.visible:
				var ray = w.camera.project_ray_origin(e.position+Vector2(17,19))
				end.global_position = Plane(Vector3.UP,66.).intersects_ray(ray,w.camera.project_ray_normal(e.position))
		return
	if not e is InputEventMouseButton:
		return
	var pt = e.position
	var on_panel = pt.x<818 and pt.y<648
	if e.pressed and on_panel and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var prev = zoom
		zoom = clampf(zoom*(.82 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.22),136.,490.)
		var offset = Vector3(pt.x-409,0,pt.y-360)*prev/720.
		pan = pan+offset*(1.-zoom/prev) if zoom<prev else pan*((490.-zoom)/(490.-prev)) if prev<490. else Vector3.ZERO
		camera_pose()
		w.layer.queue_redraw()
	if e.button_index!=MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		for i in rows.size():
			if rows[i].get_rect().has_point(pt):
				take(i)
				dragging = selected>=0
				return
		if on_panel:
			connect_at(locate(pt))
	elif dragging:
		dragging = false
		if on_panel and selected>=0:
			connect_at(locate(pt))

func fault():
	if not w.mounted[3]:
		return "В корпусе нет блока питания."
	if ports[AC]<0 or ports[MAINS]<0:
		return "Кнопка не реагирует. Проверь оба конца кабеля питания компьютера."
	if not switches[1]:
		return "Фильтр выключен. Переведи его красный выключатель в положение I."
	if not switches[0]:
		return "Тумблер блока питания в положении O. Переведи его в I."
	if not w.mounted[0]:
		return "Установи материнскую плату в корпус."
	if not w.inside.connected[5]:
		return "Кнопка корпуса не подключена. Проверь POWER SW на JFP1."
	return w.fault(90)

func signal_fault():
	if ports[SCREEN_AC]<0:
		return "У монитора нет питания. Подключи его вилку к фильтру."
	if not switches[2]:
		return "Монитор выключен. Нажми его выключатель справа."
	if ports[VIDEO]<0 or ports[DISPLAY]<0 or MON_HDMI not in ports:
		return "Нет сигнала. Проверь оба конца HDMI, включая вход монитора."
	if onboard() and w.entry(1).graphics=="":
		return "Нет сигнала. У %s нет встроенной графики. Установи видеокарту и подключи HDMI к ней." % w.entry(1).short
	return ""

func power():
	if w.mode!="rear":
		return
	var cause = fault()
	if cause!="":
		message.text = cause
		return
	leave()
	bios.start()
