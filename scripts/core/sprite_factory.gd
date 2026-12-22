extends Node

# Procedural cohesive pixel-art texture generator.
# Uses a warm-dark outline palette and consistent shading rules across tiles,
# props, buildings, creatures, characters, and item icons (all crisp nearest-neighbor!).

const OUT := Color("#1a1c23")
const SHADOW := Color(0.05, 0.07, 0.1, 0.34)

var tiles: Dictionary = {}       # tile_id -> ImageTexture (24x24)
var tile_alts: Dictionary = {}   # tile_id -> Array[ImageTexture]
var props: Dictionary = {}       # prop_type -> ImageTexture
var buildings: Dictionary = {}   # build_id -> ImageTexture
var enemies: Dictionary = {}     # enemy_id -> Array[ImageTexture] (2 anim frames)
var items: Dictionary = {}       # item_id -> ImageTexture (16x16)
var player_frames: Dictionary = {} # "down_0", "up_0", etc.
var npc_tex: ImageTexture
var light_tex: ImageTexture
var shadow_tex: ImageTexture

func _ready() -> void:
	_build_utility()
	_build_tiles()
	_build_props()
	_build_buildings()
	_build_player()
	_build_npc()
	_build_enemies()
	_build_items()

func get_tile_tex(t_id: int, variant: int = 0) -> ImageTexture:
	if tile_alts.has(t_id):
		var arr: Array = tile_alts[t_id]
		return arr[posmod(variant, arr.size())]
	return tiles.get(t_id, tiles[GameConstants.Tile.GRASS])

func get_prop_tex(p_type: int) -> ImageTexture:
	return props.get(p_type, props[GameConstants.PropType.ROCK_NODE])

func get_building_tex(b_id: String) -> ImageTexture:
	return buildings.get(b_id, buildings["foundation"])

func get_enemy_tex(e_id: String, frame: int = 0) -> ImageTexture:
	var arr: Array = enemies.get(e_id, enemies["slime"])
	return arr[posmod(frame, arr.size())]

func get_item_tex(item_id: String) -> ImageTexture:
	if items.has(item_id):
		return items[item_id]
	return items["stick"]

func _make_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func _to_tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, c)

func _ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	var minx: int = int(floor(cx - rx))
	var maxx: int = int(ceil(cx + rx))
	var miny: int = int(floor(cy - ry))
	var maxy: int = int(ceil(cy + ry))
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var dx: float = (float(x) - cx) / maxf(rx, 0.01)
			var dy: float = (float(y) - cy) / maxf(ry, 0.01)
			if dx * dx + dy * dy <= 1.0:
				_px(img, x, y, c)

func _outline(img: Image, oc: Color = OUT) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var src := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			if src.get_pixel(x, y).a > 0.1:
				continue
			var hit := false
			if x > 0 and src.get_pixel(x - 1, y).a > 0.1: hit = true
			elif x < w - 1 and src.get_pixel(x + 1, y).a > 0.1: hit = true
			elif y > 0 and src.get_pixel(x, y - 1).a > 0.1: hit = true
			elif y < h - 1 and src.get_pixel(x, y + 1).a > 0.1: hit = true
			if hit:
				img.set_pixel(x, y, oc)

func _build_utility() -> void:
	# Soft radial light sprite (warm white, tinted per usage)
	var li := _make_img(96, 96)
	for y in range(96):
		for x in range(96):
			var d: float = Vector2(x - 48, y - 48).length() / 48.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.85
			li.set_pixel(x, y, Color(1, 1, 1, a))
	light_tex = _to_tex(li)

	var sh := _make_img(24, 12)
	_ell(sh, 12.0, 6.0, 9.5, 4.2, SHADOW)
	shadow_tex = _to_tex(sh)

func _make_tile(base: Color, accent: Color, dark: Color, seed_v: int, mode: String = "grass") -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var img := _make_img(24, 24)
	img.fill(base)
	for i in range(18):
		var x: int = rng.randi_range(0, 23)
		var y: int = rng.randi_range(0, 23)
		var col: Color = accent if rng.randf() > 0.48 else dark
		if mode == "grass":
			_px(img, x, y, col)
			if rng.randf() > 0.55:
				_px(img, x, y - 1, col)
		elif mode == "water":
			if y % 6 == 0 or rng.randf() > 0.65:
				_rect(img, x, y, rng.randi_range(2, 5), 1, col)
		elif mode == "stone":
			_rect(img, x, y, rng.randi_range(1, 3), rng.randi_range(1, 2), col)
		elif mode == "ruin":
			_rect(img, 0, 0, 24, 24, base)
			for by in [0, 12]:
				_rect(img, 0, by, 24, 1, dark)
			_rect(img, 11, 0, 1, 12, dark)
			_rect(img, 5, 12, 1, 12, dark)
			_rect(img, 18, 12, 1, 12, dark)
			for j in range(10):
				_px(img, rng.randi_range(0, 23), rng.randi_range(0, 23), accent)
			break
		elif mode == "bridge":
			for py in range(0, 24, 4):
				_rect(img, 0, py, 24, 3, base)
				_rect(img, 0, py + 3, 24, 1, dark)
			_rect(img, 0, 0, 2, 24, accent)
			_rect(img, 22, 0, 2, 24, accent)
			break
		else:
			_px(img, x, y, col)
	return _to_tex(img)

