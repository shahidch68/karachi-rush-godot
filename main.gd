extends Node3D
# Karachi Rush 3D - Godot 4 version. The whole city is built in code (no assets needed).

const G := 60.0
const R := 20.0
const N := 14
const SZ := 840.0
const CT := [["8ecae6", "s"], ["e76f51", "s"], ["b5e48c", "s"], ["f1faee", "s"], ["4361ee", "s"], ["ffcc00", "s"], ["222831", "suv"], ["d90429", "sport"], ["f8961e", "bus"], ["8d99ae", "suv"]]

var state := "start"
var K := {"l": false, "r": false, "g": false, "b": false, "h": false, "c": false, "m": false}
var touches := {}
var P := {}
var civs := []
var cops := []
var peds := []
var coins := []
var cash := 0
var stars := 0.0
var hp := 100.0
var tm := 0.0
var seen := false
var cam_th := 0.0
var best := 0
var over_t := 0.0
var msg := ""
var msg_t := 0.0
var autoplay := false
var glass_m: StandardMaterial3D
var wheel_m: StandardMaterial3D
var head_m: StandardMaterial3D
var tail_m: StandardMaterial3D
var bld_m: StandardMaterial3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var hl: SpotLight3D
var l_cash: Label
var l_st: Label
var l_sp: Label
var l_msg: Label
var l_title: Label
var l_sub: Label
var bar: ProgressBar
var mm: Control
var zone_nodes := {}
var prevK := {}
var ws := 0
var hot := Vector2.ZERO
var last_seen := Vector2.ZERO
var ht := 0.0
var lost := 0.0
var heat_v := false
var heat_f := false
var bank := 0
var km := 0.0
var rob := 0
var wet := false
var fuel := 100.0
var upg := 0
var radio := 0
var flash := 0.0
var fine_cd := 0.0
var mis_t := 0.0
var mty := 0
var mst := 0
var mis := Vector2.ZERO
var mis_node: Node3D
var stations := []
var atms := []
var shops := []
var banks := []
var cams := []
var docks := []
var garages := []
var heli: Node3D
var tl_h: StandardMaterial3D
var tl_v: StandardMaterial3D
var rain: CPUParticles3D
var l_ms: Label
var l_ar: Label
var fbar: ProgressBar
var flash_r: ColorRect
var gen: AudioStreamGenerator
var pb: AudioStreamGeneratorPlayback
var eph := 0.0
var sph := 0.0
var hph := 0.0
var rph := 0.0
var horn_t := 0.0
var auto_last := -1
const AR := ["DHA Phase 2", "DHA Phase 4", "DHA Phase 5", "DHA Phase 6", "DHA Phase 7", "DHA Phase 8", "Zamzama", "Clifton", "Sea View", "Sea View Beach"]
const MN := ["Deliver biryani", "Taxi fare", "Beach run"]
const SPD := {"s": 1.0, "sport": 1.2, "suv": 0.95, "bus": 0.7}


func _ready() -> void:
	randomize()
	autoplay = "autoplay" in OS.get_cmdline_user_args()
	if FileAccess.file_exists("user://best.txt"):
		best = int(FileAccess.get_file_as_string("user://best.txt"))
	build_env()
	build_world()
	build_entities()
	build_hud()
	build_extras()
	reset_game()
	if autoplay:
		state = "play"
		l_title.get_parent().visible = false


