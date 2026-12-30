extends Node3D

var save_path = "user://workshop-v1.json"
const TITLE = ["Материнская плата", "Процессор", "Кулер", "Блок питания"]
const PRICE = [180, 220, 80]
const IDS = ["board","cpu","cooler","psu"]
var watts := 300
var load_w := 500
var testing := false
var last_fault := ""
var pulse: ColorRect
var bar: ColorRect
var report: Label
var test_clock := 0.0
var test_fault := ""
const INFO = ["Сокет AM5 и четыре слота DDR5. Планки крепления кулера уже установлены.", "Шесть ядер, сокет AM5. Совместим с этой платой. Для работы понадобится охлаждение.", "Башенный радиатор и вентилятор на 120 мм. Термопаста NT-H1 уже в комплекте.", "Учебный блок для стенда с защитой от перегрузки. Мощность выбираешь сам."]
const CONTENTS = [["PCB","Socket","Frame","Cover","Lever","Bars"],["CPU"],["Tower","West","East","Shield","Fan","Cable"]]
const MAT = Rect2(-474,-70,808,422)
const SHELL = Color("182129")
const GOLD = Color("ffc16a")
const PALE = Color("c1ccd2")
enum { SHOP, SHIPPING, TRAY, BOX, OPEN, LOOSE }
const STATE = ["В магазине","В пути","В лотке","В коробке","В упаковке","На столе"]

@onready var bench = $Bench
@onready var room = $Room
@onready var camera = $Room/Camera
@onready var furniture = $Room/Furniture
var set3d := {}
@onready var ui = $Interface
var placed := [SHOP,SHOP,SHOP,SHOP]
var arrival := [0.0,0.0,0.0,0.0]
var spots := [Vector2(-245,122),Vector2(0,80),Vector2(186,104),Vector2(100,254)]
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
var bubble: Label
var dragging := -1
var origin := Vector2.ZERO
var drag_offset := Vector2.ZERO
var tick := 0.0
var message := ""
var until := 0.0
var speak := true
var preview: Node3D
var bot
var save_enabled := true
var previous_mode := ""
var answer: Label
var beacon: Label
var pointed := -1
var question: LineEdit
var send: Button
var picked := -1


func _ready():
	save_enabled = not OS.get_cmdline_user_args().has("--test-workshop")
	setup_room()
	restore()
	bench.changed.connect(sync_bench)
	bench.leave.connect(back)
	bench.ask.connect(chat)
	bot = preload("res://vintik.gd").new()
	add_child(bot)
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
	for obj in [set3d.Desk,set3d.Monitor,set3d.Eyes]:
		for i in obj.mesh.get_surface_count():
			var base = obj.mesh.surface_get_material(i)
			if base.resource_name=="Oiled oak":
				var shader := ShaderMaterial.new()
				shader.shader = preload("res://oak.gdshader")
				obj.set_surface_override_material(i,shader)
			elif base.resource_name in ["LED","LCD"]:
				var mat = base.duplicate()
				mat.emission_enabled = true
				mat.emission = Color("4affcb") if base.resource_name=="LED" else Color("193943")
				obj.set_surface_override_material(i,mat)
	set3d.Monitor.rotation.x = -.59
	set3d.Monitor.position.y -= .018
	letter(set3d.Monitor,"Магазин",Vector3(0,.038,.016),36,GOLD)
	letter(set3d.Monitor,"Комплектующие для ПК",Vector3(0,.002,.016),19,Color.WHITE)
	letter(set3d.Monitor,"Открыть каталог",Vector3(0,-.051,.016),21,Color("80e6d2"))
	set3d.Vintik.rotation.x = -.5
	set3d.Eyes.reparent(set3d.Vintik,false)
	for lid in [set3d.LeftLid,set3d.RightLid,set3d.Seal]:
		lid.reparent(set3d.Parcel,false)
	set3d.Parcel.hide()
	for i in 4:
		var parcel = set3d.Parcel.duplicate()
		furniture.add_child(parcel)
		letter(parcel.get_node("Seal"),["MB","CPU","FAN","PSU"][i],Vector3(.038,.079,.006),15,Color("392215"),-PI/2)
		pack.append(parcel)
		var item := Node3D.new()
		room.add_child(item)
		if i==3:
			var power = set3d.PSU.duplicate()
			item.add_child(power)
			set3d.PSU.hide()
		for key in (CONTENTS[i] if i<3 else []):
			var copy = bench.parts[key].duplicate()
			item.add_child(copy)
			copy.position = bench.homes[key]/1000.0
			copy.rotation = Vector3.ZERO
			copy.show()
		item.scale = Vector3.ONE*1000
		objects.append(item)
		var model = item.duplicate()
		room.add_child(model)
		model.hide()
		stock.append(model)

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

