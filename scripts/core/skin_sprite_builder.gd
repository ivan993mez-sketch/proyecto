class_name SkinSpriteBuilder
extends RefCounted

# Lazily builds and caches genuinely distinct pixel-art animations for:
# - All 60 skins (idle, walk_0, walk_1, attack, hurt, death + shop icon)
# - All 12 village NPCs
# - All 15+ upgradeable village buildings (Levels 1, 2, 3 visually distinct!)

const OUT := Color("#191b22")

static var _skin_cache: Dictionary = {}      # "skin_id:anim" -> ImageTexture
static var _npc_cache: Dictionary = {}       # "npc_id:frame" -> ImageTexture
static var _bld_cache: Dictionary = {}       # "bid:level" -> ImageTexture

static func get_skin_frame(skin_id: String, anim: String = "idle") -> ImageTexture:
	var key := "%s:%s" % [skin_id, anim]
	if _skin_cache.has(key):
		return _skin_cache[key]
	var def: Dictionary = SkinCatalog.get_skin(skin_id)
	var tex: ImageTexture = _build_skin_tex(def, anim)
	_skin_cache[key] = tex
	return tex

static func get_npc_frame(npc_id: String, frame: int = 0) -> ImageTexture:
	var key := "%s:%d" % [npc_id, frame]
	if _npc_cache.has(key):
		return _npc_cache[key]
	var def: Dictionary = VillageCatalog.get_npc_def(npc_id)
	var synth := {
		"head": str(def.get("head", "none")),
		"back": "backpack" if str(def.get("role", "")) == "merchant" else ("shield" if str(def.get("role", "")) == "guard" else "none"),
		"weapon_prop": "hammer" if str(def.get("role", "")) == "blacksmith" else ("spear" if str(def.get("role", "")) == "guard" else ("staff" if str(def.get("role", "")) == "alchemist" else "none")),
		"beard": "long" if str(def.get("role", "")) == "elder" else ("short" if str(def.get("role", "")) == "blacksmith" else "none"),
		"c1": str(def.get("c1", "#446677")),
		"c2": str(def.get("c2", "#aa8844")),
		"c3": str(def.get("c3", "#f0c69e")),
		"c4": str(def.get("c4", "#3b2e26")),
		"c5": "#ffe066",
	}
	var anim: String = "walk_0" if frame == 0 else "walk_1"
	var tex: ImageTexture = _build_skin_tex(synth, anim)
	_npc_cache[key] = tex
	return tex

static func get_building_tex(bid: String, level: int = 1) -> ImageTexture:
	var lv: int = clampi(level, 1, 3)
	var key := "%s:%d" % [bid, lv]
	if _bld_cache.has(key):
		return _bld_cache[key]
	var tex: ImageTexture = _build_village_building(bid, lv)
	_bld_cache[key] = tex
	return tex

static func _img(w: int, h: int) -> Image:
	var i := Image.create(w, h, false, Image.FORMAT_RGBA8)
	i.fill(Color(0, 0, 0, 0))
	return i

static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, c)

static func _ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var dx: float = (float(x) - cx) / maxf(rx, 0.01)
			var dy: float = (float(y) - cy) / maxf(ry, 0.01)
			if dx * dx + dy * dy <= 1.0:
				_px(img, x, y, c)

static func _outline(img: Image, oc: Color = OUT) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var src := img.duplicate() as Image
	for y in range(h):
		for x in range(w):
			if src.get_pixel(x, y).a > 0.1:
				continue
			if (x > 0 and src.get_pixel(x - 1, y).a > 0.1) or (x < w - 1 and src.get_pixel(x + 1, y).a > 0.1) or (y > 0 and src.get_pixel(x, y - 1).a > 0.1) or (y < h - 1 and src.get_pixel(x, y + 1).a > 0.1):
				img.set_pixel(x, y, oc)

