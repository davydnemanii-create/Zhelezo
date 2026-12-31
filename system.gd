extends Node

# All files, downloads and disks are values in the workshop save. No host paths.
const SETUP_GUIDE = "https://support.microsoft.com/en-gb/windows/deployment/install-upgrade/reinstall-windows-with-the-installation-media"
const UPDATE_GUIDE = "https://support.microsoft.com/en-us/windows/hardware/drivers/automatically-get-recommended-and-updated-hardware-drivers"
const PACKAGES = [
	["Чипсет B650","amd.com","https://www.amd.com/en/support/downloads/drivers.html/chipsets/am5/b650.html"],
	["Графика Radeon","amd.com","https://www.amd.com/en/support/downloads/drivers.html/processors/ryzen/ryzen-7000-series/amd-ryzen-5-7600x.html"],
	["GeForce RTX","nvidia.com","https://www.nvidia.com/en-us/drivers/"],
	["LibreOffice","libreoffice.org","https://www.libreoffice.org/get-help/system-requirements/"],
	["VLC","videolan.org","https://www.videolan.org/vlc/download-windows.html"],
	["Blender","blender.org","https://www.blender.org/download/requirements/"],
	["Steam","store.steampowered.com","https://store.steampowered.com/about/download.asp"],
	["Dota 2","Библиотека Steam   /   60 ГБ","https://store.steampowered.com/app/570/Dota_2/"],
	["Counter-Strike 2","Библиотека Steam   /   85 ГБ","https://store.steampowered.com/app/730/CounterStrike2/"]
]
const APPS = ["Проводник","Драйверы","Обновления","Программы","Диспетчер задач","Steam и игры"]
const ACCENTS = ["19d398","6cd5ff","74eabb","b1bef9","fb9e91","74c9f0"]
const MINT = Color("74eabb")
const PANEL = Color("212624")
const DARK = Color("111414")
const FINISHED = 4
const REBOOT = 2
var w
var bios
var rear
var data = {}
var running = [false,false,false,false,false,false]
var page = -1
var task_meter
var note: Label
var selected = -1
var copying = false
var progress = 0.
var progress_bar: ColorRect
var progress_text: Label
var folder_open = false
var document: LineEdit

func setup(game,firmware):
	w = game
	bios = firmware
	rear = bios.rear
	restore({})

func restore(saved):
	data = {"step":0,"update":0,"packages":[0,0,0,0,0,0,0,0,0],"folder":false,"file":"","backup":"","trash":"","blocked":false,"wifi":false,"uhd":0}
	if not saved.is_empty():
		data = saved.duplicate(true)
		data.wifi = saved.get("wifi",false) and w.entry(0).wifi
		data.uhd = int(saved.get("uhd",0))
		data.step = int(saved.step)
		data.update = int(saved.update)
		for i in saved.packages.size():
			data.packages[i] = int(saved.packages[i])
		while data.packages.size()<PACKAGES.size():
			data.packages.append(0)
	stop()

func valid_save(d):
	if not d is Dictionary or d.get("step") not in [0.,1.,2.,3.,4.] or d.get("update") not in [0.,1.,2.,3.]:
		return false
	if d.has("uhd") and (typeof(d.uhd) not in [TYPE_INT,TYPE_FLOAT] or float(d.uhd) not in [0.,1.,2.]):
		return false
	if not d.get("packages") is Array or d.packages.size() not in [6,PACKAGES.size()]:
		return false
	for state in d.packages:
		if state not in [0.,1.,2.]:
			return false
	for key in ["file","backup","trash"]:
		if not d.get(key) is String or d[key].length()>80:
			return false
	return d.get("wifi",false) is bool and d.get("folder") is bool and d.get("blocked") is bool

func stop():
	running.fill(false)
	copying = false
	page = -1
	selected = -1
	folder_open = false

func online():
	return rear.ports[rear.NETWORK]>=0 or (w.entry(0).wifi and data.wifi)

func graphics_driver():
	return 1 if rear.onboard() or w.radeon_card() else 2

func media():
	return rear.ports[rear.MEDIA]>=0

func frame():
	w.new_layer()
	var sky = ColorRect.new()
	sky.size = Vector2(1280,720)
	var paint = ShaderMaterial.new()
	paint.shader = preload("res://wallpaper.gdshader")
	sky.material = paint
	w.layer.add_child(sky)
	w.panel(0,653,1280,67,Color("121414fa"))
	w.btn(15,665,163,"Выключить",rear.open)
	w.btn(189,665,170,"Перезапуск",bios.start)
	note = w.txt(380,656,695,62,"",15,w.PALE)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	w.txt(1092,673,183,33,"Учебный ПК",17,MINT,true)