func installed(i):
	return (i==1 and progress>=3) or (i==2 and progress in [10,11,12,13])

func price(i):
	return PRICE[i] if i<3 else (38 if watts==300 else 82)

func product_name(i):
	return bench.lesson.parts[i] if i<3 else "Блок питания  %d Вт" % watts

func balance():
	var amount := 900
	for i in 4:
		if placed[i]!=SHOP:
			amount -= price(i)
	return amount

func sync_bench():
	if not working:
		return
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

func save_game():
	if not save_enabled:
		return
	var dots := []
	for d in bench.dots:
		dots.append([d.pos.x,d.pos.y,d.diameter])
	var coords := []
	for pos in spots:
		coords.append([pos.x,pos.y])
	var data = {"watts":watts,"items":placed,"spots":coords,"eta":arrival,"progress":progress,"prep":prep,"hints":speak,
		"turns":bench.turns,"screws":bench.screw_turns,"last":bench.last,"paste":dots}
	var f = FileAccess.open(save_path,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func restore():
	if not save_enabled or not FileAccess.file_exists(save_path):
		return
	var f = FileAccess.open(save_path,FileAccess.READ)
	if not f or f.get_length()>16384:
		return
	var data = JSON.parse_string(f.get_as_text())
	if not data is Dictionary:
		return
	for key in ["items","spots","eta","screws","paste"]:
		if not data.get(key) is Array:
			return
	if data.items.size()!=4 or data.spots.size()!=4 or data.eta.size()!=4 or data.screws.size()!=2:
		return
	var numbers = data.items+data.eta+data.screws
	for key in ["turns","last","progress","prep"]:
		numbers.append(data.get(key))
	for pair in data.spots:
		if not pair is Array or pair.size()!=2:
			return
		numbers.append_array(pair)
	for dot in data.paste:
		if not dot is Array or dot.size()!=3:
			return
		numbers.append_array(dot)
	for value in numbers:
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value):
			return
	for i in 4:
		placed[i] = clampi(int(data.items[i]),SHOP,LOOSE)
		spots[i] = Vector2(data.spots[i][0],data.spots[i][1]).clamp(MAT.position,MAT.end)
		arrival[i] = float(data.eta[i])
	watts = 650 if data.get("watts")==650 else 300
	progress = clampi(int(data.get("progress",0)),0,14)
	prep = clampi(int(data.get("prep",0)),0,2)
	speak = bool(data.get("hints",true))
	bench.turns = int(data.get("turns",1))%4
	bench.last = clampi(int(data.get("last",-1)),-1,1)
	for i in 2:
		bench.screw_turns[i] = clampi(int(data.screws[i]),0,2)
	for d in data.paste.slice(0,24):
		if absf(d[0])<=13.6 and absf(d[1])<=13.6:
			bench.add_dot(Vector2(d[0],d[1]))
			bench._process(clampf((d[2]-.8)/2.2,0,3))
			bench.release_hold()
	if progress==14:
		bench.imprint()

