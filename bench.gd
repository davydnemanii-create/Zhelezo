extends Node3D

signal changed
signal leave
signal ask
signal liquid_mount
var liquid := false
var socket := "AM5"
var cpu_socket := "AM5"
var bracket_ok := true
var amd_mesh
var intel_mesh
var stocked := [true,true,true]
var prepared := 0
var hints := true
var exam := false
var ask_button: Button
var paused := false
var missing := -1
var skip_confirm := false
var hints_button: Button
var note: Label

const LESSON = "res://lesson.ru.json"
const TOWER = ["Tower", "West", "East"]
const HANDLE = Vector3(34, 0, -55)
const FRAME_EDGE = Vector3(0, 0, 51)
const TARGETS = [Vector2.ZERO, Vector2(-10,-10), Vector2(10,-10), Vector2(10,10), Vector2(-10,10)]
const DROP = Vector3(0, 7.62, 0)
const HEADER = Vector3(45, 7, -68)
const MINT = Color("19d398")
const IVORY = Color("f5f7f6")
const MUTED = Color("c1ccc7")
const PANEL = Color("111414")
const DIM = Color("343c39")

@onready var cam: Camera3D = $Camera
@onready var hud: CanvasLayer = $HUD
var parts := {}
var homes := {}
var lesson: Dictionary
var step := 0
var heading: Label
var copy: Label
var tip: Label
var phase: Label
var feedback: Label
var action: Button
var erase: Button
var focus_button: Button
var overlay := Control.new()
var focus := Vector3.ZERO
var yaw := 0.0
var pitch := 1.0
var distance := 180.0
var drag := ""
var offset := Vector2.ZERO
var snapped := false
var turns := 1
var screw_turns := [0,0]
var last := -1
var holding := -1
var elapsed := 0.0
var dots: Array[Dictionary] = []
var print_mesh := MeshInstance3D.new()
var blocked := false
var hover := -1
var pointer := Vector2.ZERO
var err_time := 0.0
var orbiting := false
var moving_view := false

func _ready():
	lesson = JSON.parse_string(FileAccess.get_file_as_string(LESSON))
	for child in $Kit.get_children():
		parts[child.name] = child
		homes[child.name] = child.global_position
		for i in child.mesh.get_surface_count():
			var base = child.mesh.surface_get_material(i)
			if base.resource_name in ["Stamped steel","Tin","Heat spreader","Anodised"]:
				var metal := ShaderMaterial.new()
				metal.shader = preload("res://metal.gdshader")
				metal.set_shader_parameter("finish",base.albedo_color)
				metal.set_shader_parameter("polish",base.metallic)
				metal.set_shader_parameter("rough",base.roughness)
				child.set_surface_override_material(i,metal)
	parts.AirRotor.reparent(parts.Fan,false)
	parts.erase("AirRotor")
	amd_mesh = parts.CPU.mesh
	intel_mesh = parts.IntelChip.mesh
	parts.IntelChip.hide()
	parts.erase("IntelChip")
	print_mesh.mesh = PlaneMesh.new()
	print_mesh.mesh.size = Vector2(56,56)
	print_mesh.position = DROP + Vector3.UP*.09
	print_mesh.material_override = ShaderMaterial.new()
	print_mesh.material_override.shader = preload("res://paste.gdshader")
	add_child(print_mesh)
	setup_lighting()
	setup_hud()
	enter(0)

func setup_lighting():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("242b32")
	env.sky = Sky.new()
	var studio := ShaderMaterial.new()
	studio.shader = preload("res://studio.gdshader")
	env.sky.sky_material = studio
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.57
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = .49
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH,false,.5,2,500,850)
	env.ssao_enabled = true
	env.ssao_radius = 4.5
	env.ssao_intensity = 3.0
	env.ssao_power = 1.7
	env.ssao_light_affect = .68
	cam.environment = env
	for dir in [Vector3(-1,2,1), Vector3(1,0.8,-1.7), Vector3(0,-1,0.2)]:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.look_at(-dir)
		light.light_energy = 1.55 if dir.x < 0 else 0.62
		light.light_color = Color("f5f7f6") if dir.x < 0 else Color("e1efff")
		light.shadow_enabled = dir.x < 0
		light.directional_shadow_max_distance = 670
		light.shadow_bias = 0.028
		light.light_angular_distance = 1.3