func _build_tiles() -> void:
	tile_alts[GameConstants.Tile.WATER] = [
		_make_tile(Color("#2d6f8e"), Color("#56a9c8"), Color("#20546d"), 11, "water"),
		_make_tile(Color("#2d6f8e"), Color("#6cc0dc"), Color("#20546d"), 12, "water"),
	]
	tiles[GameConstants.Tile.WATER] = tile_alts[GameConstants.Tile.WATER][0]
	tiles[GameConstants.Tile.DEEP_WATER] = _make_tile(Color("#1b4560"), Color("#2f6f8e"), Color("#122e42"), 15, "water")
	tile_alts[GameConstants.Tile.GRASS] = [
		_make_tile(Color("#477542"), Color("#5d9150"), Color("#365b33"), 21, "grass"),
		_make_tile(Color("#44703f"), Color("#568949"), Color("#345831"), 22, "grass"),
		_make_tile(Color("#4a7944"), Color("#6a9e58"), Color("#395e36"), 23, "grass"),
	]
	tiles[GameConstants.Tile.GRASS] = tile_alts[GameConstants.Tile.GRASS][0]
	tile_alts[GameConstants.Tile.MEADOW_GRASS] = [
		_make_tile(Color("#699345"), Color("#84af56"), Color("#507335"), 31, "grass"),
		_make_tile(Color("#668f43"), Color("#94bb60"), Color("#4d6e33"), 32, "grass"),
	]
	tiles[GameConstants.Tile.MEADOW_GRASS] = tile_alts[GameConstants.Tile.MEADOW_GRASS][0]
	tiles[GameConstants.Tile.DIRT_ROAD] = _make_tile(Color("#8c6d4c"), Color("#a68560"), Color("#6e5439"), 41, "stone")
	tiles[GameConstants.Tile.SWAMP_MUD] = _make_tile(Color("#3f4c36"), Color("#536143"), Color("#2d3826"), 51, "grass")
	tiles[GameConstants.Tile.MOUNTAIN_ROCK] = _make_tile(Color("#6a6e75"), Color("#878c94"), Color("#51555c"), 61, "stone")
	tiles[GameConstants.Tile.SNOW] = _make_tile(Color("#cfdce5"), Color("#eef6fc"), Color("#a5b8c7"), 71, "stone")
	tiles[GameConstants.Tile.WASTELAND_DIRT] = _make_tile(Color("#685449"), Color("#826959"), Color("#4f3e36"), 81, "stone")
	tiles[GameConstants.Tile.RUIN_FLOOR] = _make_tile(Color("#778087"), Color("#99a4ab"), Color("#555d63"), 91, "ruin")
	tiles[GameConstants.Tile.WOOD_BRIDGE] = _make_tile(Color("#855c39"), Color("#a8774b"), Color("#543821"), 101, "bridge")
	tiles[GameConstants.Tile.DUNGEON_FLOOR] = _make_tile(Color("#2e3542"), Color("#424d61"), Color("#202630"), 111, "ruin")
	tiles[GameConstants.Tile.DUNGEON_WALL] = _make_tile(Color("#475161"), Color("#606e82"), Color("#1e232b"), 112, "ruin")
	tiles[GameConstants.Tile.SAND] = _make_tile(Color("#c6b078"), Color("#dfd09e"), Color("#a18c58"), 121, "stone")