static func _build_skin_tex(d: Dictionary, anim: String) -> ImageTexture:
	var img := _img(32, 34)
	var c1 := Color(str(d.get("c1", "#2f6e68")))
	var c2 := Color(str(d.get("c2", "#c96b44")))
	var c3 := Color(str(d.get("c3", "#f0c69e")))
	var c4 := Color(str(d.get("c4", "#423026")))
	var c5 := Color(str(d.get("c5", "#ffe066")))
	var head: String = str(d.get("head", "none"))
	var back: String = str(d.get("back", "none"))
	var wp: String = str(d.get("weapon_prop", "none"))
	var beard: String = str(d.get("beard", "none"))

	var cx: int = 16
	var bob: int = 0
	var leg_l: int = 0
	var leg_r: int = 0
	var swing: bool = false
	if anim == "walk_1":
		bob = -1
		leg_l = -1
		leg_r = 1
	elif anim == "walk_0":
		leg_l = 1
		leg_r = -1
	elif anim == "attack":
		bob = 1
		swing = true
	elif anim == "hurt":
		cx = 15
		bob = 1
	elif anim == "death":
		# Fallen horizontal pose
		_rect(img, 6, 22, 18, 7, c1)
		_rect(img, 8, 21, 10, 4, c2)
		_ell(img, 24, 24, 4.0, 3.8, c3)
		_rect(img, 22, 20, 5, 3, c4)
		_px(img, 23, 24, OUT)
		_px(img, 25, 24, OUT)
		_outline(img)
		return ImageTexture.create_from_image(img)

	# 1. Back layer (wings, cape, aura ring, quiver, banner, tentacles)
	match back:
		"wings_angel":
			_rect(img, 2, 10 + bob, 8, 10, c2.lightened(0.35))
			_rect(img, 1, 8 + bob, 6, 7, Color("#ffffff"))
			_rect(img, 22, 10 + bob, 8, 10, c2.lightened(0.35))
			_rect(img, 25, 8 + bob, 6, 7, Color("#ffffff"))
		"wings_demon":
			_rect(img, 2, 9 + bob, 8, 12, c2)
			_rect(img, 1, 6 + bob, 4, 8, c4)
			_rect(img, 22, 9 + bob, 8, 12, c2)
			_rect(img, 27, 6 + bob, 4, 8, c4)
		"wings_dragon":
			_rect(img, 1, 8 + bob, 9, 13, c2)
			_rect(img, 0, 5 + bob, 5, 6, c4)
			_rect(img, 22, 8 + bob, 9, 13, c2)
			_rect(img, 27, 5 + bob, 5, 6, c4)
		"wings_phoenix":
			_rect(img, 1, 9 + bob, 9, 11, c2)
			_rect(img, 3, 7 + bob, 5, 9, c5)
			_rect(img, 22, 9 + bob, 9, 11, c2)
			_rect(img, 24, 7 + bob, 5, 9, c5)
		"crystal_wings":
			_rect(img, 2, 8 + bob, 7, 13, c5)
			_rect(img, 4, 11 + bob, 5, 8, c2)
			_rect(img, 23, 8 + bob, 7, 13, c5)
			_rect(img, 23, 11 + bob, 5, 8, c2)
		"aura_ring":
			for i in range(16):
				var a: float = (TAU / 16.0) * float(i)
				_px(img, cx + int(cos(a) * 10.0), 15 + bob + int(sin(a) * 9.0), c5)
		"tentacles":
			_rect(img, 4, 14 + bob, 3, 12, c2)
			_rect(img, 7, 17 + bob, 3, 10, c4)
			_rect(img, 25, 14 + bob, 3, 12, c2)
			_rect(img, 22, 17 + bob, 3, 10, c4)
		"cape", "star_cape":
			_rect(img, cx - 7, 14 + bob, 14, 14, c2)
			if back == "star_cape":
				_px(img, cx - 5, 22 + bob, c5)
				_px(img, cx + 4, 19 + bob, c5)
				_px(img, cx, 25 + bob, c5)
		"cloak_fur":
			_rect(img, cx - 7, 13 + bob, 14, 13, c2)
			_rect(img, cx - 8, 13 + bob, 16, 4, Color("#e8eff5"))
		"backpack":
			_rect(img, cx - 8, 15 + bob, 4, 9, Color("#7a502c"))
		"quiver":
			_rect(img, cx - 8, 10 + bob, 3, 11, Color("#6e4425"))
			_px(img, cx - 7, 9 + bob, Color("#f2f2f2"))
		"katana_back":
			for i in range(10):
				_rect(img, cx - 9 + i, 20 - i + bob, 2, 2, Color("#d4deeb"))
		"banner":
			_rect(img, cx - 9, 4 + bob, 2, 20, Color("#5c3d24"))
			_rect(img, cx - 13, 5 + bob, 5, 8, c2)
		"shield":
			_rect(img, cx - 10, 16 + bob, 5, 8, c2)
			_rect(img, cx - 9, 18 + bob, 3, 4, c5)

	# 2. Legs / Boots
	_rect(img, cx - 4, 25 + leg_l, 3, 6, c4.darkened(0.25))
	_rect(img, cx + 1, 25 + leg_r, 3, 6, c4.darkened(0.25))

	# 3. Torso / Tunic / Armor
	_rect(img, cx - 5, 16 + bob, 10, 10, c1)
	_rect(img, cx - 4, 16 + bob, 8, 4, c1.lightened(0.18))
	_rect(img, cx - 5, 22 + bob, 10, 2, c4.darkened(0.15))
	_rect(img, cx - 1, 22 + bob, 2, 2, c5)
	# Trim/scarf
	_rect(img, cx - 6, 15 + bob, 12, 3, c2)

	# 4. Head & Face
	_ell(img, float(cx), float(10 + bob), 4.6, 4.2, c3)
	# Eyes (glowing on epic/vip magic looks)
	var eye_col: Color = c5 if head in ["cyber_visor", "skull", "demon_horns", "shadow_crown", "chrono_ring"] else OUT
	_px(img, cx - 2, 11 + bob, eye_col)
	_px(img, cx + 2, 11 + bob, eye_col)
	if beard == "short":
		_rect(img, cx - 3, 13 + bob, 6, 2, c4)
	elif beard == "long":
		_rect(img, cx - 3, 13 + bob, 6, 5, c4)

	# 5. Distinct Headgear
	match head:
		"none":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
		"hood":
			_rect(img, cx - 6, 4 + bob, 12, 7, c4)
			_rect(img, cx - 4, 8 + bob, 8, 4, c3)
			_px(img, cx - 2, 11 + bob, eye_col)
			_px(img, cx + 2, 11 + bob, eye_col)
		"bandana":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
			_rect(img, cx - 6, 7 + bob, 12, 2, c2)
		"helmet":
			_rect(img, cx - 6, 4 + bob, 12, 6, c4)
			_rect(img, cx - 1, 2 + bob, 2, 3, c2)
		"visor":
			_rect(img, cx - 6, 4 + bob, 12, 10, c4)
			_rect(img, cx - 4, 9 + bob, 8, 2, OUT)
			_rect(img, cx - 1, 2 + bob, 2, 3, c2)
		"wizard":
			_rect(img, cx - 8, 6 + bob, 16, 2, c4)
			_rect(img, cx - 4, 2 + bob, 8, 5, c4)
			_rect(img, cx - 2, 0 + bob, 4, 3, c4)
			_rect(img, cx - 4, 5 + bob, 8, 1, c5)
		"horns", "demon_horns":
			_rect(img, cx - 6, 4 + bob, 12, 6, c4)
			_rect(img, cx - 9, 1 + bob, 3, 5, c5 if head == "demon_horns" else Color("#d9d1c2"))
			_rect(img, cx + 6, 1 + bob, 3, 5, c5 if head == "demon_horns" else Color("#d9d1c2"))
		"crown", "shadow_crown", "flame_crown", "ice_crown":
			_rect(img, cx - 5, 6 + bob, 10, 2, c4)
			_rect(img, cx - 5, 3 + bob, 2, 3, c5 if head != "shadow_crown" else c4)
			_rect(img, cx - 1, 2 + bob, 2, 4, c5)
			_rect(img, cx + 3, 3 + bob, 2, 3, c5 if head != "shadow_crown" else c4)
		"elf_ears":
			_rect(img, cx - 5, 4 + bob, 10, 4, c4)
			_rect(img, cx - 8, 9 + bob, 3, 2, c3)
			_rect(img, cx + 5, 9 + bob, 3, 2, c3)
		"tricorn":
			_rect(img, cx - 8, 5 + bob, 16, 3, c4)
			_rect(img, cx - 5, 2 + bob, 10, 3, c4)
			_px(img, cx, 3 + bob, c5)
		"miner":
			_rect(img, cx - 6, 4 + bob, 12, 4, c4)
			_rect(img, cx - 1, 4 + bob, 3, 3, c5)
		"viking":
			_rect(img, cx - 6, 4 + bob, 12, 5, c4)
			_rect(img, cx - 8, 3 + bob, 2, 3, Color("#f2ede2"))
			_rect(img, cx + 6, 3 + bob, 2, 3, Color("#f2ede2"))
		"feathers":
			_rect(img, cx - 5, 5 + bob, 10, 3, c4)
			_rect(img, cx - 2, 1 + bob, 2, 4, c2)
			_rect(img, cx + 2, 0 + bob, 2, 5, c5)
		"angel_halo", "chrono_ring":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
			_rect(img, cx - 5, 1 + bob, 10, 2, c5)
		"samurai":
			_rect(img, cx - 7, 5 + bob, 14, 4, c4)
			_rect(img, cx - 4, 2 + bob, 2, 3, c5)
			_rect(img, cx + 2, 2 + bob, 2, 3, c5)
		"turban":
			_ell(img, float(cx), float(6 + bob), 6.0, 3.8, c4)
			_rect(img, cx - 1, 5 + bob, 2, 2, c5)
		"plague":
			_rect(img, cx - 6, 4 + bob, 12, 4, c4)
			_rect(img, cx - 4, 8 + bob, 8, 5, Color("#e8dfd1"))
			_rect(img, cx + 2, 10 + bob, 4, 2, Color("#d4c9b8"))
		"fox":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
			_rect(img, cx - 5, 1 + bob, 3, 4, c4)
			_rect(img, cx + 2, 1 + bob, 3, 4, c4)
		"antlers":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
			_rect(img, cx - 8, 0 + bob, 2, 5, Color("#85603d"))
			_rect(img, cx - 10, 1 + bob, 2, 2, Color("#85603d"))
			_rect(img, cx + 6, 0 + bob, 2, 5, Color("#85603d"))
			_rect(img, cx + 8, 1 + bob, 2, 2, Color("#85603d"))
		"skull":
			_ell(img, float(cx), float(10 + bob), 5.0, 4.5, Color("#ede6da"))
			_rect(img, cx - 3, 9 + bob, 2, 2, OUT)
			_rect(img, cx + 1, 9 + bob, 2, 2, OUT)
		"crystal_helm", "dragon_helm", "phoenix_crest":
			_rect(img, cx - 6, 4 + bob, 12, 6, c4)
			_rect(img, cx - 2, 0 + bob, 4, 5, c5)
			_rect(img, cx - 8, 2 + bob, 2, 4, c5)
			_rect(img, cx + 6, 2 + bob, 2, 4, c5)
		"pharaoh":
			_rect(img, cx - 6, 4 + bob, 12, 4, c4)
			_rect(img, cx - 7, 8 + bob, 2, 7, c2)
			_rect(img, cx + 5, 8 + bob, 2, 7, c2)
		"cyber_visor":
			_rect(img, cx - 5, 5 + bob, 10, 4, c4)
			_rect(img, cx - 4, 9 + bob, 8, 2, c5)

	# 6. Held Weapon / Prop
	var wx: int = cx + (8 if swing else 6)
	var wy: int = 16 + bob + (-2 if swing else 0)
	match wp:
		"sword", "katana":
			_rect(img, wx, wy - 7, 2, 10, Color("#dce6f2") if wp == "sword" else c5)
			_rect(img, wx - 1, wy + 2, 4, 2, c5)
		"greatsword":
			_rect(img, wx, wy - 11, 3, 14, c5)
			_rect(img, wx - 2, wy + 2, 7, 2, c2)
		"axe":
			_rect(img, wx, wy - 7, 2, 11, Color("#7d502d"))
			_rect(img, wx + 1, wy - 7, 4, 4, Color("#c2ccd9"))
		"hammer":
			_rect(img, wx, wy - 6, 2, 10, Color("#7d502d"))
			_rect(img, wx - 2, wy - 9, 6, 4, Color("#9aa5b5"))
		"pickaxe":
			_rect(img, wx, wy - 6, 2, 10, Color("#7d502d"))
			_rect(img, wx - 2, wy - 8, 7, 2, Color("#b5c2d1"))
		"spear", "trident":
			_rect(img, wx, wy - 10, 2, 15, Color("#7d502d"))
			_rect(img, wx - 1 if wp == "trident" else wx, wy - 13, 4 if wp == "trident" else 2, 3, c5)
		"staff":
			_rect(img, wx, wy - 9, 2, 14, Color("#6e4b2e"))
			_ell(img, float(wx + 1), float(wy - 10), 2.5, 2.5, c5)
		"wand":
			_rect(img, wx, wy - 5, 2, 8, Color("#7d502d"))
			_px(img, wx + 1, wy - 6, c5)
		"bow":
			_rect(img, wx + 1, wy - 6, 2, 12, Color("#9c6739"))
			_rect(img, wx, wy - 5, 1, 10, Color("#ede6d8"))
		"dagger":
			_rect(img, wx, wy - 3, 2, 6, Color("#c9d4e0"))
		"scythe":
			_rect(img, wx, wy - 10, 2, 15, Color("#403747"))
			_rect(img, wx - 4, wy - 11, 6, 3, c5)
		"lantern":
			_rect(img, wx, wy - 2, 4, 6, c5)
			_rect(img, wx, wy - 3, 4, 1, OUT)

	_outline(img)
	if anim == "hurt":
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var p: Color = img.get_pixel(x, y)
				if p.a > 0.1:
					img.set_pixel(x, y, p.lerp(Color(1.0, 0.4, 0.4), 0.45))
	return ImageTexture.create_from_image(img)