func action(x,y,width,label,callback,accent=false):
	var button = w.btn(x,y,width,label,callback,accent)
	if not bios.mouse():
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button

func boot(from_usb):
	stop()
	bios.phase = bios.SYSTEM
	w.blend_view()
	if from_usb:
		installer()
	else:
		w.projects.desktop_reached()
		if data.update==REBOOT:
			data.update = 3
			w.save_game()
		desktop()

func installer(just_finished=false):
	frame()
	w.panel(144,65,992,519,PANEL)
	w.txt(191,104,887,58,"Установка Windows 11",32,Color.WHITE,true)
	var installed = data.step==FINISHED and bios.has_ssd()
	if installed:
		w.txt(192,196,874,89,"Установка завершена. Для первого входа запусти Windows с SSD." if just_finished else "Windows уже установлена. Компьютер снова загрузился с флешки.",24,w.GOLD,true)
		w.txt(192,324,851,111,"Перезапусти ПК, войди в BIOS по Delete и выбери SSD M.2. Или выключи ПК и отсоедини флешку.",20,w.PALE)
		action(192,488,337,"Перезапустить ПК",bios.start,true)
		return
	w.txt(192,166,848,52,"Куда установить систему?",20,w.PALE)
	var disk = "Диск 0     /     NVMe     ·     Нет накопителя"
	if bios.has_ssd():
		disk = "Диск 0     /     " + w.product_name(w.SSD) + "     /     "+("Системный раздел" if data.step>0 else "Незанятое пространство")
	for i in 2:
		var label = disk if i==0 else "Диск 1     /     USB    ·    32 ГБ     /     Установочный носитель"
		var row = action(190,231+i*74,900,label,select_disk.bind(i),selected==i)
		row.size.y = 59
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.disabled = i==0 and not bios.has_ssd()
	w.txt(192,399,874,77,"Разделы создаются внутри симулятора. Реальные диски компьютера не изменятся.",17,w.PALE)
	action(755,491,334,"Продолжить установку" if data.step>0 else "Установить",install,true)
	if not bios.has_ssd():
		note.text = "SSD не обнаружен. Выключи ПК, проверь посадку и защёлку M.2."
	elif data.step>0:
		note.text = "Установка прервана. Выбери тот же SSD, чтобы продолжить."

func select_disk(i):
	selected = i
	installer()
	note.text = "Выбран накопитель для Windows." if i==0 else "Это флешка с установочными файлами."

func install():
	if selected<0:
		note.text = "Сначала выбери диск."
		return
	if selected==1:
		note.text = "Нельзя установить систему на ту же флешку, с которой запущен установщик. Выбери SSD."
		return
	if not bios.has_ssd() or data.step==FINISHED:
		return
	frame()
	copying = true
	progress = data.step
	w.panel(195,146,890,360,PANEL)
	w.txt(241,195,790,62,"Windows 11     /     Установка",29,Color.WHITE,true)
	progress_text = w.txt(242,282,778,60,"",20,MINT,true)
	w.panel(242,356,795,10,DARK)
	progress_bar = ColorRect.new()
	progress_bar.position = Vector2(242,356)
	progress_bar.color = MINT
	w.layer.add_child(progress_bar)
	w.txt(242,405,792,60,"После копирования загрузись с SSD. Прогресс сохраняется после каждого этапа.",16,w.PALE)
	_process(0.)

func _process(dt):
	if w.mode=="boot" and bios.phase==bios.SYSTEM and page==4 and is_instance_valid(task_meter):
		update_meter()
	if not copying or w.mode!="boot" or bios.phase!=bios.SYSTEM:
		return
	progress = minf(FINISHED,progress+dt*(3. if w.options.reduced else .84))
	if int(progress)!=data.step:
		data.step = int(progress)
		w.save_game()
	progress_bar.size = Vector2(795*progress/FINISHED,10)
	progress_text.text = ["Подготовка разделов","Копирование файлов","Установка компонентов","Подготовка к запуску","Готово"][data.step]+"    ·    %d %%" % int(progress*25)
	if data.step==FINISHED:
		copying = false
		installer(true)
		note.text = "Установка завершена. Перезапусти ПК и выбери SSD в BIOS."

