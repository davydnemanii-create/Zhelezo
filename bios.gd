extends Node

# Fictional firmware interface. All device state is local to this build.
const GUIDE = "https://download.msi.com/archive/mnu_exe/mb/PROB650M-AWIFI.pdf#page=53"
const PROFILE = "https://www.msi.com/Landing/msi-click-bios-intel-amd-motherboard"
const INK = Color("111414")
const CARD = Color("212624")
const MINT = Color("74eabb")
const TEXT = Color("c1ccc7")
const DELAY = 5.
enum { DARK, POST, SETUP, CONFIRM, RESULT, SYSTEM, LIVE }
var system = preload("res://system.gd").new()
var w
var rear
var phase = DARK
var elapsed = 0.
var live_meter
var xmp = false
var usb = false
var draft_profile = false
var draft_usb = false
var cursor = 0
var notice: Label
var bar: ColorRect
var title: Label
var checks: Label

func setup(game,panel):
	w = game
	rear = panel
	add_child(system)
	system.setup(w,self)

func has_ssd():
	return w.modules.stage>=w.modules.LOCKED

func keyboard():
	return rear.ports[rear.KEYBOARD]>=0

func mouse():
	return rear.ports[rear.MOUSE]>=0

func output():
	return w.Catalog.video(w.entry(1))+"   /   плата" if rear.onboard() else w.entry(w.GPU).short+"   /   видеокарта"

func base():
	w.new_layer()
	w.panel(0,0,1280,720,INK)
	w.panel(0,0,1280,5,MINT)
	w.panel(0,640,1280,80,Color("101212"))
	w.btn(26,659,213,"Выключить ПК",rear.open)
	notice = w.txt(266,651,746,64,"",16,TEXT)
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func start():
	w.thermal.tripped = false
	system.stop()
	w.mode = "boot"
	elapsed = 0.
	cursor = 0
	draft_profile = xmp
	draft_usb = usb
	w.blend_view()
	base()
	var cause = rear.signal_fault()
	if cause!="":
		phase = DARK
		w.panel(0,0,1280,640,Color("030609"))
		if rear.switches[2] and rear.ports[rear.SCREEN_AC]>=0:
			w.txt(454,277,380,59,"HDMI    /    Нет сигнала",26,TEXT,true)
		notice.text = "ПК включён. "+cause
		return
	phase = POST
	w.brand(85,71)
	w.txt(280,77,910,36,"ПЕРВЫЙ ЗАПУСК     /     POST",17,MINT,true)
	title = w.txt(84,142,1110,76,"Проверка оборудования",42,Color.WHITE,true)
	w.panel(89,250,1098,6,CARD)
	bar = ColorRect.new()
	bar.position = Vector2(89,250)
	bar.color = MINT
	w.layer.add_child(bar)
	checks = w.txt(90,289,1090,224,"",23,TEXT)
	w.txt(90,545,1096,72,"Delete    /    Войти в BIOS",25,w.GOLD,true)
	w.btn(1024,659,226,"Del   /   BIOS",enter_setup,true)
	notice.text = "Нажми Delete до завершения проверки." if keyboard() else "Клавиатура не обнаружена. Выключи ПК и подключи её по USB."
	_process(0.)

func _process(dt):
	if w.mode=="boot" and phase==LIVE:
		var t = w.thermal
		live_meter.text = "ЦП %.1f °C     %d об/мин\n%s    ·    Корпус %.1f °C"%[t.cpu,t.rpm(),t.status(),t.air]
	if w.mode!="boot" or phase!=POST:
		return
	elapsed += dt
	bar.size = Vector2(1098*minf(1.,elapsed/DELAY),6)
	checks.text = "CPU     "+w.product_name(1)
	if elapsed>.55:
		checks.text += "\nRAM    "+w.modules.pairing()
	if elapsed>1.15:
		checks.text += "\nVGA     "+output()
	if elapsed>1.75:
		checks.text += "\nM.2      "+(w.product_name(w.SSD) if has_ssd() else "Не обнаружен")
	if elapsed>2.3:
		title.text = "Проверка завершена"
	if elapsed>=DELAY:
		result()

func enter_setup():
	if phase!=POST:
		return
	if not keyboard():
		notice.text = "Delete не сработает без клавиатуры. Выключи ПК и подключи её."
		return
	cursor = 0
	firmware()

