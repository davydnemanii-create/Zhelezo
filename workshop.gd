extends Node3D

var save_path = "user://workshop-v1.json"
const Catalog = preload("res://catalog.gd")
const TITLE = ["Материнская плата", "Процессор", "Кулер", "Блок питания", "Корпус", "Видеокарта", "Оперативная память", "SSD M.2"]
const IDS = ["board","cpu","cooler","psu","case","gpu","ram","ssd"]
const CASE = 4
const GPU = 5
const RAM = 6
const SSD = 7
const MONITOR = 8
const ROBOT = 9
const TRAY_AREA = 10
const BOX_SCALE = [.45,1.,.79,.72,.29,.36,.88,1.]
const BUDGET = 5000
const CASE_CENTER = Vector2(-344,211)
const SCALE = .91
const DESK_VIEW = 800.
const FREE_LEFT = -130.
const TOOLBAR_Y = 636
var choices := [0,0,0,0,0,0,0,0]
var viewing := 0
var walk = preload("res://walk.gd").new(self)
var thermal = preload("res://thermal.gd").new(self)
var cooling = preload("res://cooling.gd").new(self)
var models = preload("res://catalog_view.gd").new(self)
var mounted := [false,false,false,false,false,false,false,false]
var enclosure := Node3D.new()
var travel := {}
var spin := Vector2.ZERO
var watts := 300
var load_w := 500
var testing := false
var last_fault := ""
var pulse: ColorRect
var bar: ColorRect
var report: Label
var power_led: Label
var disk_led: Label
var test_clock := 0.0
var test_fault := ""
const CONTENTS = [["PCB","Socket","Frame","Cover","Lever","Bars"],["CPU"],["Tower","West","East","Shield","Fan","Cable"]]
const MAT = Rect2(-552,-118,1104,538)
const SHELL = Color("111414")
const GOLD = Color("19d398")
const PALE = Color("c1ccc7")
enum { SHOP, SHIPPING, TRAY, BOX, OPEN, LOOSE }
const STATE = ["В магазине","В пути","В лотке","В коробке","В упаковке","На столе"]

@onready var bench = $Bench
@onready var room = $Room
@onready var camera = $Room/Camera
@onready var furniture = $Room/Furniture
var set3d := {}
@onready var ui = $Interface
var placed := [SHOP,SHOP,SHOP,SHOP,SHOP,SHOP,SHOP,SHOP]
var arrival := [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
const DEFAULT_SPOTS = [Vector2(34,59),Vector2(60,297),Vector2(407,53),Vector2(418,286),CASE_CENTER,Vector2(228,168),Vector2(211,-30),Vector2(211,330)]
var spots := DEFAULT_SPOTS.duplicate()
var pack := []
var objects := []
var stock := []
var progress := 0
var prep := 0
var working := false
var cooler_only := false
var mode := "desk"
var product := 0
var layer: Control
var caption: Label
var drop_guide: Panel
var drop_style := StyleBoxFlat.new()
var bubble: Label
var dragging := -1
var origin := Vector2.ZERO
var drag_offset := Vector2.ZERO
var tick := 0.0
var message := ""
var until := 0.0
var speak := true
var preview: Node3D
var swatches := Node3D.new()
var transition := CanvasLayer.new()
const Vintik = preload("res://vintik.gd")
var options = preload("res://options.gd").new()
var inside = preload("res://case_view.gd").new()
var projects = preload("res://projects.gd").new()
var rear = preload("res://rear.gd").new()
var modules = preload("res://modules.gd").new()
var monitor_move: Tween
var terminal = preload("res://desk_monitor.gd").new()
var save_enabled := true
var previous_mode := ""
var answer: Label
var beacon: Label
var pointed := -1
var question: LineEdit
var picked := -1


func _ready():
	var key := InputEventKey.new()
	key.keycode = KEY_F11
	if not InputMap.action_has_event("ui_toggle_fullscreen",key):
		InputMap.action_add_event("ui_toggle_fullscreen",key)
	save_enabled = not OS.get_cmdline_user_args().has("--test-workshop")
	add_child(modules)
	modules.setup(self)
	setup_room()
	add_child(projects)
	projects.setup(self)
	add_child(options)
	options.setup(self)
	room.add_child(inside)
	inside.setup(self)
	room.add_child(rear)
	rear.setup(self)
	restore()
	bench.changed.connect(sync_bench)
	bench.leave.connect(back)
	bench.liquid_mount.connect(cooling.open)
	bench.ask.connect(chat)
	desk()

func setup_room():
	for child in furniture.get_children():
		set3d[child.name] = child
	camera.position = Vector3(0,1260,1000)
	camera.look_at(Vector3.ZERO)
	camera.environment = bench.cam.environment.duplicate()
	camera.environment.tonemap_exposure = .52
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH,false,.5,2,2100,2600)
	for dir in [Vector3(-.64,1,.2),Vector3(.4,.7,-1)]:
		var lamp := DirectionalLight3D.new()
		room.add_child(lamp)
		lamp.look_at(-dir)
		lamp.shadow_enabled = dir.x<0
		lamp.directional_shadow_max_distance = 2400
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		lamp.light_angular_distance = 3
		lamp.light_energy = 1.5 if dir.x<0 else .53
		lamp.light_color = Color("ffe8c6") if dir.x<0 else Color("cceaff")
	walk.setup()
	set3d.Studio.hide()
	letter(set3d.Studio,"BIOSed",Vector3(.17,.92,-1.315),285,Color.WHITE)
	var emblem = Sprite3D.new()
	emblem.texture = preload("res://logo.png")
	emblem.region_enabled = true
	emblem.region_rect = Rect2(208,208,608,608)
	emblem.pixel_size = .00057
	emblem.position = Vector3(-.59,.92,-1.312)
	set3d.Studio.add_child(emblem)
	for obj in [set3d.Desk,set3d.Eyes,set3d.Studio,set3d.WalkShell]:
		for i in obj.mesh.get_surface_count():
			var base = obj.mesh.surface_get_material(i)
			if base.resource_name=="Oiled oak":
				var shader := ShaderMaterial.new()
				shader.shader = preload("res://oak.gdshader")
				obj.set_surface_override_material(i,shader)
			elif base.resource_name=="LED":
				var mat = base.duplicate()
				mat.emission_enabled = true
				mat.emission = Color("4ae7af")
				obj.set_surface_override_material(i,mat)
	furniture.add_child(terminal)
	terminal.setup(self)
	set3d.Vintik.position = Vector3(-.171,.05,-.205)
	set3d.Vintik.rotation.x = -.58
	set3d.Eyes.reparent(set3d.Vintik,false)
	for lid in [set3d.LeftLid,set3d.RightLid,set3d.Seal]:
		lid.reparent(set3d.Parcel,false)
	set3d.Parcel.hide()
	var kit = preload("res://hardware.glb").instantiate()
	bench.add_child(enclosure)
	room.add_child(swatches)
	transition.layer = 8
	add_child(transition)
	for i in TITLE.size():
		var parcel = set3d.Parcel.duplicate()
		furniture.add_child(parcel)
		letter(parcel,IDS[i].to_upper(),Vector3(.0,.037,.075),23,Color("392215"))
		letter(parcel.get_node("Seal"),["MB","CPU","FAN","PSU","CASE","GPU","RAM","SSD"][i],Vector3(.038,.079,.006),15,Color("392215"),-PI/2)
		pack.append(parcel)
		var item := Node3D.new()
		room.add_child(item)
		if i==3:
			var power = set3d.PSU.duplicate()
			item.add_child(power)
			set3d.PSU.hide()
			# The outward face when the AC inlet points to the rear.
			letter(item,"",Vector3(-.0755,.045,0),18,GOLD)
			var label = item.get_child(1)
			label.name = "Rating"
			label.basis = Basis(Vector3.FORWARD,Vector3.DOWN,Vector3.LEFT)
			label.hide()
		for key in (CONTENTS[i] if i<3 else []):
			var copy = bench.parts[key].duplicate()
			item.add_child(copy)
			copy.position = bench.homes[key]/1000.0
			copy.rotation = Vector3.ZERO
			copy.show()
		if i in [CASE,GPU]:
			for v in Catalog.count(i):
				var option = Node3D.new()
				item.add_child(option)
				var keys = ["Chassis%d"%v,"Rails%d"%v,"Exhaust%d"%v,"Base%d"%v] if i==CASE else ["Card%d"%v]
				if i==CASE:
					keys.append("RearRotor%d"%v)
					for j in [2,0,3,0][v]:
						keys.append("IntakeRotor%d_%d"%[v,j])
				else:
					for j in int(Catalog.entry(GPU,v).fans):
						keys.append("GpuRotor%d_%d"%[v,j])
				for key in keys:
					var piece = kit.get_node(key).duplicate()
					option.add_child(piece)
					if i==CASE:
						piece.position -= socket_offset(v)/1000.
						piece.visible = not key.begins_with("Base")
		if i in [RAM,SSD]:
			modules.make_product(i,item)
		item.scale = Vector3.ONE*1000
		if i==2:
			cooling.attach(item)
		objects.append(item)
		var model = item.duplicate(0)
		room.add_child(model)
		model.hide()
		stock.append(model)
	kit.free()
	modules.attach()

func letter(parent,value,where,size,tint,angle=0.0):
	var l := Label3D.new()
	parent.add_child(l)
	l.font_size = size*2
	l.pixel_size = .0005
	l.outline_size = 0
	l.modulate = tint
	l.text = value
	l.position = where
	l.rotation.x = angle
	l.double_sided = false

func marking(part,value,point,mm,color):
	var label = part.get_node_or_null("Marking")
	if not label:
		letter(part,"",point,24,color,-PI/2)
		label = part.get_child(-1)
		label.name = "Marking"
		label.pixel_size = mm*.001/48.
	label.text = value
	label.modulate = color