func desktop(app=-1,message=""):
	frame()
	page = app
	for i in APPS.size():
		var y = 36+i*71
		var icon = action(27,y,214,APPS[i],desktop.bind(i),app==i)
		icon.size.y = 55
		icon.alignment = HORIZONTAL_ALIGNMENT_LEFT
		w.panel(31,y+12,4,31,Color(ACCENTS[i]))
	var link = "Ethernet подключён" if rear.ports[rear.NETWORK]>=0 else ("Wi-Fi подключён" if online() else "Нет сети")
	w.txt(29,592,214,47,link,16,MINT if online() else w.GOLD,true)
	if app<0:
		w.txt(300,399,767,85,"Рабочий стол",42,Color.WHITE,true)
		w.txt(302,475,821,72,"Windows 11    /    %s    /    %d ГБ DDR5" % [w.Catalog.video(w.entry(1)) if rear.onboard() else w.entry(w.GPU).short,w.modules.capacity()],20,Color.WHITE)
		note.text = "Открой драйверы и центр обновления. Переключайся между приложениями слева."
	else:
		w.panel(267,36,977,588,w.SHELL)
		w.txt(300,60,725,56,APPS[app],27,Color.WHITE,true)
		action(1081,57,132,"Закрыть",desktop)
		w.panel(298,120,915,1,Color("414b47"))
		match app:
			0: files()
			1: downloads(0)
			2: updates()
			3: downloads(3)
			4: tasks()
			5: downloads(6)
	if message!="":
		note.text = message
	if not bios.mouse():
		note.text = "Мышь отключена. Используй Tab и Enter или подключи мышь."
	if not bios.mouse() and not bios.keyboard():
		note.text = "Устройства ввода не подключены. Выключи ПК и подключи клавиатуру или мышь."

func free_space():
	# Simplified capacity after formatting, Windows and utilities.
	return int(w.entry(w.SSD).gb*.931)-41-60*int(data.packages[7]>0)-85*int(data.packages[8]>0)

func uses_uhd(i):
	return i==1 and w.intel() and (rear.onboard() or not w.radeon_card())

func package_state(i):
	return data.uhd if uses_uhd(i) else data.packages[i]

func set_package(i,state):
	if uses_uhd(i):
		data.uhd = state
	else:
		data.packages[i] = state

func package_info(i):
	if w.intel():
		if i==0:
			return ["Чипсет B760","intel.com"]
		if uses_uhd(i):
			return ["Графика Intel UHD","intel.com"]
	return PACKAGES[i]

func downloads(start):
	w.txt(302,144,904,47,"Игровая библиотека    /    Свободно %d ГБ"%free_space() if start==6 else "Выбери сайт производителя, затем установи загруженный пакет.",17,w.PALE)
	for j in 3:
		var i = start+j
		var y = 195+j*93
		var state = package_state(i)
		var item = package_info(i)
		w.panel(300,y,912,81,DARK)
		w.txt(320,y+10,380,36,item[0],19,Color.WHITE,true)
		w.txt(321,y+44,365,30,item[1],15,MINT)
		w.txt(652,y+26,190,36,["Не загружено","Загружено","Установлено"][state],16,MINT if state==2 else w.PALE)
		if i>=3 and state==2:
			action(818,y+19,164,"Запустить",launch.bind(i-3),true)
		action(994,y+19,198,["Скачать","Установить","Удалить"][state],package.bind(i),state==1)
	if start==0:
		w.txt(303,489,886,50,"Реклама     /     driver-fast.example     ·     «Все драйверы за один клик»",16,w.GOLD)
		action(303,534,290,"Открыть предложение",warning)
		note.text = "Для платы нужен чипсет "+("B760" if w.intel() else "B650")+". Драйвер графики выбирай по модели видеоустройства."
	elif start==6:
		w.txt(303,493,886,85,"Установи и запусти клиент Steam, затем выбери игру. Запуск имитирует нагрузку на сборку. Игровые файлы на настоящий ПК не скачиваются.",17,w.PALE)
	else:
		w.txt(303,502,877,75,"Запущенные приложения видны в диспетчере задач. Перед удалением программы заверши её процесс.",17,w.PALE)
		note.text = "Игровые загрузки не используют интернет и не устанавливают файлы на твой компьютер."

