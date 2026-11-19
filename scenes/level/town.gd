class_name Town
extends Node3D
## The greybox Christmas Eve town (design doc §5), built in code so it is
## quick to move things around: roads and surfaces, buildings, the castle,
## the river and its bridges, the frozen pond, the forest road to the farm,
## every ring, and the pieces that react to world changes.
##
## Map: +X is east, +Z is south. The town is about 700 m square with the
## river down its east side; the farm is out east along the forest road, and
## a loop road winds south from it through the deep forest, past clearings
## waiting for forest scenes (FOREST_CLEARINGS). Everything is flat at y = 0
## apart from ramps.
##
## Each place (castle, clinic, square, farm...) keeps its own size; the
## streets between them are long, so the night is a good drive.

const ROAD := &"road"
const POWDER := &"powder"
const ICE := &"ice"

const MIN_X := -350.0
const MAX_X := 790.0
const MIN_Z := -350.0
const MAX_Z := 350.0
const RIVER_X := 210.0
const CELL := 160.0  ## size of a culling cell for instanced scenery, m

const START := Vector3(-254, 0.1, 175)
const START_YAW := -PI / 2.0  ## facing east along the South Road

## Where each ring sits (x, z). Shops use their shop id, patients their
## location_ring_id.
const RING_POS := {
	&"home": Vector2(-254, 181),
	&"clinic_front": Vector2(-154, 3),
	&"clinic_side": Vector2(-136, 17),
	&"general_store": Vector2(-20, -24),
	&"cafe": Vector2(60, 175),
	&"apothecary": Vector2(-110, -175),
	&"beekeeper": Vector2(-254, -181),
	&"square_stage": Vector2(18, -14),
	&"castle_steps": Vector2(0, -125),
	&"farmhouse": Vector2(721, -115),
	&"gatehouse": Vector2(188, 0),
	&"forge": Vector2(-105, 119),
	&"bakery": Vector2(91, 3),
	&"church_steps": Vector2(0, 217),
	&"pond_edge": Vector2(-129, -56),
}
const GINGERBREAD_POS := Vector2(107, 4)

## The forest loop: leaves the forest road at its west end, swings south
## through the trees and rejoins it near the farm.
const FOREST_LOOP: Array[Vector2] = [Vector2(368, 0), Vector2(372, 80), Vector2(420, 160), Vector2(500, 215),
		Vector2(600, 225), Vector2(690, 170), Vector2(720, 90), Vector2(683, 17)]
## Clearings beside the forest loop, kept free of trees, each marked with a
## lantern post for now. A forest scene goes in `_build_forest_scene()`.
const FOREST_CLEARINGS := {
	&"clearing_west": Vector2(379, 130),
	&"clearing_hollow": Vector2(449, 203),
	&"clearing_south": Vector2(550, 242),
	&"clearing_east": Vector2(725, 137),
}
const CLEARING_RADIUS := 16.0

## The horses' paddock, east of the barn.
const PADDOCK_CENTER := Vector2(770, -110)
const PADDOCK_HALF := Vector2(11, 9)
## Townsfolk keep at least this far from anywhere something happens, so
## nobody mistakes one for a person who needs help.
const FOLK_CLEARANCE := 16.0

## Which way each patient stands from their ring (towards their door).
const FIGURE_DIR := {
	&"square_stage": Vector2(0.2, -1),
	&"castle_steps": Vector2(-1.2, -1),  # beside the front gate, not in front of it
	&"farmhouse": Vector2(1, -0.8),
	&"gatehouse": Vector2(0.4, -1),
	&"forge": Vector2(1, 0),
	&"bakery": Vector2(0, 1),
	&"church_steps": Vector2(0, 1),
	&"pond_edge": Vector2(0, -1),
}

## An oriented rectangle on the ground: a surface zone or a keep-clear area.
class Zone:
	var cx := 0.0
	var cz := 0.0
	var c := 1.0  ## direction of the long axis (cos, sin)
	var s := 0.0
	var hx := 0.0  ## half length
	var hz := 0.0  ## half width
	var type: StringName = &"road"
	var pri := 1
	var change: StringName = &""

	func contains(x: float, z: float, margin: float = 0.0) -> bool:
		var dx := x - cx
		var dz := z - cz
		return absf(dx * c + dz * s) <= hx + margin and absf(-dx * s + dz * c) <= hz + margin

var level: LevelConfig
var rings: Dictionary = {}  ## ring id -> Ring
## Named buildings, for the map: {"name", "center": Vector2, "size": Vector2, "color"}.
var landmarks: Array[Dictionary] = []
var _figures: Dictionary = {}  ## patient id -> PaperFigure
var townsfolk: Townsfolk
var smoke: ChimneySmoke

var _zones: Array[Zone] = []
var _clear: Array[Zone] = []
var _rng := RandomNumberGenerator.new()
var _mats: Dictionary = {}
var _windows: Array[Transform3D] = []
var _lamp_posts: Array[Transform3D] = []
var _lamp_bulbs: Array[Transform3D] = []
var _trunks: Array[Transform3D] = []
var _firs: Array[Transform3D] = []
var _fir_caps: Array[Transform3D] = []
var _roof_slabs: Array[Transform3D] = []
var _gables: Array[Transform3D] = []
var _gable_colors: Array[Color] = []
var _chimneys: Array[Transform3D] = []
var _chimney_caps: Array[Transform3D] = []
var _plinths: Array[Transform3D] = []
var _doors: Array[Transform3D] = []
var _door_lamps: Array[Transform3D] = []
var _pools: Array[Vector3] = []  ## where a street lamp lights the snow

var _snow: StandardMaterial3D
var _road_mat: StandardMaterial3D
var _ice_mat: StandardMaterial3D
var _stone: StandardMaterial3D
var _wood: StandardMaterial3D
var _roof: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 1224  # the layout is fixed: same town every run
	_snow = _mat(Color(0.8, 0.83, 0.88))
	_road_mat = _mat(Color(0.5, 0.5, 0.52))  # trodden, sooty street snow
	_ice_mat = _mat(Color(0.42, 0.55, 0.66))
	_ice_mat.roughness = 0.08
	_ice_mat.metallic = 0.3
	_stone = _mat(Color(0.44, 0.42, 0.39))
	_wood = _mat(Color(0.33, 0.22, 0.14))
	_roof = _mat(Color(0.84, 0.86, 0.9))

	_build_ground()
	_build_roads()
	_build_river()
	_build_square()
	_build_castle()
	_build_pond()
	_build_named_buildings()
	_build_farm_and_forest_extras()
	_build_rings()
	_build_carolers()
	_build_rows()
	_build_townsfolk()
	_build_humps_and_ice()
	_build_lamps()
	_build_trees()
	_build_multimeshes()
	_build_smoke()
	_batch_static()
	Events.world_changed.connect(_on_world_changed)
	Events.patient_treated.connect(_on_patient_treated)
	Events.item_picked.connect(_on_item_picked)


## Something picked up: a fountain of sparks in its colour, and gold.
func _on_item_picked(item: ItemData, _tick: int) -> void:
	if level == null:
		return
	for shop in level.shops:
		if shop.item == item:
			var at := ring_position(shop.id) + Vector3(0, 2.0, 0)
			_burst(at, item.color.lightened(0.3), 11.0, 80)
			_burst(at, Color(1.0, 0.85, 0.4), 7.0, 45)


## Someone helped: their cut-out cheers up.
func _on_patient_treated(patient: PatientData, _tick: int) -> void:
	var figure: PaperFigure = _figures.get(patient.id)
	if figure != null:
		figure.set_happy(true)


## What the sleigh is on at this spot. Ice beats road beats powder.
func surface_at(pos: Vector3) -> StringName:
	var best := POWDER
	var best_pri := 0
	for z in _zones:
		if z.pri <= best_pri:
			continue
		if z.change != &"" and not GameState.has_change(z.change):
			continue
		if z.contains(pos.x, pos.z):
			best = z.type
			best_pri = z.pri
	return best


## Every strip of road and ice, for the map. A zone with a `change` only
## exists once that world change has happened.
func map_zones() -> Array[Zone]:
	return _zones


func ring_position(id: StringName) -> Vector3:
	var p: Vector2 = RING_POS.get(id, Vector2.ZERO)
	return Vector3(p.x, 0, p.y)


# --- Ground, roads, surfaces ---------------------------------------------------