func cpu_stamp(part,spec):
	var chip = bench.intel_mesh if spec.has("socket") else bench.amd_mesh
	if part.mesh!=chip:
		part.mesh = chip
	marking(part,spec.short.get_slice(" ",1 if spec.has("socket") else 2),Vector3(.001,.0076,.006),2.45,Color("313336"))

func supply_style(part,spec):
	part.scale.z = spec.depth/140.
	marking(part,"%d W"%spec.watts,Vector3(0,.094,0),6.8,Color("96eff1") if spec.depth==150 else GOLD)

func socket_offset(v):
	return [Vector3(63.5,0,78.5),Vector3(70,0,103.5)][int(Catalog.entry(CASE,v).layout)]

func installed(i):
	return mounted[i] or (i==1 and progress>=3) or (i==2 and (progress in [10,11,12,13] or cooling.state.site>0))

func entry(i):
	return Catalog.entry(i,choices[i])

func price(i):
	return entry(i).price

func product_name(i):
	return entry(i).name

func radeon_card():
	return mounted[GPU] and entry(GPU).get("radeon",false)

func intel():
	return entry(0).has("socket")

func gpu_limit():
	return entry(CASE).limit-(53 if cooling.state.site==1 else 0)

func fits(v):
	return Catalog.entry(GPU,v).length<=gpu_limit()

func board_style(board,spec):
	marking(board,spec.short,Vector3(-.026,.0002,.054),3.8,Color("dadddf"))

func balance():
	var amount = int(projects.assignment().budget)
	for i in TITLE.size():
		if placed[i]!=SHOP:
			amount -= price(i)
	return amount

func sync_bench():
	if not working:
		return
	enclosure.visible = bench.step not in [7,8]
	if enclosure.visible:
		update_enclosure()
	if bench.step in [7,8]:
		prep = bench.step-7
		if not cooler_only:
			progress = 6
	elif bench.step==9:
		prep = 2
		if cooler_only:
			back()
			say("Радиатор готов. Можешь заняться платой или процессором.")
			return
		progress = 9
	else:
		progress = bench.step
	speak = bench.hints
	save_game()

func slot_path(slot):
	return save_path if slot==0 else save_path.get_basename()+"-slot-%d.json"%slot

func save_game(slot=0):
	if not save_enabled:
		return false
	var dots := []
	for d in bench.dots:
		dots.append([d.pos.x,d.pos.y,d.diameter])
	var coords := []
	for pos in spots:
		coords.append([pos.x,pos.y])
	var data = {"choices":choices,"mounted":mounted,"watts":watts,"items":placed,"spots":coords,"eta":arrival,"progress":progress,"prep":prep,"hints":speak,
		"turns":bench.turns,"screws":bench.screw_turns,"last":bench.last,"paste":dots}
	data.saved = Time.get_datetime_string_from_system(false,true).left(16)
	data.balance = balance()
	data.modules = modules.snapshot()
	data.cooling = cooling.state
	data.thermal = thermal.snapshot()
	data.rear = rear.snapshot()
	data.project = projects.snapshot()
	data.power = inside.connected
	data.polarity = inside.flipped
	var path = slot_path(slot)
	var temp = path+".tmp"
	var f = FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var written = f.get_error()==OK
	f.close()
	return written and DirAccess.rename_absolute(temp,path)==OK

func read_save(slot):
	var path = slot_path(slot)
	if not save_enabled or not FileAccess.file_exists(path):
		return {}
	var f = FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>16384:
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if not data is Dictionary:
		return {}
	for key in ["items","spots","eta","screws","paste"]:
		if not data.get(key) is Array:
			return {}
	var count = data.items.size()
	if (slot>0 and count==4) or count not in [4,6,TITLE.size()] or data.spots.size()!=count or data.eta.size()!=count or data.screws.size()!=2:
		return {}
	var numbers = data.items+data.eta+data.screws
	for key in ["turns","last","progress","prep"]:
		numbers.append(data.get(key))
	for pair in data.spots:
		if not pair is Array or pair.size()!=2:
			return {}
		numbers.append_array(pair)
	for dot in data.paste:
		if not dot is Array or dot.size()!=3:
			return {}
		numbers.append_array(dot)
	for value in numbers:
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value):
			return {}
	if data.has("thermal") and not thermal.valid(data.thermal):
		return {}
	if data.has("project") and not projects.valid(data.project):
		return {}
	if slot>=projects.SHELF and (not data.has("project") or int(data.project.active)!=slot-projects.SHELF):
		return {}
	if data.has("rear") and not rear.valid_save(data.rear):
		return {}
	if count==TITLE.size() and not modules.valid_save(data.get("modules")):
		return {}
	if count>=6:
		for key in ["choices","mounted"]:
			if not data.get(key) is Array or data[key].size()!=count:
				return {}
		for n in count:
			if typeof(data.choices[n]) not in [TYPE_INT,TYPE_FLOAT] or data.choices[n]<0 or data.choices[n]>=Catalog.count(n) or data.choices[n]!=int(data.choices[n]) or not data.mounted[n] is bool:
				return {}
		if not cooling.valid(data):
			return {}
	return data

func restore(slot=0):
	var data = read_save(slot)
	if data.is_empty():
		return false
	clear_work()
	thermal.restore(data.get("thermal",thermal.DEFAULT))
	var count = data.items.size()
	for i in count:
		placed[i] = clampi(int(data.items[i]),SHOP,LOOSE)
		spots[i] = Vector2(data.spots[i][0],data.spots[i][1]).clamp(MAT.position,MAT.end)
		arrival[i] = float(data.eta[i])
	watts = 650 if data.get("watts")==650 else 300
	choices[3] = int(watts==650)
	if count>=6:
		cooling.reset(data.get("cooling",cooling.EMPTY))
		for i in count:
			choices[i] = int(data.choices[i])
		watts = int(entry(3).watts)
		for i in [0,3,CASE,GPU]:
			mounted[i] = placed[i]==LOOSE and data.mounted[i]
		mounted[CASE] = placed[CASE]==LOOSE
		mounted[0] = mounted[0] and mounted[CASE]
		mounted[3] = mounted[3] and mounted[CASE]
		mounted[GPU] = mounted[GPU] and mounted[0] and fits(choices[GPU])
	else:
		# Keep purchases and socket progress from the original four-item save.
		for i in count:
			if placed[i]>=BOX:
				# Separate the old positions so they cannot block one another.
				spots[i] = [Vector2(34,29),Vector2(25,270),Vector2(238,22),Vector2(244,249)][i]
	modules.restore(data.modules if count==TITLE.size() else {})
	rear.restore(data.get("rear",{}))
	inside.restore(data.get("power",[]),data.get("polarity",[]))
	progress = clampi(int(data.get("progress",0)),0,14)
	prep = clampi(int(data.get("prep",0)),0,2)
	bench.prepared = prep
	speak = bool(data.get("hints",true))
	projects.restore(data.get("project",{}))
	bench.turns = int(data.get("turns",1))%4
	bench.last = clampi(int(data.get("last",-1)),-1,1)
	for i in 2:
		bench.screw_turns[i] = clampi(int(data.screws[i]),0,2)
	for d in data.paste.slice(0,24):
		if absf(d[0])<=13.6 and absf(d[1])<=13.6:
			bench.add_dot(Vector2(d[0],d[1]),clampf(d[2],.8,6.5))
			bench.release_hold()
	if progress==14:
		bench.imprint()
	return true

func blend_view():
	if options.reduced or DisplayServer.get_name()=="headless" or Engine.get_frames_drawn()<2:
		return
	var frame = get_viewport().get_texture().get_image()
	if not frame or frame.is_empty():
		return
	var cover = TextureRect.new()
	cover.texture = ImageTexture.create_from_image(frame)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.size = Vector2(1280,720)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition.add_child(cover)
	var fade = cover.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(cover,"modulate:a",0.,.24)
	fade.tween_callback(cover.queue_free)

func toggle_fullscreen():
	var window = get_window()
	window.mode = Window.MODE_WINDOWED if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN

var studio_flight: Tween

func brand(x,y):
	var mark = TextureRect.new()
	var atlas = AtlasTexture.new()
	atlas.atlas = preload("res://logo.png")
	atlas.region = Rect2(208,208,608,608)
	mark.texture = atlas
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.position = Vector2(x,y)
	mark.size = Vector2(38,38)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(mark)
	txt(x+49,y+1,122,39,"BIOSed",24,Color.WHITE,true)

func studio_pose(amount):
	var aim = Vector3(0,0,45).lerp(Vector3(0,292,-190),amount)
	var offset = Vector3(0,1260,1000).lerp(Vector3(0,2270,5330),amount)
	camera.size = lerpf(DESK_VIEW,3110.,amount)
	camera.position = aim+offset
	camera.look_at(aim)

func studio():
	if dragging>=0:
		return
	mode = "studio"
	set3d.Studio.show()
	camera.far = 10000
	new_layer()
	panel(0,0,1280,65,SHELL)
	brand(24,14)
	txt(207,20,370,40,"Мастерская",19,PALE,true)
	btn(841,12,236,"Свободный обзор",func():
		desk()
		walk.enter(),true)
	btn(1097,12,155,"К столу",desk)
	btn(110,307,210,"Сборки и заказы",station.bind(0))
	btn(967,307,222,"Забрать посылку",station.bind(1))
	btn(419,311,157,"Магазин",station.bind(2))
	btn(709,311,155,"За стол",desk,true)
	btn(510,620,260,"Открыть корпус" if mounted[CASE] else "Выбрать корпус",station.bind(3))
	if options.reduced:
		studio_pose(1.)
	else:
		studio_flight = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		studio_flight.tween_method(studio_pose,0.,1.,.69)