# ---------- helpers ----------
func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func box(parent: Node, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func plane(size: Vector2, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	mi.mesh = p
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func make_tex(lit: bool) -> ImageTexture:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK if lit else Color("cfd3da"))
	var s := 7
	for y in 8:
		for x in 4:
			s = (s * 9301 + 49297) % 233280
			var on := float(s) / 233280.0 < 0.5
			var c := Color("243049")
			if lit:
				c = Color("ffd98a") if on else Color.BLACK
			img.fill_rect(Rect2i(x * 16 + 3, y * 16 + 4, 10, 9), c)
	return ImageTexture.create_from_image(img)


func bt(i: int, j: int) -> int:
	return posmod(i * 5 + j * 11, 9)


func in_b(x: float, z: float) -> bool:
	if x < -6.0 or z < -6.0 or x > SZ + 6.0 or z > SZ + 6.0:
		return true
	var mx := fposmod(x, G)
	var mz := fposmod(z, G)
	var a := R / 2.0 + 1.5
	var b := G - R / 2.0 - 1.5
	if not (mx > a and mx < b and mz > a and mz < b):
		return false
	return bt(int(floor(x / G)), int(floor(z / G))) >= 2


# ---------- building the world ----------
func build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aab8d8")
	env.fog_enabled = true
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.far = 800.0
	add_child(cam)
	cam.current = true


func build_world() -> void:
	plane(Vector2(3000, 3000), Vector3(SZ / 2, -0.05, SZ / 2), mat(Color("70707a")))
	var rm := mat(Color("25252d"))
	var ym := mat(Color("e8c84a"), true)
	for k in N + 1:
		box(self, Vector3(SZ + R, 0.1, R), Vector3(SZ / 2, 0, k * G), rm)
		box(self, Vector3(R, 0.1, SZ + R), Vector3(k * G, 0, SZ / 2), rm)
		box(self, Vector3(SZ, 0.02, 0.35), Vector3(SZ / 2, 0.07, k * G), ym)
		box(self, Vector3(0.35, 0.02, SZ), Vector3(k * G, 0.07, SZ / 2), ym)
	plane(Vector2(3000, 30), Vector3(SZ / 2, 0.02, SZ + 26), mat(Color("d9c08a")))
	plane(Vector2(3000, 1500), Vector3(SZ / 2, -0.2, SZ + 800), mat(Color("0f5a8c")))
	glass_m = mat(Color("151c2b"))
	wheel_m = mat(Color("0b0b0b"))
	head_m = mat(Color("fff2b0"), true)
	tail_m = mat(Color("ff2020"), true)
	bld_m = StandardMaterial3D.new()
	bld_m.albedo_texture = make_tex(false)
	bld_m.vertex_color_use_as_albedo = true
	bld_m.emission_enabled = true
	bld_m.emission_texture = make_tex(true)
	bld_m.emission_energy_multiplier = 0.0
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.use_colors = true
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE
	bmm.mesh = bx
	bmm.instance_count = N * N
	var tmm := MultiMesh.new()
	tmm.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 2.4
	cone.height = 7.0
	cone.material = mat(Color("2f8f46"))
	tmm.mesh = cone
	tmm.instance_count = N * N * 6
	var n := 0
	var tn := 0
	var w := G - R - 6.0
	for i in N:
		for j in N:
			var x := i * G + G / 2.0
			var z := j * G + G / 2.0
			var t := bt(i, j)
			if t < 2:
				plane(Vector2(w, w), Vector3(x, 0.04, z), mat(Color("2f7d3f")))
				for k in 6:
					tmm.set_instance_transform(tn, Transform3D(Basis(), Vector3(x + randf_range(-17, 17), 3.5, z + randf_range(-17, 17))))
					tn += 1
				continue
			var h := 9.0 if t == 2 else randf_range(14, 72)
			bmm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(w, h, w)), Vector3(x, h / 2.0, z)))
			var col := Color.from_hsv(randf(), 0.25, 0.7)
			if t == 2:
				col = Color("e8e6da")
				var dome := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 8.0
				sp.height = 8.0
				dome.mesh = sp
				dome.material_override = mat(Color("12804f"))
				dome.position = Vector3(x, 9, z)
				add_child(dome)
			bmm.set_instance_color(n, col)
			n += 1
	bmm.visible_instance_count = n
	tmm.visible_instance_count = tn
	var bi := MultiMeshInstance3D.new()
	bi.multimesh = bmm
	bi.material_override = bld_m
	add_child(bi)
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = tmm
	add_child(ti)