func _build_ground() -> void:
	var size := Vector3(MAX_X - MIN_X + 60.0, 2.0, MAX_Z - MIN_Z + 60.0)
	var center := Vector3((MIN_X + MAX_X) * 0.5, -1.0, (MIN_Z + MAX_Z) * 0.5)
	_box(center, size, _snow)
	# Snowbanks all round, with a tall unseen wall so nothing leaves the map.
	var w := MAX_X - MIN_X
	var d := MAX_Z - MIN_Z
	_edge(Vector3(center.x, 0, MIN_Z - 3.0), Vector3(w + 12.0, 3.0, 6.0))
	_edge(Vector3(center.x, 0, MAX_Z + 3.0), Vector3(w + 12.0, 3.0, 6.0))
	_edge(Vector3(MIN_X - 3.0, 0, center.z), Vector3(6.0, 3.0, d + 12.0))
	_edge(Vector3(MAX_X + 3.0, 0, center.z), Vector3(6.0, 3.0, d + 12.0))


func _edge(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 60.0, size.z)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 30.0
	body.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = size.y * 0.5
	mi.material_override = _snow
	body.add_child(mi)
	add_child(body)


func _build_roads() -> void:
	# East-west streets.
	_road(Vector2(-298, 0), Vector2(192, 0), 14.0)  # Main Street, to the drawbridge
	_road(Vector2(228, 0), Vector2(262, 0), 14.0)  # ...and on, east of the river
	_road(Vector2(-298, -175), Vector2(187, -175), 14.0)  # North Road (through the castle)
	_road(Vector2(-298, 175), Vector2(187, 175), 14.0)  # South Road
	# North-south streets.
	_road(Vector2(-298, -182), Vector2(-298, 182), 14.0)
	_road(Vector2(-210, -182), Vector2(-210, 182), 14.0)  # West Avenue
	_road(Vector2(0, -130), Vector2(0, 218), 14.0)  # Centre Avenue: castle steps to church
	_road(Vector2(158, -182), Vector2(158, 305), 14.0)  # River Road
	_road(Vector2(-105, 7), Vector2(-105, 168), 9.0)  # Anvil Lane
	# The long way round the castle wall.
	_road(Vector2(-52, -175), Vector2(-52, -227), 10.0)
	_road(Vector2(-52, -227), Vector2(52, -227), 10.0)
	_road(Vector2(52, -227), Vector2(52, -175), 10.0)
	# The old bridge (the long way over the river) and the east bank.
	_road(Vector2(158, 298), Vector2(262, 298), 12.0)
	_road(Vector2(262, 305), Vector2(262, -7), 12.0)
	# The forest road out to the farm.
	var forest: Array[Vector2] = [Vector2(262, 0), Vector2(368, 0), Vector2(438, -79), Vector2(525, -79),
			Vector2(595, 17), Vector2(683, 17), Vector2(719, -109)]
	for i in forest.size() - 1:
		_road(forest[i], forest[i + 1], 12.0)
	# The forest loop.
	for i in FOREST_LOOP.size() - 1:
		_road(FOREST_LOOP[i], FOREST_LOOP[i + 1], 10.0)

	# Fizzwick: the market alley, a packed-snow path cutting the corner from
	# the square towards home. Until the lights are on it is just powder.
	var alley := WorldChangeObject.new()
	alley.change_id = &"square_lights_on"
	add_child(alley)
	var a := Vector2(-49, 49)
	var b := Vector2(-182, 161)
	_road(a, b, 9.0, ROAD, &"square_lights_on", alley)
	var along := (b - a).normalized()
	var side := Vector2(-along.y, along.x)
	var spacing := (a.distance_to(b) - 24.0) / 9.0
	var bright: Array[Color] = [Color(0.55, 0.16, 0.13), Color(0.2, 0.36, 0.24), Color(0.62, 0.48, 0.2)]
	for i in 10:
		for sgn: float in [-1.0, 1.0]:
			var p := a + along * (12.0 + i * spacing + (4.0 if sgn > 0 else 0.0)) + side * sgn * 7.5
			if absf(p.x + 105.0) < 8.0:
				continue  # leave Anvil Lane open where the alley crosses it
			var stall := _box(Vector3(p.x, 1.1, p.y), Vector3(3.0, 2.2, 2.4), _wood, alley, true, atan2(-along.y, along.x))
			var awning := _box(Vector3(0, 1.4, 0), Vector3(3.6, 0.3, 3.0), _mat(bright[i % 3]), stall, false)
			awning.name = "Awning"

	# Mrs. Maple: the lantern path, straight from the farm to the North Road
	# over a little bridge.
	var path := WorldChangeObject.new()
	path.change_id = &"lantern_path"
	add_child(path)
	_road(Vector2(187, -175), Vector2(221, -175), 12.0, ROAD, &"lantern_path", path, 0.0)
	var from := Vector2(221, -175)
	var to := Vector2(713, -123)
	_road(from, to, 10.0, ROAD, &"lantern_path", path)
	_box(Vector3(RIVER_X, 0.12, -175), Vector3(22.5, 0.2, 13.0), _wood, path, false)
	var dir := (to - from).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var glow := _mat(Color(1.0, 0.62, 0.28), 1.6)
	for i in int((from.distance_to(to) - 16.0) / 20.0):
		var p := from + dir * (8.0 + i * 20.0) + perp * (6.5 if i % 2 == 0 else -6.5)
		_box(Vector3(p.x, 1.0, p.y), Vector3(0.14, 2.0, 0.14), _wood, path, false)
		_box(Vector3(p.x, 2.15, p.y), Vector3(0.4, 0.5, 0.4), glow, path, false)


## A strip of surface from a to b. `extend` lengthens both ends so corners
## and junctions join up.
func _road(a: Vector2, b: Vector2, width: float, type: StringName = ROAD, change: StringName = &"",
		parent: Node3D = self, extend: float = -1.0) -> void:
	var d := b - a
	var u := d.normalized()
	var z := Zone.new()
	z.cx = (a.x + b.x) * 0.5
	z.cz = (a.y + b.y) * 0.5
	z.c = u.x
	z.s = u.y
	z.hx = d.length() * 0.5 + (width * 0.5 if extend < 0.0 else extend)
	z.hz = width * 0.5
	z.type = type
	z.pri = 2 if type == ICE else 1
	z.change = change
	_zones.append(z)
	_clear.append(z)
	if parent == null:
		return  # a surface with nothing drawn (the drawbridge deck draws itself)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(z.hx * 2.0, 0.04, z.hz * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(z.cx, 0.07 if type == ICE else 0.03, z.cz)
	mi.rotation.y = -atan2(u.y, u.x)
	mi.material_override = _ice_mat if type == ICE else _road_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Keep building rows and trees off an area.
func _keep_clear(center: Vector2, half: Vector2) -> void:
	var z := Zone.new()
	z.cx = center.x
	z.cz = center.y
	z.hx = half.x
	z.hz = half.y
	_clear.append(z)


func _is_free(center: Vector2, half: Vector2) -> bool:
	if center.x - half.x < MIN_X + 2.0 or center.x + half.x > MAX_X - 2.0:
		return false
	if center.y - half.y < MIN_Z + 2.0 or center.y + half.y > MAX_Z - 2.0:
		return false
	for z in _clear:
		if _overlaps(z, center, half):
			return false
	return true


## Oriented rectangle against an axis-aligned one (separating axes).
func _overlaps(z: Zone, center: Vector2, half: Vector2) -> bool:
	var d := Vector2(z.cx, z.cz) - center
	var u := Vector2(z.c, z.s)
	var v := Vector2(-z.s, z.c)
	if absf(d.x) > half.x + absf(u.x) * z.hx + absf(v.x) * z.hz:
		return false
	if absf(d.y) > half.y + absf(u.y) * z.hx + absf(v.y) * z.hz:
		return false
	if absf(d.dot(u)) > z.hx + absf(u.x) * half.x + absf(u.y) * half.y:
		return false
	if absf(d.dot(v)) > z.hz + absf(v.x) * half.x + absf(v.y) * half.y:
		return false
	return true


# --- River and bridges -----------------------------------------------------------

