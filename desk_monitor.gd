extends Node3D

# The screen node on tevy's Desktop Monitor v1 has no UVs. Fit a textured
# quad to its four corners and use the same local coordinates for picking.
const RES = Vector2i(960,540)
const SIZE = Vector2(.5978,.33633)
enum { STORE, PARCELS, PROJECTS, POWER }
var w
var face := MeshInstance3D.new()
var viewport := SubViewport.new()
var canvas := Control.new()
var powered := true
var hovered := -1
var turning := false
var state := [true,-1,0,0,0]

func setup(game):
	w = game
	var model = preload("res://monitor.glb").instantiate()
	add_child(model)
	var glass = model.find_child("screen",true,false)
	var housing = model.find_child("display",true,false)
	var pivot = Vector3(0,.292,0)
	var tilt = Basis(Vector3.RIGHT,-.21)
	housing.transform = Transform3D(tilt,pivot-tilt*pivot)*housing.transform
	glass.hide()
	add_child(face)
	face.position = pivot+tilt*(glass.position-pivot)
	face.rotation.x = -.21-deg_to_rad(3.)
	face.position += face.basis.z*.0004
	face.mesh = QuadMesh.new()
	face.mesh.size = SIZE
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(-.462,.001,-.245)
	scale = Vector3.ONE*.47
	rotation.y = .14
	viewport.size = RES
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.add_child(canvas)
	canvas.size = RES
	canvas.draw.connect(paint)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = viewport.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	face.material_override = mat

func region(p):
	var origin = face.to_local(w.camera.project_ray_origin(p))
	var dir = face.global_basis.inverse()*w.camera.project_ray_normal(p)
	if dir.z>=-.0001:
		return -1
	var hit = origin-dir*origin.z/dir.z
	var uv = Vector2(hit.x,-hit.y)/SIZE+Vector2(.5,.5)
	if not Rect2(0,0,1,1).has_point(uv):
		return -1
	if not powered or (uv.x>.85 and uv.y<.25):
		return POWER
	if uv.y<.65:
		return STORE
	return PARCELS if uv.x<.5 else PROJECTS

func update_screen(p):
	hovered = region(p) if w.dragging<0 and not turning else -1
	var next = [powered,hovered,w.balance(),w.placed.count(w.TRAY),w.placed.count(w.SHIPPING)]
	if state==next:
		return
	state = next
	canvas.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func click(p):
	w.options.click()
	match region(p):
		STORE: w.approach_monitor()
		PARCELS: w.collect()
		PROJECTS: w.projects.show_list()
		POWER: powered = not powered
	update_screen(p)

func drag(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		turning = event.pressed and region(event.position)>=0 and w.dragging<0
	if turning and event is InputEventMouseMotion:
		turning = bool(event.button_mask & MOUSE_BUTTON_MASK_RIGHT)
		if turning:
			rotation.y = clampf(rotation.y+event.relative.x*.006,-.31,.31)
			position.z = -.245 + maxf(0.,absf(rotation.y)-.14)*.12
	return turning

func label(value,x,y,sz,color):
	canvas.draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func tile(rect,color):
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(28)
	canvas.draw_style_box(box,rect)

func paint():
	var mint = Color("4ae7af")
	var ink = Color("101212")
	var accent = Color("19d398")
	canvas.draw_rect(Rect2(Vector2.ZERO,RES),Color("111414"))
	if not powered:
		canvas.draw_circle(Vector2(895,67),13,accent)
		return
	canvas.draw_texture_rect_region(preload("res://logo.png"),Rect2(32,18,95,95),Rect2(208,208,608,608))
	label("BIOSed",147,87,65,Color.WHITE)
	label("$%d"%state[2],555,86,54,accent)
	var led = accent if hovered==POWER else mint
	canvas.draw_arc(Vector2(889,67),31,-PI*.33,PI*1.33,42,led,9,true)
	canvas.draw_line(Vector2(889,23),Vector2(889,64),led,9,true)
	tile(Rect2(25,128,910,209),Color("aafff0") if hovered==STORE else mint)
	label("Каталог",75,263,96,ink)
	for j in 3:
		var x = 679+66*j
		canvas.draw_polyline(PackedVector2Array([Vector2(x,177),Vector2(x+55,232),Vector2(x,287)]),ink,17,true)
	tile(Rect2(25,359,445,155),accent if hovered==PARCELS else Color("212624"))
	tile(Rect2(489,359,446,155),accent if hovered==PROJECTS else Color("212624"))
	var fg = ink if hovered==PARCELS else Color.WHITE
	label("Посылки  %d"%state[3],56,437 if state[4] else 458,57,fg)
	if state[4]:
		label("В пути   %d"%state[4],58,492,39,fg)
	label("Сборки",599,458,57,ink if hovered==PROJECTS else Color.WHITE)