func _build_props() -> void:
	# Oak tree (32x40)
	var oak := _make_img(32, 40)
	_rect(oak, 13, 24, 6, 13, Color("#6b442a"))
	_rect(oak, 14, 24, 2, 13, Color("#855736"))
	_ell(oak, 16, 16, 12, 11, Color("#2c5a30"))
	_ell(oak, 14, 13, 10, 9, Color("#3e7a3d"))
	_ell(oak, 12, 10, 6, 5, Color("#60a351"))
	_outline(oak)
	props[GameConstants.PropType.OAK_TREE] = _to_tex(oak)

	# Pine tree (32x42)
	var pine := _make_img(32, 42)
	_rect(pine, 14, 30, 4, 9, Color("#5c3a24"))
	for i in range(3):
		var y0: int = 8 + i * 8
		var hw: int = 7 + i * 3
		for yy in range(10):
			var w: int = int(lerpf(2.0, float(hw), float(yy) / 9.0))
			var col: Color = Color("#245238") if yy > 6 else Color("#347049")
			_rect(pine, 16 - w, y0 + yy, w * 2, 1, col)
			if yy < 3:
				_rect(pine, 16 - w, y0 + yy, w, 1, Color("#498e5e"))
	_outline(pine)
	props[GameConstants.PropType.PINE_TREE] = _to_tex(pine)

	# Snow pine
	var sp := _make_img(32, 42)
	_rect(sp, 14, 30, 4, 9, Color("#523929"))
	for i in range(3):
		var y0: int = 8 + i * 8
		var hw: int = 7 + i * 3
		for yy in range(10):
			var w: int = int(lerpf(2.0, float(hw), float(yy) / 9.0))
			var col: Color = Color("#345d5d") if yy > 3 else Color("#e6f2fa")
			_rect(sp, 16 - w, y0 + yy, w * 2, 1, col)
	_outline(sp)
	props[GameConstants.PropType.SNOW_TREE] = _to_tex(sp)

	# Swamp tree
	var swt := _make_img(32, 40)
	_rect(swt, 12, 23, 7, 14, Color("#4a3a2f"))
	_ell(swt, 16, 15, 11, 9, Color("#3e5232"))
	_ell(swt, 15, 12, 8, 6, Color("#587042"))
	_rect(swt, 9, 20, 2, 8, Color("#6b8c4f"))
	_rect(swt, 21, 19, 2, 9, Color("#6b8c4f"))
	_outline(swt)
	props[GameConstants.PropType.SWAMP_TREE] = _to_tex(swt)

	# Dead tree
	var dt := _make_img(28, 36)
	_rect(dt, 12, 14, 4, 19, Color("#57473c"))
	_rect(dt, 7, 11, 6, 2, Color("#57473c"))
	_rect(dt, 15, 16, 6, 2, Color("#57473c"))
	_rect(dt, 10, 6, 2, 9, Color("#6e5b4e"))
	_outline(dt)
	props[GameConstants.PropType.DEAD_TREE] = _to_tex(dt)

	# Berry bush
	var bb := _make_img(24, 24)
	_ell(bb, 12, 13, 8, 7, Color("#2f6132"))
	_ell(bb, 11, 11, 6, 5, Color("#478742"))
	for pt in [Vector2i(8, 11), Vector2i(14, 9), Vector2i(16, 14), Vector2i(10, 15), Vector2i(12, 12)]:
		_rect(bb, pt.x, pt.y, 2, 2, Color("#e03c4a"))
		_px(bb, pt.x, pt.y, Color("#ff8a95"))
	_outline(bb)
	props[GameConstants.PropType.BERRY_BUSH] = _to_tex(bb)

	# Herb plant
	var hb := _make_img(20, 20)
	_rect(hb, 9, 10, 2, 7, Color("#3e8a4a"))
	_ell(hb, 6, 9, 3, 2, Color("#59b864"))
	_ell(hb, 14, 9, 3, 2, Color("#59b864"))
	_ell(hb, 10, 6, 3, 3, Color("#7ef0a2"))
	_outline(hb)
	props[GameConstants.PropType.HERB_PLANT] = _to_tex(hb)

	# Mushroom patch
	var mu := _make_img(20, 20)
	_rect(mu, 6, 11, 3, 5, Color("#e6d8be"))
	_ell(mu, 7, 10, 4, 3, Color("#c94a38"))
	_px(mu, 6, 9, Color("#fff2e0"))
	_rect(mu, 13, 12, 2, 4, Color("#e6d8be"))
	_ell(mu, 14, 11, 3, 2, Color("#d45d42"))
	_outline(mu)
	props[GameConstants.PropType.MUSHROOM_PATCH] = _to_tex(mu)

	# Rock node
	var rk := _make_img(24, 22)
	_ell(rk, 12, 13, 9, 6, Color("#5d636e"))
	_ell(rk, 11, 11, 7, 4, Color("#808896"))
	_ell(rk, 9, 9, 4, 2, Color("#a9b3c2"))
	_outline(rk)
	props[GameConstants.PropType.ROCK_NODE] = _to_tex(rk)

	# Iron ore
	var io := _make_img(24, 22)
	_ell(io, 12, 13, 9, 6, Color("#525761"))
	_ell(io, 11, 11, 7, 4, Color("#6e7582"))
	for pt in [Vector2i(8, 11), Vector2i(14, 10), Vector2i(12, 14)]:
		_rect(io, pt.x, pt.y, 3, 2, Color("#c9885b"))
		_px(io, pt.x, pt.y, Color("#f0ba8d"))
	_outline(io)
	props[GameConstants.PropType.IRON_ORE] = _to_tex(io)

	# Crystal node (Echo Shard!)
	var cr := _make_img(24, 26)
	_rect(cr, 9, 7, 6, 15, Color("#24a3bf"))
	_rect(cr, 10, 4, 4, 14, Color("#5ce8ff"))
	_rect(cr, 11, 5, 2, 10, Color("#d1fbff"))
	_rect(cr, 5, 13, 4, 9, Color("#248ca8"))
	_rect(cr, 15, 12, 4, 10, Color("#35c2de"))
	_outline(cr)
	props[GameConstants.PropType.CRYSTAL_NODE] = _to_tex(cr)

	# Clay node
	var cl := _make_img(22, 18)
	_ell(cl, 11, 11, 8, 5, Color("#9c6343"))
	_ell(cl, 10, 9, 5, 3, Color("#bd7d57"))
	_outline(cl)
	props[GameConstants.PropType.CLAY_NODE] = _to_tex(cl)

	# Sand node
	var sn := _make_img(22, 18)
	_ell(sn, 11, 11, 8, 5, Color("#b89e64"))
	_ell(sn, 10, 9, 5, 3, Color("#e0cb92"))
	_outline(sn)
	props[GameConstants.PropType.SAND_NODE] = _to_tex(sn)

	# Stick pickup
	var stk := _make_img(20, 18)
	for i in range(9):
		_rect(stk, 5 + i, 12 - i / 2, 2, 2, Color("#855734"))
	_rect(stk, 8, 10, 5, 1, Color("#613c21"))
	_outline(stk)
	props[GameConstants.PropType.STICK_PICKUP] = _to_tex(stk)

	# Stone pickup
	var stn := _make_img(18, 18)
	_ell(stn, 9, 10, 5, 4, Color("#7d8694"))
	_ell(stn, 8, 9, 3, 2, Color("#b5bfd0"))
	_outline(stn)
	props[GameConstants.PropType.STONE_PICKUP] = _to_tex(stn)

	# Fiber plant
	var fb := _make_img(20, 20)
	for dx in [-4, -1, 2, 5]:
		_rect(fb, 10 + dx, 8, 2, 9, Color("#9eb85e"))
		_px(fb, 10 + dx, 7, Color("#c9e084"))
	_outline(fb)
	props[GameConstants.PropType.FIBER_PLANT] = _to_tex(fb)

	# Ancient pillar
	var ap := _make_img(24, 38)
	_rect(ap, 6, 4, 12, 30, Color("#68747d"))
	_rect(ap, 8, 4, 4, 30, Color("#8b99a3"))
	_rect(ap, 4, 2, 16, 4, Color("#99a8b2"))
	_rect(ap, 4, 32, 16, 4, Color("#4c565e"))
	_rect(ap, 10, 12, 4, 10, Color("#42d8ed"))
	_px(ap, 11, 14, Color("#c9fcff"))
	_outline(ap)
	props[GameConstants.PropType.ANCIENT_PILLAR] = _to_tex(ap)

	# Ancient arch (hero starting landmark!)
	var aa := _make_img(56, 52)
	_rect(aa, 8, 12, 10, 36, Color("#6a7780"))
	_rect(aa, 10, 12, 3, 36, Color("#92a1ab"))
	_rect(aa, 38, 12, 10, 36, Color("#6a7780"))
	_rect(aa, 40, 12, 3, 36, Color("#92a1ab"))
	_rect(aa, 4, 6, 48, 9, Color("#7c8b96"))
	_rect(aa, 6, 6, 44, 3, Color("#a3b3bd"))
	# Glowing Echo runes on arch
	for rx in [12, 26, 42]:
		_rect(aa, rx, 10, 3, 3, Color("#4fe7ff"))
	_rect(aa, 23, 19, 10, 18, Color(0.22, 0.78, 0.92, 0.35))
	_outline(aa)
	props[GameConstants.PropType.ANCIENT_ARCH] = _to_tex(aa)

	# Water spring
	var ws := _make_img(28, 24)
	_ell(ws, 14, 12, 11, 8, Color("#707a85"))
	_ell(ws, 14, 12, 8, 5, Color("#3aa3c7"))
	_ell(ws, 12, 10, 4, 2, Color("#94ebff"))
	_outline(ws)
	props[GameConstants.PropType.WATER_SPRING] = _to_tex(ws)

	# Lore note scroll
	var ln := _make_img(20, 20)
	_rect(ln, 5, 5, 10, 11, Color("#e8d5ab"))
	_rect(ln, 7, 8, 6, 1, Color("#6b5134"))
	_rect(ln, 7, 11, 6, 1, Color("#6b5134"))
	_rect(ln, 7, 13, 4, 1, Color("#6b5134"))
	_rect(ln, 12, 3, 3, 3, Color("#4be3ff"))
	_outline(ln)
	props[GameConstants.PropType.LORE_NOTE] = _to_tex(ln)

	# Shrines (dungeon portals)
	props[GameConstants.PropType.SHRINE_FOREST] = _make_shrine(Color("#54f08c"))
	props[GameConstants.PropType.SHRINE_SWAMP] = _make_shrine(Color("#b66bff"))
	props[GameConstants.PropType.SHRINE_ECHO] = _make_shrine(Color("#4be3ff"))

	# Stump
	var stp := _make_img(20, 18)
	_rect(stp, 6, 9, 8, 6, Color("#694127"))
	_ell(stp, 10, 9, 4, 2, Color("#b88a58"))
	_outline(stp)
	props[GameConstants.PropType.STUMP] = _to_tex(stp)

	# Flower patch
	var fl := _make_img(20, 18)
	for pt in [Vector2i(6, 10), Vector2i(13, 8), Vector2i(11, 13)]:
		_px(fl, pt.x, pt.y + 1, Color("#44803d"))
		_rect(fl, pt.x - 1, pt.y - 1, 3, 2, Color("#ffe066") if pt.x == 13 else Color("#f28bb2"))
	props[GameConstants.PropType.FLOWER_PATCH] = _to_tex(fl)

	# Fallen log
	var flg := _make_img(28, 16)
	_rect(flg, 4, 6, 20, 6, Color("#6b4528"))
	_rect(flg, 4, 6, 20, 2, Color("#8a5d3a"))
	_ell(flg, 23, 9, 2, 3, Color("#b88a58"))
	_outline(flg)
	props[GameConstants.PropType.FALLEN_LOG] = _to_tex(flg)