func _build_river() -> void:
	var water := _mat(Color(0.03, 0.05, 0.08))
	water.roughness = 0.1
	var w0 := RIVER_X - 10.8
	var w1 := RIVER_X + 10.8
	_box(Vector3(RIVER_X, 0.05, 0), Vector3(20.0, 0.06, MAX_Z - MIN_Z), water, self, false)
	_keep_clear(Vector2(RIVER_X, 0), Vector2(14, MAX_Z))
	# Low stone walls keep the sleigh out of the water, with gaps at the bridges.
	for x: float in [w0, w1]:
		for span: Vector2 in [Vector2(MIN_Z, -182), Vector2(-168, -7), Vector2(7, 291), Vector2(305, MAX_Z)]:
			_box(Vector3(x, 0.7, (span.x + span.y) * 0.5), Vector3(1.2, 1.4, span.y - span.x), _stone)

	# Bram: the drawbridge. Raised, with the gap walled off, until he can shout.
	var plug := WorldChangeObject.new()
	plug.change_id = &"drawbridge_down"
	plug.mode = WorldChangeObject.Mode.DISAPPEAR
	add_child(plug)
	for x: float in [w0, w1]:
		_box(Vector3(x, 0.7, 0), Vector3(1.2, 1.4, 14.0), _stone, plug)
	_road(Vector2(RIVER_X - 11, 0), Vector2(RIVER_X + 11, 0), 14.0, ROAD, &"drawbridge_down", null, 0.0)
	var deck := WorldChangeObject.new()
	deck.change_id = &"drawbridge_down"
	deck.mode = WorldChangeObject.Mode.LOWER
	deck.position = Vector3(RIVER_X - 11.5, 0.2, 0)
	add_child(deck)
	_box(Vector3(11.5, 0, 0), Vector3(23.0, 0.4, 13.6), _wood, deck, false)
	for z: float in [-7.4, 7.4]:
		_box(Vector3(RIVER_X - 13.5, 5.0, z), Vector3(2.4, 10.0, 2.4), _stone)  # bridge towers

	# Mrs. Maple: the lantern path's bridge is walled off until it appears.
	var path_plug := WorldChangeObject.new()
	path_plug.change_id = &"lantern_path"
	path_plug.mode = WorldChangeObject.Mode.DISAPPEAR
	add_child(path_plug)
	for x: float in [w0, w1]:
		_box(Vector3(x, 0.7, -175), Vector3(1.2, 1.4, 14.0), _stone, path_plug)

	# The old bridge: always open, humped, good for a jump.
	_ramp(Vector2(RIVER_X - 10, 298), Vector2(1, 0), 10.0, 11.6, 2.2, _stone)
	_ramp(Vector2(RIVER_X + 10, 298), Vector2(-1, 0), 10.0, 11.6, 2.2, _stone)
	for z: float in [291.7, 304.3]:
		_box(Vector3(RIVER_X, 1.9, z), Vector3(23.0, 3.8, 0.8), _stone)


## A ramp whose low edge is flush with the ground at `start`, rising along `dir`.
func _ramp(start: Vector2, dir: Vector2, run: float, width: float, rise: float, mat: Material) -> void:
	var slope := sqrt(run * run + rise * rise)
	var thick := rise + 1.0
	var body := StaticBody3D.new()
	body.position = Vector3(start.x, 0, start.y)
	body.rotation = Vector3(atan2(rise, run), atan2(-dir.x, -dir.y), 0)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thick, slope)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0, -thick * 0.5, -slope * 0.5)
	body.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = col.position
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


## A snowbank to jump: up one side, down the other, from either direction.
func _hump(center: Vector2, dir: Vector2, run: float, width: float, rise: float) -> void:
	_ramp(center - dir * run, dir, run, width, rise, _snow)
	_ramp(center + dir * run, -dir, run, width, rise, _snow)


func _build_humps_and_ice() -> void:
	_hump(Vector2(110, 175), Vector2(1, 0), 9.0, 14.0, 2.0)
	_hump(Vector2(-210, -87), Vector2(0, 1), 9.0, 14.0, 2.0)
	_hump(Vector2(481, -79), Vector2(1, 0), 9.0, 12.0, 2.2)
	_hump(Vector2(262, 157), Vector2(0, 1), 9.0, 12.0, 2.0)
	_hump(Vector2(-298, 87), Vector2(0, 1), 8.0, 14.0, 1.6)
	_hump(Vector2(645, 197.5), Vector2(90, -55).normalized(), 9.0, 12.0, 2.2)  # on the forest loop
	# Icy patches.
	_road(Vector2(158, 206), Vector2(158, 255), 14.0, ICE, &"", self, 0.0)
	_road(Vector2(609, 17), Vector2(668, 17), 12.0, ICE, &"", self, 0.0)
	_road(Vector2(-298, -105), Vector2(-298, -35), 14.0, ICE, &"", self, 0.0)
	_road(Vector2(505, 215.5), Vector2(535, 218.5), 10.0, ICE, &"", self, 0.0)  # on the forest loop


# --- Town square -------------------------------------------------------------------

func _build_square() -> void:
	_road(Vector2(-32, 0), Vector2(32, 0), 64.0, ROAD, &"", self, 0.0)
	_keep_clear(Vector2(0, 0), Vector2(36, 36))
	# The big tree, in the middle of the crossroads: drive round it.
	_solid_cylinder(Vector3(0, 0, 0), 2.4, 6.0)
	_mesh(_cylinder(0.8, 0.8, 3.0), Vector3(0, 1.5, 0), _wood)
	var green := _mat(Color(0.07, 0.17, 0.11))
	_mesh(_cylinder(0.0, 6.0, 9.0), Vector3(0, 6.0, 0), green)
	_mesh(_cylinder(0.0, 4.6, 7.0), Vector3(0, 10.5, 0), green)
	_mesh(_cylinder(0.0, 3.0, 5.5), Vector3(0, 14.5, 0), green)
	# The festival stage, where Mr. Fizzwick is tangled up.
	_box(Vector3(20, 0.6, -25), Vector3(14.0, 1.2, 6.0), _wood)
	_box(Vector3(20, 3.2, -27.6), Vector3(14.0, 4.0, 0.4), _mat(Color(0.4, 0.1, 0.1)))

	# Fizzwick: the lights. Dark until his finger is bandaged.
	var lights := WorldChangeObject.new()
	lights.change_id = &"square_lights_on"
	add_child(lights)
	var bulbs: Array[StandardMaterial3D] = [_mat(Color(1.0, 0.25, 0.2), 1.5), _mat(Color(0.3, 1.0, 0.4), 1.5),
			_mat(Color(1.0, 0.8, 0.3), 1.5), _mat(Color(0.35, 0.6, 1.0), 1.5)]
	var bulb := SphereMesh.new()
	bulb.radius = 0.28
	bulb.height = 0.56
	bulb.radial_segments = 8
	bulb.rings = 4
	for i in 48:
		var t := float(i) / 48.0
		var height := 2.4 + t * 13.0
		var reach := 5.6 * (1.0 - t) + 0.5
		var ang := t * TAU * 5.0
		_mesh(bulb, Vector3(cos(ang) * reach, height, sin(ang) * reach), bulbs[i % 4], lights)
	_box(Vector3(0, 17.8, 0), Vector3(1.4, 1.4, 0.4), _mat(Color(1.0, 0.85, 0.4), 2.0), lights, false)
	# Garlands round the square, strung between poles.
	for corner: Vector2 in [Vector2(-31, -31), Vector2(31, -31), Vector2(31, 31), Vector2(-31, 31)]:
		_box(Vector3(corner.x, 3.0, corner.y), Vector3(0.3, 6.0, 0.3), _wood, lights, false)
	for i in 4:
		var horizontal := i % 2 == 0
		var offset := -31.0 if i < 2 else 31.0
		for k in 20:
			var along := -29.0 + k * 3.05
			var p := Vector3(along, 5.6, offset) if horizontal else Vector3(offset, 5.6, along)
			_mesh(bulb, p, bulbs[k % 4], lights)
	for p: Vector3 in [Vector3(-14, 7, -14), Vector3(14, 7, 14), Vector3(14, 7, -14), Vector3(-14, 7, 14)]:
		var lamp := OmniLight3D.new()
		lamp.position = p
		lamp.light_color = Color(1.0, 0.8, 0.5)
		lamp.light_energy = 3.0
		lamp.omni_range = 26.0
		lights.add_child(lamp)


# --- Castle ----------------------------------------------------------------------------

