extends RefCounted

# Horizontal dimensions match tools/room.py (mm). Inflate obstacles by the player's radius.
const TABLE = Rect2(-1070,-830,2140,1660)
const LEFT = Rect2(-2620,-1450,1410,985)
const RIGHT = Rect2(1210,-1450,1410,985)
const SEAT = Vector2(1240,690)
const DESK = 0
const STORE = 1
const BOXES = 2
const PROJECTS = 3
const VENT = 4
const CASE = 5
var w
var pos = Vector2(0,1700)
var yaw = 0.
var pitch = -.41
var velocity = Vector2.ZERO
var holding = -1
var cursor = 0
var cargo
var hint
var info
var plate
var previous_mouse
var travel = 0.

func _init(game):
	w = game

func setup():
	var shell = w.set3d.WalkShell
	shell.hide()
	w.letter(shell,"BIOSed    /    AIR",Vector3(.92,.56,2.045),93,Color.WHITE,0)
	plate = shell.get_child(-1)
	plate.rotation.y = PI
	w.letter(shell,"",Vector3(.92,.405,2.045),83,w.GOLD)
	plate = shell.get_child(-1)
	plate.rotation.y = PI
	for s in [-1,1]:
		w.letter(shell,"СБОРКИ" if s<0 else "ПОСЫЛКИ",Vector3(1.91*s,1.004,-.59),78,Color.WHITE)
		var light = OmniLight3D.new()
		shell.add_child(light)
		light.position = Vector3(1.35*s,1.52,.48)
		light.omni_range = 3250
		light.light_energy = .69
		light.light_color = Color("fff3dd") if s<0 else Color("e0fff4")