func _make_shrine(glow: Color) -> ImageTexture:
	var img := _make_img(40, 44)
	_rect(img, 5, 10, 7, 30, Color("#56616b"))
	_rect(img, 28, 10, 7, 30, Color("#56616b"))
	_rect(img, 3, 6, 34, 7, Color("#778591"))
	_ell(img, 20, 25, 9, 13, glow.darkened(0.35))
	_ell(img, 20, 25, 6, 9, glow)
	_ell(img, 20, 25, 3, 5, Color(1, 1, 1, 0.9))
	_outline(img)
	return _to_tex(img)

func _build_buildings() -> void:
	# Foundation
	var fnd := _make_img(24, 24)
	_rect(fnd, 1, 1, 22, 22, Color("#8c623d"))
	for y in range(4, 22, 5):
		_rect(fnd, 1, y, 22, 1, Color("#634124"))
	_outline(fnd)
	buildings["foundation"] = _to_tex(fnd)

	# Wood wall
	var ww := _make_img(24, 26)
	_rect(ww, 1, 2, 22, 22, Color("#7d522f"))
	_rect(ww, 1, 2, 22, 4, Color("#a16e42"))
	for x in [6, 12, 18]:
		_rect(ww, x, 6, 1, 18, Color("#4d3018"))
	_outline(ww)
	buildings["wood_wall"] = _to_tex(ww)

	# Stone wall
	var sw := _make_img(24, 26)
	_rect(sw, 1, 2, 22, 22, Color("#6e7680"))
	_rect(sw, 1, 2, 22, 4, Color("#96a1ad"))
	_rect(sw, 1, 12, 22, 1, Color("#454b52"))
	_rect(sw, 11, 2, 1, 10, Color("#454b52"))
	_rect(sw, 6, 13, 1, 11, Color("#454b52"))
	_outline(sw)
	buildings["stone_wall"] = _to_tex(sw)

	# Door
	var dr := _make_img(24, 26)
	_rect(dr, 4, 3, 16, 21, Color("#6b4426"))
	_rect(dr, 6, 5, 12, 17, Color("#8f5d36"))
	_rect(dr, 15, 13, 2, 2, Color("#e8c366"))
	_outline(dr)
	buildings["door"] = _to_tex(dr)

	# Fence
	var fn := _make_img(24, 20)
	_rect(fn, 3, 5, 3, 13, Color("#805532"))
	_rect(fn, 18, 5, 3, 13, Color("#805532"))
	_rect(fn, 2, 7, 20, 3, Color("#9e6b40"))
	_rect(fn, 2, 12, 20, 3, Color("#8c5e36"))
	_outline(fn)
	buildings["fence"] = _to_tex(fn)

	# Campfire
	var cf := _make_img(24, 24)
	_ell(cf, 12, 16, 8, 5, Color("#5e646e"))
	_rect(cf, 6, 14, 12, 4, Color("#694127"))
	_ell(cf, 12, 12, 5, 6, Color("#ff6f24"))
	_ell(cf, 12, 12, 3, 4, Color("#ffd447"))
	_px(cf, 12, 11, Color("#fff8cc"))
	_outline(cf)
	buildings["campfire"] = _to_tex(cf)

	# Lantern post
	var lp := _make_img(20, 28)
	_rect(lp, 9, 8, 2, 17, Color("#5c3d24"))
	_rect(lp, 7, 4, 6, 6, Color("#ffd257"))
	_rect(lp, 6, 3, 8, 2, Color("#3e444d"))
	_outline(lp)
	buildings["torch"] = _to_tex(lp)

	# Chest
	var ch := _make_img(22, 20)
	_rect(ch, 3, 5, 16, 12, Color("#855228"))
	_rect(ch, 3, 5, 16, 4, Color("#a86a34"))
	_rect(ch, 3, 9, 16, 2, Color("#40464f"))
	_rect(ch, 10, 9, 2, 3, Color("#ffd04d"))
	_outline(ch)
	buildings["chest"] = _to_tex(ch)

	# Bed
	var bd := _make_img(24, 26)
	_rect(bd, 4, 3, 16, 20, Color("#6e4425"))
	_rect(bd, 5, 4, 14, 6, Color("#ebe7df"))
	_rect(bd, 5, 10, 14, 12, Color("#b83e4a"))
	_rect(bd, 5, 10, 14, 3, Color("#d95966"))
	_outline(bd)
	buildings["bed"] = _to_tex(bd)

	# Workbench
	var wb := _make_img(24, 22)
	_rect(wb, 2, 6, 20, 6, Color("#a67142"))
	_rect(wb, 3, 12, 3, 8, Color("#694122"))
	_rect(wb, 18, 12, 3, 8, Color("#694122"))
	_rect(wb, 6, 7, 5, 2, Color("#b5bec9"))
	_rect(wb, 14, 8, 4, 2, Color("#e0ad4f"))
	_outline(wb)
	buildings["workbench"] = _to_tex(wb)

	# Furnace
	var fu := _make_img(24, 24)
	_rect(fu, 4, 4, 16, 17, Color("#606773"))
	_rect(fu, 6, 2, 12, 4, Color("#484d57"))
	_rect(fu, 8, 12, 8, 7, Color("#1f1d1d"))
	_rect(fu, 9, 14, 6, 5, Color("#ff7c29"))
	_rect(fu, 10, 16, 4, 3, Color("#ffe366"))
	_outline(fu)
	buildings["furnace"] = _to_tex(fu)

	# Anvil
	var av := _make_img(24, 20)
	_rect(av, 4, 6, 16, 5, Color("#4a515c"))
	_rect(av, 7, 11, 10, 4, Color("#3a404a"))
	_rect(av, 4, 14, 16, 3, Color("#5e6775"))
	_rect(av, 6, 6, 12, 1, Color("#8b97a8"))
	_outline(av)
	buildings["anvil"] = _to_tex(av)

	# Alchemy table
	var al := _make_img(24, 24)
	_rect(al, 2, 9, 20, 5, Color("#734e3a"))
	_rect(al, 4, 14, 3, 8, Color("#4d3224"))
	_rect(al, 17, 14, 3, 8, Color("#4d3224"))
	_rect(al, 6, 4, 4, 5, Color("#42e39c"))
	_rect(al, 14, 3, 4, 6, Color("#45d7ff"))
	_outline(al)
	buildings["alchemy"] = _to_tex(al)

	# Farm plot
	var fp := _make_img(24, 24)
	_rect(fp, 2, 2, 20, 20, Color("#5c3d28"))
	for y in [5, 10, 15]:
		_rect(fp, 4, y, 16, 3, Color("#452d1d"))
	_outline(fp, Color("#362216"))
	buildings["farm_plot"] = _to_tex(fp)