func label_at(x,y,w,h,value,sz,color=IVORY,bold=false) -> Label:
	var l := Label.new()
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.7
		l.add_theme_font_override("font",font)
	hud.add_child(l)
	return l

func button_at(x,y,w,value,callback,accent=false) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,42)
	b.text = value
	b.pivot_offset = b.size*.5
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_constant_override("h_separation",9)
	b.add_theme_font_size_override("font_size",15)
	if value=="К столу":
		b.icon = preload("res://icons/back.svg")
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		var style := StyleBoxFlat.new()
		var pressed = state in ["pressed","hover_pressed"]
		style.bg_color = MINT if accent else Color("212624")
		style.border_color = Color("4ae7af") if accent else Color("414b47")
		style.set_border_width_all(1)
		style.set_corner_radius_all(7)
		style.content_margin_left = 13
		style.content_margin_right = 13
		style.shadow_color = Color(0,0,0,.23)
		style.shadow_size = 1
		style.shadow_offset = Vector2(0,2)
		if state=="hover":
			style.bg_color = Color("43efb4") if accent else Color("254435")
			style.border_color = Color("e8fff5") if accent else Color("4ae7af")
		if pressed:
			style.bg_color = style.bg_color.darkened(.15)
			style.shadow_size = 0
		if state=="focus":
			style.draw_center = false
			style.shadow_size = 0
			style.border_color = Color("e8fff5")
			style.set_border_width_all(2)
		b.add_theme_stylebox_override(state,style)
		var prefix = "" if state=="normal" else state+"_"
		b.add_theme_color_override("font_"+prefix+"color",PANEL if accent else IVORY)
		b.add_theme_color_override("icon_"+state+"_color",PANEL if accent else Color("4ae7af"))
	b.button_down.connect(func(): b.scale = Vector2(.975,.96))
	b.button_up.connect(func():
		b.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(b,"scale",Vector2.ONE,.13)
	)
	b.pressed.connect(callback)
	hud.add_child(b)
	return b

func setup_hud():
	hud.add_child(overlay)
	overlay.size = Vector2(1280,720)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(draw_overlay)
	label_at(969,30,157,36,"Винтик",21,IVORY,true)
	phase = label_at(921,105,245,30,"",17,MINT,true)
	heading = label_at(921,166,337,76,"",27,IVORY,true)
	copy = label_at(921,248,327,145,"",19)
	feedback = label_at(921,402,327,76,"",17,MINT)
	action = button_at(921,481,327,"",act,true)
	erase = button_at(921,532,327,"Очистить крышку",clear_paste)
	note = label_at(921,594,327,23,"При настоящей сборке",16,IVORY,true)
	tip = label_at(921,622,327,94,"",15,MUTED)
	label_at(24,674,510,30,"ПКМ   Обзор      Колесо   Масштаб      СКМ   Сдвиг",16,MUTED)
	focus_button = button_at(742,663,124,"К детали",reset_camera)
	button_at(1114,24,134,"К столу",func(): leave.emit())
	hints_button = button_at(1101,96,147,"Скрыть советы",toggle_hints)
	ask_button = button_at(544,663,184,"Спросить Винтика",ask.emit)

func toggle_hints():
	hints = not hints
	refresh_hints()
	changed.emit()

func refresh_hints():
	hints_button.disabled = exam
	ask_button.disabled = exam
	feedback.visible = not exam
	hints_button.text = "Скрыть советы" if hints else "Подсказать"
	if missing<0:
		heading.text = lesson.steps[step][0] if hints or step>=13 else lesson.parts[1 if step<6 else 2]
	copy.visible = hints or (missing>=0 and not exam)
	tip.visible = hints
	note.visible = hints
	overlay.queue_redraw()