func line(y,key,value,color=Color.WHITE):
	w.txt(65,y,193,32,key,16,TEXT)
	w.txt(258,y,432,37,value,17,color,true)
	w.panel(65,y+34,615,1,Color("343c39"))

func option(i,y,label,value):
	w.txt(751,y,447,30,label,16,TEXT,true)
	var button = w.btn(751,y+34,462,value,clicked.bind(i),cursor==i)
	button.focus_mode = Control.FOCUS_NONE

func live_view():
	phase = LIVE
	w.blend_view()
	w.new_layer()
	w.cooling.yaw = .72
	w.cooling.aim()
	w.panel(795,0,485,720,w.SHELL)
	w.brand(828,32)
	w.txt(828,126,407,78,"Охлаждение",30,Color.WHITE,true)
	w.txt(828,203,407,76,w.product_name(2),20,MINT,true)
	var status = "CPU_FAN1     /     Профиль "+w.thermal.PROFILES[w.thermal.profile]
	if w.cooling.liquid():
		status += "\nPUMP_FAN1     /     Помпа работает"
	status += "\nКорпус     /     "+("Вращение" if w.cooling.state.hub>=0 else "Нет питания")
	w.txt(828,277,411,110,status,18,TEXT)
	live_meter = w.txt(828,389,410,84,"",19,MINT,true)
	_process(0.)
	w.txt(828,479,411,91,"Для работы с проводами выключи ПК. Вращение замедлено для осмотра.",17,w.PALE)
	w.btn(830,605,411,"Вернуться в BIOS   /   Esc",firmware,true)
	w.btn(28,650,155,"↶  Обзор",w.cooling.orbit.bind(-.55))
	w.btn(195,650,155,"Обзор  ↷",w.cooling.orbit.bind(.55))

func firmware():
	phase = SETUP
	base()
	w.brand(42,37)
	w.txt(235,29,501,56,"UEFI BIOS     /     Обзор",30,Color.WHITE,true)
	w.txt(758,39,477,40,w.product_name(0)+"     ·     Учебный режим",18,MINT,true)
	w.panel(39,103,663,510,CARD)
	w.panel(725,103,514,510,CARD)
	w.btn(439,115,235,"Охлаждение   /   F",live_view)
	w.txt(65,125,350,39,"Оборудование",22,MINT,true)
	line(181,"Процессор",w.product_name(1))
	line(224,"ОЗУ   /   DDR5","%d ГБ    ·    %d МТ/с" % [w.modules.capacity(),w.entry(w.RAM).rate if xmp else 4800])
	var banks = []
	for i in 4:
		if w.modules.slots[i]==w.modules.SEATED:
			banks.append(w.modules.NAMES[i])
	line(267,"Слоты памяти","  +  ".join(banks))
	line(310,"Видеокарта",w.entry(w.GPU).short if w.mounted[w.GPU] else "Нет дискретной карты")
	var onboard = rear.onboard() and w.mounted[w.GPU]
	line(353,"Выход HDMI",output(),w.GOLD if onboard else MINT)
	line(396,"Накопитель M.2",w.product_name(w.SSD) if has_ssd() else "Не обнаружен",MINT if has_ssd() else w.GOLD)
	line(439,"USB","Клавиатура    ·    "+("Мышь" if mouse() else "Без мыши")+"    ·    "+("Флешка" if rear.ports[rear.MEDIA]>=0 else "Без флешки"))
	line(482,"Ethernet","Кабель подключён" if rear.ports[rear.NETWORK]>=0 else "Кабель отключён")
	var info = w.modules.pairing()+"  "+w.modules.drive_status()
	if onboard:
		info = "Монитор подключён к плате. Для вывода через видеокарту переставь HDMI в неё."
	w.txt(65,536,607,72,info,15,w.GOLD if onboard else TEXT)
	w.txt(751,125,455,40,"Параметры запуска",22,MINT,true)
	option(0,184,"Профиль памяти","XMP 1    /    %d МТ/с" % w.entry(w.RAM).rate if draft_profile else "Auto    /    4800 МТ/с")
	w.txt(751,272,459,69,"Профиль задаёт скорость и тайминги. Новые значения применятся после перезапуска.",16,TEXT)
	option(1,356,"Загрузочное устройство","UEFI USB    /    Установочная флешка" if draft_usb else "NVMe    /    SSD M.2")
	w.txt(751,449,462,67,"Для первой установки нужна флешка с системой. На новом SSD пока нет загрузчика.",16,TEXT)
	var save = w.btn(751,538,462,"F10    /    Сохранить и перезапустить",clicked.bind(2),cursor==2)
	save.focus_mode = Control.FOCUS_NONE
	notice.text = "↑ ↓   Выбор     Enter   Изменить     F10   Сохранить     Esc   Выйти без сохранения"
	w.btn(1024,659,226,"Выйти без записи",discard)