func _build_player() -> void:
	for dir_name in ["down", "up", "left", "right"]:
		for f in range(2):
			var img := _make_img(24, 28)
			var bob: int = -1 if f == 1 else 0
			# Boots / legs
			var leg_off: int = 1 if f == 1 else 0
			_rect(img, 8, 21 - leg_off, 3, 5, Color("#3d3129"))
			_rect(img, 13, 21 + (leg_off - 1 if f == 1 else 0), 3, 5, Color("#3d3129"))
			# Cloak / tunic (cohesive teal-emerald traveler coat!)
			_rect(img, 7, 13 + bob, 10, 9, Color("#2f6e68"))
			_rect(img, 8, 13 + bob, 8, 4, Color("#429188"))
			# Leather belt + satchel strap
			_rect(img, 7, 18 + bob, 10, 2, Color("#6e472a"))
			_rect(img, 11, 18 + bob, 2, 2, Color("#e8c35f"))
			# Scarf (echo cyan accent)
			_rect(img, 7, 11 + bob, 10, 3, Color("#c96b44"))
			# Head
			_ell(img, 12, 7 + bob, 4.6, 4.2, Color("#f0c69e"))
			# Hair
			if dir_name == "up":
				_ell(img, 12, 6 + bob, 5, 4.2, Color("#423026"))
			else:
				_rect(img, 7, 2 + bob, 10, 4, Color("#423026"))
				if dir_name == "down":
					_px(img, 10, 8 + bob, OUT)
					_px(img, 14, 8 + bob, OUT)
				elif dir_name == "left":
					_px(img, 9, 8 + bob, OUT)
				else:
					_px(img, 15, 8 + bob, OUT)
			_outline(img)
			player_frames["%s_%d" % [dir_name, f]] = _to_tex(img)

