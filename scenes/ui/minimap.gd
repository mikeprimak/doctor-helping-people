class_name MiniMap
extends Control
## The map in the corner: the whole town turned on its side to fit a tall
## narrow corner (east, out to the farm and forest, is up; north is left),
## with the sleigh on it.
## It is the doctor's memory, like the list: roads and big landmarks are
## always there, but a shop's item shows only once it has been found, and a
## person only once they have been met. Set `show_everything` to mark
## everyone and everything from the start instead.

const PAD := 6.0

var town: Town
var sleigh: Sleigh
var show_everything := false

var _found_shops: Dictionary = {}  ## shop id -> true
var _t := 0.0
var _since_draw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.shop_ring_stopped.connect(func(shop: ShopData) -> void: _found_shops[shop.id] = true)


func _process(dt: float) -> void:
	_t += dt
	_since_draw += dt
	if _since_draw >= 0.066:  # fifteen times a second is plenty for a map
		_since_draw = 0.0
		queue_redraw()


## World metres (x east, z south) to map pixels: south runs right across
## the map and east runs up it.
func _at(x: float, z: float) -> Vector2:
	var span_x := Town.MAX_X - Town.MIN_X
	var span_z := Town.MAX_Z - Town.MIN_Z
	var scale_px := minf((size.x - PAD * 2.0) / span_z, (size.y - PAD * 2.0) / span_x)
	var origin := size * 0.5 - Vector2(span_z, span_x) * scale_px * 0.5
	return origin + Vector2(z - Town.MIN_Z, Town.MAX_X - x) * scale_px


## How tall the map wants to be for a given width, so the town fills it.
static func height_for(width: float) -> float:
	return (width - PAD * 2.0) * (Town.MAX_X - Town.MIN_X) / (Town.MAX_Z - Town.MIN_Z) + PAD * 2.0


func _box(x0: float, z0: float, x1: float, z1: float, color: Color) -> void:
	var a := _at(x0, z0)
	draw_rect(Rect2(a, _at(x1, z1) - a).abs(), color)


func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.07, 0.09, 0.2, 0.9)
	frame.border_color = Color(1.0, 0.85, 0.4)
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(10)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	if town == null:
		return

	_box(Town.MIN_X, Town.MIN_Z, Town.MAX_X, Town.MAX_Z, Color(0.8, 0.86, 1.0, 0.2))  # snow
	_box(Town.RIVER_X - 10, Town.MIN_Z, Town.RIVER_X + 10, Town.MAX_Z, Color(0.2, 0.4, 0.85))  # the river
	_box(-41, -216, 41, -136, Color(0.5, 0.52, 0.62))  # the castle

	# Roads and ice. Shortcuts appear on the map when they open.
	for pass_ice: bool in [false, true]:
		for z in town.map_zones():
			if (z.type == Town.ICE) != pass_ice or z.type == Town.POWDER:
				continue
			if z.change != &"" and not GameState.has_change(z.change):
				continue
			var u := Vector2(z.c, z.s) * z.hx
			var v := Vector2(-z.s, z.c) * z.hz
			var c := Vector2(z.cx, z.cz)
			var corners := PackedVector2Array()
			for corner: Vector2 in [c - u - v, c + u - v, c + u + v, c - u + v]:
				corners.append(_at(corner.x, corner.y))
			var color := Color(0.55, 0.85, 1.0) if pass_ice else Color(0.93, 0.95, 1.0)
			if z.change != &"":
				color = Color(1.0, 0.88, 0.5)  # a shortcut someone opened
			draw_colored_polygon(corners, color)

	for mark in town.landmarks:
		var center: Vector2 = mark["center"]
		var half: Vector2 = (mark["size"] as Vector2) * 0.5
		var color: Color = mark["color"]
		_box(center.x - half.x, center.y - half.y, center.x + half.x, center.y + half.y, color.lightened(0.15))

	if GameState.level == null:
		return
	# Things found and people met.
	for shop in GameState.level.shops:
		if show_everything or _found_shops.has(shop.id):
			_icon(Art.item(shop.item.id), town.ring_position(shop.id), 20.0, shop.item.color)
	for patient in GameState.level.patients:
		var helped := GameState.treated.has(patient.id)
		if show_everything or helped or GameState.met.has(patient.id):
			var at := town.ring_position(patient.location_ring_id)
			var want := 0.0 if helped else 1.5 + 1.5 * sin(_t * 4.0)  # still waiting: a gentle pulse
			_icon(Art.head(patient.id, helped), at, 22.0 + want, patient.color)
	var home := town.ring_position(GameState.level.home_ring_id)
	_icon(Art.item(&"home"), home, 22.0 + (4.0 + 4.0 * sin(_t * 5.0) if GameState.home_call_active else 0.0), Color(1.0, 0.6, 0.35))

	# The sleigh: an arrow pointing the way it faces.
	if sleigh != null:
		var p := _at(sleigh.global_position.x, sleigh.global_position.z)
		var fwd := -sleigh.global_transform.basis.z
		var dir := Vector2(fwd.z, -fwd.x).normalized()  # turned like the map
		var side := Vector2(-dir.y, dir.x)
		var arrow := PackedVector2Array([p + dir * 11.0, p - dir * 7.0 + side * 7.0, p - dir * 3.0, p - dir * 7.0 - side * 7.0])
		var edge := PackedVector2Array()
		for q in arrow:
			edge.append(p + (q - p) * 1.35)
		draw_colored_polygon(edge, Color(0.1, 0.12, 0.25))
		draw_colored_polygon(arrow, Color(1.0, 0.3, 0.25))


func _icon(picture: Texture2D, world: Vector3, px: float, fallback: Color) -> void:
	var p := _at(world.x, world.z)
	if picture != null:
		draw_texture_rect(picture, Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false)
	else:
		draw_circle(p, px * 0.4, Color(0.1, 0.12, 0.25))
		draw_circle(p, px * 0.4 - 2.0, fallback)