func station(index):
	desk()
	match index:
		0: projects.show_list()
		1: collect()
		2: approach_monitor()
		3:
			if mounted[CASE]:
				inside.open_view()
			else:
				show_product(CASE)

func desk():
	if mode=="walk":
		walk.leave()
		blend_view()
	if studio_flight:
		studio_flight.kill()
	if mode in ["studio","cooling","test"]:
		blend_view()
	camera.far = 4000
	set3d.Studio.hide()
	cooling.wires.show()
	if mode in ["rear","boot"]:
		rear.leave()
		blend_view()
	if mode=="modules":
		modules.leave()
		blend_view()
	var retreat = mode=="inspect" and not inside.animating
	terminal.turning = false
	if monitor_move:
		monitor_move.kill()
	inside.leave()
	if mode in ["bench","shop","compare","models"]:
		blend_view()
	swatches.hide()
	testing = false
	mode = "desk"
	working = false
	cooler_only = false
	bench.hide()
	bench.hud.hide()
	bench.paused = true
	room.show()
	inside.show()
	inside.camera_pose(0.)
	if retreat:
		inside.fly(false)
	camera.make_current()
	furniture.show()
	for item in stock:
		item.hide()
	arrange()
	new_layer()
	panel(0,TOOLBAR_Y,1280,84,Color("101212"))
	panel(0,TOOLBAR_Y,1280,2,Color("343c39"))
	txt(24,650,110,22,"БАЛАНС",13,PALE,true)
	txt(23,671,110,38,"$%d" % balance(),23,GOLD,true)
	btn(135,657,146,"Магазин",approach_monitor,true).icon = preload("res://icons/shop.svg")
	btn(293,657,156,"Посылки  %d" % placed.count(TRAY),collect).icon = preload("res://icons/parcel.svg")
	panel(468,655,1,46,Color("343c39"))
	panel(560,0,720,56,SHELL)
	brand(580,9)
	btn(855,7,151,"Комната",walk.enter)
	btn(1017,7,247,"Сборки и заказы",projects.show_list)
	var ask = btn(488,657,124,"Винтик",chat)
	ask.disabled = projects.exam()
	ask.icon = preload("res://icons/bot.svg")
	ask.tooltip_text = "Задать вопрос Винтику"
	bubble = txt(628,640,337,79,"",17 if options.large else 15,PALE)
	bubble.add_theme_constant_override("line_spacing",0)
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn(976,657,153,"Сохранения",saves).icon = preload("res://icons/save.svg")
	var gear = btn(1138,657,54,"",options.open)
	gear.icon = preload("res://icons/gear.svg")
	gear.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gear.tooltip_text = "Настройки   /   Esc"
	var expand = btn(1201,657,56,"",toggle_fullscreen)
	expand.icon = preload("res://icons/expand.svg")
	expand.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand.tooltip_text = "Полный экран  ·  F11"
	drop_guide = Panel.new()
	drop_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop_style.set_border_width_all(2)
	drop_style.set_corner_radius_all(9)
	drop_guide.add_theme_stylebox_override("panel",drop_style)
	drop_guide.hide()
	layer.add_child(drop_guide)
	caption = txt(0,0,300,34,"",15,Color.WHITE,true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	var tip = StyleBoxFlat.new()
	tip.bg_color = Color("121414fa")
	tip.set_corner_radius_all(9)
	tip.set_border_width_all(1)
	tip.border_color = Color("547578")
	tip.content_margin_left = 13
	tip.content_margin_right = 13
	caption.add_theme_stylebox_override("normal",tip)
	beacon = txt(0,0,290,34,"",16,GOLD,true)
	beacon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	beacon.add_theme_constant_override("outline_size",7)
	beacon.add_theme_color_override("font_outline_color",Color("101212"))
	beacon.hide()
	refresh_message()

func stop_motion(i):
	if travel.has(i):
		travel[i].kill()
		travel.erase(i)

func glide(i,obj,start,turn,scale_from):
	stop_motion(i)
	if options.reduced:
		return
	var t = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel[i] = t
	var finish = obj.global_position
	var lift = minf(115.,start.distance_to(finish)*.3)
	if mounted[i]:
		lift = maxf(lift,80.)
	var move = func(u):
		obj.global_position = start.lerp(finish,u)+Vector3.UP*lift*sin(PI*u)
	t.tween_method(move,0.,1.,.54)
	t.tween_property(obj,"rotation",obj.rotation,.4).from(turn)
	t.tween_property(obj,"scale",obj.scale,.4).from(scale_from)

func mount_point(i):
	var socket = Vector3(CASE_CENTER.x,41,CASE_CENTER.y)-socket_offset(choices[CASE])*SCALE
	match i:
		CASE: return Vector3(CASE_CENTER.x,41,CASE_CENTER.y)
		3: return socket+Vector3(-53,75,164+entry(CASE).layout*50)*SCALE
		GPU: return socket+Vector3(-124+entry(GPU).length*.5,entry(GPU).height*.5,91)*SCALE
	return socket

func simulated_load():
	# Teaching load, not a wattmeter reading. Same model in the OS and on the test stand.
	return 145+int(entry(1).get("turbo",entry(1).tdp))+(int(entry(GPU).draw) if mounted[GPU] else 0)

func cooler_style(tower,fan,spec):
	if tower.get_meta("style","")==spec.short:
		return
	tower.set_meta("style",spec.short)
	tower.scale = Vector3(1,spec.height/158.,spec.fan/120.)
	fan.scale = Vector3(1,spec.fan/120.,spec.fan/120.)
	var dark = spec.short.ends_with("black")
	for part in [tower,fan,fan.get_node("AirRotor") ]:
		for idx in part.mesh.get_surface_count():
			var mat = part.mesh.surface_get_material(idx)
			if not part.has_meta("original_%d"%idx):
				part.set_meta("original_%d"%idx,[part.get_surface_override_material(idx)])
			var custom = part.get_meta("original_%d"%idx)[0]
			if dark or (part!=tower and spec.short.ends_with("redux")):
				custom = mat.duplicate()
				custom.albedo_color = Color("454952" if dark else "93979d") if mat.resource_name!="Fan impeller" else Color("383c42")
			part.set_surface_override_material(idx,custom)

func arrange():
	bench.cpu_label = entry(1).short
	bench.lesson.parts[0] = product_name(0)
	bench.lesson.parts[1] = product_name(1)
	bench.lesson.parts[2] = product_name(2)
	bench.socket = Catalog.socket(entry(0))
	bench.cpu_socket = Catalog.socket(entry(1))
	bench.bracket_ok = not intel() or not entry(2).get("amd_only",false)
	bench.liquid = cooling.liquid()
	for part in [bench.parts.Socket,objects[0].get_node("Socket")]:
		part.scale = Vector3(.95,1,1.12) if intel() else Vector3.ONE
	for board in [bench.parts.PCB,objects[0].get_node("PCB")]:
		board_style(board,entry(0))
	if not cooling.liquid():
		cooler_style(bench.parts.Tower,bench.parts.Fan,entry(2))
	cooling.display(objects[2],entry(2))
	cooling.sync()
	supply_style(objects[3].get_child(0),entry(3))
	cpu_stamp(bench.parts.CPU,entry(1))
	cpu_stamp(objects[1].get_child(0),entry(1))
	for i in [RAM,SSD]:
		modules.finish_product(i,objects[i],entry(i))
	modules.finish_rig()
	inside.sync()
	modules.sync()
	for i in TITLE.size():
		stop_motion(i)
		var box = pack[i]
		box.scale = Vector3.ONE*(.74 if placed[i]==TRAY and i!=CASE else 1.)
		box.visible = placed[i] in [TRAY,BOX,OPEN]
		box.get_node("Seal").visible = placed[i]!=OPEN
		box.get_node("LeftLid").rotation.z = 2.36 if placed[i]==OPEN else 0.0
		box.get_node("RightLid").rotation.z = -box.get_node("LeftLid").rotation.z
		if placed[i]==TRAY and i!=CASE:
			box.global_position = Vector3([76,181,287,-30,0,393,498,604][i],15,-268)
		else:
			box.global_position = position_on_mat(i,true)
		var item = objects[i]
		item.visible = placed[i] in [LOOSE,OPEN] and not (i in [RAM,SSD] and mounted[i])
		if i in [CASE,GPU]:
			for v in item.get_child_count():
				item.get_child(v).visible = choices[i]==v
		item.scale = Vector3.ONE*1000
		item.rotation = Vector3(PI/2,0,0) if mounted[i] and i==GPU else Vector3.ZERO
		if i==3:
			item.get_node("Rating").visible = mounted[i]
			item.get_node("Rating").text = "%d Вт" % watts
			if mounted[i]:
				item.rotation = Basis(Vector3.DOWN,Vector3.BACK,Vector3.LEFT).get_euler()
		item.position = position_on_mat(0 if installed(i) else i,false)
		if mounted[i] or (mounted[0] and installed(i)):
			item.position = mount_point(i)
			item.scale *= SCALE
		elif placed[i]==OPEN:
			item.scale *= BOX_SCALE[i]
			item.position.y = 85
			if i==0:
				item.position.z -= 14
		if i==1 and not installed(i):
			item.position.y -= 3
		if i==2 and cooling.liquid():
			if cooling.state.site:
				item.position = mount_point(0)
				item.scale = Vector3.ONE*1000*SCALE
			else:
				item.scale *= .46
		elif i==2:
			if not installed(i):
				item.position.y -= 4
			item.get_node("Fan").visible = prep==0 or progress in [12,13]
			item.get_node("Shield").visible = prep<2
			item.get_node("Cable").visible = progress==13
	var board = objects[0]
	board.get_node("Lever").rotation.x = 1.42 if progress in [1,2,3,4] else 0.0
	board.get_node("Frame").rotation.x = -1.78 if progress in [2,3] else 0.0
	board.get_node("Cover").rotation.x = board.get_node("Frame").rotation.x
	board.get_node("Cover").visible = progress<6
	if progress==5:
		board.get_node("Cover").position.y = .017
	else:
		board.get_node("Cover").position.y = .005

func position_on_mat(i,boxed):
	var pos = CASE_CENTER if i==CASE else spots[i]
	return Vector3(pos.x,6.5 if boxed else 10.2,pos.y)

func update_enclosure():
	if enclosure.has_meta("step") and enclosure.get_meta("step")==bench.step:
		return
	enclosure.set_meta("step",bench.step)
	for node in enclosure.get_children():
		node.free()
	inside.mirror(enclosure)
	modules.mirror(enclosure)
	for i in [CASE,3,GPU]:
		if mounted[i]:
			var node = objects[i].duplicate()
			enclosure.add_child(node)
			node.scale = Vector3.ONE*1000
			node.position = (mount_point(i)-mount_point(0))/SCALE
			node.rotation = objects[i].rotation
			if i==CASE:
				var option = node.get_child(choices[i])
				# Cut away tall walls when the camera comes down to socket level.
				for mesh in option.get_children():
					mesh.transparency = .52 if bench.step in [9,11,12,13] else 0.
			if i==GPU:
				node.get_child(choices[i]).get_child(0).transparency = .82 if bench.step in [9,11,13] else 0.

func open_part(i):
	if placed[i]!=LOOSE:
		return
	if i in [RAM,SSD]:
		modules.open(i)
		return
	if i==CASE:
		if mounted[0]:
			open_part(0)
		else:
			show_product(0)
		return
	if i in [0,3,GPU] and not mounted[i]:
		mount(i)
		return
	if i==GPU:
		show_product(i)
		return
	if i==3:
		diagnostics()
		return
	if i in [0,2] and cooling.liquid() and progress in [9,13]:
		cooling.open()
		return
	if i==2 and cooling.liquid() and progress!=6:
		say("Сначала установи процессор. После нанесения пасты откроется монтаж СЖО.")
		return
	if i==2 and mounted[0] and not bench.bracket_ok:
		say("Это крепление не подходит для LGA1700. Верни кулер в магазине.")
		return
	if not mounted[0] and (i!=2 or prep==2):
		say("Сначала установи материнскую плату в корпус.")
		return
	if i==1 and not installed(1) and progress!=2:
		show_product(1)
		return
	if i==2 and not installed(2) and prep==2 and progress!=6 and progress!=9:
		show_product(2)
		return
	blend_view()
	inside.leave()
	working = true
	mode = "bench"
	cooler_only = i==2 and prep<2 and not cooling.liquid()
	bench.prepared = prep
	bench.hints = speak
	for j in 3:
		bench.stocked[j] = placed[j]==LOOSE
	bench.paused = false
	room.hide()
	layer.hide()
	bench.show()
	bench.hud.show()
	bench.cam.make_current()
	enclosure.set_meta("step",-1)
	bench.enter(7 if cooler_only else progress)
	bench.approach(bench.focus if cooler_only else socket_offset(choices[CASE])+Vector3.UP*35)

func back():
	if bench.blocked:
		return
	if working:
		bench.release_hold()
		bench.drag = ""
		save_game()
	desk()

func new_layer():
	if is_instance_valid(layer):
		layer.hide()
		layer.queue_free()
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(layer)
	if not options.reduced and mode in ["settings","saves","confirm","chat","test","inspect","shop","modules"]:
		var t = layer.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(layer,"modulate:a",1.,.21).from(0.)
		if mode!="inspect":
			t.tween_property(layer,"position:y",0.,.24).from(26. if mode=="settings" else 14.)

func panel(x,y,w,h,color):
	if color==SHELL and x>0 and y>0 and x+w<1280:
		var dialog = Panel.new()
		dialog.position = Vector2(x,y)
		dialog.size = Vector2(w,h)
		var frame = StyleBoxFlat.new()
		frame.bg_color = SHELL
		frame.border_color = Color("414b47")
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(12)
		frame.shadow_color = Color(0,0,0,.4)
		frame.shadow_size = 14
		frame.shadow_offset = Vector2(0,6)
		dialog.add_theme_stylebox_override("panel",frame)
		layer.add_child(dialog)
		return
	var bg := ColorRect.new()
	bg.position = Vector2(x,y)
	bg.size = Vector2(w,h)
	bg.color = color
	layer.add_child(bg)

func txt(x,y,w,h,value,sz=17,color=Color.WHITE,bold=false):
	var l = bench.label_at(x,y,w,h,value,sz,color,bold)
	l.reparent(layer,false)
	return l

func btn(x,y,w,value,cb,accent=false):
	var b = bench.button_at(x,y,w,value,cb,accent)
	if mode!="settings":
		b.button_down.connect(options.click)
	b.reparent(layer,false)
	return b

func saves(note=""):
	if dragging>=0:
		return
	mode = "saves"
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.61))
	panel(185,56,910,608,SHELL)
	brand(550,86)
	txt(224,86,315,46,"Сохранения",30,Color.WHITE,true)
	btn(752,84,167,"Новая сборка",confirm_slot.bind("new",0))
	btn(935,84,122,"К столу",desk)
	txt(226,145,832,40,"Текущая сборка сохраняется автоматически. Здесь можно оставить отдельные копии.",17,PALE)
	for slot in range(1,5):
		var data = read_save(slot)
		var exists = FileAccess.file_exists(slot_path(slot))
		var y = 199+(slot-1)*98
		panel(224,y,832,84,Color("212624"))
		txt(244,y+24,62,40,"%02d" % slot,24,GOLD,true)
		var title = "Файл повреждён" if exists else "Свободная ячейка"
		if not data.is_empty():
			title = "Без корпуса" if data.items[CASE]==SHOP else Catalog.entry(CASE,int(data.choices[CASE])).short
			title += "   /   $%s" % str(data.get("balance","?")).trim_suffix(".0")
			txt(309,y+45,385,31,"%s    ·    Куплено %d из %d" % [str(data.get("saved","")).left(16),data.items.size()-data.items.count(float(SHOP)),TITLE.size()],15,PALE)
		txt(309,y+(24 if data.is_empty() else 13),382,35,title,19,Color.WHITE,true)
		btn(701,y+21,160,"Записать" if exists else "Сохранить",confirm_slot.bind("save",slot) if exists else apply_slot.bind("save",slot),not exists)
		if not data.is_empty():
			btn(876,y+21,160,"Загрузить",confirm_slot.bind("load",slot),true)
	txt(226,604,820,42,note if note!="" else "Загрузка и новая сборка меняют только автосохранение.",16,GOLD)