func desk():
	mode = "desk"
	working = false
	cooler_only = false
	bench.hide()
	bench.hud.hide()
	bench.paused = true
	room.show()
	camera.make_current()
	furniture.show()
	for item in stock:
		item.hide()
	arrange()
	new_layer()
	panel(0,630,1280,90,SHELL)
	txt(26,643,168,36,"Мастерская",22,Color.WHITE,true)
	txt(26,677,180,28,"Баланс   $%d" % balance(),16,GOLD)
	btn(210,654,135,"Магазин",storefront)
	btn(364,654,155,"Посылки  %d" % placed.count(TRAY),collect)
	btn(1064,654,190,"Спросить Винтика",chat,true)
	bubble = txt(551,642,495,73,"",16,PALE)
	caption = txt(0,0,410,34,"",16)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size",7)
	caption.add_theme_color_override("font_outline_color",Color("121b21"))
	beacon = txt(0,0,290,34,"",16,GOLD,true)
	beacon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	beacon.add_theme_constant_override("outline_size",7)
	beacon.add_theme_color_override("font_outline_color",Color("121b21"))
	beacon.hide()
	btn(1146,18,108,"Заново",confirm_reset)
	refresh_message()

func arrange():
	for i in 4:
		var box = pack[i]
		box.visible = placed[i] in [TRAY,BOX,OPEN]
		box.get_node("Seal").visible = placed[i]!=OPEN
		box.get_node("LeftLid").rotation.z = 2.36 if placed[i]==OPEN else 0.0
		box.get_node("RightLid").rotation.z = -box.get_node("LeftLid").rotation.z
		box.global_position = Vector3((253+i*147 if i<3 else 100),15,-220) if placed[i]==TRAY else position_on_mat(i,true)
		var item = objects[i]
		item.visible = placed[i] in [LOOSE,OPEN]
		item.scale = Vector3.ONE*1000
		item.position = position_on_mat(0 if installed(i) else i,false)
		if placed[i]==OPEN:
			item.scale *= [.45,1.0,.79,.72][i]
			item.position.y = 74
			if i==0:
				item.position.z -= 14
		if i==1 and not installed(i):
			item.position.y -= 3
		if i==2:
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
	var pos = spots[i]
	return Vector3(pos.x,6.5 if boxed else 10.2,pos.y)

func open_part(i):
	if placed[i]!=LOOSE:
		return
	if i==3:
		diagnostics()
		return
	if i==1 and not installed(1) and (placed[0]!=LOOSE or progress!=2):
		show_product(1)
		return
	if i==2 and not installed(2) and prep==2 and progress!=6 and progress!=9:
		show_product(2)
		return
	working = true
	mode = "bench"
	cooler_only = i==2 and prep<2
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
	bench.enter(7 if cooler_only else progress)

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

func panel(x,y,w,h,color):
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
	b.reparent(layer,false)
	return b

func confirm_reset():
	mode = "reset"
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.6))
	panel(364,214,552,292,SHELL)
	txt(400,248,480,52,"Освободить мастерскую?",25,Color.WHITE,true)
	txt(400,314,470,96,"Заказы и сборка будут сброшены. На счёте снова будет 900 игровых долларов.",18,PALE)
	btn(400,424,198,"Отмена",desk)
	btn(632,424,238,"Начать заново",reset,true)

func reset():
	placed = [SHOP,SHOP,SHOP,SHOP]
	progress = 0
	prep = 0
	watts = 300
	last_fault = ""
	message = ""
	until = 0
	bench.stocked = [true,true,true]
	bench.restart()
	save_game()
	desk()

func storefront():
	var idx = placed.find(SHOP)
	show_product(maxi(idx,0))

func show_product(i):
	product = i
	mode = "shop"
	new_layer()
	furniture.hide()
	for obj in objects:
		obj.hide()
	for j in 4:
		stock[j].visible = i==j
	preview = stock[i]
	preview.scale = Vector3.ONE*[1470,7600,2220,2100][i]
	preview.position = Vector3(-320,[50,0,-131,-72][i],0)
	preview.rotation.y = [.18,.15,1.0,.41][i]
	panel(676,0,604,720,SHELL)
	txt(36,34,590,44,"Магазин",28,Color.WHITE,true)
	txt(37,650,570,56,"Вращай модель мышью",17,PALE)
	txt(714,36,342,43,"Комплектующие",25,Color.WHITE,true)
	btn(1104,30,140,"К столу",desk)
	txt(714,87,514,34,"Баланс   $%d     /     Игровые цены" % balance(),17,GOLD)
	for j in 4:
		btn(714,134+j*53,526,TITLE[j]+"      "+("$%d" % price(j) if placed[j]==SHOP else status(j)),show_product.bind(j),j==i)
	txt(714,360,520,78,product_name(i),26,Color.WHITE,true)
	txt(714,422,493,104,INFO[i],19,PALE)
	if i==3 and placed[i]==SHOP:
		btn(714,533,250,"300 Вт   /   $38",select_power.bind(300),watts==300)
		btn(983,533,257,"650 Вт   /   $82",select_power.bind(650),watts==650)
	if placed[i]==SHOP:
		btn(714,594,526,"Заказать за $%d" % price(i),buy.bind(i),true)
	else:
		btn(714,594,526,"Вернуться к столу",desk)
	txt(714,656,526,50,"Каждая деталь приходит в отдельной коробке.",16,PALE)