func _build_castle() -> void:
	# The castle sits across the North Road. Until the King opens the gates
	# the road stops at its walls and the way past is the loop round the back.
	var c := -175.0  # the North Road, through the middle of the castle
	_keep_clear(Vector2(0, c - 5), Vector2(60, 56))
	var h := 9.0
	# The front wall, with a gateway in the middle where the King waits.
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(sgn * 23.25, h * 0.5, c + 38), Vector3(36.5, h, 3.0), _stone)
	_box(Vector3(0, h - 1.0, c + 38), Vector3(10.0, 2.0, 3.0), _stone, self, false)  # arch over the gateway
	_box(Vector3(0, h * 0.5, c - 40), Vector3(83.0, h, 3.0), _stone)
	for x: float in [-40.0, 40.0]:
		_box(Vector3(x, h * 0.5, c - 24), Vector3(3.0, h, 32.0), _stone)
		_box(Vector3(x, h * 0.5, c + 23), Vector3(3.0, h, 30.0), _stone)
		_box(Vector3(x, h - 0.75, c), Vector3(3.0, 1.5, 16.0), _stone, self, false)  # arch over the gate
		for z: float in [c + 38, c - 40]:
			_box(Vector3(x, 6.5, z), Vector3(7.0, 13.0, 7.0), _stone)
			_box(Vector3(x, 13.6, z), Vector3(8.0, 1.2, 8.0), _roof, self, false)
	# The keep.
	_box(Vector3(0, 9.0, c - 26), Vector3(36.0, 18.0, 20.0), _stone)
	_box(Vector3(0, 18.4, c - 26), Vector3(37.0, 0.8, 21.0), _roof, self, false)
	_add_windows(Vector2(0, c - 26), Vector2(18, 10), 18.0)
	# The banners either side of the front gateway, facing Centre Avenue.
	for x: float in [-7.5, 7.5]:
		_box(Vector3(x, 4.5, c + 39.8), Vector3(2.2, 7.0, 0.3), _mat(Color(0.48, 0.1, 0.1)), self, false)  # banners

	var gates := WorldChangeObject.new()
	gates.change_id = &"castle_gates_open"
	gates.mode = WorldChangeObject.Mode.DISAPPEAR
	add_child(gates)
	for x: float in [-40.0, 40.0]:
		_box(Vector3(x, 4.0, c), Vector3(1.6, 8.0, 16.0), _wood, gates)
	# The great front gate, lamplit, where the King waits: it sinks away too,
	# and a packed-snow drive appears from Centre Avenue into the courtyard.
	_box(Vector3(0, 3.5, c + 38), Vector3(10.0, 7.0, 1.6), _wood, gates)
	_box(Vector3(0, 3.5, c + 38.85), Vector3(7.0, 5.6, 0.2), _mat(Color(1.0, 0.62, 0.3), 1.6), gates, false)
	var drive := WorldChangeObject.new()
	drive.change_id = &"castle_gates_open"
	add_child(drive)
	_road(Vector2(0, c + 46), Vector2(0, c), 10.0, ROAD, &"castle_gates_open", drive)


# --- Frozen pond -------------------------------------------------------------------------

func _build_pond() -> void:
	var center := Vector2(-129, -87)
	var half := Vector2(28, 20)
	_road(Vector2(center.x - half.x, center.y), Vector2(center.x + half.x, center.y), half.y * 2.0, ICE, &"", self, 0.0)
	_keep_clear(center, half + Vector2(5, 5))
	# Pip: the fence comes down once her knee is bandaged.
	var fence := WorldChangeObject.new()
	fence.change_id = &"pond_open"
	fence.mode = WorldChangeObject.Mode.DISAPPEAR
	add_child(fence)
	var rail := _mat(Color(0.36, 0.25, 0.16))
	_box(Vector3(center.x, 0.7, center.y - half.y), Vector3(half.x * 2.0 + 0.6, 1.4, 0.6), rail, fence)
	_box(Vector3(center.x, 0.7, center.y + half.y), Vector3(half.x * 2.0 + 0.6, 1.4, 0.6), rail, fence)
	_box(Vector3(center.x - half.x, 0.7, center.y), Vector3(0.6, 1.4, half.y * 2.0 + 0.6), rail, fence)
	_box(Vector3(center.x + half.x, 0.7, center.y), Vector3(0.6, 1.4, half.y * 2.0 + 0.6), rail, fence)


# --- Buildings ------------------------------------------------------------------------------

func _build_named_buildings() -> void:
	_building(Vector2(-154, 17), Vector2(20, 14), 8.0, Color(0.74, 0.71, 0.64), "Clinic", Vector2(0, -1))
	_building(Vector2(-22, -39), Vector2(16, 12), 7.0, Color(0.42, 0.29, 0.19), "General Store", Vector2(0, 1))
	_building(Vector2(62, 190), Vector2(16, 12), 7.0, Color(0.52, 0.25, 0.19), "Cafe", Vector2(0, -1))
	_building(Vector2(-112, -160), Vector2(16, 12), 7.0, Color(0.46, 0.44, 0.38), "Apothecary", Vector2(0, -1))
	_building(Vector2(91, 17), Vector2(18, 14), 7.0, Color(0.6, 0.42, 0.28), "Bakery", Vector2(0, -1))
	_building(Vector2(-89, 119), Vector2(16, 14), 6.0, Color(0.28, 0.27, 0.26), "Forge", Vector2(-1, 0))
	_building(Vector2(193, -13), Vector2(8, 8), 9.0, Color(0.44, 0.42, 0.39), "Gatehouse", Vector2(0, 1), true)
	_building(Vector2(-254, -197), Vector2(14, 12), 5.5, Color(0.5, 0.36, 0.22), "Beekeeper", Vector2(0, 1))
	_building(Vector2(-254, 199), Vector2(16, 12), 7.0, Color(0.55, 0.26, 0.2), "Home", Vector2(0, -1))
	_building(Vector2(737, -133), Vector2(16, 12), 6.5, Color(0.4, 0.27, 0.17), "Farm", Vector2(-1, 0))
	# The church, with a steeple tall enough to steer by.
	_building(Vector2(0, 246), Vector2(22, 30), 14.0, Color(0.56, 0.54, 0.5), "Church", Vector2(0, -1))
	_box(Vector3(0, 17.0, 235), Vector3(8.0, 34.0, 8.0), _mat(Color(0.56, 0.54, 0.5)), self, false)
	_mesh(_cylinder(0.0, 6.0, 12.0), Vector3(0, 40.0, 235), _roof)
	_dress_named_buildings()
	_box(Vector3(0, 30.0, 230.8), Vector3(3.0, 4.0, 0.3), _mat(Color(1.0, 0.6, 0.26), 1.5), self, false)


## A house: walls, a stone footing, a pitched roof deep in snow, a chimney,
## candle-lit windows and a door. `face` is the side its door is on (pass
## Vector2.ZERO for none); a `label` makes it a named place with a glowing
## door and a sign. `flat` keeps a flat roof (towers).
func _building(center: Vector2, size: Vector2, height: float, color: Color, label: String = "",
		face: Vector2 = Vector2.ZERO, flat: bool = false) -> void:
	_box(Vector3(center.x, height * 0.5, center.y), Vector3(size.x, height, size.y), _mat(color))
	_plinths.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size.x + 0.5, 0.7, size.y + 0.5)), Vector3(center.x, 0.35, center.y)))
	if flat:
		_box(Vector3(center.x, height + 0.3, center.y), Vector3(size.x + 1.0, 0.6, size.y + 1.0), _roof, self, false)
	else:
		_pitched_roof(center, size, height, color)
	_add_windows(center, size * 0.5, height)
	_keep_clear(center, size * 0.5 + Vector2(1, 1))
	if label != "":
		landmarks.append({"name": label, "center": center, "size": size, "color": color})
	if face == Vector2.ZERO:
		return
	var reach := size.x * 0.5 if absf(face.x) > 0.5 else size.y * 0.5
	var front := center + face * (reach + 0.08)
	var turn := Basis(Vector3.UP, atan2(face.x, face.y))
	if label == "":
		# An ordinary front door with a little lamp beside it.
		_doors.append(Transform3D(turn, Vector3(front.x, 1.25, front.y)))
		var beside := front + Vector2(-face.y, face.x) * 1.2
		_door_lamps.append(Transform3D(turn, Vector3(beside.x, 2.3, beside.y)))
		return
	var door_size := Vector3(0.2, 3.0, 2.2) if absf(face.x) > 0.5 else Vector3(2.2, 3.0, 0.2)
	_box(Vector3(front.x, 1.5, front.y), door_size, _mat(Color(1.0, 0.62, 0.3), 1.8), self, false)
	var board := Label3D.new()
	board.text = label
	board.font_size = 96
	board.pixel_size = 0.014
	board.outline_size = 20
	board.modulate = Color(0.95, 0.8, 0.55)
	board.position = Vector3(front.x + face.x * 0.3, minf(height - 1.0, 4.6), front.y + face.y * 0.3)
	board.rotation.y = atan2(face.x, face.y)
	add_child(board)


