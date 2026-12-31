extends RefCounted

const Parts = preload("res://catalog.gd")
const PAGE = 8
const METRIC = ["price","cores","height","watts","limit","ram","gb","gb"]
const SORT = ["Цена","Ядра","Габарит","Мощность","Длина GPU","Видеопамять","Объём","Объём"]
var w
var order := 0
var affordable := false
var fits_case := false
var page := 0
var query := ""
var field_input: LineEdit

func _init(game):
	w = game

func details(i,p):
	match i:
		0: return Parts.socket(p)+"    /    "+("Wi-Fi 6E + LAN" if p.wifi else "LAN")
		1: return "%s  /  %d ядер  /  %d Вт  /  %s" % [Parts.socket(p),p.cores,p.tdp,"без графики" if p.graphics=="" else Parts.video(p)]
		2: return ("СЖО  " if p.get("aio",false) else "Башня  ")+"%d мм    /    %d об/мин" % [p.height,p.rpm]
		3: return "%d Вт    /    %d мм" % [p.watts,p.depth]
		4: return "Карта до %d мм" % p.limit
		5: return "%d ГБ    /    %d мм    /    БП от %d Вт" % [p.ram,p.length,p.psu]
		6: return p.short
		7: return "PCIe %d.0    /    до %d МБ/с" % [p.gen,p.read]
	return ""

func toggle(which):
	match which:
		0: order = (order+1)%(2 if w.product==0 else 3)
		1: affordable = not affordable
		2: fits_case = not fits_case
	listing(0)

func search(value):
	query = value.strip_edges()
	listing()

func apply_search():
	search(field_input.text)

func listing(index=0):
	var i = w.product
	var rows = []
	for id in Parts.count(i):
		var p = Parts.entry(i,id)
		if query!="" and (p.name+" "+details(i,p)).findn(query)==-1:
			continue
		if affordable and p.price>w.balance()+(w.price(i) if w.placed[i]!=w.SHOP else 0):
			continue
		if fits_case and i==w.GPU and w.placed[w.CASE]!=w.SHOP and not w.fits(id):
			continue
		rows.append(id)
	var field = METRIC[i] if order==2 else "price"
	rows.sort_custom(func(a,b):
		var x = Parts.entry(i,a)[field]
		var y = Parts.entry(i,b)[field]
		return x<y if order==0 else x>y)
	page = clampi(index,0,maxi(0,ceili(rows.size()/float(PAGE))-1))
	w.mode = "models"
	w.new_layer()
	w.panel(0,0,1280,720,w.SHELL)
	w.txt(40,26,700,45,"%s    /    %d из %d" % [w.TITLE[i],rows.size(),Parts.count(i)],27,Color.WHITE,true)
	w.btn(1010,21,232,"Назад к модели",w.show_product.bind(i,w.viewing))
	w.btn(40,83,217,["Сначала дешевле","Сначала дороже",SORT[i]+" по убыванию"][order],toggle.bind(0))
	w.btn(270,83,192,"В бюджете",toggle.bind(1),affordable)
	if i==w.GPU and w.placed[w.CASE]!=w.SHOP and not w.projects.exam():
		w.btn(476,83,189,"Влезает в корпус",toggle.bind(2),fits_case)
	w.txt(692,96,549,34,"Сравнить с   /   "+Parts.entry(i,w.viewing).short,17,w.GOLD,true)
	for k in mini(PAGE,rows.size()-page*PAGE):
		var id = rows[page*PAGE+k]
		var p = Parts.entry(i,id)
		var y = 145+k*60
		w.panel(40,y,1200,1,Color("343c39"))
		var row = w.btn(40,y+8,478,p.name,w.show_product.bind(i,id),w.viewing==id)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.tooltip_text = p.source
		w.txt(540,y+18,349,32,details(i,p),16,w.PALE)
		w.txt(894,y+17,95,32,"$%d" % p.price,18,Color.WHITE,true)
		if id!=w.viewing:
			w.btn(1010,y+8,230,"Сравнить",compare.bind(id))
		else:
			w.txt(1044,y+18,184,30,"Открытая модель",16,w.GOLD,true)
	if rows.is_empty():
		w.txt(40,224,1040,70,"Совпадений нет. Измени запрос или сбрось фильтры.",21,w.PALE)
	field_input = LineEdit.new()
	w.layer.add_child(field_input)
	field_input.position = Vector2(40,641)
	field_input.size = Vector2(420,42)
	field_input.max_length = 52
	field_input.placeholder_text = "Название или характеристика"
	field_input.text = query
	field_input.text_submitted.connect(search)
	w.btn(471,641,106,"Найти",apply_search)
	w.btn(589,641,144,"Сбросить",reset_filters)
	w.btn(784,641,145,"Назад",listing.bind(page-1)).disabled = page==0
	w.txt(965,650,103,42,"%d  /  %d" % [page+1,maxi(1,ceili(rows.size()/float(PAGE)))],18,Color.WHITE,true)
	w.btn(1094,641,146,"Далее",listing.bind(page+1)).disabled = (page+1)*PAGE>=rows.size()

func reset_filters():
	affordable = false
	fits_case = false
	order = 0
	search("")

func compare(other):
	var i = w.product
	w.mode = "compare"
	w.new_layer()
	w.panel(0,0,1280,720,w.SHELL)
	w.txt(44,31,862,49,"Сравнение    /    "+w.TITLE[i],28,Color.WHITE,true)
	w.btn(1002,25,233,"К списку",listing.bind(page))
	var left = Parts.entry(i,w.viewing)
	var right = Parts.entry(i,other)
	var specs = Parts.notes(i,left)
	var values = Parts.notes(i,right)
	for j in specs.size():
		w.txt(43,193+j*65,236,45,specs[j][0],17,w.PALE)
		w.panel(44,232+j*65,1190,1,Color("343c39"))
	for k in 2:
		var p = [left,right][k]
		var x = 283+483*k
		var tint = w.GOLD if k==0 else Color("74eabb")
		w.txt(x,105,462,65,p.name,20,tint,true)
		for j in specs.size():
			w.txt(x,191+j*65,460,44,[specs,values][k][j][1],19,tint if specs[j][1]!=values[j][1] else Color.WHITE,true)
		if i==w.GPU and w.placed[w.CASE]!=w.SHOP and not w.projects.exam():
			var delta = w.gpu_limit()-p.length
			w.txt(x+121,523,340,37,("Запас %d мм" % delta) if delta>=0 else ("Длиннее на %d мм" % -delta),17,w.PALE if delta>=0 else Color("ff9888"))
		w.txt(x,519,439,40,"$%d" % p.price,23,tint,true)
		w.panel(x,566,434,6,Color("343c39"))
		w.panel(x,566,434*p.price/maxf(left.price,right.price),6,tint)
		w.btn(x,619,438,"Открыть модель",w.show_product.bind(i,[w.viewing,other][k]),k==0)
	w.txt(43,525,226,44,"Цена в игре",17,w.PALE)
	w.txt(43,619,230,75,"Разница   $%d" % abs(left.price-right.price),18,w.GOLD,true)

func back():
	if w.mode=="compare":
		listing(page)
	else:
		w.show_product(w.product,w.viewing)