func buy(i):
	if placed[i]!=SHOP or balance()<price(i):
		return
	placed[i] = SHIPPING
	arrival[i] = Time.get_unix_time_from_system()+3
	save_game()
	desk()
	say(TITLE[i]+" уже в пути. Можно заказать ещё что-нибудь.")

func status(i):
	return "Установлено" if installed(i) else STATE[placed[i]]

func deliver():
	var arrived := false
	for i in 4:
		if placed[i]==SHIPPING and Time.get_unix_time_from_system()>=arrival[i]:
			placed[i] = TRAY
			arrived = true
	if arrived:
		save_game()
		if mode=="desk" and dragging==-1:
			desk()
			say("Посылка в лотке справа. Перетащи коробку на коврик и нажми на неё.")
		elif mode=="shop":
			show_product(product)
		elif mode=="bench":
			bench.warn("Заказ уже в лотке. Можно вернуться к столу за посылкой.")

func footprint(i,boxed):
	if boxed:
		return Vector2(68,76)
	return [Vector2(125,124),Vector2(24,24),Vector2(54,67),Vector2(76,72)][i]

func free_spot(i,boxed,want):
	var half = footprint(i,boxed)
	var shift = Vector2(0,31) if i==0 and not boxed else Vector2.ZERO
	var best = Vector2.INF
	var score = INF
	var options = [want]
	for x in range(-464,335,20):
		for y in range(-60,352,20):
			options.append(Vector2(x,y))
	for option in options:
		var middle = (option+shift).clamp(MAT.position+half,MAT.end-half)
		var diff = (middle-shift).distance_squared_to(want)
		if diff>=score:
			continue
		var space = Rect2(middle-half,2*half)
		var good = true
		for j in 4:
			if i==j or installed(j) or placed[j]<BOX:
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
	var tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for side in ["LeftLid","RightLid"]:
		var flap = pack[i].get_node(side)
		tween.tween_property(flap,"rotation:z",flap.rotation.z,.35).from(0.)
	say("Коробка открыта. Перетащи деталь на коврик или нажми на неё.")
	save_game()

func place(i,want,boxed):
	var pos = free_spot(i,boxed,want)
	if not pos.is_finite():
		say("Здесь тесно. Сдвинь другую деталь к краю коврика.")
		arrange()
		return
	spots[i] = pos
	placed[i] = BOX if boxed else LOOSE
	arrange()
	save_game()
	desk()
	if boxed:
		say("Нажми на коробку, чтобы достать деталь.")
	else:
		say(["Открой плату щелчком. Из крупного плана всегда можно вернуться к столу.",
			"Положи чип на открытый сокет. Если рамка закрыта, сначала нажми на плату.",
			"Здесь радиатор, вентилятор и паста. Нажми на кулер, чтобы подготовить его.","Нажми на блок питания, чтобы испытать сборку под нагрузкой."][i])

func collect():
	var i = placed.find(TRAY)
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
	if TRAY in placed:
		return "Справа в лотке лежит заказ. Перетащи коробку на коврик."
	if OPEN in placed:
		return "Перетащи деталь из коробки на коврик."
	if BOX in placed:
		return "Нажми на коробку на коврике, чтобы распаковать её."
	if SHIPPING in placed:
		return "Заказ в пути. Можешь открыть магазин или заняться деталями на столе."
	if placed[0]!=LOOSE:
		return "Я Винтик. Открой магазин на мониторе. Для начала я бы взял плату, но выбирать тебе."
	if progress==2 and placed[1]!=LOOSE:
		return "Сокет открыт. Закажи процессор на мониторе и принеси его к плате."
	if progress==6 and placed[2]!=LOOSE:
		return "Процессор на месте. Термопаста приедет вместе с кулером."
	if progress==13:
		return "Кулер подключён. Нажми на плату, если хочешь проверить отпечаток пасты."
	return "Нажми на плату, чтобы продолжить сборку. Детали на коврике можно перемещать."