## Two snowy slabs meeting at a ridge along the building's long side, a
## gable in the wall colour under them, and a chimney.
func _pitched_roof(center: Vector2, size: Vector2, height: float, color: Color) -> void:
	var along_x := size.x >= size.y
	var span := size.y if along_x else size.x
	var length := size.x if along_x else size.y
	var rise := clampf(span * 0.42, 2.2, 6.5)
	var over := 0.8
	var slope := atan2(rise, span * 0.5)
	var run := span * 0.5 + over
	var slab_len := run / cos(slope)
	var place := Transform3D(Basis(Vector3.UP, PI * 0.5 if along_x else 0.0), Vector3(center.x, height, center.y))
	for sgn: float in [-1.0, 1.0]:
		var mid := Vector3(sgn * run * 0.5, rise - tan(slope) * run * 0.5 + 0.2, 0)
		var tilt := Basis(Vector3(0, 0, 1), -sgn * slope).scaled_local(Vector3(slab_len, 0.45, length + 1.6))
		_roof_slabs.append(place * Transform3D(tilt, mid))
	_gables.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(span, rise, length - 0.05)), Vector3(0, rise * 0.5, 0)))
	_gable_colors.append(color)
	var at := Vector3(span * 0.22 * (1.0 if _rng.randf() > 0.5 else -1.0), rise * 0.75, length * _rng.randf_range(-0.3, 0.3))
	var tall := rise * 0.7 + 1.0
	_chimneys.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, tall, 1.0)), at))
	_chimney_caps.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(1.3, 0.3, 1.3)), at + Vector3(0, tall * 0.5 + 0.15, 0)))


# --- What makes each place itself ------------------------------------------------------------

## A shop sign hanging out over the street: a bracket and a round board with
## a picture on both sides (art/signs/<name>, or the item's own icon).
func _sign(at: Vector2, face: Vector2, picture: Texture2D) -> void:
	var out := Vector3(face.x, 0, face.y)
	var base := Vector3(at.x, 4.3, at.y)
	_box(base + out * 0.9, Vector3(0.14 + absf(face.x) * 1.8, 0.14, 0.14 + absf(face.y) * 1.8), _mat(Color(0.12, 0.13, 0.16)), self, false)
	var board := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.14
	disc.radial_segments = 20
	board.mesh = disc
	board.material_override = _mat(Color(0.36, 0.23, 0.13))  # a stained wooden board
	board.position = base + out * 1.4 + Vector3(0, -1.15, 0)
	board.rotation = Vector3(PI / 2.0, atan2(face.x, face.y) + PI / 2.0, 0)
	add_child(board)
	if picture == null:
		return
	picture = _carved(picture)
	for sgn: float in [-1.0, 1.0]:
		var sprite := Sprite3D.new()
		sprite.texture = picture
		sprite.pixel_size = 1.7 / picture.get_height()
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var across := Vector3(-face.y, 0, face.x)
		sprite.position = board.position + across * 0.09 * sgn
		sprite.rotation.y = atan2(across.x * sgn, across.z * sgn)
		add_child(sprite)


## The picture as if carved and painted in wood: every colour becomes a
## shade of brown by its brightness (dark outlines to dark walnut, light
## parts to pale oak), so the sign shows the shop's thing without being the
## item icon itself.
func _carved(picture: Texture2D) -> Texture2D:
	var image := picture.get_image()
	if image == null:
		return picture
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var walnut := Color(0.16, 0.09, 0.04)
	var oak := Color(0.86, 0.68, 0.44)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var shade := walnut.lerp(oak, clampf(c.get_luminance() * 1.15, 0.0, 1.0))
			shade.a = c.a
			image.set_pixel(x, y, shade)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A striped awning over a shop front.
func _awning(front: Vector2, face: Vector2, width: float, color: Color) -> void:
	var yaw := atan2(face.x, face.y)
	for i in int(width / 1.0):
		var across := (i - (int(width / 1.0) - 1) * 0.5) * 1.0
		var p := front + face * 1.0 + Vector2(-face.y, face.x) * across
		var strip := _box(Vector3(p.x, 3.5, p.y), Vector3(1.0, 0.16, 2.2), _mat(color if i % 2 == 0 else Color(0.78, 0.74, 0.66)), self, false, yaw)
		strip.rotation.x = 0.35


func _dress_named_buildings() -> void:
	var dark := _mat(Color(0.12, 0.13, 0.16))
	var red := _mat(Color(0.7, 0.12, 0.1), 0.5)
	# Clinic: a red cross over the door.
	_box(Vector3(-154, 5.6, 9.9), Vector3(2.6, 2.6, 0.2), _mat(Color(0.86, 0.84, 0.8), 0.3), self, false)
	_box(Vector3(-154, 5.6, 9.8), Vector3(2.0, 0.6, 0.2), red, self, false)
	_box(Vector3(-154, 5.6, 9.8), Vector3(0.6, 2.0, 0.2), red, self, false)
	_sign(Vector2(-146, 10), Vector2(0, -1), Art.item(&"bandage"))
	# General store, on the square: an awning, a hanging sign, barrels.
	_awning(Vector2(-22, -33), Vector2(0, 1), 12.0, Color(0.2, 0.28, 0.42))
	_sign(Vector2(-29, -33), Vector2(0, 1), Art.item(&"tissues"))
	for x: float in [-27.0, -17.0]:
		_mesh(_cylinder(0.7, 0.7, 1.4), Vector3(x, 0.7, -31.6), _wood)
	# Cafe, on the South Road: tables out front.
	_awning(Vector2(62, 184), Vector2(0, -1), 12.0, Color(0.52, 0.16, 0.14))
	_sign(Vector2(69, 184), Vector2(0, -1), Art.item(&"cocoa"))
	for x: float in [56.0, 68.0]:
		_mesh(_cylinder(0.9, 0.9, 0.12), Vector3(x, 1.0, 181.6), _roof)
		_mesh(_cylinder(0.12, 0.12, 1.0), Vector3(x, 0.5, 181.6), dark)
	# Apothecary, on the North Road.
	_awning(Vector2(-112, -166), Vector2(0, -1), 12.0, Color(0.18, 0.34, 0.24))
	_sign(Vector2(-119, -166), Vector2(0, -1), Art.item(&"tonic"))
	# Bakery: a pink awning and a big oven chimney, glowing.
	_awning(Vector2(91, 10), Vector2(0, -1), 14.0, Color(0.62, 0.38, 0.38))
	_sign(Vector2(99, 10), Vector2(0, -1), Art.sign(&"bakery"))
	_box(Vector3(98, 6.0, 22), Vector3(2.6, 12.0, 2.6), _mat(Color(0.46, 0.24, 0.18)), self, false)
	_box(Vector3(98, 12.2, 22), Vector3(3.0, 0.5, 3.0), _roof, self, false)
	# Forge: a glowing hearth in the wall, an anvil outside, a stone stack.
	_box(Vector3(-97.2, 1.7, 119), Vector3(0.3, 2.6, 5.0), _mat(Color(1.0, 0.45, 0.1), 3.5), self, false)
	_sign(Vector2(-97, 113), Vector2(-1, 0), Art.sign(&"forge"))
	_box(Vector3(-100, 0.5, 124), Vector3(0.8, 1.0, 0.8), _wood, self, false)
	_box(Vector3(-100, 1.2, 124), Vector3(1.6, 0.5, 0.7), dark, self, false)
	_box(Vector3(-85, 5.5, 115), Vector3(2.4, 11.0, 2.4), _stone, self, false)
	var hearth := OmniLight3D.new()
	hearth.position = Vector3(-99, 2.0, 119)
	hearth.light_color = Color(1.0, 0.5, 0.2)
	hearth.light_energy = 2.5
	hearth.omni_range = 12.0
	add_child(hearth)
	# Gatehouse: battlements.
	for dx: float in [-3.4, 0.0, 3.4]:
		for dz: float in [-3.4, 3.4]:
			_box(Vector3(193 + dx, 10.1, -13 + dz), Vector3(1.6, 1.4, 1.6), _stone, self, false)
	for dx: float in [-3.4, 3.4]:
		_box(Vector3(193 + dx, 10.1, -13), Vector3(1.6, 1.4, 1.6), _stone, self, false)
	# Beekeeper: hives in the garden, each under a cap of snow.
	_sign(Vector2(-248, -191), Vector2(0, 1), Art.item(&"honey"))
	for x: float in [-267.0, -264.0, -261.0]:
		for i in 3:
			_mesh(_cylinder(0.75 - i * 0.12, 0.85 - i * 0.12, 0.6), Vector3(x, 0.3 + i * 0.6, -187), _mat(Color(0.66, 0.5, 0.22)))
		_mesh(_cylinder(0.0, 0.6, 0.5), Vector3(x, 2.05, -187), _roof)
		_box(Vector3(x, 0.45, -186.2), Vector3(0.3, 0.2, 0.1), dark, self, false)
	# Home: a wreath on the door and a snowman in the garden.
	var wreath := TorusMesh.new()
	wreath.inner_radius = 0.45
	wreath.outer_radius = 0.8
	var wreath_at := MeshInstance3D.new()
	wreath_at.mesh = wreath
	wreath_at.material_override = _mat(Color(0.08, 0.24, 0.12))
	wreath_at.position = Vector3(-254, 2.2, 192.75)
	wreath_at.rotation.x = PI / 2.0
	add_child(wreath_at)
	_box(Vector3(-254, 2.9, 192.6), Vector3(0.6, 0.35, 0.2), red, self, false)
	var snow_ball := SphereMesh.new()
	snow_ball.radius = 0.5
	snow_ball.height = 1.0
	for i in 3:
		var r := 1.9 - i * 0.5
		var ball := MeshInstance3D.new()
		ball.mesh = snow_ball
		ball.scale = Vector3(r, r, r)
		ball.position = Vector3(-266, 0.8 + i * 1.15, 189)
		ball.material_override = _roof
		add_child(ball)
	_mesh(_cylinder(0.0, 0.12, 0.6), Vector3(-266, 3.1, 188.5), _mat(Color(1.0, 0.5, 0.1)))
	_mesh(_cylinder(0.35, 0.35, 0.5), Vector3(-266, 3.8, 189), dark)
	_mesh(_cylinder(0.55, 0.55, 0.06), Vector3(-266, 3.55, 189), dark)
	# Farm: a silo by the barn.
	_mesh(_cylinder(3.0, 3.0, 12.0), Vector3(755, 6.0, -121), _mat(Color(0.5, 0.48, 0.44)))
	_mesh(_cylinder(0.0, 3.4, 3.0), Vector3(755, 13.5, -121), _roof)