func confirm_slot(action,slot):
	mode = "confirm"
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.65))
	panel(350,212,580,296,SHELL)
	var title = "Начать новую сборку?" if action=="new" else ("Загрузить ячейку %d?" if action=="load" else "Заменить ячейку %d?") % slot
	txt(388,248,512,52,title,25,Color.WHITE,true)
	var notice = "Текущая сборка в автосохранении будет заменена. Сохрани её в отдельной ячейке, если хочешь вернуться."
	if action=="save":
		notice = "Предыдущая копия в этой ячейке будет заменена текущей сборкой."
	txt(388,311,504,100,notice,18,PALE)
	btn(388,428,208,"Отмена",saves)
	btn(628,428,264,{"save":"Заменить","load":"Загрузить","new":"Начать"}[action],apply_slot.bind(action,slot),true)

func apply_slot(action,slot):
	if action=="save":
		saves("Сборка сохранена в ячейке %d." % slot if save_game(slot) else "Не удалось записать файл. Проверь свободное место.")
		return
	if not save_game(projects.SHELF+projects.active):
		saves("Не удалось сохранить текущий проект. Проверь свободное место.")
		return
	if action=="new":
		clear_work()
	elif not restore(slot):
		saves("Не удалось прочитать эту ячейку. Текущая сборка сохранена.")
		return
	var written = save_game()
	desk()
	if not written:
		say("Автосохранение не записано. Проверь свободное место.")
	elif action=="load":
		say("Загружена сборка из ячейки %d." % slot)

func clear_work():
	thermal.restore()
	cooling.reset()
	working = false
	inside.restore([])
	speak = true
	projects.set_active(0)
	arrival.fill(0.)
	spots = DEFAULT_SPOTS.duplicate()
	bench.prepared = 0
	bench.hints = true
	mounted.fill(false)
	choices.fill(0)
	testing = false
	placed.fill(SHOP)
	modules.restore({})
	rear.restore({})
	progress = 0
	prep = 0
	watts = 300
	last_fault = ""
	message = ""
	until = 0
	bench.stocked = [true,true,true]
	bench.restart()

func approach_monitor():
	if mode!="desk" or dragging>=0:
		return
	terminal.powered = true
	terminal.update_screen(Vector2(-1,-1))
	if options.reduced:
		storefront()
		return
	mode = "monitor"
	inside.stop_flight()
	layer.hide()
	monitor_move = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var view = terminal.face.global_basis.orthonormalized()
	monitor_move.tween_property(camera,"transform",Transform3D(view,terminal.face.global_position+view.z*1200.),.52)
	monitor_move.tween_property(camera,"size",183.,.52)
	monitor_move.chain().tween_callback(storefront)

func storefront():
	var idx = CASE if placed[CASE]==SHOP else placed.find(SHOP)
	show_product(maxi(idx,0))