func package(i):
	if i>=7 and data.packages[i]!=2 and not running[3]:
		note.text = "Сначала установи и запусти клиент Steam."
		return
	if i==6 and data.packages[i]==2 and (data.packages[7]>0 or data.packages[8]>0):
		note.text = "Сначала удали игры и их загруженные пакеты из библиотеки."
		return
	match package_state(i):
		0:
			if not online():
				note.text = "Подключи Ethernet или включи Wi-Fi в центре обновления." if w.entry(0).wifi else "Подключи Ethernet в разделе «Периферия»."
				return
			set_package(i,1)
		1:
			if i==1 and w.entry(1).graphics=="" and (uses_uhd(i) or not w.radeon_card()):
				note.text = "У процессора нет встроенной графики. Выбери драйвер видеокарты."
				return
			if i==2 and (not w.mounted[w.GPU] or w.radeon_card()):
				note.text = "Установщик NVIDIA не нашёл GeForce. Проверь модель графического устройства."
				return
			set_package(i,2)
		2:
			if i>=3 and running[i-3]:
				note.text = "Программа открыта. Заверши процесс в диспетчере задач."
				return
			set_package(i,0)
	w.save_game()
	desktop(page,package_info(i)[0]+"    /    "+["Пакет удалён","Загрузка завершена. Теперь запусти установку.","Установка завершена"][package_state(i)])

func warning():
	desktop(1)
	w.panel(267,36,977,588,Color("121414fa"))
	w.txt(342,135,782,64,"Неизвестный издатель",29,w.GOLD,true)
	w.txt(344,233,770,119,"driver-fast.example предлагает запустить файл Drivers_All.exe. Это адрес из рекламы. Как поступишь?",21,Color.WHITE)
	action(345,412,306,"Запустить файл",block)
	action(670,412,374,"Отменить",desktop.bind(1,"Отмена. Для драйверов выбирай сайт производителя оборудования."))

func block():
	data.blocked = true
	w.save_game()
	desktop(1,"Учебная защита остановила неизвестный файл. Проверь домен и издателя перед запуском.")

func toggle_wifi():
	if w.entry(0).wifi:
		data.wifi = not data.wifi
		w.save_game()
		desktop(2,"Wi-Fi мастерской подключён." if data.wifi else "Wi-Fi отключён.")

func updates():
	w.txt(302,162,884,53,"Центр обновления Windows",25,Color.WHITE,true)
	w.txt(302,250,876,102,["Новые обновления ещё не проверялись.","Доступно накопительное обновление Windows 11.","Для завершения установки перезапусти компьютер.","Обновления установлены. Система актуальна."][data.update],21,MINT)
	action(303,394,367,["Проверить обновления","Скачать и установить","Перезапустить сейчас","Проверить ещё раз"][data.update],update_system,true)
	if w.entry(0).wifi:
		action(688,394,490,"Отключить Wi-Fi" if data.wifi else "Подключить Wi-Fi мастерской",toggle_wifi)
	else:
		w.txt(688,405,482,50,"На плате нет Wi-Fi. Используй кабель LAN.",17,w.PALE)
	note.text = "Состояние сети    /    "+("Подключено" if online() else "Кабель отключён")

func update_system():
	if data.update==REBOOT:
		bios.start()
		return
	if not online():
		note.text = "Нет подключения. Включи Wi-Fi или проверь LAN." if w.entry(0).wifi else "Нет подключения. Проверь сетевой кабель."
		return
	data.update = mini(data.update+1,3)
	w.save_game()
	desktop(2,"Проверка завершена." if data.update==3 else "")

func launch(index):
	if data.packages[index+3]!=2:
		return
	if index>=4 and not running[3]:
		note.text = "Для запуска игры нужен работающий Steam."
		return
	if index in [2,4,5] and package_state(graphics_driver())!=2:
		note.text = "В симуляторе для 3D нужен драйвер активной графики. Открой «Драйверы»."
		return
	if index in [2,4,5]:
		var demand = w.simulated_load()
		var problem = w.fault(demand)
		if problem!="":
			rear.open(problem)
			return
	if index==3:
		running[index] = true
		desktop(5,"Клиент Steam запущен. Можно установить игры.")
		return
	running[index] = true
	desktop(4,PACKAGES[index+3][0]+" запущен. Нагрузка и температуры условные.")

func finish(index):
	if index==3 and (running[4] or running[5]):
		note.text = "Сначала закрой запущенные игры."
		return
	running[index] = false
	desktop(4,"Процесс завершён. Теперь приложение можно удалить.")

func cpu_usage():
	var cpu = 4.
	for i in running.size():
		if running[i]:
			cpu += [6.,10.,73.,3.,36.,49.][i]*6./w.entry(1).cores
	return minf(100.,cpu)

func gpu_usage():
	return .96 if running[4] or running[5] else (.61 if running[2] else .037)