func _add_windows(center: Vector2, half: Vector2, height: float) -> void:
	var rows: Array[float] = [2.0]
	if height > 6.5:
		rows.append(5.0)
	if height > 12.0:
		rows.append(9.0)
	for side in 4:
		var normal := Vector2(1, 0).rotated(side * PI * 0.5).round()
		var along := Vector2(-normal.y, normal.x)
		var reach := half.x if absf(normal.x) > 0.5 else half.y
		var length := (half.y if absf(normal.x) > 0.5 else half.x) * 2.0
		var count := int(length / 3.6)
		for i in count:
			for y in rows:
				if _rng.randf() > 0.72:
					continue  # nobody home in that room
				var p := center + normal * (reach + 0.04) + along * ((i - (count - 1) * 0.5) * 3.6)
				var turn := Basis(Vector3.UP, atan2(normal.x, normal.y))
				_windows.append(Transform3D(turn, Vector3(p.x, y, p.y)))


func _build_rows() -> void:
	# Houses along both sides of every town street, skipping anywhere that
	# is already spoken for (roads, rings, the pond, the castle, shops).
	var streets: Array = [
		[Vector2(-290, 0), Vector2(147, 0), 7.0],
		[Vector2(-290, -175), Vector2(147, -175), 7.0],
		[Vector2(-290, 175), Vector2(147, 175), 7.0],
		[Vector2(-298, -166), Vector2(-298, 166), 7.0],
		[Vector2(-210, -166), Vector2(-210, 166), 7.0],
		[Vector2(0, -120), Vector2(0, 210), 7.0],
		[Vector2(158, -166), Vector2(158, 285), 7.0],
		[Vector2(-105, 10), Vector2(-105, 165), 4.5],
	]
	for street: Array in streets:
		var from: Vector2 = street[0]
		var to: Vector2 = street[1]
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		_row(from, to, side, street[2])
		_row(from, to, -side, street[2])


func _row(from: Vector2, to: Vector2, side: Vector2, road_half: float) -> void:
	# Brick, timber, stone and limewash, as they look by moonlight.
	var palette: Array[Color] = [Color(0.52, 0.24, 0.18), Color(0.42, 0.21, 0.16), Color(0.58, 0.36, 0.26),
			Color(0.4, 0.28, 0.18), Color(0.3, 0.21, 0.14), Color(0.46, 0.44, 0.4), Color(0.66, 0.62, 0.54)]
	var along := (to - from).normalized()
	var total := from.distance_to(to)
	var t := 0.0
	while t < total - 8.0:
		var width := _rng.randf_range(9.0, 16.0)
		var depth := _rng.randf_range(9.0, 13.0)
		var height := _rng.randf_range(5.0, 9.5)
		var center := from + along * (t + width * 0.5) + side * (road_half + 2.0 + depth * 0.5)
		var size := Vector2(width, depth) if absf(along.x) > 0.5 else Vector2(depth, width)
		if _is_free(center, size * 0.5 + Vector2(1.5, 1.5)):
			_building(center, size, height, palette[_rng.randi() % palette.size()], "", -side)
		t += width + _rng.randf_range(1.5, 5.0)


func _build_farm_and_forest_extras() -> void:
	_box(Vector3(747, 4.0, -107), Vector3(12.0, 8.0, 16.0), _mat(Color(0.38, 0.16, 0.12)))  # barn
	_box(Vector3(747, 8.3, -107), Vector3(13.0, 0.6, 17.0), _roof, self, false)
	_keep_clear(Vector2(747, -107), Vector2(8, 10))
	_keep_clear(Vector2(721, -119), Vector2(14, 14))
	# A paddock behind the barn, with horses in it.
	var rail := _mat(Color(0.36, 0.25, 0.16))
	var c := PADDOCK_CENTER
	var h := PADDOCK_HALF
	for side: float in [-1.0, 1.0]:
		_box(Vector3(c.x, 0.9, c.y + side * h.y), Vector3(h.x * 2.0, 0.2, 0.2), rail, self, false)
		_box(Vector3(c.x, 0.5, c.y + side * h.y), Vector3(h.x * 2.0, 0.2, 0.2), rail, self, false)
		_box(Vector3(c.x + side * h.x, 0.9, c.y), Vector3(0.2, 0.2, h.y * 2.0), rail, self, false)
		_box(Vector3(c.x + side * h.x, 0.5, c.y), Vector3(0.2, 0.2, h.y * 2.0), rail, self, false)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(Vector3(c.x + corner.x * h.x, 0.6, c.y + corner.y * h.y), Vector3(0.3, 1.2, 0.3), _wood, self, false)
	_keep_clear(c, h + Vector2(3, 3))
	_build_forest_clearings()


## The clearings along the forest loop: no trees, a lantern post at the
## roadside, and whatever scene belongs there.
func _build_forest_clearings() -> void:
	var glow := _mat(Color(1.0, 0.62, 0.28), 1.6)
	for id: StringName in FOREST_CLEARINGS:
		var at: Vector2 = FOREST_CLEARINGS[id]
		_keep_clear(at, Vector2(CLEARING_RADIUS, CLEARING_RADIUS))
		_box(Vector3(at.x, 1.4, at.y), Vector3(0.2, 2.8, 0.2), _wood)
		_box(Vector3(at.x, 2.95, at.y), Vector3(0.5, 0.6, 0.5), glow, self, false)
		_build_forest_scene(id, at)


## Forest scenes go here, one per clearing id. Empty clearings are fine.
func _build_forest_scene(_id: StringName, _at: Vector2) -> void:
	pass


# --- Rings and people --------------------------------------------------------------------------