func pair_start(i):
	return mini(viewing-viewing%2,Catalog.count(i)-2)

func show_options(i):
	for node in swatches.get_children():
		node.free()
	swatches.visible = i in [CASE,GPU]
	if not swatches.visible:
		return
	for k in 2:
		var small = stock[i].get_child(pair_start(i)+k).duplicate()
		swatches.add_child(small)
		small.show()
		small.rotation = Vector3(.38,.05,0)
		if i==CASE:
			small.basis = Basis(Vector3.RIGHT,-.64)*Basis(Vector3.UP,-.71)*Basis(Vector3.RIGHT,PI/2)
		small.scale = Vector3.ONE*(168. if i==CASE else 610.)
		small.position = Vector3(-471+300*k,0,273 if i==CASE else 286)
		if i==CASE:
			small.get_node("Base%d"%(pair_start(i)+k)).show()

func show_product(i,v=-1):
	if mode not in ["shop","models","compare"]:
		blend_view()
	if product!=i or mode not in ["shop","models","compare"]:
		models.query = ""
		models.order = 0
		models.affordable = false
		models.fits_case = false
	product = i
	viewing = choices[i] if v<0 else v
	mode = "shop"
	inside.stop_flight()
	inside.camera_pose(0.)
	camera.size = 720
	camera.position = Vector3(0,1260,1000)
	new_layer()
	furniture.hide()
	cooling.wires.hide()
	inside.hide()
	for obj in objects:
		obj.hide()
	for j in TITLE.size():
		stock[j].visible = i==j
	preview = stock[i]
	spin = Vector2.ZERO
	preview.scale = Vector3.ONE*[1460,7600,2070,1790,575,1430,3550,6050][i]
	preview.position = Vector3(-327,[48,0,-128,-92,0,0,0,0][i],0)
	if i==CASE:
		preview.rotation_order = EULER_ORDER_XYZ
	preview.rotation = Vector3(-.64 if i==CASE else 0.,[.18,.15,-1.1,.41,-.71,.17,-1.36,.19][i],0)
	spin = Vector2(preview.rotation.y,preview.rotation.x)
	preview.rotation.y -= .18
	var item = Catalog.entry(i,viewing)
	if i==0:
		board_style(preview.get_node("PCB"),item)
		preview.get_node("Socket").scale = Vector3(.95,1,1.12) if item.has("socket") else Vector3.ONE
	if i==2:
		cooling.display(preview,item,true)
		if item.get("aio",false):
			preview.position.y = -33
			preview.rotation = Vector3(0,.22,0)
			spin = Vector2(.22,0)
			preview.scale = Vector3.ONE*1590
	if i==3:
		supply_style(preview.get_child(0),item)
	if i==1:
		cpu_stamp(preview.get_child(0),item)
	if i in [RAM,SSD]:
		modules.finish_product(i,preview,item)
	if i in [CASE,GPU]:
		for k in preview.get_child_count():
			var option = preview.get_child(k)
			option.visible = viewing==k
			if i==CASE:
				option.rotation.x = PI/2
				option.get_node("Base%d"%k).show()
	show_options(i)
	panel(0,0,1280,78,SHELL)
	for j in TITLE.size():
		var tab = [CASE,0,1,2,RAM,SSD,GPU,3][j]
		btn(12+j*136,18,130,["Плата","Процессор","Кулер","Питание","Корпус","Видеокарта","Память","SSD M.2"][tab],show_product.bind(tab),tab==i)
	btn(1106,18,146,"К столу",desk)
	panel(640,78,640,642,SHELL)
	brand(27,94)
	txt(203,99,158,38,"$%d" % balance(),22,Color.WHITE,true)
	txt(32,137,586,32,"Цены в игре   ·   12.2026      /      Вращай модель мышью",16,PALE)
	if Catalog.count(i)>1:
		btn(366,90,245,"Все модели   ·   %d" % Catalog.count(i),models.listing,true)
		if i in [CASE,GPU]:
			for k in 2:
				var idx = pair_start(i)+k
				var option = Catalog.entry(i,idx)
				btn(28+k*300,637,281,option.short+"   /   $%d" % option.price,show_product.bind(i,idx),idx==viewing)
		else:
			btn(28,637,152,"Назад",show_product.bind(i,posmod(viewing-1,Catalog.count(i))))
			btn(193,637,253,"Сравнить модели",models.listing,true)
			btn(459,637,152,"Далее",show_product.bind(i,(viewing+1)%Catalog.count(i)))
	var title = txt(673,96,581,48,item.name,20 if item.name.length()>34 else 24,Color.WHITE,true)
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.tooltip_text = item.source
	txt(673,147,558,28,"Характеристики" if projects.exam() else "ВИНТИК    /    Зачем это нужно",16,GOLD,true)
	var y = 182
	for row in Catalog.notes(i,item):
		panel(673,y,570,1,Color("343c39"))
		txt(673,y+7,232,27,row[0],17,Color.WHITE,true)
		var val = txt(900,y+7,343,27,row[1],17,Color("74eabb"),true)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if not projects.exam():
			panel(673,y+36,3,34,GOLD)
			txt(686,y+31,557,49,row[2],15,PALE)
		y += 81
	if i==CASE:
		var trim = ["Арктика   /   Бирюзовые кольца","Сакура   /   Белая эмаль и розовый свет","Спектр   /   Три вентилятора и градиент","Орех   /   Дерево и янтарный свет"][viewing]
		txt(673,526,565,50,"Моддинг мастерской    ·    "+trim,16,Color("74eabb"),true)
	var notice = "Заказ доставят в мастерскую." if placed[i]==SHOP else "У тебя · "+product_name(i)+"   /   "+status(i)
	if placed[i]==SHOP and not projects.exam():
		if i==1 and placed[0]!=SHOP and Catalog.socket(item)!=Catalog.socket(entry(0)):
			notice = "Сокет платы "+Catalog.socket(entry(0))+". Чип не подойдёт."
		if i==0 and placed[1]!=SHOP and Catalog.socket(item)!=Catalog.socket(entry(1)):
			notice = "У выбранного процессора другой сокет."
		if i==2 and placed[CASE]!=SHOP:
			if item.get("aio",false):
				notice = "СЖО 240 мм спереди уменьшит запас под карту на 53 мм." if entry(CASE).layout==0 else "СЖО 240 мм можно поставить сверху или спереди."
			elif intel() and item.get("amd_only",false):
				notice = "В комплекте нет крепления для LGA1700."
			else:
				notice = "Запас до крышки корпуса   /   %d мм" % (entry(CASE).height-item.height)
		if i==3 and placed[GPU]!=SHOP:
			notice = "Для %s MSI рекомендует от %d Вт." % [entry(GPU).short,entry(GPU).psu]
		if i==SSD and item.gen>4:
			notice = "Эта плата ограничит диск до PCIe 4.0 ×4."
	if i==GPU and placed[i]==SHOP and placed[CASE]!=SHOP and not projects.exam():
		notice = "В корпусе есть запас %d мм." % (gpu_limit()-item.length) if fits(viewing) else "Не войдёт! Карта длиннее на %d мм." % (item.length-gpu_limit())
	if i!=CASE and placed[CASE]==SHOP:
		notice = "Сначала выбери корпус для сборки."
		btn(673,640,570,"Выбрать корпус",show_product.bind(CASE),true)
	elif placed[i]==SHOP and item.price>balance():
		notice = "Не хватает $%d. Сравни цены или верни лишнюю деталь." % (item.price-balance())
		btn(673,640,570,"К столу",desk)
	elif placed[i]==SHOP:
		btn(673,640,570,"Заказать за $%d" % item.price,buy.bind(i,viewing),true)
	elif can_return(i):
		btn(673,640,277,"Вернуть покупку · $%d" % price(i),return_product.bind(i))
		btn(966,640,277,"К столу",desk,true)
	else:
		btn(673,640,570,"К столу   /   "+status(i),desk,true)
	txt(673,594,574,45,notice,16,GOLD)

func buy(i,v=-1):
	if placed[i]!=SHOP or (i!=CASE and placed[CASE]==SHOP):
		return
	var idx = choices[i] if v<0 else v
	if idx>=Catalog.count(i) or balance()<Catalog.entry(i,idx).price:
		return
	choices[i] = idx
	watts = int(entry(3).watts)
	placed[i] = SHIPPING
	arrival[i] = Time.get_unix_time_from_system()+3
	save_game()
	desk()
	say(TITLE[i]+" уже в пути. Можно заказать ещё что-нибудь.")

func can_return(i):
	if placed[i]==SHOP:
		return false
	if i in [3,GPU]:
		return true
	if i==CASE:
		return not mounted[CASE] and placed.count(SHOP)==TITLE.size()-1
	if i==SSD and rear.bios.system.data.step>0:
		return false
	return not installed(i) and not (i==2 and progress>6)

func return_product(i):
	if not can_return(i):
		return
	if i==GPU:
		refund_gpu()
		return
	if i==3:
		refund()
		return
	placed[i] = SHOP
	if i==2:
		prep = 0
		bench.prepared = 0
		bench.clear_paste()
		var hub = cooling.state.hub
		cooling.reset()
		cooling.state.hub = hub if hub>=2 else -1
	if i==RAM:
		rear.bios.xmp = false
	save_game()
	desk()
	say("Вернул $%d за %s." % [price(i),product_name(i)])

func refund_gpu():
	if placed[GPU]==SHOP:
		return
	placed[GPU] = SHOP
	mounted[GPU] = false
	if rear.GPU_HDMI in rear.ports:
		rear.ports[rear.ports.find(rear.GPU_HDMI)] = -1
	inside.connected[3] = false
	inside.connected[4] = false
	inside.sync()
	save_game()
	desk()
	say("За видеокарту вернул $%d. Можно выбрать другую." % price(GPU))

