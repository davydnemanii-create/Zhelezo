extends Node

const CASES = preload("res://projects.ru.json")
const EXAM = 3
const FIRST_ORDER = 4
const SHELF = 10
const MINT = Color("74eabb")
const TASKS = "Нужны рабочие питание и охлаждение, монитор, клавиатура, мышь, Ethernet, установленная Windows, обновления и драйверы."
var w
var active = 0
var passed = []
var unlocked = false
var palette = 0
var current = 0
var report: Label

func setup(game):
	w = game

func entry(i):
	return CASES.data[i]

func exam():
	return active>=EXAM

func assignment():
	return entry(active)

func earned():
	var credits = 0
	for i in passed:
		credits += entry(i).reward
	return credits

func valid(data):
	if not data is Dictionary or not data.get("unlocked") is bool or not data.get("passed") is Array:
		return false
	if data.get("palette") not in [0.,1.,2.] or data.passed.size()>CASES.data.size():
		return false
	for i in data.passed+[data.get("active")]:
		if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(i) or i<0 or i>=CASES.data.size() or i!=floorf(i):
			return false
	return true

func snapshot():
	return {"active":active,"passed":passed,"unlocked":unlocked,"palette":palette}

func set_active(i):
	active = i
	if exam():
		w.speak = false
	w.bench.hints = w.speak
	w.bench.exam = exam()

func restore(saved):
	set_active(int(saved.get("active",0)))
	unlocked = unlocked or saved.get("unlocked",false)
	for n in saved.get("passed",[]):
		if int(n) not in passed:
			passed.append(int(n))
	palette = int(saved.get("palette",0))
	color_mat()

func color_mat():
	var desk = w.set3d.Desk
	for j in desk.mesh.get_surface_count():
		var base = desk.mesh.surface_get_material(j)
		if base.resource_name not in ["Workbench","Mat grid","Mat print"]:
			continue
		var mat = base.duplicate()
		if palette>0:
			var colors = ["254435","315375","7daccd"] if palette==1 else ["4d2b42","623950","e393a2"]
			mat.albedo_color = Color(colors[["Workbench","Mat grid","Mat print"].find(base.resource_name)])
		desk.set_surface_override_material(j,mat)

func style():
	var available = 1+int(earned()>=120)+int(earned()>=360)
	if available==1:
		report.text = "За первый выполненный заказ откроется синий коврик. При доходе $360 получишь бордовый."
		return
	palette = (palette+1)%available
	color_mat()
	w.save_game()
	w.desk()

func desktop_reached():
	if not unlocked:
		unlocked = true
		w.save_game()