func _build_rings() -> void:
	if level == null:
		return
	for shop in level.shops:
		var ring := Ring.new()
		ring.kind = Ring.Kind.SHOP
		ring.shop = shop
		ring.title = shop.item.display_name
		ring.color = shop.item.color
		ring.radius = 3.5
		_add_ring(ring, shop.id)
	for patient in level.patients:
		var ring := Ring.new()
		ring.kind = Ring.Kind.PATIENT
		ring.patient = patient
		ring.title = patient.display_name
		ring.color = Color(1.0, 0.86, 0.45)
		_add_ring(ring, patient.location_ring_id)
		var dir: Vector2 = FIGURE_DIR.get(patient.location_ring_id, Vector2(0, -1))
		var at: Vector2 = RING_POS[patient.location_ring_id] + dir.normalized() * 7.4
		var ground := 1.2 if patient.location_ring_id == &"square_stage" else 0.0
		if Art.body(patient.id, false) != null:
			var figure := PaperFigure.new()
			figure.person = patient.id
			figure.position = Vector3(at.x, ground, at.y)
			add_child(figure)
			_figures[patient.id] = figure
		else:
			_figure(Vector3(at.x, ground, at.y), patient.color, self)
	var home := Ring.new()
	home.kind = Ring.Kind.HOME
	home.title = "Home"
	home.color = Color(1.0, 0.6, 0.35)
	_add_ring(home, level.home_ring_id)
	# Barnaby: free gingerbread at the bakery window, once his tummy settles.
	var ginger := Ring.new()
	ginger.kind = Ring.Kind.REFILL
	ginger.title = "Gingerbread"
	ginger.color = Color(0.85, 0.5, 0.25)
	ginger.radius = 4.0
	ginger.position = Vector3(GINGERBREAD_POS.x, 0, GINGERBREAD_POS.y)
	add_child(ginger)
	rings[&"gingerbread"] = ginger
	_keep_clear(GINGERBREAD_POS, Vector2(6, 6))


func _add_ring(ring: Ring, id: StringName) -> void:
	ring.ring_id = id
	ring.position = ring_position(id)
	ring.name = "Ring_%s" % id
	add_child(ring)
	rings[id] = ring
	_keep_clear(RING_POS[id], Vector2(ring.radius + 2.0, ring.radius + 2.0))


## A little box person.
func _figure(at: Vector3, color: Color, parent: Node3D) -> void:
	_box(at + Vector3(0, 0.75, 0), Vector3(0.6, 1.1, 0.4), _mat(color), parent, false)
	_box(at + Vector3(0, 1.5, 0), Vector3(0.36, 0.36, 0.36), _mat(Color(0.95, 0.78, 0.65)), parent, false)
	_box(at + Vector3(0, 0.1, 0), Vector3(0.5, 0.2, 0.3), _mat(Color(0.2, 0.16, 0.14)), parent, false)


func _build_carolers() -> void:
	# Clara: once she can sing, carolers come out all over town.
	var carolers := WorldChangeObject.new()
	carolers.change_id = &"carolers"
	add_child(carolers)
	var coats: Array[Color] = [Color(0.5, 0.12, 0.1), Color(0.14, 0.3, 0.18), Color(0.18, 0.22, 0.38)]
	var glow := _mat(Color(1.0, 0.64, 0.3), 1.6)
	for spot: Vector2 in [Vector2(-14, -12), Vector2(10, 226), Vector2(34, 9), Vector2(10, -77), Vector2(-175, 9),
			Vector2(140, -164), Vector2(-236, 166), Vector2(-198, -60), Vector2(148, 120), Vector2(330, 9)]:
		_keep_clear(spot, Vector2(3, 2))
		for i in 3:
			_figure(Vector3(spot.x + (i - 1) * 0.9, 0, spot.y + absf(i - 1) * 0.4), coats[i], carolers)
		_box(Vector3(spot.x, 2.1, spot.y - 0.6), Vector3(0.3, 0.36, 0.3), glow, carolers, false)


# --- Townsfolk --------------------------------------------------------------------------------

## People, dogs and cats along the pavements, a few chatting in the square,
## horses in the paddock. Placed before the trees, so `_clear` holds only
## roads, buildings and rings.
func _build_townsfolk() -> void:
	townsfolk = Townsfolk.new()
	townsfolk.name = "Townsfolk"
	add_child(townsfolk)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1225
	var streets: Array = [
		[Vector2(-290, 0), Vector2(147, 0), 7.0], [Vector2(-290, -175), Vector2(147, -175), 7.0],
		[Vector2(-290, 175), Vector2(147, 175), 7.0], [Vector2(-298, -166), Vector2(-298, 166), 7.0],
		[Vector2(-210, -166), Vector2(-210, 166), 7.0], [Vector2(0, -120), Vector2(0, 210), 7.0],
		[Vector2(158, -166), Vector2(158, 285), 7.0], [Vector2(-105, 10), Vector2(-105, 165), 4.5],
	]
	for street: Array in streets:
		var from: Vector2 = street[0]
		var to: Vector2 = street[1]
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		var pavement: float = street[2] + 0.9
		var total := from.distance_to(to)
		var t := rng.randf_range(10.0, 40.0)
		while t < total - 10.0:
			var sgn := 1.0 if rng.randf() < 0.5 else -1.0
			var p := from + along * t + side * sgn * pavement
			var roll := rng.randf()
			if roll < 0.55 and townsfolk.looks_left() > 0:
				var q := p + along * rng.randf_range(12.0, 26.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				if _folk_spot(p) and _folk_spot(q):
					townsfolk.add_person(p, q)
			elif _folk_spot(p):
				if roll < 0.7 and townsfolk.looks_left() > 0:
					townsfolk.add_person(p)
				elif roll < 0.85:
					townsfolk.add_dog(p)
				else:
					townsfolk.add_cat(p + side * sgn * 0.4)
			t += rng.randf_range(22.0, 45.0)
	# Neighbours chatting under the garlands, in twos.
	for spot: Vector2 in [Vector2(-27, 24), Vector2(25, 27), Vector2(-29, -4), Vector2(28, 6)]:
		if _folk_spot(spot, false):
			townsfolk.add_person(spot)
			townsfolk.add_person(spot + Vector2(1.3, 0.4))
	townsfolk.add_dog(Vector2(-24, 28))
	# Twins: the only two pairs in town who look alike.
	townsfolk.add_twins(Vector2(-11, 29), 0)
	townsfolk.add_twins(Vector2(9, 29), 1)
	# The farm.
	for i in 3:
		townsfolk.add_horse(PADDOCK_CENTER, PADDOCK_HALF - Vector2(2, 2))
	townsfolk.add_dog(Vector2(705, -100))
	townsfolk.add_cat(Vector2(742, -98))


## True if a townsperson can stand here: not inside a building and well
## away from every ring.
func _folk_spot(p: Vector2, check_clear: bool = true) -> bool:
	for id: StringName in RING_POS:
		if p.distance_to(RING_POS[id]) < FOLK_CLEARANCE:
			return false
	if p.distance_to(GINGERBREAD_POS) < FOLK_CLEARANCE:
		return false
	if not check_clear:
		return true
	var roads := {}
	for z in _zones:
		roads[z] = true
	for z in _clear:
		if not roads.has(z) and z.contains(p.x, p.y):
			return false
	return true


func _build_smoke() -> void:
	var tops: Array[Vector3] = []
	for cap in _chimney_caps:
		tops.append(cap.origin)
	smoke = ChimneySmoke.new()
	smoke.name = "ChimneySmoke"
	add_child(smoke)
	smoke.setup(tops)


# --- Lamps and trees ------------------------------------------------------------------------------

func _build_lamps() -> void:
	var streets: Array = [
		[Vector2(-290, 0), Vector2(190, 0), 7.0], [Vector2(-290, -175), Vector2(185, -175), 7.0],
		[Vector2(-290, 175), Vector2(185, 175), 7.0], [Vector2(-298, -175), Vector2(-298, 175), 7.0],
		[Vector2(-210, -175), Vector2(-210, 175), 7.0], [Vector2(0, -125), Vector2(0, 210), 7.0],
		[Vector2(158, -175), Vector2(158, 298), 7.0], [Vector2(262, 298), Vector2(262, 0), 6.0],
	]
	for street: Array in streets:
		var from: Vector2 = street[0]
		var to: Vector2 = street[1]
		var half: float = street[2]
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		var total := from.distance_to(to)
		var i := 0
		var t := 14.0
		while t < total:
			var p := from + along * t + side * (half + 0.8) * (1.0 if i % 2 == 0 else -1.0)
			if absf(p.x) > 34.0 or absf(p.y) > 34.0:  # not in the square
				_lamp_posts.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 1.9, p.y)))
				_pools.append(Vector3(p.x, 0, p.y))
				_lamp_bulbs.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 4.0, p.y)))
			i += 1
			t += 26.0


