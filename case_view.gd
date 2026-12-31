extends Node3D

# Socket positions in mm relative to the processor. See the MSI guide in lesson.ru.json.
const NAMES = ["Main","EPS","Aux","PCI","Gen5","Switch","Lamp","Reset","Disk"]
const PORTS = ["ATX_PWR1","CPU_PWR1","CPU_PWR2","GPU","GPU","6   8","2+   4−","5   7","1+   3−"]
const PLUGS = ["ATX   /   24 контакта","CPU   /   4 + 4","CPU   /   4 контакта","PCIe   /   6 + 2","GPU   /   16 контактов","POWER SW","POWER LED","RESET SW","HDD LED"]
const OFFSETS = [Vector2(76,0),Vector2(-39,-36),Vector2(57,-36),Vector2(60,45),Vector2(60,45),Vector2(142,-58),Vector2(-142,-58),Vector2(142,58),Vector2(-142,58)]
const SOURCE = "https://www.corsair.com/us/en/explorer/diy-builder/power-supply-units/which-psu-cables-go-where/"
const JFP = Vector3(100,0,146)
var connected = [false,false,false,false,false,false,false,false,false]
var front := false
var flipped = [false,false]
var reverse := false
var w
var kit = preload("res://power.glb").instantiate()
var selection := -1
var source := -1
var message: Label
var board: Control
var count: Label
var orbit := false
var yaw := 0.
var pitch := 1.34
var zoom := 490.
var moving: Tween
var active := false
var animating := false
var lead_tween: Tween

func setup(game):
	w = game
	add_child(kit)
	sync()

func target(i):
	if i>=5:
		var pair = Vector3(-3.81 if i%2==0 else 1.27,2.,-1.27 if i<7 else 1.27)
		return w.mount_point(0)+(JFP+pair)*w.SCALE
	if i<3:
		var local = [Vector3(111,13,-2),Vector3(-74,13,-82),Vector3(-57,13,-82)][i]
		return w.mount_point(0)+local*w.SCALE
	return w.mount_point(w.GPU)+Vector3(14,w.entry(w.GPU).height*.5,12)*w.SCALE

func available(i):
	if i<3 or i>=5:
		return w.mounted[0]
	return w.mounted[w.GPU] and i==3+int(w.entry(w.GPU).plug==16)

func restore(data,polarity=[]):
	connected.fill(false)
	flipped.fill(false)
	if data is Array and data.size() in [5,NAMES.size()]:
		for i in data.size():
			connected[i] = data[i]==true and available(i) and (i>=5 or w.mounted[3])
	if polarity is Array and polarity.size()==2:
		for k in 2:
			flipped[k] = polarity[k]==true and connected[6+k*2]
	sync()

func end_piece(i):
	return kit.get_node(NAMES[i])

func run_piece(i):
	return kit.get_node(NAMES[i]+"Run")

func sync():
	if lead_tween:
		lead_tween.kill()
	kit.get_node("JFP").visible = w.mounted[0]
	kit.get_node("JFP").position = w.mount_point(0)+JFP*w.SCALE
	kit.get_node("JFP").scale = Vector3.ONE*1000*w.SCALE
	for i in NAMES.size():
		end_piece(i).rotation.y = PI if (i==6 and flipped[0]) or (i==8 and flipped[1]) else 0.
		for part in [end_piece(i),run_piece(i)]:
			part.visible = connected[i]
			part.scale = Vector3.ONE*1000*w.SCALE
			part.position = target(i)

func mirror(parent):
	if w.mounted[0]:
		var pins = kit.get_node("JFP").duplicate()
		parent.add_child(pins)
		pins.position = JFP
		pins.scale = Vector3.ONE*1000
	for i in NAMES.size():
		if connected[i]:
			for part in [end_piece(i),run_piece(i)]:
				var node = part.duplicate()
				parent.add_child(node)
				node.visible = true
				node.scale = Vector3.ONE*1000
				node.position = (target(i)-w.mount_point(0))/w.SCALE

func fault():
	if not connected[0]:
		return "Нет питания платы. Открой корпус и подключи широкий кабель ATX к ATX_PWR1."
	if not connected[1]:
		return "Чёрный экран. Питание процессора не подключено. Вставь CPU 4 + 4 в CPU_PWR1."
	if not connected[5]:
		return "Кнопка корпуса не реагирует. В разделе JFP1 подключи POWER SW к контактам 6 и 8."
	if w.mounted[w.GPU] and not connected[3+int(w.entry(w.GPU).plug==16)]:
		return "Нет изображения с видеокарты. Подключи её питание в режиме осмотра."
	return ""