func draw_overlay():
	overlay.draw_rect(Rect2(889,0,391,720),PANEL)
	overlay.draw_rect(Rect2(0,648,889,72),PANEL)
	overlay.draw_texture_rect_region(preload("res://logo.png"),Rect2(917,24,44,44),Rect2(208,208,608,608))
	overlay.draw_rect(Rect2(889,0,2,720),DIM)
	overlay.draw_line(Vector2(921,583),Vector2(1248,583),DIM)
	if blocked or orbiting or moving_view or missing>=0:
		return
	var marks = targets()
	for i in marks.size():
		if not hints and hover!=i and drag=="" and holding!=i:
			continue
		var p := cam.unproject_position(marks[i])
		if not Rect2(16,16,855,615).has_point(p) or cam.is_position_behind(marks[i]):
			continue
		var col := MINT
		var radius := 15.0
		if step == 6:
			radius = cam.unproject_position(marks[i]+cam.global_basis.x*(1.95 if i==0 else 1.15)).distance_to(p)
			if matched(i):
				continue
		elif drag != "":
			if i == 0:
				continue
			radius = 26
		elif i>0 and step != 10:
			col = IVORY
		elif step==10 and screw_turns[i]==2:
			continue
		overlay.draw_circle(p,radius,Color(0,0,0,.65),false,4,true)
		overlay.draw_circle(p,radius,col,false,2,true)
		if step!=6:
			overlay.draw_circle(p,3,col,true,-1,true)
		if holding==i and step==10:
			overlay.draw_arc(p,21,-PI/2,-PI/2+TAU*elapsed/.58,48,MINT,4,true)
		if hover==i and step!=6 and drag=="" and holding<0:
			var info: String = target_name(i)
			var w := ThemeDB.fallback_font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+24
			var pos := Vector2(clampf(p.x-w/2,6,880-w),maxf(p.y-62,4))
			overlay.draw_rect(Rect2(pos,Vector2(w,33)),PANEL)
			overlay.draw_string(ThemeDB.fallback_font,pos+Vector2(12,22),info,HORIZONTAL_ALIGNMENT_LEFT,-1,16,IVORY)

var cpu_label := "Ryzen 5 7600X"

func target_name(i):
	match step:
		0,4: return "Рычаг сокета"
		1,3: return "Прижимная рамка"
		2: return cpu_label if i==0 else "Сокет "+socket
		5: return "Защитная крышка"
		7: return "Скоба вентилятора"
		8: return "Защита подошвы"
		9: return "Радиатор" if i==0 else "Процессор"
		10: return "Винт крепления"
		11: return "Вентилятор" if i==0 else "Место установки"
		12: return "CPU_FAN1"
	return ""

func targets() -> Array:
	match step:
		0,4: return [parts.Lever.global_position + parts.Lever.global_basis.orthonormalized()*HANDLE]
		1,3: return [parts.Frame.global_position + parts.Frame.global_basis.orthonormalized()*FRAME_EDGE]
		2: return [parts.CPU.global_position+Vector3(-15,6,0),Vector3.ZERO]
		5: return [parts.Cover.global_position+Vector3(0,3,28)]
		6:
			var pts = []
			for p in TARGETS:
				pts.append(DROP+Vector3(p.x,0,p.y))
			return pts
		7: return [Vector3(12,100,65)]
		8: return [Vector3(0,6,25)]
		9: return [parts.Tower.global_position+Vector3(0,106,0),DROP]
		10: return [Vector3(-41.5,30,0),Vector3(41.5,30,0)]
		11: return [parts.Fan.global_position+Vector3(46,100,0),Vector3(23,100,0)]
		12: return [HEADER]
	return []

var reduced := false
var sensitivity := 1.
var approach_tween: Tween