func enter():
	if w.dragging>=0:
		return
	w.blend_view()
	w.mode = "walk"
	w.set3d.Studio.show()
	w.set3d.WalkShell.show()
	w.camera.set_perspective(67.,10.,10000.)
	previous_mouse = Input.mouse_mode
	if not OS.get_cmdline_user_args().has("--test-workshop"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	velocity = Vector2.ZERO
	cursor = 0
	w.new_layer()
	place_orders()
	w.terminal.update_screen(Vector2(-1,-1))
	w.panel(0,664,1280,56,w.SHELL)
	w.txt(26,679,1230,38,"WASD   Ходьба       Shift   Быстрее       Мышь   Обзор       E   Действие       Tab   Общий вид       Esc   К столу",16,w.PALE,true)
	w.panel(636,359,9,3,Color.WHITE)
	w.panel(639,356,3,9,Color.WHITE)
	info = w.txt(26,18,870,50,"",16,Color.WHITE,true)
	hint = w.txt(122,577,1036,64,"",21,Color.WHITE,true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for label in [info,hint]:
		label.add_theme_constant_override("outline_size",8)
		label.add_theme_color_override("font_outline_color",Color("111414"))
	set_pose()
	update_hud()

func leave():
	Input.mouse_mode = previous_mouse
	drop()
	w.camera.set_orthogonal(w.DESK_VIEW,.05,4000.)
	w.set3d.WalkShell.hide()

func place_orders():
	var orders = deliveries()
	for slot in orders.size():
		var id = orders[slot]
		w.stop_motion(id)
		var package = w.pack[id]
		package.visible = id!=holding
		package.scale = Vector3.ONE*2.07
		package.position = Vector3(1.91+[0.,-.342,.342][slot%3],.536-.563*(slot/3),-.81)

func drop():
	if holding>=0:
		cargo.free()
		holding = -1
		place_orders()

func free_at(p):
	return not (TABLE.has_point(p) or LEFT.has_point(p) or RIGHT.has_point(p) or p.distance_to(SEAT)<440.)

func move(delta):
	# Sweep in small steps, sliding along walls even after a slow frame.
	var steps = maxi(1,ceili(delta.length()/65.))
	for i in steps:
		var next = (pos+delta/steps).clamp(Vector2(-2220,-845),Vector2(2220,1820))
		if free_at(Vector2(next.x,pos.y)):
			pos.x = next.x
		if free_at(Vector2(pos.x,next.y)):
			pos.y = next.y

func set_pose():
	var sway = 0. if w.options.reduced else sin(travel*.012)*minf(1.,velocity.length()/1200.)*7.
	w.camera.position = Vector3(pos.x,835+sway,pos.y)
	w.camera.rotation = Vector3(pitch,yaw,0.)

func update(dt):
	var direction = Vector2(
		int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	var speed = 920. if holding>=0 else (2280. if Input.is_key_pressed(KEY_SHIFT) else 1350.)
	dt = minf(dt,.1)
	velocity = velocity.move_toward(direction.normalized().rotated(-yaw)*speed,dt*9700)
	var before = pos
	move(velocity*dt)
	travel += pos.distance_to(before)
	set_pose()
	update_hud()

func deliveries():
	var result = []
	for i in w.placed.size():
		if w.placed[i]==w.TRAY:
			result.append(i)
	return result

func target():
	var eye = w.camera.position
	var dir = -w.camera.basis.z
	var best = -1
	var reach = 1850.
	# Closest intersection wins, so a shelf cannot be reached through the bench.
	var zones = [
		AABB(Vector3(-910,-740,-670),Vector3(1820,850,1340)),
		AABB(Vector3(-650,0,-490),Vector3(560,450,400)),
		AABB(Vector3(1310,-680,-1390),Vector3(1190,2280,805)),
		AABB(Vector3(-2500,-680,-1390),Vector3(1190,2280,805)),
		AABB(Vector3(85,150,1995),Vector3(1680,1130,138)),
		AABB(Vector3(-555,0,-10),Vector3(423,256,444))]
	for i in zones.size():
		if i==CASE and not w.mounted[w.CASE]:
			continue
		var hit = zones[i].intersects_ray(eye,dir)
		if hit!=null and eye.distance_to(hit)<reach:
			best = i
			reach = eye.distance_to(hit)
	return best

func update_hud():
	var packages = deliveries()
	var pick = target()
	if pick==STORE:
		w.terminal.update_screen(Vector2(640,360))
	elif w.terminal.hovered!=-1:
		w.terminal.update_screen(Vector2(-1,-1))
	var ventilation = "ВКЛ" if w.thermal.vent else "ВЫКЛ"
	plate.text = "%s     %.1f °C"%[ventilation,w.thermal.room]
	info.text = "В руках   /   "+w.product_name(holding)+"     ·     Q   Вернуть" if holding>=0 else "Посылки   %d     /     Воздух   %.1f °C     /     Вытяжка   %s"%[packages.size(),w.thermal.room,ventilation]
	hint.text = ""
	if holding>=0:
		hint.text = "E    Положить на стол" if pick in [DESK,STORE,CASE] else "Поднеси посылку к столу и посмотри на коврик"
	elif pick==BOXES:
		if packages.is_empty():
			hint.text = "Заказы в пути" if w.SHIPPING in w.placed else "На выдаче пусто"
		else:
			cursor = posmod(cursor,packages.size())
			hint.text = "E    Взять   /   "+w.product_name(packages[cursor])+("     ·     Колесо   Выбор" if packages.size()>1 else "")
	elif pick>=0:
		hint.text = "E    "+["Сесть за стол","Открыть магазин" if w.terminal.powered else "Включить монитор","","Сборки и заказы","Выключить вытяжку" if w.thermal.vent else "Включить вытяжку","Открыть корпус"][pick]

func interact():
	var pick = target()
	if holding>=0:
		if pick in [DESK,STORE,CASE]:
			var i = holding
			w.desk()
			w.place(i,w.spots[i],true)
		return
	match pick:
		BOXES:
			var orders = deliveries()
			if orders.is_empty():
				return
			holding = orders[posmod(cursor,orders.size())]
			cargo = w.pack[holding].duplicate(0)
			w.camera.add_child(cargo)
			cargo.scale = Vector3.ONE*1750
			cargo.position = Vector3(175,-259,-403)
			cargo.rotation = Vector3(.18,-.27,0)
			w.pack[holding].hide()
		VENT:
			w.thermal.vent = not w.thermal.vent
			w.save_game()
		DESK: w.desk()
		STORE:
			if w.terminal.powered:
				w.station(2)
			else:
				w.terminal.powered = true
				w.terminal.update_screen(Vector2(-1,-1))
		PROJECTS: w.station(0)
		CASE: w.station(3)

func handle(e):
	if e is InputEventMouseMotion:
		yaw = wrapf(yaw-e.screen_relative.x*.0024*w.bench.sensitivity,-PI,PI)
		pitch = clampf(pitch-e.screen_relative.y*.0024*w.bench.sensitivity,-1.48,1.37)
		set_pose()
	elif e is InputEventMouseButton and e.pressed:
		w.get_viewport().set_input_as_handled()
		match e.button_index:
			MOUSE_BUTTON_LEFT: interact()
			MOUSE_BUTTON_WHEEL_DOWN: cursor += 1
			MOUSE_BUTTON_WHEEL_UP: cursor -= 1
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_TAB,KEY_ESCAPE]:
			w.get_viewport().set_input_as_handled()
		if e.keycode==KEY_ESCAPE:
			w.desk()
		elif e.keycode==KEY_TAB:
			w.desk()
			w.studio()
		elif e.physical_keycode==KEY_E or e.keycode==KEY_E:
			interact()
		elif e.physical_keycode==KEY_Q or e.keycode==KEY_Q:
			drop()