func refresh_message():
	if mode=="desk":
		bubble.text = message if tick<until else guidance()

func table_point(p):
	var world = Plane(Vector3.UP,6).intersects_ray(camera.project_ray_origin(p),camera.project_ray_normal(p))
	return Vector2(world.x,world.z)

func pick(p):
	if p.y>=630 or Rect2(1146,18,108,42).has_point(p):
		return -1
	for i in [3,2,1,0]:
		if installed(i) or placed[i]<TRAY:
			continue
		var boxed = placed[i]!=LOOSE
		var obj = pack[i] if boxed else objects[i]
		var center = camera.unproject_position(obj.global_position)
		var half = footprint(i,boxed)
		var height = 78 if boxed else [28,9,166,92][i]
		if not boxed and i==0:
			center.y+=24
			if installed(2):
				height = 125
		var area = Rect2(center-Vector2(half.x,half.y*.79+height*.62),Vector2(half.x*2,half.y*1.58+height*.62))
		if area.has_point(p):
			return i
	if Rect2(68,0,388,188).has_point(p):
		return 4
	if Rect2(504,93,164,159).has_point(p):
		return 5
	if Rect2(669,84,598,211).has_point(p):
		return 6
	return -1

func _process(dt):
	tick += dt
	if mode=="test" and testing:
		run_load(dt)
	deliver()
	if mode=="desk":
		set3d.Vintik.position = Vector3(-.048,.05+sin(tick*2.9)*.005,-.171)
		set3d.Vintik.rotation.y = .13*sin(tick*1.8)
		set3d.Eyes.scale.z = .1 if fmod(tick,4.3)<.13 else 1.
		refresh_message()
		var p = get_viewport().get_mouse_position()
		picked = pick(p)
		caption.visible = picked>=0 or dragging>=0
		if dragging>=0:
			caption.text = "Отпусти на коврике"
		elif picked>=0:
			caption.text = ["Магазин","Спросить Винтика","Лоток посылок"][picked-4] if picked>=4 else TITLE[picked]+("   /   Распаковать" if placed[picked]==BOX else "")
		caption.position = Vector2(clampf(p.x-205,2,868),clampf(p.y-50,6,582))

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		if mode=="chat" or mode=="settings":
			close_chat()
		elif mode in ["shop","reset","test"] or (mode=="bench" and bench.drag==""):
			back()
		elif dragging>=0:
			dragging = -1
			arrange()
		return
	if mode=="shop" and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT and e.position.x<676:
		preview.rotation.y += e.relative.x*.012
		preview.rotation.x = clampf(preview.rotation.x+e.relative.y*.012,-PI,PI)
	if mode!="desk":
		return
	if e is InputEventMouseMotion and dragging>=0:
		var point = table_point(e.position)+drag_offset
		var obj = objects[dragging] if placed[dragging]>=OPEN else pack[dragging]
		if placed[dragging]==OPEN:
			obj.scale = Vector3.ONE*1000
		obj.global_position = Vector3(point.x,35,point.y)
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
			4: storefront()
			5: chat()
			6: collect()
			0,1,2,3:
				dragging = i
				origin = p
				var base = pack[i].global_position if placed[i]!=LOOSE else objects[i].position
				drag_offset = Vector2(base.x,base.z)-table_point(p)
	elif dragging>=0:
		var i = dragging
		dragging = -1
		arrange()
		if p.distance_to(origin)<7:
			match placed[i]:
				TRAY: place(i,spots[i],true)
				BOX: unseal(i)
				OPEN: place(i,spots[i],false)
				LOOSE: open_part(i)
		elif not MAT.has_point(table_point(p)):
			say("Оставь деталь на зелёном коврике.")
		elif i in [1,2] and placed[i]==LOOSE and placed[0]==LOOSE and table_point(p).distance_to(spots[0])<108:
			if i==1 and progress!=2:
				say("Сначала открой рычаг и рамку на плате.")
			elif i==2 and progress<6:
				say("Перед установкой радиатора закрепи процессор в сокете.")
			else:
				open_part(0)
		else:
			place(i,table_point(p)+drag_offset,placed[i]<OPEN)