func status(i):
	return "Установлено" if installed(i) else STATE[placed[i]]

func deliver():
	var arrived := []
	for i in TITLE.size():
		if placed[i]==SHIPPING and Time.get_unix_time_from_system()>=arrival[i]:
			placed[i] = TRAY
			arrived.append(i)
	if not arrived.is_empty():
		save_game()
		if mode in ["studio","walk"]:
			arrange()
			if mode=="walk":
				walk.place_orders()
		elif mode=="desk" and dragging==-1:
			desk()
			for i in arrived:
				var parcel = pack[i]
				glide(i,parcel,parcel.global_position+Vector3.UP*55,Vector3(0.,.09,0.),parcel.scale*.92)
			say(guidance() if placed[CASE]==TRAY else "Забери заказ справа или нажми «Посылки».")
		elif mode=="shop":
			show_product(product,viewing)
		elif mode=="bench":
			bench.warn("Заказ уже в лотке. Можно вернуться к столу за посылкой.")

func footprint(i,boxed):
	if boxed:
		return Vector2(68,76)
	return [Vector2(125,124),Vector2(24,24),Vector2(54,67),Vector2(76,72),Vector2(170,182),Vector2(entry(GPU).length*.5,70),Vector2(42,68),Vector2(42,15)][i]

func free_spot(i,boxed,want):
	if i==CASE:
		return CASE_CENTER
	var half = footprint(i,boxed)
	var shift = Vector2(0,31) if i==0 and not boxed else Vector2.ZERO
	var best = Vector2.INF
	var score = INF
	# Check the requested point first. Only search the grid when it is obstructed.
	var columns = ceili((MAT.end.x-FREE_LEFT)/20.)+1
	var rows = ceili(MAT.size.y/20.)+1
	for index in range(-1,columns*rows):
		var option = want if index<0 else Vector2(FREE_LEFT+20*(index%columns),MAT.position.y+20*floori(float(index)/columns))
		var middle = (option+shift).clamp(Vector2(FREE_LEFT,MAT.position.y)+half,MAT.end-half)
		var diff = (middle-shift).distance_squared_to(want)
		if diff>=score:
			continue
		var space = Rect2(middle-half,2*half)
		var good = true
		for j in TITLE.size():
			if i==j or j==CASE or installed(j) or placed[j]<BOX:
				continue
			var center = spots[j]+(Vector2(0,31) if j==0 and placed[j]==LOOSE else Vector2.ZERO)
			var radius = footprint(j,placed[j]!=LOOSE)
			if space.intersects(Rect2(center-radius,2*radius)):
				good = false
		if good:
			score = diff
			best = middle-shift
			if diff==0:
				break
	return best

func unseal(i):
	placed[i] = OPEN
	arrange()
	var tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if options.reduced:
		tween.set_speed_scale(6.)
	travel[i] = tween
	tween.tween_property(objects[i],"position:y",85.,.48).from(24.)
	for side in ["LeftLid","RightLid"]:
		var flap = pack[i].get_node(side)
		tween.tween_property(flap,"rotation:z",flap.rotation.z,.51).from(0.)
	say("Нажми на деталь или перетащи её в корпус." if i in [0,3,GPU] else "Коробка открыта. Перетащи деталь на коврик или нажми на неё.")
	save_game()

func mount(i):
	if i!=CASE and not mounted[CASE]:
		say("Распакуй корпус на левой стороне коврика.")
		arrange()
		return
	if i==GPU:
		if not fits(choices[i]):
			say("Карта %d мм, в корпус войдёт до %d мм. Верни карту в магазине." % [entry(i).length,gpu_limit()])
			arrange()
			return
		if not mounted[0]:
			say("Сначала поставь плату. Видеокарта вставляется в её длинный слот PCIe.")
			arrange()
			return
	var obj = objects[i]
	var start = obj.position
	var angle = obj.rotation
	var size_before = obj.scale
	mounted[i] = true
	placed[i] = LOOSE
	desk()
	glide(i,obj,start,angle,size_before)
	save_game()
	say({CASE:"Корпус на столе. Теперь можно ставить плату и блок питания.",
		0:"Плата на стойках. Загляни в корпус и выбери «Плата и кулер».",
		3:"Блок в нижнем отсеке. Нажми на него, чтобы испытать сборку.",
		GPU:"Карта в верхнем слоте PCIe. Нажми на блок питания для проверки."}[i])

func place(i,want,boxed):
	if not boxed and i==CASE:
		mount(i)
		return
	var pos = free_spot(i,boxed,want)
	if not pos.is_finite():
		say("Здесь тесно. Установи плату или блок питания прямо из коробки.")
		arrange()
		return
	var obj = pack[i] if boxed else objects[i]
	var start = obj.global_position
	var size_before = obj.scale
	spots[i] = pos
	placed[i] = BOX if boxed else LOOSE
	save_game()
	desk()
	glide(i,obj,start,obj.rotation,size_before)
	if boxed:
		say("Нажми на коробку, чтобы достать деталь.")
	else:
		say(["Перетащи плату в корпус или щёлкни по ней для установки.",
			"Положи чип на открытый сокет. Если рамка закрыта, сначала нажми на плату.",
			"Здесь радиатор, вентилятор и паста. Нажми на кулер, чтобы подготовить его.",
			"Перетащи блок в корпус или щёлкни по нему для установки.","",
			"Перетащи карту на плату или нажми на карту для установки.",
			"Нажми на память, чтобы выбрать слоты на плате.","Нажми на SSD, чтобы открыть верхний разъём M.2."][i])

func collect():
	var i = CASE if placed[CASE]==TRAY else placed.find(TRAY)
	if i>=0:
		place(i,spots[i],true)
	elif SHIPPING in placed:
		say("Заказ в пути. Он появится в лотке справа.")
	elif OPEN in placed:
		say("Возьми деталь из открытой коробки и перетащи на коврик.")
	elif BOX in placed:
		say("Посылка уже на коврике. Нажми на коробку, чтобы открыть её.")
	else:
		say("Лоток пуст. Выбери деталь в магазине на мониторе.")

func say(value):
	message = value
	until = tick+5.5
	refresh_message()

func guidance():
	if working:
		return bench.copy.text+" "+bench.tip.text
	if placed[CASE]==SHOP:
		return "Начни с корпуса. От его размеров зависит, какие детали поместятся внутри."
	if placed[CASE]>=TRAY and not mounted[CASE]:
		return "Слева на коврике коробка с корпусом. Нажми на неё, чтобы распаковать и поставить корпус."
	if TRAY in placed:
		return "Справа в лотке лежит заказ. Перетащи коробку на коврик."
	if OPEN in placed:
		return "Перетащи деталь из коробки на коврик."
	if BOX in placed:
		return "Нажми на коробку на коврике, чтобы распаковать её."
	if SHIPPING in placed:
		return "Заказ в пути. Можешь открыть магазин или заняться деталями на столе."
	if placed[0]!=LOOSE:
		return "В магазин за платой? Её можно поставить прямо в открытый корпус."
	if not mounted[0]:
		return "Перетащи плату в корпус или нажми на неё для установки."
	if progress==2 and placed[1]==LOOSE and bench.socket!=bench.cpu_socket:
		return "Сокеты не совпадают. Верни процессор и подбери чип под "+bench.socket+"."
	if progress==2 and placed[1]!=LOOSE:
		return "Сокет открыт. Закажи процессор на мониторе и принеси его к плате."
	if progress==6 and placed[2]!=LOOSE:
		return "Процессор на месте. Термопаста приедет вместе с кулером."
	if progress==9 and cooling.liquid():
		return "В корпусе открой охлаждение и установи СЖО."
	if progress==13:
		if cooling.liquid() and cooling.fault()!="":
			return cooling.fault()
		if modules.fault()!="":
			return modules.fault()
		if placed[SSD]==SHOP:
			return "Для установки системы пригодится SSD. Загляни в раздел SSD M.2."
		if not mounted[3]:
			return "Кулер на месте. Установи блок питания в нижний отсек корпуса."
		if inside.fault()!="":
			return inside.fault()
		return "В корпусе открой «Периферия». Подключи монитор, клавиатуру и питание, затем включи ПК."
	return "Нажми на корпус для осмотра. Кнопка «Плата и кулер» вернёт тебя к сокету."

func refresh_message():
	if mode=="desk":
		bubble.text = projects.assignment().name+"   /   Без Винтика" if projects.exam() else (message if tick<until else (guidance() if speak else "Винтик рядом. Подсказки по запросу."))

func table_point(p):
	var world = Plane(Vector3.UP,6).intersects_ray(camera.project_ray_origin(p),camera.project_ray_normal(p))
	return Vector2(world.x,world.z)

func case_area():
	var half = Vector3(205,0,219)*SCALE
	var start = camera.unproject_position(mount_point(CASE)-half+Vector3.UP*186*SCALE)
	var end = camera.unproject_position(mount_point(CASE)+half-Vector3.UP*40*SCALE)
	return Rect2(start,end-start)