func approach(start):
	if approach_tween:
		approach_tween.kill()
	if reduced:
		position_camera(1.)
		return
	var target_step = step
	var from_pitch = 1.34
	var move = func(t):
		if step!=target_step or paused:
			approach_tween.kill()
			return
		view_focus = start.lerp(focus,t)
		view_distance = lerpf(740.,distance,t)
		view_pitch = lerpf(from_pitch,pitch,t)
		view_yaw = lerp_angle(0.,yaw,t)
		position_camera(0.)
	move.call(0.)
	approach_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	approach_tween.tween_method(move,0.,1.,.66)

var view_yaw := 0.
var view_pitch := 1.
var view_distance := 180.
var view_focus := Vector3.ZERO
var turning: Tween

func reset_camera():
	orbiting = false
	moving_view = false
	yaw = .32
	focus = Vector3(0,6,0)
	pitch = 1.04
	distance = 174
	match step:
		1,3,4:
			distance = 182
			focus.y = 20
			yaw = -.34
		2:
			distance = 197
			pitch = 1.27
			yaw = 0
			focus = Vector3(-32,12,0)
		6,14:
			distance = 79
			pitch = 1.55
			yaw = 0
		7,8:
			focus = Vector3(0,85,0)
			distance = 315
			pitch = .21 if step==7 else -1.18
			yaw = 1.03 if step==7 else .32
		9,11:
			focus = Vector3(50,72,0)
			distance = 427
			pitch = .73
			yaw = .12 if step==9 else .52
		10:
			distance = 292
			pitch = 1.55
			yaw = 0
			focus.y = 40
		12:
			distance = 185
			focus = HEADER
			yaw = 2.25
			pitch = 1.14
		13:
			distance = 518
			focus = Vector3(0,61,16)
			yaw = .63
			pitch = .87
	if paused or cam.position==Vector3.ZERO:
		position_camera(1.)

func position_camera(weight):
	view_yaw = lerp_angle(view_yaw,yaw,weight)
	view_pitch = lerpf(view_pitch,pitch,weight)
	view_distance = lerpf(view_distance,distance,weight)
	view_focus = view_focus.lerp(focus,weight)
	var direction := Vector3(sin(view_yaw)*cos(view_pitch),sin(view_pitch),cos(view_yaw)*cos(view_pitch))
	cam.position = view_focus + direction*view_distance
	cam.look_at(view_focus)
	var scale_per_pixel := tan(deg_to_rad(cam.fov*.5))/360
	cam.rotate_object_local(Vector3.UP,-atan(195.5*scale_per_pixel))
	cam.rotate_object_local(Vector3.RIGHT,-atan(36*scale_per_pixel))
	overlay.queue_redraw()

func restart():
	if blocked:
		return
	turns = 1
	screw_turns = [0,0]
	last = -1
	clear_paste()
	enter(0)

func enter(index):
	if turning:
		turning.kill()
	if index==7:
		index += prepared
	step = index
	skip_confirm = false
	missing = 1 if step==2 and not stocked[1] else (2 if step==6 and not stocked[2] else -1)
	hover = -1
	drag = ""
	snapped = false
	holding = -1
	feedback.text = ""
	err_time = 0
	for key in parts:
		parts[key].global_position = homes[key]
		parts[key].rotation = Vector3.ZERO
		parts[key].visible = step not in [7,8]
	parts.CPU.visible = step>=2 and step not in [7,8] and stocked[1]
	parts.Cover.visible = step<=5
	parts.Lever.rotation.x = 1.42 if step in [1,2,3,4] else 0.0
	parts.Frame.rotation.x = -1.78 if step in [2,3] else 0.0
	parts.Cover.rotation.x = parts.Frame.rotation.x
	if step == 2:
		parts.CPU.global_position = Vector3(-72,28,0)
		parts.CPU.rotation.y = turns*PI/2
	if step == 5:
		parts.Cover.global_position.y += 12
	parts.Shield.visible = step in [7,8]
	for key in TOWER:
		parts[key].visible = step>=7 and step<=13
		if step == 9:
			parts[key].global_position += Vector3(105,24,0)
	parts.Fan.visible = step in [7,11,12,13]
	if step == 11:
		parts.Fan.global_position.x += 101
	parts.Cable.visible = step==13
	if step == 10:
		for key in ["West","East"]:
			parts[key].global_position.y += 4
	print_mesh.visible = step==14
	for dot in dots:
		dot.obj.visible = step in [6,9]
	var content = lesson.steps[step]
	heading.text = content[0]
	copy.text = content[1]
	tip.text = content[2]
	phase.text = ["Процессор","Термопаста","Охлаждение","Проверка"][0 if step<6 else (1 if step==6 else (2 if step<13 else 3))]
	action.visible = step in [2,6,13,14]
	action.text = {2:"Повернуть на 90°   (R)",6:"Перейти к кулеру",13:"Снять и изучить отпечаток",14:"Очистить и повторить"}.get(step,"")
	erase.visible = step==6
	if step==6 and liquid:
		action.text = "К монтажу СЖО"
	if step==2 and stocked[1] and cpu_socket!=socket:
		copy.text = "Сокет платы — "+socket+". На процессоре маркировка "+cpu_socket+". Сверь крепление перед установкой."
	if missing>=0:
		heading.text = "Сокет открыт" if missing==1 else "Процессор на месте"
		copy.text = "Теперь понадобится процессор. Я подожду здесь, пока ты за ним сходишь." if missing==1 else "Паста идёт в комплекте с кулером. Забери его со стола, когда будешь готов."
		action.visible = true
		action.text = "Вернуться к столу"
		erase.hide()
	refresh_hints()
	reset_camera()
	update_feedback()
	changed.emit()