func _build_trees() -> void:
	# The forest: thick along the road to the farm, scattered beyond.
	for i in 1700:
		var p := Vector2(_rng.randf_range(RIVER_X + 18.0, MAX_X - 4.0), _rng.randf_range(MIN_Z + 4.0, MAX_Z - 4.0))
		_try_tree(p, 2.5)
	# Some in town, in the open snow behind the houses.
	for i in 300:
		var p := Vector2(_rng.randf_range(MIN_X + 6.0, RIVER_X - 16.0), _rng.randf_range(MIN_Z + 6.0, MAX_Z - 6.0))
		_try_tree(p, 4.0)


func _try_tree(p: Vector2, margin: float) -> void:
	for z in _clear:
		if z.contains(p.x, p.y, margin):
			return
	var s := _rng.randf_range(0.8, 1.5)
	var at := Vector3(p.x, 0, p.y)
	_trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), at + Vector3(0, 1.0 * s, 0)))
	_firs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), at + Vector3(0, 4.4 * s, 0)))
	_fir_caps.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), at + Vector3(0, 6.6 * s, 0)))
	_solid_cylinder(at, 0.45 * s, 4.0)
	_keep_clear(p, Vector2(1.5, 1.5))


func _build_multimeshes() -> void:
	var window := BoxMesh.new()
	window.size = Vector3(1.1, 1.3, 0.12)
	_multimesh(window, _mat(Color(1.0, 0.46, 0.14), 1.0), _windows)
	var post := BoxMesh.new()
	post.size = Vector3(0.18, 3.8, 0.18)
	_multimesh(post, _mat(Color(0.12, 0.13, 0.16)), _lamp_posts)
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.5, 0.6, 0.5)
	_multimesh(bulb, _mat(Color(1.0, 0.55, 0.2), 1.4), _lamp_bulbs)
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	_multimesh(unit, _roof, _roof_slabs)
	_multimesh(unit, _mat(Color(0.42, 0.22, 0.17)), _chimneys)
	_multimesh(unit, _roof, _chimney_caps)
	_multimesh(unit, _stone, _plinths)
	var gable := PrismMesh.new()
	gable.size = Vector3.ONE
	var gable_mat := StandardMaterial3D.new()
	gable_mat.vertex_color_use_as_albedo = true
	gable_mat.vertex_color_is_srgb = true
	gable_mat.roughness = 0.9
	_multimesh(gable, gable_mat, _gables, _gable_colors)
	var door := BoxMesh.new()
	door.size = Vector3(1.6, 2.5, 0.3)
	_multimesh(door, _mat(Color(0.26, 0.15, 0.09)), _doors)
	var door_lamp := BoxMesh.new()
	door_lamp.size = Vector3(0.3, 0.4, 0.3)
	_multimesh(door_lamp, _mat(Color(1.0, 0.55, 0.2), 1.4), _door_lamps)
	_build_lantern_light()
	_multimesh(_cylinder(0.3, 0.38, 2.0), _wood, _trunks)
	_multimesh(_cylinder(0.0, 2.2, 5.6), _mat(Color(0.06, 0.15, 0.1)), _firs)
	_multimesh(_cylinder(0.0, 0.95, 2.4), _roof, _fir_caps)


## Lantern light without real lights (on this renderer each real one costs
## a whole extra drawing pass, and a glow pass cost a quarter of the frame):
## a soft halo round every lamp, and a warm pool on the snow beneath it.
func _build_lantern_light() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.4))
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64

	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.billboard_keep_scale = true
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo_mat.albedo_texture = soft
	halo_mat.albedo_color = Color(1.0, 0.6, 0.26, 0.6)
	var halo := QuadMesh.new()
	halo.size = Vector2(2.8, 2.8)
	_multimesh(halo, halo_mat, _lamp_bulbs)
	var small := QuadMesh.new()
	small.size = Vector2(1.5, 1.5)
	_multimesh(small, halo_mat, _door_lamps)

	var pool_mat := halo_mat.duplicate() as StandardMaterial3D
	pool_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	pool_mat.albedo_color = Color(1.0, 0.58, 0.26, 0.35)
	var pool := PlaneMesh.new()
	pool.size = Vector2(13, 13)
	var spots: Array[Transform3D] = []
	for p in _pools:
		spots.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.1, 0)))
	for t in _door_lamps:
		spots.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.45, 1, 0.45)), Vector3(t.origin.x, 0.09, t.origin.z)))
	_multimesh(pool, pool_mat, spots)


## Instanced copies of one mesh, split into map cells so the camera only
## draws the cells it can see (one multimesh across the whole map is drawn
## in full every frame, wherever you look).
func _multimesh(mesh: Mesh, mat: Material, xforms: Array[Transform3D], colors: Array[Color] = []) -> void:
	var cells: Dictionary = {}  ## Vector2i -> Array of indices
	for i in xforms.size():
		var o := xforms[i].origin
		var key := Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(i)
	for key: Vector2i in cells:
		var picks: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not colors.is_empty()
		mm.mesh = mesh
		mm.instance_count = picks.size()
		for n in picks.size():
			var i: int = picks[n]
			mm.set_instance_transform(n, xforms[i])
			if i < colors.size():
				mm.set_instance_color(n, colors[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## Every box and cylinder above is its own draw call, and there are
## hundreds. Once the town is built, the ones that never move or change are
## merged: one mesh per material per map cell. Collision stays as it was.
## Anything under a world change, ring or figure is left alone.
func _batch_static() -> void:
	var groups: Dictionary = {}  ## [material, shadow, cell] -> Array of MeshInstance3D
	for child in get_children():
		var found: Array[MeshInstance3D] = []
		if child is MeshInstance3D:
			found.append(child)
		elif child is StaticBody3D:
			for sub in child.get_children():
				if sub is MeshInstance3D:
					found.append(sub)
		for mi in found:
			if not (mi.mesh is PrimitiveMesh) or mi.material_override == null:
				continue
			var xf := mi.global_transform
			var box := xf * mi.mesh.get_aabb()
			if box.size.x > CELL * 1.5 or box.size.z > CELL * 1.5:
				continue  # long walls and roads: merging them would stop their cell ever being culled
			var at := box.get_center()
			var key := [mi.material_override, mi.cast_shadow, floori(at.x / CELL), floori(at.z / CELL)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(mi)
	for key: Array in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in list:
			st.append_from(mi.mesh, 0, mi.global_transform)
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.material_override = key[0]
		merged.cast_shadow = key[1]
		add_child(merged)
		for mi: MeshInstance3D in list:
			mi.queue_free()


# --- World changes: the celebration -------------------------------------------------------------

func _on_world_changed(id: StringName, _tick: int) -> void:
	if level == null:
		return
	for patient in level.patients:
		if patient.world_change_id != id:
			continue
		var at := ring_position(patient.location_ring_id)
		_burst(at + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.4), 5.0, 90)
	if id == &"lantern_path":
		var colors: Array[Color] = [Color(1.0, 0.3, 0.3), Color(0.4, 1.0, 0.5), Color(1.0, 0.9, 0.4)]
		for i in 3:
			_burst(Vector3(733.0 + (i - 1) * 14.0, 30.0 + i * 5.0, -133.0), colors[i], 16.0, 160)


## A one-off shower of sparks. Cosmetic.
func _burst(at: Vector3, color: Color, power: float, amount: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.position = at
	p.amount = amount
	p.lifetime = 2.0
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = power * 0.5
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -5.0, 0)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)


# --- Small builders ----------------------------------------------------------------------------------

func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## A box, solid by default. Returns the node so things can be parented to it.
func _box(center: Vector3, size: Vector3, mat: Material, parent: Node3D = self, solid: bool = true,
		yaw: float = 0.0) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not solid:
		mi.position = center
		mi.rotation.y = yaw
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = center
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.add_child(mi)
	parent.add_child(body)
	return body


func _mesh(mesh: Mesh, at: Vector3, mat: Material, parent: Node3D = self) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)


func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	return mesh


func _solid_cylinder(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, height * 0.5, 0)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)
