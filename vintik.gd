extends RefCounted

static func ask(query,context):
	var q = query.to_lower()
	var reply = context.advice
	var target = ""
	if "паст" in q or "капл" in q:
		reply = "Для этого Noctua на AM5 нанеси четыре капли около 2 мм по углам и одну 3–4 мм в центре. Зажми левую кнопку над меткой и следи за диаметром. Если переборщил, очисти крышку."
		target = "cooler"
	elif "треуг" in q or "повер" in q or "сокет" in q:
		reply = "Найди золотой треугольник в углу процессора. Поверни чип клавишей R, чтобы метка совпала с меткой сокета. Бери только за края и не дави на контакты."
		target = "cpu"
	elif "вентил" in q or "провод" in q or "fan" in q:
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