func update_feedback():
	if missing>=0:
		feedback.text = ""
		return
	match step:
		2:
			feedback.text = "Метки совпадают по направлению" if turns==0 else "Поверни чип на нужный угол"
		6:
			var good = 0
			for i in 5:
				good += int(matched(i))
			feedback.text = "По схеме   %d из 5" % good
			if dots.size():
				feedback.text += "       Капля   %.1f мм" % dots.back().diameter
		10:
			feedback.text = "Слева   %d / 2          Справа   %d / 2" % screw_turns
		14:
			var good = 0
			for i in 5:
				good += int(matched(i))
			feedback.text = "Все пять капель по схеме" if good==5 and dots.size()==5 else "По схеме %d из 5. Сравни размер и положение капель." % good
		_:
			feedback.text = ""

func warn(message):
	feedback.text = message
	err_time = 3.1

func act():
	if blocked:
		return
	if missing>=0:
		leave.emit()
		return
	match step:
		2:
			turns = (turns+1)%4
			if turning:
				turning.kill()
			turning = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			var angle = parts.CPU.rotation.y
			turning.tween_property(parts.CPU,"rotation:y",angle+fposmod(turns*PI/2-angle,TAU),.21)
			update_feedback()
			changed.emit()
		6:
			if dots.is_empty() and not skip_confirm:
				skip_confirm = true
				action.text = "В симуляции без пасты"
				warn("Без пасты процессор может перегреться. Повторное нажатие продолжит опыт.")
			else:
				if liquid:
					liquid_mount.emit()
				elif not bracket_ok:
					warn("У кулера нет крепления LGA1700. Верни его в магазине и выбери совместимый.")
				else:
					enter(7)
		13:
			imprint()
			enter(14)
		14:
			clear_paste()
			screw_turns = [0,0]
			last = -1
			enter(6)

func clear_paste():
	holding = -1
	for dot in dots:
		dot.obj.queue_free()
	dots.clear()
	if step==6:
		skip_confirm = false
		action.text = "Перейти к кулеру"
	update_feedback()
	changed.emit()

func matched(i):
	for dot in dots:
		if dot.pos.distance_to(TARGETS[i]) < 2.3 and absf(dot.diameter-(3.5 if i==0 else 2.0))<=.54:
			return true
	return false

