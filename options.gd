extends Node

const PATH = "user://workshop-options.json"
const SPEEDS = [.65,1.,1.45]
var w
var reduced := false
var speed := 1
var volume := 1
var large := false
var player := AudioStreamPlayer.new()
var buttons := []
var screen_button: Button
var sample: Label

func setup(game):
	w = game
	add_child(player)
	# Felted switch. Smooth both the attack and the random contact noise.
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var pcm = PackedByteArray()
	pcm.resize(3968)
	var random = RandomNumberGenerator.new()
	random.seed = 51
	var contact := 0.
	var filtered := 0.
	for i in 1984:
		var t = i/22050.
		contact = lerpf(contact,random.randf_range(-1.,1.),.18)
		filtered = lerpf(filtered,contact,.13)
		var envelope = (1.-exp(-t*520.))*exp(-t*85.)
		var body = sin(TAU*(282.*t-620.*t*t)) + .32*sin(TAU*419.*t)
		pcm.encode_s16(i*2,int(5100.*envelope*(.65*body+1.4*filtered)))
	stream.data = pcm
	player.stream = stream
	if w.save_enabled and FileAccess.file_exists(PATH):
		var f = FileAccess.open(PATH,FileAccess.READ)
		if f and f.get_length()<1024:
			var data = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				reduced = data.get("reduced")==true
				large = data.get("large")==true
				for field in ["speed","volume"]:
					if typeof(data.get(field)) in [TYPE_FLOAT,TYPE_INT]:
						set(field,clampi(int(data[field]),0,2))
	apply()

func apply():
	w.bench.sensitivity = SPEEDS[speed]
	w.bench.reduced = reduced
	w.bench.copy.add_theme_font_size_override("font_size",21 if large else 19)
	w.bench.tip.add_theme_font_size_override("font_size",16 if large else 15)
	player.volume_db = [-80,-13,-3][volume]

func click():
	if volume:
		player.play()

func choose(field,index):
	match field:
		"help":
			w.speak = index==0 and not w.projects.exam()
			w.bench.hints = w.speak
			w.save_game()
		"reduced": reduced = index==1
		"large": large = index==1
		"speed": speed = index
		"volume": volume = index
	apply()
	if w.save_enabled:
		var f = FileAccess.open(PATH,FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"speed":speed,"volume":volume,"large":large,"reduced":reduced}))
	refresh()
	click()

func refresh():
	for b in buttons:
		b.queue_free()
	buttons.clear()
	var fields = [
		["help","Советы Винтика",["Вести меня","По запросу"],int(not w.speak)],
		["large","Текст подсказок",["Обычный","Крупный"],int(large)],
		["reduced","Анимация",["Плавная","Сокращённая"],int(reduced)],
		["speed","Скорость обзора",["Низкая","Средняя","Высокая"],speed],
		["volume","Звук кнопок",["Выкл.","Тихо","Громко"],volume]
	]
	for row in fields.size():
		var field = fields[row]
		var y = 173+row*67
		buttons.append(w.txt(289,y+9,227,35,field[1],18,Color.WHITE,true))
		var width = 460./field[2].size()
		for k in field[2].size():
			buttons.append(w.btn(540+width*k,y,width-9,field[2][k],choose.bind(field[0],k),field[3]==k))
	sample.add_theme_font_size_override("font_size",19 if large else 16)
	if w.projects.exam():
		sample.text = "В этом режиме советы Винтика отключены."
		return
	sample.text = "Я подскажу, куда подключить кабели." if w.speak else "Нажми на Винтика, когда понадобится подсказка."

func open():
	if w.dragging>=0 or w.mode!="desk":
		return
	w.mode = "settings"
	w.new_layer()
	buttons.clear()
	w.panel(0,0,1280,720,Color(0,0,0,.58))
	w.panel(248,59,784,602,w.SHELL)
	w.brand(636,91)
	w.txt(288,89,332,52,"Настройки",30,Color.WHITE,true)
	w.btn(852,89,139,"К столу",close)
	w.panel(289,148,702,1,Color("414b47"))
	sample = w.txt(290,509,702,54,"",16,w.PALE)
	w.panel(289,563,702,1,Color("414b47"))
	w.txt(289,593,388,36,"Режим экрана   /   F11",18,Color.WHITE,true)
	screen_button = w.btn(720,585,271,"",w.toggle_fullscreen)
	refresh()
	_process(0.)
	click()

func _process(_delta):
	if w and w.mode=="settings" and is_instance_valid(screen_button):
		screen_button.text = "Вернуть окно" if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else "На весь экран"

func close():
	if w.mode!="settings":
		return
	click()
	if not reduced:
		w.mode = "closing"
		var t = w.layer.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(w.layer,"modulate:a",0.,.15)
		t.tween_property(w.layer,"position:y",15.,.15)
		await t.finished
	w.desk()