static func _build_village_building(bid: String, level: int) -> ImageTexture:
	var img := _img(44, 44)
	var wall_col := Color("#8a5d38")
	var roof_col := Color("#a84038")
	var trim_col := Color("#613d21")
	var accent := Color("#ffe066")

	match bid:
		"small_house":
			wall_col = Color("#8f623c"); roof_col = Color("#9e4334")
		"big_house":
			wall_col = Color("#855834"); roof_col = Color("#3d618a")
		"stone_house":
			wall_col = Color("#7d8694"); roof_col = Color("#4a5568")
		"farm_b":
			wall_col = Color("#9e7242"); roof_col = Color("#6b8c42")
		"smithy":
			wall_col = Color("#5d626e"); roof_col = Color("#403b3b"); accent = Color("#ff882e")
		"shop_b":
			wall_col = Color("#966c44"); roof_col = Color("#2e7d6c"); accent = Color("#ffd447")
		"tavern":
			wall_col = Color("#7d4f32"); roof_col = Color("#8c3642"); accent = Color("#ffbd47")
		"warehouse":
			wall_col = Color("#705946"); roof_col = Color("#59493b")
		"barracks":
			wall_col = Color("#666e7a"); roof_col = Color("#7a2e36"); accent = Color("#d9d9d9")
		"town_hall":
			wall_col = Color("#8f98a6"); roof_col = Color("#2a558a"); accent = Color("#ffd947")
		"sawmill":
			wall_col = Color("#8f5d32"); roof_col = Color("#634224")
		"mine_b":
			wall_col = Color("#5a606b"); roof_col = Color("#383d47"); accent = Color("#f0ba8d")
		"fisher_hut":
			wall_col = Color("#6b7f8c"); roof_col = Color("#3b758c"); accent = Color("#80ebff")
		"alchemy_lab":
			wall_col = Color("#574670"); roof_col = Color("#36264d"); accent = Color("#54f0b8")
		"defense_tower":
			wall_col = Color("#6e7682"); roof_col = Color("#3b4f6e"); accent = Color("#ff6e4a")
		"spike_trap":
			_rect(img, 8, 22, 28, 12, Color("#61472c"))
			for sx in [11, 17, 23, 29]:
				_rect(img, sx, 16, 4, 8, Color("#c2ccd9"))
			_outline(img)
			return ImageTexture.create_from_image(img)
		"village_gate":
			_rect(img, 6, 12, 8, 28, Color("#735133"))
			_rect(img, 30, 12, 8, 28, Color("#735133"))
			_rect(img, 6, 10, 32, 7, Color("#966c44"))
			if level >= 2:
				_rect(img, 4, 8, 36, 4, Color("#8a95a3"))
			if level >= 3:
				_rect(img, 18, 5, 8, 6, accent)
			_outline(img)
			return ImageTexture.create_from_image(img)

	# Upgrade visual tier expansion!
	var bh: int = 16 + (level - 1) * 4
	var bw: int = 26 + (level - 1) * 4
	if bid == "defense_tower":
		bw = 18 + (level - 1) * 2
		bh = 24 + (level - 1) * 4
	var bx: int = 22 - bw / 2
	var by: int = 40 - bh

	# Walls
	_rect(img, bx, by, bw, bh, wall_col)
	if level >= 2:
		_rect(img, bx, by + bh - 4, bw, 4, Color("#636b78")) # stone foundation upgrade
	if level >= 3:
		_rect(img, bx, by, 2, bh, accent) # gilded corner trim
		_rect(img, bx + bw - 2, by, 2, bh, accent)

	# Roof
	var ry: int = by - 8
	for row in range(9):
		var rw: int = int(lerpf(float(bw - 12), float(bw + 4), float(row) / 8.0))
		var rx: int = 22 - rw / 2
		_rect(img, rx, ry + row, rw, 1, roof_col.lightened(0.14 if row < 3 else 0.0))

	# Level 3 crown/banner/glow
	if level >= 3:
		_rect(img, 20, ry - 5, 4, 6, accent)
	elif level == 2:
		_rect(img, bx + bw - 6, ry - 3, 4, 7, Color("#6e737a")) # chimney

	# Door
	_rect(img, 19, 31, 6, 9, trim_col)
	_px(img, 24, 35, accent)

	# Warm glowing windows
	var win_col: Color = accent if bid in ["smithy", "tavern", "alchemy_lab", "shop_b", "town_hall"] else Color("#ffe885")
	_rect(img, bx + 4, by + 5, 4, 4, win_col)
	if bw >= 26:
		_rect(img, bx + bw - 8, by + 5, 4, 4, win_col)
	if level >= 2 and bh >= 20:
		_rect(img, 20, by + 3, 4, 4, win_col)

	# Special prop signs per building type
	if bid == "farm_b":
		_rect(img, 4, 34, 36, 6, Color("#5c3d24"))
		for fx in range(6, 38, 5): _rect(img, fx, 32, 3, 4, Color("#73d665"))
	elif bid == "smithy":
		_rect(img, 4, 34, 7, 5, Color("#3a404a"))
	elif bid == "shop_b":
		_rect(img, bx - 1, by + 1, bw + 2, 3, Color("#e84c5c"))
		for sx in range(bx, bx + bw, 4): _rect(img, sx, by + 1, 2, 3, Color("#fff2d9"))

	_outline(img)
	return ImageTexture.create_from_image(img)