func mk_car(col: Color, kind: String) -> Node3D:
	var g := Node3D.new()
	var L := 4.4
	var W := 2.0
	var H := 0.7
	if kind == "bus":
		L = 11.0
		W = 2.6
		H = 3.0
	elif kind == "suv":
		L = 5.0
	elif kind == "sport":
		H = 0.55
	box(g, Vector3(W, H, L), Vector3(0, 0.55 + H / 2.0, 0), mat(col))
	if kind == "bus":
		box(g, Vector3(W + 0.06, 0.9, L * 0.9), Vector3(0, 2.1, 0), glass_m)
	else:
		var cl := 0.4 if kind == "sport" else 0.5
		box(g, Vector3(W * 0.86, 0.55, L * cl), Vector3(0, 0.55 + H + 0.27, -L * 0.06), glass_m)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var wh := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.height = 0.3
			cy.top_radius = 0.42
			cy.bottom_radius = 0.42
			wh.mesh = cy
			wh.material_override = wheel_m
			wh.rotation.z = PI / 2
			wh.position = Vector3(sx * W / 2.0, 0.42, sz * L * 0.32)
			g.add_child(wh)
	for sx in [-1, 1]:
		box(g, Vector3(0.4, 0.22, 0.1), Vector3(sx * W * 0.32, 0.8, L / 2.0), head_m)
		box(g, Vector3(0.4, 0.22, 0.1), Vector3(sx * W * 0.32, 0.8, -L / 2.0), tail_m)
	g.set_meta("L", L)
	add_child(g)
	return g


func place(c: Dictionary) -> void:
	var h := randf() < 0.5
	var d := 1.0 if randf() < 0.5 else -1.0
	var k := randi_range(1, N - 1) * G
	var p := randf_range(0, SZ)
	if h:
		c.x = p
		c.z = k + d * 5.0
		c.th = PI / 2 if d > 0 else -PI / 2
	else:
		c.x = k - d * 5.0
		c.z = p
		c.th = 0.0 if d > 0 else PI


func set_m(c: Dictionary) -> void:
	c.node.position = Vector3(c.x, 0, c.z)
	c.node.rotation.y = c.th


func coin_pos(c: Dictionary) -> void:
	var h := randf() < 0.5
	var k := randi_range(1, N - 1) * G
	var p := randf_range(10, SZ - 10)
	c.x = p if h else k
	c.z = k if h else p


func build_entities() -> void:
	P = {"node": mk_car(Color("d90429"), "sport"), "x": 0.0, "z": 0.0, "th": 0.0, "vf": 0.0, "vl": 0.0, "boat": false, "kind": "sport", "col": Color("d90429"), "acc": 1.2}
	hl = SpotLight3D.new()
	hl.spot_range = 80.0
	hl.spot_angle = 35.0
	hl.light_energy = 0.0
	hl.position = Vector3(0, 1, 2)
	hl.rotation.y = PI
	P.node.add_child(hl)
	for i in 24:
		var t: Array = CT[randi() % CT.size()]
		var c := {"node": mk_car(Color(t[0]), t[1]), "sp": randf_range(9, 14), "cool": 0.0, "kind": t[1], "col": Color(t[0]), "x": 0.0, "z": 0.0, "th": 0.0}
		place(c)
		civs.append(c)
	var pcols := ["e63946", "457b9d", "f4a261", "2a9d8f", "e9c46a", "9b5de5"]
	var skin := ["e8b894", "c68642", "8d5524", "f1c27d"]
	for i in 50:
		var g := Node3D.new()
		var body := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.height = 1.1
		cy.top_radius = 0.3
		cy.bottom_radius = 0.3
		body.mesh = cy
		body.material_override = mat(Color(pcols[randi() % 6]))
		body.position.y = 0.7
		var head := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.22
		sp.height = 0.44
		head.mesh = sp
		head.material_override = mat(Color(skin[randi() % 4]))
		head.position.y = 1.45
		g.add_child(body)
		g.add_child(head)
		add_child(g)
		var hz := randf() < 0.5
		var s := 12.5 if randf() < 0.5 else -12.5
		var k := randi_range(1, N - 1) * G
		var p := randf_range(0, SZ)
		peds.append({"node": g, "x": p if hz else k + s, "z": k + s if hz else p, "hz": hz, "d": 1.0 if randf() < 0.5 else -1.0, "ph": randf() * 6.0, "hit": 0.0})
	var gm := mat(Color("ffd24a"), true)
	for i in 18:
		var m := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.height = 0.25
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		m.mesh = cy
		m.material_override = gm
		m.rotation.x = PI / 2
		add_child(m)
		var c := {"node": m, "x": 0.0, "z": 0.0}
		coin_pos(c)
		coins.append(c)