func select_power(value):
	watts = value
	show_product(3)

func diagnostics():
	mode = "test"
	last_fault = ""
	testing = false
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.52))
	panel(274,84,732,548,SHELL)
	txt(310,114,440,42,"Нагрузочный стенд",29,Color.WHITE,true)
	btn(837,113,134,"К столу",desk)
	txt(310,179,657,64,"БП на %d Вт. Выбери условную нагрузку стенда. Остальные узлы имитируются, твой ПК не участвует." % watts,17,PALE)
	btn(310,254,312,"Офис   /   240 Вт",start_test.bind(240))
	btn(656,254,312,"Игра   /   500 Вт",start_test.bind(500),true)
	panel(310,325,658,12,Color("37444c"))
	bar = ColorRect.new()
	layer.add_child(bar)
	bar.position = Vector2(310,325)
	bar.color = GOLD
	report = txt(310,369,649,148,"Для проверки установи процессор и радиатор. Если защита отключит питание, исправь причину и повтори тест.",19)
	btn(310,553,314,"Вернуть БП за $%d" % price(3),refund)
	btn(656,553,312,"Спросить Винтика",chat)
	pulse = ColorRect.new()
	layer.add_child(pulse)
	pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pulse.size = Vector2(1280,720)
	pulse.color = Color.TRANSPARENT

func fault():
	if progress<10 or progress==14:
		return "Стенд не запустился. Сначала установи процессор и радиатор."
	if load_w>watts:
		return "Питание отключилось. Нагрузка %d Вт превысила мощность БП %d Вт. Сработала защита. Верни блок и выбери более мощный." % [load_w,watts]
	if progress==10:
		return "Перегрев. Радиатор плохо прижат. Стенд отключился. На плате поочерёдно затяни оба винта."
	if progress<13:
		return "Перегрев. Вентилятор не работает. Стенд отключился. Закрепи вентилятор и подключи его к CPU_FAN1."
	var coverage = 0.0
	for d in bench.dots:
		if d.pos.length()<5:
			coverage += d.diameter
	if coverage<1.5:
		return "Перегрев. На центре крышки не хватает пасты. Питание отключено. Открой плату, проверь отпечаток и нанеси пасту заново."
	return ""

func start_test(load_value):
	if testing:
		return
	load_w = load_value
	test_fault = fault()
	test_clock = 0.0
	bar.color = GOLD
	testing = true

func run_load(dt):
	test_clock += dt
	var fraction = minf(test_clock/2.3,1.)
	bar.size = Vector2(658*fraction,12)
	var overload = load_w>watts and progress in [10,11,12,13]
	var shutdown = not test_fault.is_empty()
	var heat = shutdown and not overload and progress in [10,11,12,13]
	report.text = "Нагрузка   %d Вт" % roundi(fraction*load_w)
	if heat:
		report.text += "\nТемпература растёт. Охлаждение не справляется."
		bar.color = GOLD.lerp(Color("ff583b"),fraction)
		pulse.color = Color(1,.15,.03,fraction*.17)
	if (overload and fraction*load_w>watts) or fraction>=1:
		testing = false
		last_fault = test_fault
		report.text = test_fault if shutdown else "Стенд работает стабильно под нагрузкой %d Вт. Вентилятор подключён, перегрузки нет." % load_w
		if shutdown:
			bar.color = Color("ff795d")
			bar.size.x = 0
			pulse.color = Color(.01,.015,.018,.97)
			create_tween().tween_property(pulse,"color",Color.TRANSPARENT,.83)
		else:
			bar.color = Color("6adebb")

func refund():
	if testing or placed[3]!=LOOSE:
		return
	placed[3] = SHOP
	last_fault = ""
	save_game()
	desk()
	say("Вернул $%d. Теперь можно заказать другой блок." % price(3))