func _build_npc() -> void:
	var img := _make_img(24, 28)
	_rect(img, 8, 21, 3, 5, Color("#3b2f27"))
	_rect(img, 13, 21, 3, 5, Color("#3b2f27"))
	_rect(img, 7, 12, 10, 10, Color("#7a5c3d"))
	_rect(img, 7, 11, 10, 3, Color("#b58946"))
	_ell(img, 12, 7, 4.6, 4.2, Color("#e8b992"))
	_rect(img, 7, 2, 10, 4, Color("#9aa3ab"))
	_px(img, 10, 8, OUT)
	_px(img, 14, 8, OUT)
	_outline(img)
	npc_tex = _to_tex(img)

func _build_enemies() -> void:
	enemies["rabbit"] = _make_blob_frames(16, 16, Color("#e3dcd0"), Color("#b8afa0"), Color("#f2a0a0"), "ears")
	enemies["deer"] = _make_blob_frames(24, 24, Color("#a37044"), Color("#784e2c"), Color("#f5ead6"), "antlers")
	enemies["slime"] = _make_blob_frames(20, 18, Color("#56b85a"), Color("#37803c"), Color("#e8ff99"), "slime")
	enemies["beetle"] = _make_blob_frames(20, 18, Color("#3c5e8a"), Color("#243b59"), Color("#ffe066"), "horns")
	enemies["wolf"] = _make_blob_frames(24, 20, Color("#707985"), Color("#4d545e"), Color("#ff5959"), "ears")
	enemies["spore"] = _make_blob_frames(22, 22, Color("#8f56a3"), Color("#5d336e"), Color("#a2ff6b"), "cap")
	enemies["frog"] = _make_blob_frames(22, 18, Color("#498a52"), Color("#2e5c34"), Color("#ffbf36"), "eyes")
	enemies["golem"] = _make_blob_frames(28, 30, Color("#7d838c"), Color("#51565e"), Color("#59e6ff"), "golem")
	enemies["boar"] = _make_blob_frames(24, 20, Color("#8ca3b5"), Color("#5a6c7a"), Color("#ffffff"), "tusks")
	enemies["sentinel"] = _make_blob_frames(26, 30, Color("#606d78"), Color("#39424a"), Color("#4be3ff"), "golem")
	# Bosses (larger, dramatic!)
	enemies["boss_warden"] = _make_blob_frames(40, 44, Color("#4d754c"), Color("#2e472d"), Color("#7dff9d"), "boss")
	enemies["boss_matriarch"] = _make_blob_frames(42, 42, Color("#6c3d82"), Color("#3f214f"), Color("#d2ff57"), "boss")
	enemies["boss_echo"] = _make_blob_frames(44, 48, Color("#3e5d75"), Color("#213442"), Color("#5cf2ff"), "boss")