func clicked(i):
	if not mouse():
		notice.text = "Мышь не подключена. Используй стрелки, Enter и F10."
		return
	cursor = i
	choose()

func choose():
	w.options.click()
	match cursor:
		0: draft_profile = not draft_profile
		1: draft_usb = not draft_usb
		2:
			confirm()
			return
	firmware()

func confirm():
	phase = CONFIRM
	base()
	w.panel(219,127,842,390,CARD)
	w.txt(258,165,758,59,"Сохранить изменения и перезапустить?",27,Color.WHITE,true)
	w.txt(258,251,756,130,"DDR5      %d МТ/с\nЗапуск    %s" % [w.entry(w.RAM).rate if draft_profile else 4800,"Установочная флешка" if draft_usb else "SSD M.2"],23,MINT,true)
	w.btn(259,418,322,"Esc   /   Вернуться",confirm_click.bind(false))
	w.btn(599,418,420,"Enter   /   Сохранить",confirm_click.bind(true),true)
	notice.text = "Изменятся только параметры этой игровой сборки."

func confirm_click(yes):
	if not mouse():
		notice.text = "Мышь не подключена. Нажми Enter для записи или Esc для отмены."
	elif yes:
		apply_changes()
	else:
		firmware()

func apply_changes():
	if phase!=CONFIRM:
		return
	xmp = draft_profile
	usb = draft_usb
	w.save_game()
	start()

func discard():
	draft_profile = xmp
	draft_usb = usb
	result()

func result():
	var found = usb and rear.ports[rear.MEDIA]>=0
	if found or (has_ssd() and system.data.step==system.FINISHED):
		system.boot(found)
		return
	phase = RESULT
	base()
	w.txt(88,91,1070,40,"UEFI    /    "+("USB" if usb else "NVMe"),20,MINT,true)
	w.txt(85,157,1115,90,"Нет загрузочного устройства",38,Color.WHITE,true)
	var reason = "SSD пуст. Подключи установочную флешку, войди в BIOS и выбери UEFI USB."
	if not has_ssd():
		reason = "Накопитель M.2 не обнаружен. Проверь разъём и защёлку SSD."
	elif system.data.step>0:
		reason = "Установка прервана. Загрузись с флешки, чтобы продолжить."
	if usb and not found:
		reason = "В BIOS выбран USB, но флешка не подключена. Вставь её в свободный USB-порт."
	w.txt(89,271,1000,135,reason,24,TEXT)
	w.txt(89,459,1040,95,"DDR5   /   %d МТ/с      ·      "%[w.entry(w.RAM).rate if xmp else 4800]+output(),19,MINT,true)
	w.btn(1024,659,226,"Перезапуск",start,true)
	notice.text = "Чтобы вернуться в BIOS, перезапусти компьютер и нажми Delete."

func handle(e):
	if phase==SYSTEM:
		system.handle(e)
		return
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var key = e.keycode
	if key==KEY_ESCAPE:
		if phase in [CONFIRM,LIVE]:
			firmware()
		elif phase==SETUP:
			discard()
		else:
			rear.open()
	elif phase==POST and key==KEY_DELETE:
		enter_setup()
	elif phase==SETUP:
		if key==KEY_F:
			live_view()
		elif key==KEY_F10:
			confirm()
		elif key in [KEY_UP,KEY_DOWN,KEY_TAB]:
			cursor = (cursor+(2 if key==KEY_UP else 1))%3
			firmware()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_LEFT,KEY_RIGHT]:
			choose()
	elif phase==CONFIRM and key in [KEY_ENTER,KEY_KP_ENTER]:
		apply_changes()
	if key in [KEY_ESCAPE,KEY_DELETE,KEY_ENTER,KEY_KP_ENTER,KEY_F10,KEY_TAB,KEY_SPACE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		get_viewport().set_input_as_handled()