func update_meter():
	var heat = w.thermal
	var video = "   GPU %d °C"%roundi(heat.gpu) if w.mounted[w.GPU] else ""
	task_meter.text = "ЦП %d %%   %d °C%s    %d об/мин     %s"%[roundi(cpu_usage()),roundi(heat.cpu),video,heat.rpm(),heat.status()]

func tasks():
	var memory = 3.
	for i in running.size():
		if running[i]:
			memory += [1.,.5,6.,.5,4.,8.][i]
	var capacity = w.modules.capacity()
	task_meter = w.txt(302,135,890,34,"",20,MINT,true)
	update_meter()
	w.txt(302,169,890,31,"Память   %.1f / %d ГБ"%[minf(memory,capacity),capacity],16,w.PALE)
	for i in running.size():
		var y = 204+i*52
		w.panel(300,y,912,48,DARK)
		w.txt(318,y+10,325,40,PACKAGES[i+3][0],18,Color.WHITE,true)
		w.txt(694,y+10,240,38,"Работает" if running[i] else "Не запущено",17,w.PALE)
		if running[i]:
			action(967,y+3,222,"Завершить задачу",finish.bind(i))
	w.txt(302,529,871,80,w.modules.drive_status()+"\nЗащита    /    "+("Заблокирован файл неизвестного издателя" if data.blocked else "Предупреждений нет"),16,w.PALE)
	note.text = "Учебная нагрузка. Показания рассчитаны для этой сборки." if memory<=capacity else "Оперативная память заполнена. Закрой лишние программы."

func files():
	w.txt(301,144,895,47,"Этот компьютер    /    C    /    Документы"+("    /    Проекты" if folder_open else ""),18,MINT,true)
	if not folder_open:
		w.txt(302,231,820,74,"Создай папку для заметки и попробуй сохранить копию на флешке." if not data.folder else "Проекты     /     %d файл." % int(data.file!=""),20,Color.WHITE)
		action(302,330,320,"Открыть «Проекты»" if data.folder else "Создать папку «Проекты»",open_folder,true)
		w.txt(302,460,858,67,"Съёмный диск USB    /    "+("Есть резервная копия" if data.backup!="" else "Нет копии") if media() else "Съёмный диск не подключён",17,w.PALE)
		return
	action(300,201,182,"На уровень выше",up)
	w.txt(301,268,795,41,"Заметка.txt" if data.file!="" else "Новая заметка",20,Color.WHITE,true)
	document = LineEdit.new()
	document.position = Vector2(301,313)
	document.size = Vector2(904,57)
	document.placeholder_text = "Напиши короткую заметку без личных данных"
	document.max_length = 80
	document.text = data.file
	document.editable = bios.keyboard()
	w.layer.add_child(document)
	action(301,391,197,"Сохранить",file_action.bind("save"),true)
	action(510,391,195,"В корзину",file_action.bind("delete"))
	action(717,391,270,"Вернуть из корзины",file_action.bind("undo"))
	action(301,477,265,"Создать копию на USB",file_action.bind("backup"))
	action(581,477,271,"Восстановить с USB",file_action.bind("restore"))
	note.text = "Используй флешку как съёмный диск. В игре копия заметки не меняет установочные файлы."

func open_folder():
	data.folder = true
	folder_open = true
	w.save_game()
	desktop(0)

func up():
	folder_open = false
	desktop(0)

func file_action(op):
	if op in ["backup","restore"] and not media():
		note.text = "Флешка не подключена. Подключи её и выбери SSD в BIOS."
		return
	match op:
		"save":
			if document.text.strip_edges().is_empty():
				note.text = "Введи текст заметки."
				return
			data.file = document.text.strip_edges()
		"delete":
			if data.file=="":
				return
			data.trash = data.file
			data.file = ""
		"backup":
			if data.file=="":
				note.text = "Сначала сохрани заметку."
				return
			data.backup = data.file
		"restore","undo":
			var key = "backup" if op=="restore" else "trash"
			if data[key]=="":
				note.text = "Копия не найдена."
				return
			if data.file!="":
				note.text = "Файл уже существует. Удали его перед восстановлением."
				return
			data.file = data[key]
			if op=="undo":
				data.trash = ""
	w.save_game()
	desktop(0,{"save":"Файл сохранён.","delete":"Файл в корзине.","backup":"Копия на USB создана.","restore":"Заметка восстановлена с USB.","undo":"Заметка возвращена из корзины."}[op])

func handle(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if page>=0:
				desktop()
			else:
				rear.open()
			get_viewport().set_input_as_handled()
		elif not bios.keyboard() and e.keycode!=KEY_F11:
			get_viewport().set_input_as_handled()