func _make_blob_frames(w: int, h: int, c1: Color, c2: Color, eye: Color, kind: String) -> Array:
	var out: Array = []
	for f in range(2):
		var img := _make_img(w, h)
		var cx: float = float(w) * 0.5
		var cy: float = float(h) * 0.58 + (1.0 if f == 1 else 0.0)
		var rx: float = float(w) * 0.34
		var ry: float = float(h) * 0.28
		_ell(img, cx, cy, rx, ry, c2)
		_ell(img, cx - 1, cy - 2, rx * 0.82, ry * 0.78, c1)
		if kind == "ears" or kind == "antlers":
			_rect(img, int(cx - rx * 0.7), int(cy - ry - 4), 3, 5, c1)
			_rect(img, int(cx + rx * 0.4), int(cy - ry - 4), 3, 5, c1)
		elif kind == "cap":
			_ell(img, cx, cy - ry * 0.6, rx * 1.1, ry * 0.6, c1.lightened(0.15))
		elif kind == "boss":
			_rect(img, int(cx - rx * 0.85), int(cy - ry - 6), 5, 8, eye)
			_rect(img, int(cx + rx * 0.55), int(cy - ry - 6), 5, 8, eye)
			_ell(img, cx, cy, 4.0, 4.0, eye)
		elif kind == "golem":
			_rect(img, int(cx - rx - 2), int(cy - 3), 4, 9, c2)
			_rect(img, int(cx + rx - 2), int(cy - 3), 4, 9, c2)
		# Glowing eyes
		var ey: int = int(cy - ry * 0.25)
		_rect(img, int(cx - rx * 0.4), ey, 2, 2, eye)
		_rect(img, int(cx + rx * 0.2), ey, 2, 2, eye)
		_outline(img)
		out.append(_to_tex(img))
	return out

func _build_items() -> void:
	for id in GameData.ITEMS.keys():
		items[id] = _make_item_icon(str(id))