func add_dot(point,diameter=.8):
	skip_confirm = false
	action.text = "Перейти к кулеру"
	if dots.size()>=24:
		warn("Слишком много пасты. Очисти крышку и попробуй ещё раз.")
		return
	var obj := MeshInstance3D.new()
	obj.mesh = SphereMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("70767d")
	material.roughness = .32
	obj.material_override = material
	add_child(obj)
	obj.position = DROP+Vector3(point.x,0,point.y)
	obj.scale = Vector3(1,.54,1)*diameter
	dots.append({"obj":obj,"pos":point,"diameter":diameter})
	holding = dots.size()-1
	elapsed = 0
	update_feedback()

func imprint():
	var beads := PackedVector3Array()
	beads.resize(24)
	for i in dots.size():
		var dot = dots[i]
		beads[i] = Vector3(dot.pos.x,dot.pos.y,dot.diameter)
	print_mesh.material_override.set_shader_parameter("beads",beads)
	print_mesh.material_override.set_shader_parameter("count",dots.size())

func plane_point(p,height):
	var hit = Plane(Vector3.UP,height).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	return Vector2(hit.x,hit.z) if hit!=null else Vector2.INF

func closest(p):
	var marks := targets()
	var best := -1
	var nearest := 30.0
	for i in marks.size():
		var d := cam.unproject_position(marks[i]).distance_to(p)
		if d<nearest:
			best = i
			nearest = d
	return best

func start_drag(p):
	drag = {2:"CPU",9:"Tower",11:"Fan"}[step]
	var anchor: Vector3 = targets()[0]
	offset = Vector2(anchor.x,anchor.z) - plane_point(p,anchor.y)
	if not offset.is_finite() or absf(pitch)<.15:
		drag = ""
		warn("Для установки посмотри сверху. Нажми F, чтобы вернуть камеру.")

func move_part(p):
	var anchor: Vector3 = targets()[0]
	var dest = plane_point(p,anchor.y)+offset
	if not dest.is_finite():
		return
	var delta = Vector3(dest.x-anchor.x,0,dest.y-anchor.z)
	var base: Vector3 = parts[drag].global_position
	var to_mount = Vector3(-base.x,0,-base.z)
	snapped = p.distance_to(cam.unproject_position(targets()[1])) < 42 or delta.distance_to(to_mount) < (10 if step==2 else 24)
	if snapped:
		delta = to_mount
	feedback.text = "Отпусти, чтобы установить" if snapped else "Совмести деталь с белой меткой"
	if step==2 and turns!=0:
		feedback.text = "Треугольники с разных сторон. Поверни чип клавишей R."
	for key in (TOWER if step==9 else [drag]):
		parts[key].global_position += delta

func end_drag():
	if step==2 and cpu_socket!=socket:
		enter(2)
		warn("Чип %s не войдёт в %s. Верни процессор через магазин." % [cpu_socket,socket])
	elif step==2 and turns != 0:
		enter(step)
		warn("Треугольники с разных сторон. Не дави на чип, поверни его клавишей R.")
	elif not snapped:
		enter(step)
		warn("Деталь не попала в крепление. Совмести её центр с местом установки.")
	else:
		drag = ""
		blocked = true
		var tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for key in (TOWER if step==9 else ["CPU" if step==2 else "Fan"]):
			tween.tween_property(parts[key],"global_position",homes[key],.43)
		await tween.finished
		blocked = false
		enter(step+1)