func chat():
	if bench.blocked or dragging!=-1 or (mode=="test" and testing):
		return
	if mode!="settings":
		previous_mode = mode
	mode = "chat"
	bench.paused = true
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.6))
	panel(284,86,712,548,SHELL)
	txt(322,119,264,52,"Винтик",30,GOLD,true)
	btn(630,118,180,"Настроить Gemini",settings)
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
	send = btn(811,523,146,"Спросить",func(): submit(question.text),true)
	txt(322,585,627,32,"Локальные подсказки без ИИ" if bot.key.is_empty() else "Вопрос и состояние сборки отправляются в Gemini",15,PALE)
	if not bot.answered.is_connected(show_answer):
		bot.answered.connect(show_answer)
	question.grab_focus()

func context_advice():
	if previous_mode=="test" and last_fault!="":
		return last_fault
	return guidance()

func submit(value):
	if value.strip_edges().is_empty() or send.disabled or mode!="chat":
		return
	send.disabled = true
	answer.text = "Думаю…"
	var catalog = {}
	for i in 4:
		catalog[IDS[i]] = {"name":product_name(i),"state":status(i),"price":price(i),"description":INFO[i]}
	var error = last_fault if previous_mode=="test" else (bench.feedback.text if working else "")
	bot.ask(value,{"catalog":catalog,"balance":balance(),"advice":context_advice(),"cooler_preparation":prep,
		"error":error,"board":bench.lesson.steps[progress][0],"screen":previous_mode,"paste_dots":bench.dots.size()})

func show_answer(value,source,_part):
	if mode!="chat":
		return
	send.disabled = false
	answer.text = source+"\n"+value
	answer.get_parent().scroll_vertical = 0
	pointed = IDS.find(_part)
	question.clear()

func close_chat():
	bot.cancel_request()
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
			var item = 0 if installed(pointed) else pointed
			var here = Vector2(260,130)
			if placed[item]>=TRAY:
				var model = objects[item] if placed[item]==LOOSE else pack[item]
				here = camera.unproject_position(model.global_position)
			beacon.position = (here-Vector2(145,48)).clamp(Vector2.ZERO,Vector2(990,585))
			beacon.text = TITLE[pointed]+"   /   "+status(pointed)
			beacon.show()
			beacon.create_tween().tween_property(beacon,"modulate:a",0.,1.).set_delay(4.)
	pointed = -1

func settings():
	bot.cancel_request()
	mode = "settings"
	new_layer()
	panel(0,0,1280,720,Color(0,0,0,.6))
	panel(284,68,712,588,SHELL)
	txt(322,96,622,50,"Gemini для разработки",27,Color.WHITE,true)
	txt(322,161,635,200,"Только для взрослых разработчиков в разрешённых регионах. Не подключай к игре для несовершеннолетних или если они могут получить к ней доступ. Для пользователей ЕЭЗ, Великобритании и Швейцарии нужен платный тариф.\n\nВ Google уйдут твой вопрос и состояние сборки. Бесплатный тариф допускает использование данных для улучшения сервисов. Не вводи личные данные.",16,PALE)
	btn(322,363,238,"Условия Google",func(): OS.shell_open("https://ai.google.dev/gemini-api/terms"))
	var confirm = CheckBox.new()
	confirm.text = "Мне есть 18 лет, условия использования выполняются"
	confirm.position = Vector2(322,419)
	layer.add_child(confirm)
	var secret = LineEdit.new()
	secret.secret = true
	secret.max_length = 180
	secret.placeholder_text = "Ключ Gemini API только на этот запуск"
	secret.position = Vector2(322,470)
	secret.size = Vector2(635,44)
	layer.add_child(secret)
	var enable = btn(762,554,195,"Подключить",func():
		bot.key = secret.text.strip_edges()
		secret.clear()
		chat(),true)
	enable.disabled = true
	var validate = func(_value):
		enable.disabled = not confirm.button_pressed or secret.text.strip_edges().length()<12
	secret.text_changed.connect(validate)
	confirm.toggled.connect(validate)
	btn(322,554,148,"Назад",chat)
	btn(487,554,245,"Отключить и забыть ключ",func():
		bot.key = ""
		chat())