func show_list(index=-1):
	if w.dragging>=0:
		return
	w.mode = "projects"
	current = active if index<0 else index
	w.new_layer()
	w.panel(0,0,1280,720,Color("060807dd"))
	w.panel(82,40,1116,636,w.SHELL)
	w.brand(454,76)
	w.txt(116,72,330,52,"Сборки и заказы",29,Color.WHITE,true)
	w.txt(668,81,348,41,"Репутация   %d / 3      ·      Доход   $%d" % [int(4 in passed)+int(5 in passed)+int(6 in passed),earned()],16,MINT,true)
	w.btn(1022,70,145,"К столу",w.desk)
	for i in CASES.data.size():
		var y = 153+i*62
		var button = w.btn(116,y,355,entry(i).name,show_list.bind(i),current==i)
		button.size.y = 53
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var badge = "Зачёт" if i in passed else ("На столе" if i==active else "")
		var label = w.txt(365,y+16,91,34,badge,14,Color("212624") if current==i else MINT,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.btn(116,597,355,"Сменить цвет коврика",style)
	var job = entry(current)
	w.panel(501,152,667,1,Color("343c39"))
	var kind = "Заказ" if current>=FIRST_ORDER else "Практика"
	w.txt(504,169,650,38,"%s    /    Бюджет $%d"%[kind,job.budget]+("    /    Оплата $%d"%job.reward if job.reward else ""),19,w.GOLD,true)
	w.txt(504,220,644,118,job.brief,19,Color.WHITE)
	w.txt(504,339,644,89,TASKS if current>0 else "При смене сборки стол сохранится автоматически. В «Сохранениях» можно оставить отдельную копию.",16,w.PALE)
	report = w.txt(504,447,636,134,"",17,MINT)
	if current>=FIRST_ORDER and not unlocked:
		report.text = "Заказы откроются после первого входа на рабочий стол установленной Windows."
	elif current==active:
		report.text = "На столе    /    Потрачено $%d    ·    Осталось $%d" % [job.budget-w.balance(),w.balance()]
		if active!=0:
			w.btn(504,597,206,"Новая попытка",confirm_reset)
		w.btn(725,597,431,"Проверить сборку" if current<FIRST_ORDER else "Сдать заказ",review,true)
	else:
		var data = w.read_save(SHELF+current)
		var title = "Начать сборку"
		if not data.is_empty():
			title = "Вернуть на стол"
			report.text = "Сохранено   %s    ·    Остаток $%d" % [str(data.get("saved","")).left(16),int(data.balance) if typeof(data.get("balance")) in [TYPE_FLOAT,TYPE_INT] else 0]
		w.btn(504,597,652,title,switch_to.bind(current),true)

func confirm_reset():
	w.new_layer()
	w.panel(0,0,1280,720,Color("060807dd"))
	w.panel(310,202,660,310,w.SHELL)
	w.txt(350,238,570,50,"Начать эту сборку заново?",25,Color.WHITE,true)
	w.txt(350,308,575,107,"Покупки и система текущего проекта будут заменены. Сначала сделай копию в «Сохранениях», если хочешь вернуться. Остальные проекты останутся на месте.",17,w.PALE)
	w.btn(350,437,256,"Отмена",show_list)
	w.btn(621,437,301,"Новая попытка",switch_to.bind(active,true),true)

func switch_to(index,reset=false):
	if index>=FIRST_ORDER and not unlocked:
		return
	if not reset and not w.save_game(SHELF+active):
		report.text = "Не удалось сохранить текущий стол. Сборка осталась открыта."
		return
	var slot = SHELF+index
	var old_color = palette
	if not reset and FileAccess.file_exists(w.slot_path(slot)):
		if not w.restore(slot):
			report.text = "Не удалось прочитать проект. Текущая сборка осталась на месте."
			return
		palette = old_color
		color_mat()
	else:
		w.clear_work()
		set_active(index)
	var ok = w.save_game()
	w.desk()
	if not ok:
		w.say("Автосохранение недоступно. Проверь свободное место.")

func issues():
	var result = []
	var r = w.rear
	var os_pc = r.bios.system
	var job = assignment()
	if w.balance()<0:
		result.append("Бюджет")
	if not w.mounted[0] or not w.mounted[3] or r.fault()!="":
		result.append("Сборка и запуск")
	if r.signal_fault()!="" or not r.bios.mouse() or not r.bios.keyboard() or not os_pc.online():
		result.append("Периферия и сеть")
	if active in [2,5,6] and (r.ports.find(r.GPU_HDMI)<0 or not w.mounted[w.GPU] or w.watts<w.entry(w.GPU).psu):
		result.append("Видеокарта, её питание и выход")
	if active in [2,5,6] and (w.modules.slots[1]!=w.modules.SEATED or w.modules.slots[3]!=w.modules.SEATED):
		result.append("Два канала памяти")
	if active in [5,6] and w.radeon_card():
		result.append("Заказчик выбрал GeForce RTX")
	if active==5 and w.entry(w.GPU).ram<12:
		result.append("Объём видеопамяти")
	if active==5 and w.modules.capacity()<32:
		result.append("Для 3D нужно от 32 ГБ памяти")
	if active==5 and w.watts<650:
		result.append("Для 3D нужен БП от 650 Вт")
	if active==4:
		if r.ports[r.NETWORK]<0:
			result.append("Проводная сеть")
		if w.choices[w.CASE]!=1:
			result.append("Цвет корпуса")
		if true in w.inside.flipped or not w.inside.connected[6] or not w.inside.connected[8]:
			result.append("Индикаторы корпуса")
	if w.modules.stage!=w.modules.REPLACED or w.modules.film or false in w.modules.bolts:
		result.append("Крепление и охлаждение SSD")
	if os_pc.data.step!=os_pc.FINISHED or (r.bios.usb and os_pc.media()):
		result.append("Загрузка установленной Windows")
	if os_pc.data.update!=3:
		result.append("Обновления")
	if os_pc.data.packages[0]!=2 or os_pc.package_state(os_pc.graphics_driver())!=2:
		result.append("Драйверы чипсета и графики")
	for app in job.apps:
		if os_pc.data.packages[int(app)]!=2:
			result.append(os_pc.PACKAGES[int(app)][0])
	if active==6 and os_pc.free_space()<0:
		result.append("Место на SSD")
	if active==EXAM and (os_pc.data.file=="" or os_pc.data.file!=os_pc.data.backup):
		result.append("Заметка и резервная копия")
	return result

func review():
	var missing = issues()
	if not missing.is_empty():
		report.text = "Проверь темы\n"+"   ·   ".join(missing.slice(0,5))
		if missing.size()>5:
			report.text += "\nИ ещё %d. Повтори проверку после исправлений." % (missing.size()-5)
		return
	var repeat = active in passed
	if not repeat:
		passed.append(active)
	w.save_game()
	show_list()
	report.text = ["Проверка пройдена. Система готова к работе.","Офисный ПК готов. Документы можно открывать в LibreOffice.","Игровой ПК готов. Память и видеовыход подключены правильно.","Экзамен сдан. Сборка работает, заметка и её копия совпадают.","Ирина    /    Белый корпус отлично подошёл. Обе программы на месте, индикаторы работают.","Максим    /    Есть 12 ГБ видеопамяти и Blender. Могу приступать к проекту.","Роман    /    Dota 2 есть в библиотеке, монитор подключён к RTX. Спасибо!"][active]
	if assignment().reward:
		report.text += "\n"+("Этот заказ уже оплачен." if repeat else "Получено $%d."%assignment().reward)