func camera_pose(amount):
	var cam = w.camera
	var p = lerpf(atan2(1260.,1000.),pitch,amount)
	var a = yaw*amount
	var aim = w.mount_point(0)+(JFP+Vector3.UP*4)*w.SCALE if front else w.mount_point(w.CASE)+Vector3.UP*35
	var center = Vector3(0,0,45).lerp(aim,amount)
	var dir = Vector3(sin(a)*cos(p),sin(p),cos(a)*cos(p))
	cam.size = lerpf(w.DESK_VIEW,zoom,amount)
	cam.position = center+dir*Vector2(1260,1000).length()
	cam.look_at(center)
	cam.position += cam.basis.x*cam.size*(231./720.)*amount

func fly(inward):
	stop_flight()
	if w.options.reduced:
		camera_pose(1. if inward else 0.)
		return
	animating = true
	moving = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	moving.tween_method(camera_pose,0. if inward else 1.,1. if inward else 0.,.68 if inward else .46)
	moving.tween_callback(func(): animating = false)

func stop_flight():
	if moving:
		moving.kill()
	animating = false

func open_view(detail=false):
	if not w.mounted[w.CASE]:
		return
	if w.mode=="test":
		if w.testing:
			return
		w.blend_view()
	var switching = active
	var previous_size = w.camera.size
	var previous_pose = w.camera.transform
	leave()
	front = detail
	w.mode = "inspect"
	active = true
	orbit = false
	yaw = 0.
	pitch = 1.5 if front else 1.34
	zoom = 28. if front else 490.
	w.arrange()
	w.new_layer()
	board = w.layer
	board.draw.connect(draw_guides)
	w.panel(818,0,462,720,w.SHELL)
	w.txt(847,26,245,50,"Внутри корпуса",25,Color.WHITE,true)
	w.btn(1116,22,137,"К столу",w.desk)
	w.txt(848,85,402,34,"JFP1   /   Передняя панель" if front else w.product_name(w.CASE),17,w.PALE)
	w.btn(846,125,197,"Плата и кулер" if w.mounted[0] else "Выбрать плату",work_on_board)
	w.btn(1054,125,198,"Проверить ПК" if w.mounted[3] else "Выбрать БП",test_or_shop)
	count = w.txt(848,201,223,36,"",17,w.GOLD,true)
	if w.mounted[0]:
		w.btn(1068,188,185,"К питанию" if front else "Кнопки JFP1",open_view.bind(not front))
	message = w.txt(848,546,402,98 if front else 150,"",18 if w.options.large else 16,w.PALE)
	message.visible = not w.projects.exam()
	message.add_theme_constant_override("line_spacing",0)
	w.panel(848,529,401,1,Color("414b47"))
	w.panel(0,665,818,55,Color("121414fa"))
	w.txt(16,681,148,36,"ПКМ / Зум / F",14,w.PALE)
	if w.mounted[0]:
		w.btn(154,670,166,"Охлаждение",w.cooling.open)
	w.btn(330,670,142,"Периферия",w.rear.open,true)
	if w.mounted[0]:
		w.btn(482,670,154,"Память",w.modules.open.bind(w.RAM))
		w.btn(646,670,154,"SSD M.2",w.modules.open.bind(w.SSD))
	if (front or w.mounted[3]) and w.mounted[0]:
		for i in page():
			if i==4 and not available(4):
				continue
			if i==3 and available(4):
				continue
			var y = 244+(i-5 if front else mini(i,3))*68
			var row = w.btn(847,y,405,PLUGS[i],take.bind(i))
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.focus_mode = Control.FOCUS_NONE
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.add_theme_constant_override("h_separation",4)
			row.size.y = 54
			row.set_meta("cable",i)
			var status = w.txt(1109,y+15,126,34,"",15,Color("74eabb"),true)
			status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status.set_meta("state",i)
		message.text = "Перетащи кабель к разъёму или выбери их по очереди. Нажми на подключённый кабель, чтобы снять его."
		if front:
			message.text = "Подключи кнопки и индикаторы корпуса. Цифры обозначают пары контактов."
			w.btn(846,645,405,"Развернуть штекер   (R)",rotate_plug)
	else:
		w.txt(848,252,396,204,"Установи плату и блок питания. После этого здесь появятся кабели из комплекта БП.",19,w.PALE)
		message.text = "Осмотри корпус правой кнопкой мыши. Вернись к столу, чтобы распаковать и установить детали."
	refresh()
	if not switching:
		fly(true)
	else:
		camera_pose(1.)
		if not w.options.reduced:
			animating = true
			moving = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			moving.tween_property(w.camera,"transform",w.camera.transform,.62).from(previous_pose)
			moving.tween_property(w.camera,"size",w.camera.size,.62).from(previous_size)
			moving.chain().tween_callback(func(): animating = false)
			moving.chain().tween_callback(board.queue_redraw)