func mk_cop(x: float, z: float) -> Dictionary:
	var m := mk_car(Color("f2f2f2"), "s")
	var a := box(m, Vector3(0.8, 0.25, 0.5), Vector3(-0.5, 2.0, 0), mat(Color("ff2020"), true))
	var b := box(m, Vector3(0.8, 0.25, 0.5), Vector3(0.5, 2.0, 0), mat(Color("2040ff"), true))
	return {"node": m, "a": a, "b": b, "x": x, "z": z, "th": 0.0, "v": 0.0, "id": randf() * 6.0}


# ---------- HUD ----------
func lab(text: String, pos: Vector2, size: int, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	l_cash = lab("Rs 0", Vector2(20, 12), 34, cl)
	l_cash.add_theme_color_override("font_color", Color("7dffb0"))
	l_st = lab("", Vector2(20, 58), 30, cl)
	l_sp = lab("", Vector2(20, 98), 20, cl)
	bar = ProgressBar.new()
	bar.position = Vector2(20, 130)
	bar.size = Vector2(180, 14)
	bar.show_percentage = false
	bar.max_value = 100
	cl.add_child(bar)
	l_msg = lab("", Vector2(20, 156), 22, cl)
	l_msg.add_theme_color_override("font_color", Color("ffb36b"))
	l_ms = lab("", Vector2(20, 192), 20, cl)
	l_ar = lab("", Vector2(20, 218), 20, cl)
	fbar = ProgressBar.new()
	fbar.position = Vector2(20, 148)
	fbar.size = Vector2(180, 8)
	fbar.show_percentage = false
	fbar.max_value = 100
	cl.add_child(fbar)
	flash_r = ColorRect.new()
	flash_r.color = Color(1, 1, 1, 0)
	flash_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(flash_r)
	mm = Control.new()
	mm.size = Vector2(130, 130)
	mm.draw.connect(draw_mm)
	cl.add_child(mm)
	for k in ["l", "r", "b", "g", "h", "c", "m"]:
		var r := ColorRect.new()
		r.color = Color(1, 1, 1, 0.18)
		r.size = Vector2(110, 110)
		var t := Label.new()
		t.text = {"l": "<", "r": ">", "b": "BRAKE", "g": "GAS", "h": "HORN", "c": "CAR", "m": "RADIO"}[k]
		t.position = Vector2(14, 34)
		t.add_theme_font_size_override("font_size", 28)
		r.add_child(t)
		cl.add_child(r)
		zone_nodes[k] = r
	var ov := ColorRect.new()
	ov.color = Color(0.02, 0.02, 0.06, 0.88)
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(ov)
	l_title = lab("KARACHI RUSH 3D", Vector2(0, 0), 64, ov)
	l_sub = lab("Collect coins, ram traffic to get stars, escape the police.\nHold GAS to drive, < > to steer, BRAKE at speed to drift.\n\nTap to start", Vector2(0, 0), 26, ov)
	l_title.add_theme_color_override("font_color", Color("ff4fd8"))


func zones() -> Dictionary:
	var s := get_viewport().get_visible_rect().size
	return {
		"l": Rect2(24, s.y - 140, 110, 110),
		"r": Rect2(154, s.y - 140, 110, 110),
		"b": Rect2(s.x - 284, s.y - 140, 110, 110),
		"g": Rect2(s.x - 154, s.y - 140, 110, 110),
		"h": Rect2(s.x - 154, s.y - 240, 90, 90),
		"c": Rect2(s.x - 254, s.y - 240, 90, 90),
		"m": Rect2(s.x - 354, s.y - 240, 90, 90),
	}


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			start_if_waiting()
		else:
			touches.erase(e.index)
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
	elif e is InputEventMouseButton:
		if e.pressed:
			touches[-1] = e.position
			start_if_waiting()
		else:
			touches.erase(-1)
	elif e is InputEventMouseMotion and touches.has(-1):
		touches[-1] = e.position
	elif e is InputEventKey and e.pressed:
		start_if_waiting()


func start_if_waiting() -> void:
	if state == "start" or (state == "over" and over_t > 1.0):
		reset_game()
		state = "play"
		l_title.get_parent().visible = false


func read_input() -> void:
	var z := zones()
	for k in K.keys():
		K[k] = false
	for p in touches.values():
		for k in z.keys():
			if z[k].has_point(p):
				K[k] = true
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		K.l = true
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		K.r = true
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		K.g = true
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		K.b = true
	if Input.is_key_pressed(KEY_H):
		K.h = true
	if Input.is_key_pressed(KEY_E):
		K.c = true
	if Input.is_key_pressed(KEY_R):
		K.m = true
	if autoplay:
		K.g = true
		K.l = int(tm) % 4 < 2
	for k in zone_nodes.keys():
		zone_nodes[k].position = z[k].position
		zone_nodes[k].size = z[k].size
		zone_nodes[k].color = Color(1, 1, 1, 0.4 if K[k] else 0.18)
	var s := get_viewport().get_visible_rect().size
	mm.position = Vector2(s.x - 150, 14)
	l_title.position = Vector2(s.x / 2 - 330, s.y / 2 - 140)
	l_sub.position = Vector2(s.x / 2 - 330, s.y / 2 - 40)


# ---------- game ----------
func reset_game() -> void:
	cash = 0
	bank = 0
	km = 0.0
	rob = 0
	upg = 0
	fuel = 100.0
	ws = 0
	heat_v = false
	heat_f = false
	stars = 0.0
	hp = 100.0
	heli.visible = false
	if P.boat or P.kind != "sport" or P.col != Color("d90429"):
		P.boat = false
		P.kind = "sport"
		P.col = Color("d90429")
		P.acc = 1.2
		swap_model("sport", P.col)
	P.x = G * 2
	P.z = G * 2
	P.th = 0.0
	P.vf = 0.0
	P.vl = 0.0
	cam_th = 0.0
	for c in cops:
		c.node.queue_free()
	cops.clear()
	for c in civs:
		place(c)
		c.cool = 0.0


func crime(n: float) -> void:
	var pp := Vector2(P.x, P.z)
	var wit := false
	for c in civs:
		if Vector2(c.x, c.z).distance_to(pp) < 25.0:
			wit = true
	for p in peds:
		if p.hit <= 0.0 and Vector2(p.x, p.z).distance_to(pp) < 40.0:
			wit = true
	for c in cops:
		if Vector2(c.x, c.z).distance_to(pp) < 90.0:
			wit = true
	if not wit:
		toast("No witnesses, no wanted level")
		return
	stars = minf(6.0, stars + n)
	heat_v = true
	heat_f = true
	hot = pp
	if ws == 0 or ws == 4:
		ws = 1
		ht = 0.0
		for c in cops:
			if Vector2(c.x, c.z).distance_to(pp) < 90.0:
				ws = 2


func toast(t: String) -> void:
	msg = t
	msg_t = 3.0


func blk(c: Dictionary, x: float, z: float) -> bool:
	if c.get("boat", false):
		return not (z > SZ + 16.0 and z < SZ + 500.0 and x > 0.0 and x < SZ)
	return in_b(x, z)


func mvc(c: Dictionary, dx: float, dz: float) -> int:
	if not blk(c, c.x + dx, c.z + dz):
		c.x += dx
		c.z += dz
		return 0
	if not blk(c, c.x + dx, c.z):
		c.x += dx
		return 1
	if not blk(c, c.x, c.z + dz):
		c.z += dz
		return 1
	return 2


func game_over() -> void:
	state = "over"
	over_t = 0.0
	if bank > best:
		best = bank
		var f := FileAccess.open("user://best.txt", FileAccess.WRITE)
		if f:
			f.store_string(str(best))
	l_title.text = "BUSTED"
	l_sub.text = "You lost the Rs %d you carried.\nBanked: Rs %d   Best: Rs %d\nDrove %.1f km, %d robberies\n\nTap to try again" % [cash, bank, best, km, rob]
	l_title.get_parent().visible = true


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if autoplay:
		dt = 1.0 / 60.0
	over_t += dt
	read_input()
	if state == "play":
		update_game(dt)
	else:
		cam_th += dt * 0.3
		cam.look_at_from_position(Vector3(P.x - sin(cam_th) * 14, 6, P.z - cos(cam_th) * 14), Vector3(P.x, 1.5, P.z))
	mm.queue_redraw()
	update_audio()


func update_game(dt: float) -> void:
	tm += dt
	for k in ["h", "c", "m"]:
		if K[k] and not prevK.get(k, false):
			do_action(k)
		prevK[k] = K[k]
	var vf: float = P.vf
	var vl: float = P.vl
	var acc: float = (26.0 * P.acc * (1.0 + upg * 0.08) if (K.g and fuel > 0.0) else 0.0) - ((42.0 if vf > 1.0 else 16.0) if K.b else 0.0)
	vf += acc * dt
	vf *= exp(-0.75 * dt)
	vf = maxf(vf, -9.0)
	var hb: bool = K.b and vf > 12.0
	vl *= exp(-(1.6 if hb else (5.0 if wet else 7.0)) * dt)
	var steer := (1.0 if K.l else 0.0) - (1.0 if K.r else 0.0)
	P.th += steer * 2.1 * dt * clampf(vf / 8.0, -1.0, 1.0) * (1.0 - minf(0.5, absf(vl) / 25.0))
	P.vf = vf
	P.vl = vl
	fuel = maxf(0.0, fuel - absf(vf) * 0.01 * dt)
	km += absf(vf) * dt / 1000.0
	var dx: float = (sin(P.th) * vf + cos(P.th) * vl) * dt
	var dz: float = (cos(P.th) * vf - sin(P.th) * vl) * dt
	var r := mvc(P, dx, dz)
	if r == 1:
		P.vf *= 0.97
		P.vl *= 0.9
	elif r == 2:
		if absf(P.vf) > 9.0:
			hp -= minf(14.0, absf(P.vf) * 0.35)
		P.vf *= -0.3
		P.vl *= -0.3
	for c in civs:
		c.cool -= dt
		if not red_for(c):
			c.x += sin(c.th) * c.sp * dt
			c.z += cos(c.th) * c.sp * dt
		if c.x > SZ + 10: c.x = -10.0
		if c.x < -10: c.x = SZ + 10
		if c.z > SZ + 10: c.z = -10.0
		if c.z < -10: c.z = SZ + 10
		var ddx: float = P.x - c.x
		var ddz: float = P.z - c.z
		var d := sqrt(ddx * ddx + ddz * ddz)
		var rr: float = float(c.node.get_meta("L")) / 2.0 + 2.4
		if d < rr and d > 0.0:
			var o := (rr - d) / 2.0
			var ux := ddx / d
			var uz := ddz / d
			if not in_b(P.x + ux * o, P.z + uz * o):
				P.x += ux * o
				P.z += uz * o
			c.x -= ux * o
			c.z -= uz * o
			if absf(P.vf) > 8.0 and c.cool <= 0.0:
				crime(0.5)
				c.cool = 3.0
			P.vf *= 0.7
			P.vl *= 0.7
		set_m(c)
	for p in peds:
		if p.hit > 0.0:
			p.hit -= dt
			if p.hit <= 0.0:
				p.hit = 0.0
				p.node.rotation.z = 0.0
				p.node.position.y = 0.0
			continue
		p.ph += dt * 6.0
		var near := Vector2(p.x - P.x, p.z - P.z).length()
		var sp := 1.4
		if (near < 14.0 and absf(P.vf) > 6.0) or (horn_t > 0.0