func _make_item_icon(id: String) -> ImageTexture:
	var img := _make_img(16, 16)
	match id:
		"wood":
			_rect(img, 3, 6, 10, 5, Color("#85542d"))
			_rect(img, 3, 6, 10, 2, Color("#ad7342"))
		"stick":
			for i in range(9): _rect(img, 3 + i, 11 - i, 2, 2, Color("#8f5d34"))
		"stone":
			_ell(img, 8, 9, 5, 4, Color("#848d9c"))
			_ell(img, 7, 7, 3, 2, Color("#b8c2d1"))
		"fiber":
			_rect(img, 4, 5, 2, 8, Color("#99ba59"))
			_rect(img, 7, 4, 2, 9, Color("#bddb79"))
			_rect(img, 10, 5, 2, 8, Color("#86a64b"))
		"herb":
			_rect(img, 7, 8, 2, 6, Color("#3e8a4a"))
			_ell(img, 5, 7, 3, 2, Color("#5ed672"))
			_ell(img, 11, 7, 3, 2, Color("#5ed672"))
			_ell(img, 8, 4, 2, 2, Color("#9bffb8"))
		"iron_ore":
			_ell(img, 8, 9, 5, 4, Color("#606773"))
			_rect(img, 6, 7, 3, 2, Color("#d48d59"))
			_rect(img, 9, 10, 2, 2, Color("#f2b785"))
		"iron_ingot":
			_rect(img, 3, 6, 10, 5, Color("#9da8b8"))
			_rect(img, 4, 5, 8, 2, Color("#dce4f0"))
		"crystal":
			_rect(img, 6, 2, 4, 12, Color("#49e2ff"))
			_rect(img, 7, 3, 2, 9, Color("#d9fcff"))
		"clay":
			_ell(img, 8, 9, 5, 4, Color("#b8724b"))
		"sand":
			_ell(img, 8, 10, 5, 4, Color("#e0cb8d"))
		"hide":
			_rect(img, 3, 4, 10, 8, Color("#9c6d49"))
			_rect(img, 5, 6, 6, 4, Color("#c29067"))
		"bone":
			_rect(img, 4, 7, 8, 2, Color("#f0ebdf"))
			_ell(img, 4, 7, 2, 2, Color("#f0ebdf"))
			_ell(img, 12, 9, 2, 2, Color("#f0ebdf"))
		"spore":
			_ell(img, 8, 8, 4, 4, Color("#a35cd6"))
			_px(img, 6, 6, Color("#b5ff70"))
			_px(img, 10, 9, Color("#b5ff70"))
		"rope":
			_ell(img, 8, 8, 5, 5, Color("#c4a062"))
			_ell(img, 8, 8, 2, 2, Color(0, 0, 0, 0))
		"cloth":
			_rect(img, 3, 4, 10, 8, Color("#d9cfc1"))
			_rect(img, 3, 7, 10, 2, Color("#bdb09f"))
		"seeds":
			_rect(img, 5, 6, 2, 3, Color("#8f6236"))
			_rect(img, 9, 8, 2, 3, Color("#a87845"))
			_rect(img, 7, 10, 2, 2, Color("#6b8c42"))
		"ancient_core", "relic_echo":
			_ell(img, 8, 8, 5, 5, Color("#248ca8"))
			_ell(img, 8, 8, 3, 3, Color("#73f6ff"))
			_px(img, 8, 7, Color("#ffffff"))
		"relic_forest":
			_ell(img, 8, 8, 5, 5, Color("#2d8a4e"))
			_ell(img, 8, 8, 3, 3, Color("#7affaa"))
		"relic_swamp":
			_ell(img, 8, 8, 5, 5, Color("#7d3899"))
			_ell(img, 8, 8, 3, 3, Color("#de85ff"))
		"berries", "cooked_berries":
			var bc: Color = Color("#e3394c") if id == "berries" else Color("#a62639")
			_ell(img, 6, 9, 3, 3, bc)
			_ell(img, 10, 8, 3, 3, bc)
			_rect(img, 7, 4, 3, 2, Color("#4c9e47"))
		"mushroom", "cooked_mushroom":
			_rect(img, 7, 9, 2, 5, Color("#e8dbc3"))
			_ell(img, 8, 7, 5, 3, Color("#d44a38") if id == "mushroom" else Color("#9e5d38"))
		"raw_meat", "cooked_meat":
			_ell(img, 8, 8, 5, 4, Color("#cf4a4a") if id == "raw_meat" else Color("#9e5831"))
			_ell(img, 9, 8, 2, 2, Color("#f5dcd0"))
		"raw_fish", "cooked_fish":
			_ell(img, 7, 8, 5, 3, Color("#60a9cf") if id == "raw_fish" else Color("#c98842"))
			_rect(img, 11, 6, 3, 4, Color("#4c88ab") if id == "raw_fish" else Color("#a6672b"))
		"stew":
			_rect(img, 3, 8, 10, 5, Color("#70472d"))
			_ell(img, 8, 8, 5, 2, Color("#e08b36"))
		"dirty_water", "clean_water", "warm_tea", "heal_potion", "antidote", "energy_elixir":
			var lc: Color = Color("#57a6bd")
			if id == "dirty_water": lc = Color("#6d7548")
			elif id == "warm_tea": lc = Color("#d98b3d")
			elif id == "heal_potion": lc = Color("#e8465e")
			elif id == "antidote": lc = Color("#63e072")
			elif id == "energy_elixir": lc = Color("#ffd947")
			_rect(img, 6, 2, 4, 3, Color("#b88a58"))
			_ell(img, 8, 9, 4, 5, lc)
			_px(img, 6, 7, Color("#ffffff"))
		"torch":
			_rect(img, 7, 6, 2, 8, Color("#7a4f2d"))
			_ell(img, 8, 4, 3, 3, Color("#ff8f2e"))
			_px(img, 8, 4, Color("#ffe969"))
		"wood_axe", "iron_axe":
			for i in range(9): _rect(img, 3 + i, 12 - i, 2, 2, Color("#8a5832"))
			_rect(img, 8, 2, 5, 5, Color("#a37549") if id == "wood_axe" else Color("#c2ccd9"))
		"stone_pickaxe", "iron_pickaxe":
			for i in range(9): _rect(img, 3 + i, 12 - i, 2, 2, Color("#8a5832"))
			_rect(img, 5, 2, 8, 3, Color("#8d96a6") if id == "stone_pickaxe" else Color("#d2dce8"))
		"fishing_rod":
			for i in range(10): _px(img, 3 + i, 13 - i, Color("#8f5e34"))
			_rect(img, 12, 4, 1, 7, Color("#dbe8f0"))
		"bag_upgrade":
			_rect(img, 3, 5, 10, 8, Color("#99643a"))
			_rect(img, 5, 3, 6, 2, Color("#6b4425"))
			_rect(img, 7, 8, 2, 2, Color("#ffd15c"))
		"stone_knife":
			_rect(img, 4, 10, 3, 3, Color("#7a4e2c"))
			_rect(img, 7, 5, 5, 5, Color("#a8b2c2"))
		"wood_spear":
			for i in range(11): _px(img, 2 + i, 13 - i, Color("#8a5832"))
			_rect(img, 11, 2, 3, 3, Color("#b8c2d1"))
		"iron_sword":
			_rect(img, 3, 10, 3, 3, Color("#754d2b"))
			_rect(img, 5, 9, 4, 2, Color("#e8c35f"))
			for i in range(7): _rect(img, 6 + i, 8 - i, 2, 2, Color("#d4deeb"))
		"hunting_bow":
			for i in range(9): _px(img, 5 + int(sin(float(i) / 8.0 * PI) * 5.0), 3 + i, Color("#9c6739"))
			_rect(img, 5, 3, 1, 10, Color("#e6dfd3"))
		"echo_staff":
			for i in range(11): _rect(img, 3 + i, 12 - i, 2, 2, Color("#57463a"))
			_ell(img, 12, 4, 3, 3, Color("#54f1ff"))
		"cloth_tunic", "leather_armor", "fur_cloak":
			var ac: Color = Color("#7da889")
			if id == "leather_armor": ac = Color("#9c633b")
			elif id == "fur_cloak": ac = Color("#d9d5cc")
			_rect(img, 4, 4, 8, 9, ac)
			_rect(img, 2, 4, 2, 4, ac)
			_rect(img, 12, 4, 2, 4, ac)
		_:
			_ell(img, 8, 8, 4, 4, Color("#c7d1de"))
	_outline(img)
	return _to_tex(img)