func show_drop(p):
	var in_case = mounted[CASE] and dragging in [0,3,GPU,RAM,SSD] and placed[dragging]>=OPEN and case_area().has_point(p)
	var area = case_area()
	var blocked = in_case and dragging==GPU and (not mounted[0] or not fits(choices[GPU]))
	if dragging in [1,2] and placed[dragging]==LOOSE and mounted[0] and area.has_point(p):
		blocked = progress!=2 if dragging==1 else progress<6
		caption.text = "Открыть плату"
		if blocked:
			caption.text = "Сначала открой сокет" if dragging==1 else "Сначала закрепи процессор"
	elif in_case and dragging in [RAM,SSD]:
		blocked = not mounted[0]
		caption.text = "Сначала установи плату" if blocked else "Открыть разъёмы"
	elif in_case:
		caption.text = "Установить в корпус"
		if blocked:
			caption.text = "Карта слишком длинная" if not fits(choices[GPU]) else "Сначала установи плату"
	else:
		var point = table_point(p)
		if not MAT.has_point(point) or p.y>=TOOLBAR_Y:
			drop_guide.hide()
			caption.text = "Перетащи на коврик"
			return
		var boxed = placed[dragging]<OPEN
		var center = free_spot(dragging,boxed,point+drag_offset)
		if not center.is_finite():
			drop_guide.hide()
			caption.text = "Освободи место на коврике"
			return
		if dragging==0 and not boxed:
			center.y+=31
		var half = footprint(dragging,boxed)
		var start = camera.unproject_position(Vector3(center.x-half.x,6,center.y-half.y))
		var end = camera.unproject_position(Vector3(center.x+half.x,6,center.y+half.y))
		area = Rect2(start,end-start)
		caption.text = "Положить на коврик"
	drop_style.border_color = Color("ff876c") if blocked else Color("74eabb")
	drop_style.bg_color = Color(drop_style.border_color,.12)
	drop_guide.position = area.position
	drop_guide.size = area.size
	drop_guide.show()

func pick(p):
	if p.y>=TOOLBAR_Y or Rect2(560,0,720,56).has_point(p):
		return -1
	for i in [CASE,RAM,SSD,3,2,1,GPU,0]:
		if installed(i) or placed[i]<TRAY:
			continue
		var boxed = placed[i]!=LOOSE
		var obj = pack[i] if boxed else objects[i]
		var center = obj.global_position
		var half = footprint(i,boxed)
		var height = 78 if boxed else [28,9,166,92,190,50,8,5][i]
		if placed[i]==TRAY and i!=CASE:
			half *= .74
			height = 58
		if not boxed and i==0:
			center.z+=31
			if installed(2):
				height = 125
		var start = camera.unproject_position(center+Vector3(-half.x,height,-half.y))
		var end = camera.unproject_position(center+Vector3(half.x,0,half.y))
		var area = Rect2(start,end-start)
		if area.has_point(p):
			return i
	if mounted[CASE] and case_area().has_point(p):
		if mounted[3] and p.distance_to(camera.unproject_position(mount_point(3)+Vector3(0,45,36)))<70:
			return 3
		if mounted[GPU]:
			var mid = camera.unproject_position(mount_point(GPU))
			var ext = Vector2(entry(GPU).length*SCALE*.5,42)*720./DESK_VIEW
			if Rect2(mid-ext,ext*2).has_point(p):
				return GPU
		return 0 if mounted[0] else CASE
	if terminal.region(p)>=0:
		return MONITOR
	if Rect2(419,37,143,156).has_point(p):
		return ROBOT
	if Rect2(558,43,682,186).has_point(p):
		return TRAY_AREA
	return -1

func _process(dt):
	tick += dt
	if mode=="walk":
		walk.update(dt)
	if mode=="test":
		if testing:
			run_load(dt)
		else:
			heat_test(dt)
		thermal.update_meter(dt)
	elif mode=="boot":
		var os_pc = rear.bios.system
		thermal.advance(dt,true,os_pc.cpu_usage()*.01,os_pc.gpu_usage())
		if thermal.tripped:
			rear.open(thermal.shutdown_note())
	else:
		thermal.advance(dt,false,0.,0.)
	cooling.animate(dt)
	if mode=="shop":
		preview.rotation.y = lerp_angle(preview.rotation.y,spin.x,1.-exp(-14*dt))
		preview.rotation.x = lerp_angle(preview.rotation.x,spin.y,1.-exp(-14*dt))
	deliver()
	if mode=="desk":
		set3d.Vintik.position = Vector3(-.171,.05+(.0 if options.reduced else sin(tick*2.9)*.005),-.205)
		set3d.Vintik.rotation.y = 0. if options.reduced else .13*sin(tick*1.8)
		var target = (get_viewport().get_mouse_position()-camera.unproject_position(set3d.Vintik.global_position)).limit_length(260.)/260.
		set3d.Eyes.position = Vector3(target.x*.006,.061-target.y*.006,.046) if not options.reduced else Vector3(0,.061,.046)
		set3d.Eyes.scale.y = .09 if not options.reduced and fmod(tick,4.3)<.13 else 1.
		refresh_message()
		var p = get_viewport().get_mouse_position()
		terminal.update_screen(p)
		picked = pick(p)
		caption.visible = (picked>=0 and picked!=MONITOR) or dragging>=0
		if dragging<0:
			drop_guide.hide()
		if dragging<0 and picked>=0:
			caption.text = ["Магазин","Спросить Винтика","Лоток посылок"][picked-MONITOR] if picked>=MONITOR else TITLE[picked]+("   /   Распаковать" if placed[picked]==BOX else "")
		if picked in [0,CASE] and mounted[picked] and dragging<0:
			caption.text = "Заглянуть в корпус"
		caption.size = Vector2(1,34)
		if dragging>=0 and drop_guide.visible:
			p = Vector2(drop_guide.get_rect().get_center().x,drop_guide.position.y+10)
		caption.position = Vector2(clampf(p.x-caption.size.x*.5,6,1274-caption.size.x),clampf(p.y-50,6,590))

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="walk":
		desk()