func page():
	return range(5,9) if front else range(5)

func rotate_plug():
	if selection not in [6,8]:
		message.text = "Выбери один из индикаторов LED. У кнопок SW полярность не важна."
		return
	reverse = not reverse
	end_piece(selection).rotation.y = PI if reverse else 0.
	message.text = "Плюс справа." if reverse else "Плюс слева."
	refresh()

func cancel():
	source = -1
	selection = -1
	sync()
	refresh()
	message.text = "Кабель отложен."

func work_on_board():
	if w.mounted[0]:
		w.open_part(0)
	else:
		w.desk()
		w.show_product(0)

func test_or_shop():
	w.desk()
	if w.mounted[3]:
		w.diagnostics()
	else:
		w.show_product(3)

func leave():
	stop_flight()
	active = false
	selection = -1
	source = -1
	orbit = false
	sync()

func refresh():
	var required = 4 if w.mounted[w.GPU] else 3
	count.text = "Питание    %d / %d" % [connected.slice(0,5).count(true),required]
	if front:
		count.text = "Панель    %d / 4" % connected.slice(5).count(true)
	for child in board.get_children():
		if child.has_meta("state"):
			var i = child.get_meta("state")
			child.text = "Подключён" if connected[i] else ("В руке" if selection==i else "Взять")
		if child.has_meta("cable"):
			var i = child.get_meta("cable")
			if i in [6,8]:
				var inverted = reverse if selection==i else flipped[0 if i==6 else 1]
				child.text = PLUGS[i]+("     −   +" if inverted else "     +   −")
			child.modulate = Color("74eabb") if connected[i] else Color.WHITE
	board.queue_redraw()

func pin(i):
	return w.camera.unproject_position(target(i))

func anchor(i):
	return (pin(i)+OFFSETS[i]).clamp(Vector2(67,28),Vector2(748,632))

func draw_guides():
	if not active or (not front and not w.mounted[3]) or not w.mounted[0]:
		return
	for i in page():
		if not available(i) or (not w.speak and selection<0):
			continue
		var p = pin(i)
		if not Rect2(0,0,818,663).has_point(p):
			continue
		var a = anchor(i)
		var color = Color("74eabb") if connected[i] else (w.GOLD if selection==i and w.speak else Color.WHITE)
		board.draw_line(p,a,color,1.7,true)
		board.draw_circle(p,8,color,false,2,true)
		board.draw_rect(Rect2(a-Vector2(55,14),Vector2(110,28)),Color("121414fa"))
		board.draw_string(ThemeDB.fallback_font,a+Vector2(-54,5),PORTS[i],HORIZONTAL_ALIGNMENT_CENTER,108,15,color)

func _process(_dt):
	if active and animating and is_instance_valid(board):
		board.queue_redraw()

func port_at(point):
	var best = -1
	var distance = 27.
	for i in page():
		if available(i):
			if Rect2(0,0,818,663).has_point(pin(i)) and Rect2(anchor(i)-Vector2(55,14),Vector2(110,28)).has_point(point):
				return i
			var d = point.distance_to(pin(i))
			if d<distance:
				best = i
				distance = d
	return best