func click_part(p):
	if missing>=0:
		warn("Вернись к столу за деталью.")
		return
	var hit = closest(p)
	if step==6:
		var pos = plane_point(p,DROP.y)
		if absf(pos.x)<=13.6 and absf(pos.y)<=13.6 and pitch>0:
			add_dot(pos)
		else:
			warn("Наноси пасту только на металлическую крышку процессора.")
		return
	if step in [2,9,11]:
		var center = cam.unproject_position(targets()[0])
		if step==2 and hit==1:
			warn("Не касайся контактов сокета. Их легко погнуть. Возьми чип за край.")
		elif hit==0 or center.distance_to(p)<80 or (step==2 and cam.unproject_position(parts.CPU.global_position).distance_to(p)<95):
			start_drag(p)
		else:
			warn("Возьми деталь за зелёную метку и перетащи к месту установки.")
		return
	if hit<0:
		if step<13:
			warn("Нажми на отмеченный участок. Клавиша F вернёт удобный ракурс.")
		return
	if step==10:
		if last==hit or screw_turns[hit]>=2:
			warn("Теперь другой винт. Равномерный прижим помогает избежать перекоса.")
			return
		holding = hit
		elapsed = 0
		err_time = 0
		update_feedback()
		return
	blocked = true
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match step:
		0,4:
			t.tween_property(parts.Lever,"rotation:x",1.42 if step==0 else 0.0,.52)
			if step==4:
				t.tween_property(parts.Cover,"global_position:y",17.0,.18)
		1,3:
			t.set_parallel()
			for key in ["Frame","Cover"]:
				t.tween_property(parts[key],"rotation:x",-1.78 if step==1 else 0.0,.54)
		5: t.tween_property(parts.Cover,"global_position:y",95.0,.36)
		7: t.tween_property(parts.Fan,"global_position:x",110.0,.46)
		8: t.tween_property(parts.Shield,"global_position:y",-65.0,.42)
		12:
			parts.Cable.visible = true
			parts.Cable.global_position.y = 16
			t.tween_property(parts.Cable,"global_position:y",0.0,.38)
	await t.finished
	blocked = false
	enter(step+1)

func _process(dt):
	if not paused and drag=="" and holding<0 and (not approach_tween or not approach_tween.is_running()):
		position_camera(1. if reduced else 1.-exp(-dt*(22. if orbiting or moving_view else 10.)))
	if err_time>0:
		err_time -= dt
		if err_time<=0:
			update_feedback()
	if holding<0:
		return
	elapsed += dt
	if step==6:
		var dot = dots[holding]
		dot.diameter = minf(.8+elapsed*2.2,6.5)
		dot.obj.scale = Vector3(1,.54,1)*dot.diameter
		update_feedback()
	elif step==10:
		var screw = parts.West if holding==0 else parts.East
		var progress = minf(1,elapsed/.58)
		screw.rotation.y = -TAU*progress
		screw.global_position.y = 24-2*(screw_turns[holding]+progress)
		if progress>=1:
			screw_turns[holding]+=1
			last = holding
			holding = -1
			update_feedback()
			if screw_turns==[2,2]:
				enter(11)
			else:
				changed.emit()
	overlay.queue_redraw()

func release_hold():
	if holding>=0 and step==6:
		changed.emit()
	if holding>=0 and step==10:
		var screw = parts.West if holding==0 else parts.East
		screw.rotation.y = 0
		screw.global_position.y = 24-2*screw_turns[holding]
	holding = -1
	overlay.queue_redraw()

func _input(event):
	if blocked or paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_R and step==2 and missing<0:
			act()
		if event.keycode==KEY_F and drag=="":
			reset_camera()
		if event.keycode==KEY_ESCAPE and drag!="":
			enter(step)
	if event is InputEventMouseMotion:
		pointer = event.position
		if drag!="":
			move_part(pointer)
		elif orbiting:
			yaw -= event.relative.x*.009*sensitivity
			pitch = clampf(pitch+event.relative.y*.009*sensitivity,-1.56,1.56)
		elif moving_view:
			focus += (cam.basis.y*event.relative.y-cam.basis.x*event.relative.x)*distance*.001
		hover = closest(pointer)
		overlay.queue_redraw()
	if event is InputEventMouseButton:
		var p = event.position
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT:
				release_hold()
				if drag!="":
					end_drag()
			if event.button_index==MOUSE_BUTTON_RIGHT:
				orbiting = false
			if event.button_index==MOUSE_BUTTON_MIDDLE:
				moving_view = false
			overlay.queue_redraw()
			return
		if p.x>=889 or p.y>=648 or drag!="" or holding>=0:
			return
		match event.button_index:
			MOUSE_BUTTON_LEFT: click_part(p)
			MOUSE_BUTTON_RIGHT: orbiting = true
			MOUSE_BUTTON_MIDDLE: moving_view = true
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				distance = clampf(distance*(.88 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.14),48,830)
