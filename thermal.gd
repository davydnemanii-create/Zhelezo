extends RefCounted

# Lumped heat capacities (J/K) and conductances (W/K) for a teaching model.
# Coefficients and safety limits are game calibration, not sensor readings.
const PROFILES = ["Авто","Тихо","100 %","Стоп"]
const DEFAULT = {"vent":false,"profile":0,"room":24.,"air":24.,"cpu":24.,"gpu":24.,"sink":24.}
var w
var vent = false
var profile = 0
var room = 24.
var air = 24.
var cpu = 24.
var gpu = 24.
var sink = 24.
var speed = 0.
var limit = 1.
var tripped = false
var watts = 0.
var samples = PackedVector2Array()
var elapsed = 0.
var meter
var readout
var picker
var graph

func _init(game):
	w = game

func snapshot():
	return {"vent":vent,"profile":profile,"room":room,"air":air,"cpu":cpu,"gpu":gpu,"sink":sink}

func valid(s):
	if not s is Dictionary or not s.get("vent") is bool:
		return false
	for key in ["room","air","cpu","gpu","sink","profile"]:
		var v = s.get(key)
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v):
			return false
		if key=="profile":
			if v!=int(v) or v<0 or v>=PROFILES.size():
				return false
		elif v<15 or v>125:
			return false
	return true

func restore(s=DEFAULT):
	for key in DEFAULT:
		set(key,int(s[key]) if key=="profile" else s[key])
	speed = 0.
	limit = 1.
	tripped = false
	elapsed = 0.
	samples.clear()

func rpm():
	return roundi(w.entry(2).rpm*speed)

func paste():
	var coverage = 0.
	for d in w.bench.dots:
		if d.pos.length()<5:
			coverage += d.diameter
	return coverage

func advance(dt,active,cpu_load,gpu_load):
	if dt<=0:
		return
	var liquid = w.cooling.liquid()
	var wires = w.cooling.state
	var front = liquid and wires.site==1
	var hub = active and wires.hub>=0
	var connected = active and w.progress==13 and (not liquid or wires.fans>=0)
	var contact = 5.7 if liquid else 5.1
	var coverage = paste()
	if coverage<1.5 or w.progress==10 or (liquid and not wires.peeled):
		contact = .49
	elif liquid and wires.bolts<4:
		contact = .65+wires.bolts*.48
	elif coverage<2.6:
		contact *= .74
	if liquid and (wires.pump<0 or not active):
		contact = minf(contact,.24)
	elif liquid and wires.pump!=1:
		contact *= .54
	var spec = w.entry(1)
	var peak = float(spec.get("turbo",spec.tdp*1.22))
	var gpu_w = w.entry(w.GPU).draw if w.mounted[w.GPU] else 0.
	# Six simulated seconds per second, integrated in bounded increments.
	var remaining = minf(dt,3.)*6.
	while remaining>.000001:
		var h = minf(remaining,.04)
		remaining -= h
		var target = [.24+.76*smoothstep(36.,83.,cpu),.32,1.,0.][profile] if connected else 0.
		speed = move_toward(speed,target,h*.23)
		limit = 1.-.68*smoothstep(91.,102.,cpu) if active else 1.
		watts = (9.+(peak-9.)*cpu_load)*limit if active else 0.
		var graphics = gpu_w*(.035+.965*gpu_load)*(1.-.56*smoothstep(84.,96.,gpu)) if active else 0.
		var flow = (cpu-sink)*contact
		var fan = speed*w.entry(2).rpm/1800.
		var conductance = 1.05+pow(fan,.75)*(12.2 if liquid else 7.9*w.entry(2).fan/120.)
		var radiator = (sink-(room if front else air))*conductance
		var video = (gpu-air)*(1.1+(gpu_w/54. if active else 0.))
		var exhaust = (air-room)*(7.+(27. if hub else 0.)+fan*(12. if liquid else 3.))
		cpu += h*(watts-flow)/9.
		gpu += h*(graphics-video)/66.
		sink += h*(flow-radiator)/(294. if liquid else 146.)
		air += h*(radiator+video-exhaust+(21. if active else 0.))/112.
		room += h*((21. if vent else 24.)-room+(watts+graphics)*(.002 if vent else .012))/65.
		if active and (cpu>=104. or gpu>=99.):
			tripped = true
			break

func status():
	return "Защита" if tripped else ("Троттлинг %d %%"%roundi(100*(1.-limit)) if limit<.99 else "Штатно")

func shutdown_note():
	var video = ", GPU %.0f °C"%gpu if w.mounted[w.GPU] else ""
	var note = w.mount_warning() if w.fault(0)!="" else "Проверь обдув, прижим и профиль вентиляторов."
	return "Защита отключила ПК. ЦП %.0f °C%s. "%[cpu,video]+note

func cycle():
	profile = (profile+1)%PROFILES.size()
	picker.text = "Вентиляторы   /   "+PROFILES[profile]
	w.save_game()

func panel():
	w.panel(24,24,462,202,w.SHELL)
	meter = w.txt(42,38,430,36,"",19,w.GOLD,true)
	readout = w.txt(42,162,429,62,"",15,w.PALE)
	graph = Control.new()
	graph.position = Vector2(43,80)
	graph.size = Vector2(424,76)
	graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.layer.add_child(graph)
	graph.draw.connect(plot)
	picker = w.btn(25,239,262,"Вентиляторы   /   "+PROFILES[profile],cycle)
	w.btn(299,239,187,"Снять нагрузку",w.stop_test)
	update_meter(0.)

func update_meter(dt):
	elapsed += dt
	if elapsed<.1 and dt>0:
		return
	elapsed = fmod(elapsed,.1)
	samples.append(Vector2(cpu,gpu))
	if samples.size()>121:
		samples.remove_at(0)
	graph.queue_redraw()
	var video = "GPU  %.0f °C"%gpu if w.mounted[w.GPU] else "GPU  —"
	meter.text = "ЦП  %.0f °C     %s     %d об/мин"%[cpu,video,rpm()]
	meter.add_theme_color_override("font_color",Color("ff876c") if limit<.99 or tripped else w.GOLD)
	readout.text = "Комната %.1f°    Корпус %.1f°    %s %.1f°\nЦП %.0f Вт    ·    %s    ·    Время ×6"%[room,air,"СЖО" if w.cooling.liquid() else "Кулер",sink,watts,status()]

func plot():
	for level in [40,70,100]:
		var y = 76-(level-15)*.78
		graph.draw_line(Vector2(0,y),Vector2(398,y),Color("3e4b46"))
		graph.draw_string(ThemeDB.fallback_font,Vector2(400,y+4),str(level),HORIZONTAL_ALIGNMENT_LEFT,-1,12,w.PALE)
	if samples.size()<2:
		return
	for i in (2 if w.mounted[w.GPU] else 1):
		var line = PackedVector2Array()
		for j in samples.size():
			line.append(Vector2(397-(samples.size()-1-j)*3.3,76-(samples[j][i]-15)*.78))
		graph.draw_polyline(line,w.GOLD if i==0 else Color("acacff"),2.,true)
