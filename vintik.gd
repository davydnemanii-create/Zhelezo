extends RefCounted

static func ask(query,context):
	var q = query.to_lower()
	var reply = context.advice
	var target = ""
	if "windows" in q or "винд" in q or "драйвер" in q or "обновлен" in q:
		reply = "Загрузись с флешки, выбери SSD и запусти установку. После перезапуска в BIOS выбери SSD. Для загрузок используй Ethernet или Wi-Fi. Сверяй адрес сайта с производителем оборудования."
		target = "ssd"
	elif "bios" in q or "биос" in q or "загруз" in q or "флеш" in q or "xmp" in q:
		reply = "В «Периферии» подключи клавиатуру и нажми «Включить ПК». Во время проверки нажми Delete. В BIOS сверь память и диск. Для установки выбери UEFI USB и вставь флешку. F10 и Enter сохранят настройки."
		target = "case"
	elif "монитор" in q or "hdmi" in q or "перифер" in q or "клавиат" in q or "мыш" in q:
		reply = "Открой корпус и выбери «Периферия». Подключи HDMI к монитору и видеокарте. Для встроенной графики есть HDMI платы. Клавиатура и мышь подключаются к свободным USB. Проверь обе вилки и три выключателя."
		target = "case"
	elif "ssd" in q or "ссд" in q or "m.2" in q or "накопител" in q:
		reply = "Открой SSD M.2 в корпусе. Сними радиатор и плёнку с термопрокладки. Вставь накопитель под 30°, опусти его и поверни защёлку. Верни радиатор."
		target = "ssd"
	elif "озу" in q or "памят" in q or "ram" in q or "ddr" in q:
		reply = "Для пары планок на этой плате выбирай A2 и B2. Открой защёлки, совмести вырез с выступом и нажми до щелчка. Если вырез смещён, разверни планку клавишей R."
		target = "ram"
	elif "темпер" in q or "троттл" in q or "горяч" in q or "нагрев" in q:
		reply = "В стенде сравни графики на тихом и полном обдуве. Если ЦП резко нагрелся, а радиатор остаётся холодным, проверь плёнку, прижим, пасту и питание помпы. Если греется весь корпус, проверь SYS_FAN и включи вытяжку за спиной в комнате."
		target = "cooler"
	elif "комнат" in q or "ходить" in q or "полк" in q:
		reply = "За столом нажми «Комната». Ходи на WASD и смотри мышью. Справа забери заказ клавишей E, потом посмотри на стол и нажми E. Вернуть коробку можно клавишей Q."
		target = "case"
	elif "водян" in q or "помп" in q or "сжо" in q or "aio" in q or (context.get("liquid",false) and ("вентил" in q or "винт" in q or "fan" in q)):
		reply = "СЖО требует крепления под сокет. Сними плёнку, нанеси пасту и прижми блок крест-накрест. На этом стенде подключи помпу к PUMP_FAN1, пару вентиляторов к CPU_FAN1, корпус к SYS_FAN. Подсветка не питает мотор."
		target = "cooler"
	elif "интел" in q or "intel" in q or "1700" in q or "am5" in q:
		reply = "В каталоге Intel Core подходят к B760M с LGA1700, Ryzen к B650M с AM5. Чипы Intel с F или KF требуют отдельной видеокарты. Проверь и крепление кулера."
		target = "cpu"
	elif "паст" in q or "капл" in q:
		reply = "В этом упражнении нанеси четыре капли около 2 мм по углам и одну 3–4 мм в центре. Зажми левую кнопку над меткой и следи за диаметром. Если переборщил, очисти крышку."
		target = "cooler"
	elif "треуг" in q or "повер" in q or "сокет" in q:
		reply = "Найди золотой треугольник в углу процессора. Поверни чип клавишей R, чтобы метка совпала с меткой сокета. Бери только за края и не дави на контакты."
		target = "cpu"
	elif "кнопк" in q or "jfp" in q or "индикатор" in q:
		reply = "Щёлкни по корпусу и выбери «Кнопки JFP1». POWER SW идёт на 6 и 8, RESET SW на 5 и 7. У POWER LED плюс слева на 2, у HDD LED на 1. Если свет не горит, сними штекер и разверни его клавишей R."
		target = "board"
	elif "питан" in q or "кабел" in q or "провод" in q:
		reply = "Внутри корпуса подключи широкий ATX к плате, CPU 4 + 4 к CPU_PWR1. Для видеокарты выбери её отдельный кабель. Проверь и кнопку запуска на JFP1."
		target = "psu"
	elif "вентил" in q or "fan" in q:
		reply = "Вентилятор крепится скобами к радиатору со стороны памяти. Штекер подключается к CPU_FAN1 у верхнего края платы."
		target = "board"
	elif "винт" in q or "перекос" in q:
		reply = "Затягивай винты попеременно, чтобы радиатор прижался ровно. В симуляторе держи левую кнопку до заполнения круга, потом перейди ко второму винту."
		target = "cooler"
	elif "видеокарт" in q or "корпус" in q or "влез" in q or "помест" in q:
		reply = context.fit
		target = "gpu" if "корпус" not in q else "case"
	elif "заказ" in q or "посыл" in q or "где" in q or "куп" in q:
		reply = "Сначала выбери корпус. Он приедет на коврик слева. Остальные заказы забирай справа.\n"
		for id in context.catalog:
			var item = context.catalog[id]
			reply += "\n%s  /  %s" % [item.name,item.state]
	elif "почему" in q and context.error!="":
		reply = context.error if context.advice==context.error else context.error+" "+context.advice
	return {"text":reply,"target":target}