func take(i):
	reverse = false
	selection = -1
	sync()
	if connected[i]:
		connected[i] = false
		if i in [6,8]:
			flipped[0 if i==6 else 1] = false
		sync()
		w.save_game()
		message.text = "Кабель снят. Можно подключить его снова."
	else:
		selection = i
		message.text = ["Широкий разъём питает плату. Ищи его справа от слотов памяти.","Обе половины 4 + 4 идут в основной разъём питания процессора.","Дополнительное питание процессора. Разъём справа от CPU_PWR1.","Кабель 6 + 2 нужен видеокарте. В разъём CPU его вставлять нельзя.","Совмести защёлку с выступом на видеокарте. Вставь до упора.","Кнопка запуска идёт на 6 и 8. Полярность не важна.","Индикатор питания. Плюс на 2, минус на 4.","Кнопка перезагрузки идёт на 5 и 7.","Индикатор накопителя. Плюс на 1, минус на 3."][i] if w.speak else "Выбери разъём на плате или видеокарте."
	refresh()

func place_end(point):
	var end = end_piece(selection)
	var ray = w.camera.project_ray_origin(point)
	end.position = Plane(Vector3.UP,60. if front else 260.).intersects_ray(ray,w.camera.project_ray_normal(point))
	end.visible = true

func connect_at(point):
	var i = selection
	var port = port_at(point)
	if i<0:
		return
	selection = -1
	if port!=i:
		sync()
		message.text = "Не попал в разъём. Попробуй ещё раз."
		if port>=0:
			message.text = "Сверь номер пары контактов с назначением штекера на схеме JFP1." if front else "Этот штекер не подходит. Проверь число контактов и форму ключей."
			if (i==3 and port in [1,2]) or (i==1 and port==3):
				message.text = "У PCIe 6 + 2 и CPU 4 + 4 разная разводка. Не дави на штекер. Для процессора нужен кабель CPU."
			elif i==4 and port in [1,2]:
				message.text = "Здесь 16 контактов. Этот кабель нужен видеокарте. Для процессора выбери CPU 4 + 4."
		refresh()
		return
	connected[i] = true
	if i in [6,8]:
		flipped[0 if i==6 else 1] = reverse
	var end = end_piece(i)
	end.visible = true
	end.position = target(i)+Vector3.UP*(6. if front else 26.)
	if w.options.reduced:
		sync()
	else:
		lead_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		lead_tween.tween_property(end,"position",target(i),.26)
		lead_tween.tween_callback(run_piece(i).show)
	w.options.click()
	w.save_game()
	message.text = (PLUGS[i]+" подключён.") if front else ("Штекер встал в "+PORTS[i]+".")
	if reverse and i in [6,8]:
		message.text = "Индикатор не загорится. Сними его штекер, выбери снова и проверь полярность."
	elif not front and not connected[5] and connected[0] and connected[1]:
		message.text += " Подключи кнопку запуска в разделе JFP1."
	elif fault()=="":
		message.text += " Можно проверить питание на стенде."
	refresh()

func handle(e):
	if front and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_R:
		rotate_plug()
	if e is InputEventKey and e.pressed and e.keycode==KEY_F:
		yaw = 0.
		pitch = 1.5 if front else 1.34
		zoom = 28. if front else 490.
		camera_pose(1.)
		board.queue_redraw()
	if e is InputEventMouseMotion:
		if orbit and not animating:
			yaw = clampf(yaw-e.relative.x*.006*w.options.SPEEDS[w.options.speed],-1.1,1.1)
			pitch = clampf(pitch+e.relative.y*.005*w.bench.sensitivity,1.35 if front else .55,1.55)
			camera_pose(1.)
			board.queue_redraw()
		if selection>=0:
			if e.position.x<818:
				place_end(e.position)
			else:
				end_piece(selection).hide()
	if not e is InputEventMouseButton:
		return
	var point = e.position
	if e.button_index==MOUSE_BUTTON_RIGHT:
		orbit = e.pressed and point.x<818 and selection<0
	if e.pressed and point.x<818 and not animating and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),21. if front else 350.,48. if front else 630.)
		camera_pose(1.)
		board.queue_redraw()
	if e.button_index!=MOUSE_BUTTON_LEFT or not w.mounted[0] or (not front and not w.mounted[3]):
		return
	if e.pressed:
		if point.x<818 and point.y>=665:
			return
		for child in board.get_children():
			if child.has_meta("cable") and child.get_rect().has_point(point):
				source = child.get_meta("cable")
				take(source)
				return
		if point.x<818 and selection>=0:
			connect_at(point)
		elif not front and not animating and point.distance_to(w.camera.unproject_position(w.mount_point(0)))<62:
			work_on_board()
	elif source>=0:
		if point.x<818 and selection>=0:
			connect_at(point)
		source = -1