func _input(e):
	if mode=="walk":
		walk.handle(e)
		return
	if mode=="rear":
		rear.handle(e)
		return
	if mode=="boot":
		rear.bios.handle(e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if mode=="settings":
			options.close()
		elif mode=="desk" and dragging<0:
			options.open()
		elif mode=="inspect" and inside.selection>=0:
			inside.cancel()
		elif mode in ["models","compare"]:
			models.back()
		elif mode=="chat":
			close_chat()
		elif mode=="confirm":
			saves()
		elif mode in ["shop","saves","test","inspect","monitor","modules","projects","cooling","studio"] or (mode=="bench" and bench.drag==""):
			back()
		elif dragging>=0:
			dragging = -1
			arrange()
		return
	if mode=="cooling":
		cooling.handle(e)
		return
	if mode=="inspect":
		inside.handle(e)
		return
	if mode=="modules":
		modules.handle(e)
		return
	if mode=="shop" and product in [CASE,GPU] and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and Rect2(28,520,581,105).has_point(e.position):
		show_product(product,pair_start(product)+int(e.position.x>=319))
		return
	if mode=="shop" and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT and e.position.x<640:
		spin.x += e.relative.x*.012
		spin.y = clampf(spin.y+e.relative.y*.012,-PI,PI)
	if mode!="desk" or terminal.drag(e):
		return
	if e is InputEventMouseMotion and dragging>=0:
		if e.position.distance_to(origin)<7:
			return
		show_drop(e.position)
		var point = table_point(e.position)+drag_offset
		var obj = objects[dragging] if placed[dragging]>=OPEN else pack[dragging]
		if placed[dragging]==OPEN:
			var fraction = smoothstep(7.,96.,e.position.distance_to(origin))
			obj.scale = Vector3.ONE*1000*lerpf(BOX_SCALE[dragging],1.,fraction)
		obj.global_position = Vector3(point.x,65 if placed[dragging]==OPEN else 35,point.y)
		if dragging==0:
			for j in [1,2]:
				if installed(j):
					objects[j].position = obj.global_position
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:
		return
	var p = e.position
	if e.pressed:
		var i = pick(p)
		match i:
			MONITOR: terminal.click(p)
			ROBOT: chat()
			TRAY_AREA: collect()
			0,1,2,3,4,5,RAM,SSD:
				if mounted[i] and i in [CASE,0]:
					inside.open_view()
					return
				if mounted[i]:
					open_part(i)
					return
				stop_motion(i)
				dragging = i
				caption.text = TITLE[i]
				origin = p
				var base = pack[i].global_position if placed[i]!=LOOSE else objects[i].position
				drag_offset = Vector2(base.x,base.z)-table_point(p)
	elif dragging>=0:
		var i = dragging
		dragging = -1
		if p.distance_to(origin)<7:
			arrange()
			match placed[i]:
				TRAY:
					if i==CASE:
						unseal(i)
					else:
						place(i,spots[i],true)
				BOX: unseal(i)
				OPEN:
					if i in [0,3,GPU] and mounted[CASE]:
						mount(i)
					else:
						place(i,spots[i],false)
				LOOSE: open_part(i)
		elif placed[i]>=OPEN and i in [RAM,SSD] and case_area().has_point(p):
			arrange()
			modules.open(i)
		elif placed[i]>=OPEN and i in [0,3,GPU] and mounted[CASE] and case_area().has_point(p):
			mount(i)
		elif not MAT.has_point(table_point(p)):
			arrange()
			say("Оставь деталь на зелёном коврике.")
		elif i in [1,2] and placed[i]==LOOSE and mounted[0] and case_area().has_point(p):
			arrange()
			if i==1 and progress!=2:
				say("Сначала открой рычаг и рамку на плате.")
			elif i==2 and progress<6:
				say("Перед установкой радиатора закрепи процессор в сокете.")
			else:
				open_part(0)
		else:
			place(i,table_point(p)+drag_offset,placed[i]<OPEN)

func diagnostics():
	mode = "test"
	thermal.tripped = false
	test_clock = 0.
	cooling.yaw = .72
	cooling.aim(true)
	last_fault = ""
	testing = false
	new_layer()
	panel(274,84,732,548,SHELL)
	txt(310,114,325,42,"Нагрузочный стенд",28,Color.WHITE,true)
	btn(645,113,177,"Проверить кабели",inside.open_view)
	btn(837,113,134,"К столу",desk)
	txt(310,179,657,64,"БП %d Вт. Нагрузка сохраняется до остановки или выхода. На графике ЦП зелёный, видеокарта сиреневая." % watts,17,PALE)
	btn(310,254,312,"Офис   /   240 Вт",start_test.bind(240))
	var game_load = simulated_load()
	btn(656,254,312,"Игра   /   %d Вт"%game_load,start_test.bind(game_load),true)
	panel(310,325,658,12,Color("343c39"))
	bar = ColorRect.new()
	layer.add_child(bar)
	bar.position = Vector2(310,325)
	bar.color = GOLD
	report = txt(310,358,649,132,"Проверь процессор, кулер, память и питание. Выбери нагрузку для диагностики сборки.",18)
	power_led = txt(310,498,320,37,"POWER LED   /   погашен",16,PALE,true)
	disk_led = txt(636,498,325,37,"HDD LED   /   погашен",16,PALE,true)
	btn(310,553,314,"Вернуть БП за $%d" % price(3),refund)
	btn(656,553,312,"Спросить Винтика",chat)
	for control in layer.get_children():
		control.position.x += 242
	thermal.panel()
	if mounted[0]:
		btn(27,649,209,"Охлаждение",func():
			if not testing:
				cooling.open())
		btn(246,649,184,"Сменить ракурс",func():
			cooling.yaw += 1.52
			cooling.aim(true))
	pulse = ColorRect.new()
	layer.add_child(pulse)
	pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pulse.size = Vector2(1280,720)
	pulse.color = Color.TRANSPARENT

func fault(demand=load_w,check_mount=true):
	if progress<10 or progress==14:
		return "Стенд не запустился. Сначала установи процессор и радиатор."
	if inside.fault()!="":
		return inside.fault()
	if modules.fault()!="":
		return modules.fault()
	if demand>watts:
		return "Питание отключилось. Нагрузка %d Вт превысила мощность БП %d Вт. Сработала защита. Верни блок и выбери более мощный." % [demand,watts]
	if not check_mount:
		return ""
	if progress==10:
		return "Перегрев. Радиатор плохо прижат. Стенд отключился. На плате поочерёдно затяни оба винта."
	if progress<13:
		return "Перегрев. Вентилятор не работает. Стенд отключился. Закрепи вентилятор и подключи его к CPU_FAN1."
	if cooling.liquid() and cooling.fault()!="":
		return cooling.fault()
	if thermal.paste()<1.5:
		return "Перегрев. На центре крышки не хватает пасты. Питание отключено. Открой плату, проверь отпечаток и нанеси пасту заново."
	return ""

func mount_warning():
	if progress==10 or (cooling.liquid() and cooling.state.bolts<4):
		return "Слабый прижим блока."
	if progress<13 or (cooling.liquid() and cooling.state.fans<0):
		return "Нет питания вентилятора."
	if cooling.liquid():
		if not cooling.state.peeled:
			return "На основании блока осталась плёнка."
		if cooling.state.pump<0:
			return "Помпа не подключена."
		if cooling.fault()!="":
			return "Проверь PUMP_FAN1 и CPU_FAN1."
	return "Проверь пасту на крышке процессора."

func show_lights(running):
	for k in 2:
		var led = [power_led,disk_led][k]
		var lit = running and (k==0 or modules.stage>=modules.LOCKED) and inside.connected[6+k*2] and not inside.flipped[k]
		led.text = ["POWER LED","HDD LED"][k]+"   /   "+("горит" if lit else "погашен")
		led.add_theme_color_override("font_color",Color("74eabb") if lit else PALE)

func start_test(load_value):
	if testing:
		return
	thermal.tripped = false
	load_w = load_value
	test_fault = fault(load_w,false)
	test_clock = 0.0
	show_lights(false)
	if inside.fault()!="" or modules.fault()!="" or progress<10 or progress==14:
		last_fault = test_fault
		report.text = test_fault
		bar.size.x = 0
		return
	bar.color = GOLD
	testing = true

func stop_test():
	testing = false
	test_clock = 0.
	show_lights(false)
	bar.size.x = 0
	report.text = "Стенд выключен. Дождись остывания или выбери другую нагрузку."

func heat_test(dt):
	var active = testing or (test_clock>=2.3 and last_fault=="")
	thermal.advance(dt,active,.24 if load_w==240 else 1.,.09 if load_w==240 else .95)
	if active and thermal.tripped:
		testing = false
		last_fault = thermal.shutdown_note()
		show_lights(false)
		report.text = last_fault
		bar.color = Color("ff795d")
		bar.size.x = 0
		pulse.color = Color.TRANSPARENT
		return false
	return true

func run_load(dt):
	test_clock += dt
	if not heat_test(dt):
		return
	var fraction = minf(test_clock/2.3,1.)
	bar.size = Vector2(658*fraction,12)
	var overload = load_w>watts and progress in [10,11,12,13]
	var shutdown = not test_fault.is_empty()
	show_lights(true)
	report.text = "Нагрузка   %d Вт" % roundi(fraction*load_w)
	if (overload and fraction*load_w>watts) or fraction>=1:
		testing = false
		last_fault = test_fault
		report.text = test_fault if shutdown else "Проверка пройдена. Нагрузка %d Вт продолжается." % load_w
		if shutdown:
			show_lights(false)
			bar.color = Color("ff795d")
			bar.size.x = 0
			pulse.color = Color(.01,.015,.018,.18 if options.reduced else .97)
			create_tween().tween_property(pulse,"color",Color.TRANSPARENT,.83)
		else:
			if fault()!="":
				report.text = "Под нагрузкой. "+mount_warning()
			bar.color = GOLD if modules.film or modules.stage!=modules.REPLACED or false in modules.bolts else Color("4ae7af")
			report.text += "\n"+modules.summary()
			if true in inside.flipped:
				report.text += "\nПроверь полярность индикаторов на JFP1."

func refund():
	if testing or placed[3]==SHOP:
		return
	placed[3] = SHOP
	mounted[3] = false
	rear.remove_supply()
	for i in 5:
		inside.connected[i] = false
	inside.sync()
	last_fault = ""
	save_game()
	desk()
	say("Вернул $%d. Теперь можно заказать другой блок." % price(3))

func chat():
	if projects.exam():
		return
	if bench.blocked or dragging!=-1 or (mode=="test" and testing):
		return
	previous_mode = mode
	mode = "chat"
	bench.paused = true
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.6))
	panel(284,86,712,548,SHELL)
	txt(322,119,264,52,"Винтик",30,GOLD,true)
	btn(830,118,127,"Закрыть",close_chat)
	var history := ScrollContainer.new()
	history.position = Vector2(322,190)
	history.size = Vector2(635,246)
	history.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layer.add_child(history)
	answer = txt(0,0,603,235,context_advice(),17,Color.WHITE)
	answer.custom_minimum_size.x = 603
	answer.reparent(history,false)
	btn(322,456,188,"Что дальше?",submit.bind("Что дальше?"))
	btn(526,456,197,"Где детали?",submit.bind("Где детали?"))
	btn(739,456,218,"Почему не работает?",submit.bind("Почему не работает?"))
	question = LineEdit.new()
	question.position = Vector2(322,521)
	question.size = Vector2(473,48)
	question.placeholder_text = "Задай вопрос о сборке"
	question.max_length = 360
	question.text_submitted.connect(submit)
	layer.add_child(question)
	btn(811,523,146,"Спросить",func(): submit(question.text),true)
	txt(322,585,627,32,"Спроси про сокет, пасту, крепления или выбор видеокарты.",15,PALE)
	question.grab_focus()

func context_advice():
	if previous_mode=="test" and last_fault!="":
		return last_fault
	return guidance()

func submit(value):
	if value.strip_edges().is_empty() or mode!="chat":
		return
	var catalog = {}
	for i in TITLE.size():
		catalog[IDS[i]] = {"name":product_name(i),"state":status(i)}
	var error = last_fault if previous_mode=="test" else (bench.feedback.text if working else "")
	var fit = "Начни с корпуса. Сравни предел длины карты в его описании с длиной видеокарты."
	if placed[CASE]!=SHOP:
		fit = "В %s поместится карта длиной до %d мм." % [product_name(CASE),gpu_limit()]
		if placed[GPU]!=SHOP:
			fit += " У тебя %s, длина %d мм. " % [product_name(GPU),entry(GPU).length]
			fit += "По длине подходит. Ставь в верхний слот PCIe на плате." if fits(choices[GPU]) else "Не войдёт. Верни её через раздел видеокарт."
	var reply = Vintik.ask(value,{"catalog":catalog,"fit":fit,"advice":context_advice(),"error":error,"liquid":cooling.liquid()})
	answer.text = reply.text
	answer.get_parent().scroll_vertical = 0
	pointed = IDS.find(reply.target)
	question.clear()

func close_chat():
	if previous_mode=="bench":
		mode = "bench"
		layer.hide()
		bench.paused = false
	elif previous_mode=="test":
		var cause = last_fault
		diagnostics()
		last_fault = cause
		if cause!="":
			report.text = cause
	else:
		desk()
		if pointed>=0:
			var item = 0 if pointed in [1,2,RAM,SSD] and installed(pointed) else pointed
			var here = Vector2(260,130)
			if placed[item]>=TRAY:
				var model = objects[item] if placed[item]==LOOSE else pack[item]
				here = camera.unproject_position(model.global_position)
			beacon.position = (here-Vector2(145,48)).clamp(Vector2.ZERO,Vector2(990,585))
			beacon.text = TITLE[pointed]+"   /   "+status(pointed)
			beacon.show()
			beacon.create_tween().tween_property(beacon,"modulate:a",0.,1.).set_delay(4.)
	pointed = -1
