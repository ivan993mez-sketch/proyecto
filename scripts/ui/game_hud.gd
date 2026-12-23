class_name GameHUD
extends CanvasLayer

# Ergonomic portrait 9:16 HUD & all working modal screens:
# Inventory (+Chest transfer), Crafting, Build toolbar, World Map, Quests & Lore,
# Skills & Perks, Settings, Pause, Death/Respawn, NPC Dialogue & Fishing Minigame.

var world: Node = null

var _root: Control
var _joystick: TouchPad

# Top HUD elements
var _hp_bar: ProgressBar
var _stam_bar: ProgressBar
var _hunger_bar: ProgressBar
var _thirst_bar: ProgressBar
var _info_label: Label
var _temp_label: Label
var _status_label: Label
var _quest_banner: Label
var _boss_bar: ProgressBar
var _boss_label: Label
var _boss_box: Control

# Bottom thumb cluster
var _act_btn: Button
var _atk_btn: Button
var _heavy_btn: Button
var _dodge_btn: Button
var _hotbar_btns: Array[Button] = []
var _build_bar: PanelContainer

# Modal overlay container
var _modal_bg: ColorRect
var _modal_panel: PanelContainer
var _modal_title: Label
var _modal_body: VBoxContainer
var _active_panel: String = ""
var _chest_mode: bool = false
var _inv_cat_filter: int = -1
var _craft_cat_filter: String = "all"

# Toast notifications
var _toast_label: Label
var _toast_timer: float = 0.0

# Fishing minigame state
var _fishing_active: bool = false
var _fish_bar: ProgressBar
var _fish_progress: float = 0.0
var _fish_target_timer: float = 0.0

func setup(p_world: Node) -> void:
	world = p_world

func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_top_hud()
	_build_controls()
	_build_build_bar()
	_build_modal_shell()
	_build_toast()

	GameState.toast_requested.connect(_on_toast)
	GameState.inventory_changed.connect(_refresh_hotbar)
	GameState.hotbar_changed.connect(_refresh_hotbar)
	_refresh_hotbar()

func _make_style(bg: Color, border: Color = Color("#455766"), radius: int = 8, bw: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _make_bar(col: Color, h: float = 8.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.1, 0.13, 0.85)
	bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b

func _make_btn(txt: String, min_sz: Vector2 = Vector2(44, 34), bg: Color = Color("#1e2a36")) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_stylebox_override("normal", _make_style(bg, Color("#4e6a7d"), 8))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.lightened(0.22), Color("#7ce8ff"), 8))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.1), Color("#6eb4c9"), 8))
	return btn

func _build_top_hud() -> void:
	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 6
	top_panel.offset_right = -6
	top_panel.offset_top = 6
	top_panel.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.1, 0.14, 0.82), Color("#3b5263"), 8))
	_root.add_child(top_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	top_panel.add_child(vbox)

	# Row 1: Day/Time/Weather + Pause
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 4)
	vbox.add_child(r1)

	_info_label = Label.new()
	_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_label.add_theme_font_size_override("font_size", 11)
	_info_label.add_theme_color_override("font_color", Color("#e6f2f8"))
	r1.add_child(_info_label)

	_temp_label = Label.new()
	_temp_label.add_theme_font_size_override("font_size", 11)
	_temp_label.add_theme_color_override("font_color", Color("#ffe082"))
	r1.add_child(_temp_label)

	var pause_btn := _make_btn("||", Vector2(30, 22), Color("#263545"))
	pause_btn.pressed.connect(func(): SoundManager.play_ui_open(); open_panel("pause"))
	r1.add_child(pause_btn)

	# Row 2: Survival bars (HP, Stam, Hunger, Thirst)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 4)
	vbox.add_child(r2)
	_hp_bar = _make_bar(Color("#e84c5c"), 8)
	_stam_bar = _make_bar(Color("#4ed682"), 8)
	_hunger_bar = _make_bar(Color("#e89a3c"), 8)
	_thirst_bar = _make_bar(Color("#4cb8e8"), 8)
	r2.add_child(_hp_bar)
	r2.add_child(_stam_bar)
	r2.add_child(_hunger_bar)
	r2.add_child(_thirst_bar)

	# Row 3: Quick Menu Buttons (compact mobile strip without cluttering playfield)
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 2)
	vbox.add_child(r3)
	var ru: bool = GameState.lang == "ru"
	var tabs := [
		["inv", GameState.t("inv")],
		["craft", GameState.t("craft")],
		["build_toggle", GameState.t("build")],
		["shop", "Маг." if ru else "Shop"],
		["village", "Дер." if ru else "Town"],
		["npcs", "NPC"],
		["map", GameState.t("map")],
		["skills", "Ур." if ru else "Lv."],
	]
	for td in tabs:
		var id: String = td[0]
		var lbl: String = td[1]
		var b := _make_btn(lbl, Vector2(0, 24), Color("#3b331d") if id == "shop" else (Color("#1d3b33") if id == "village" else Color("#1d2d3b")))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 9)
		b.pressed.connect(func():
			SoundManager.play_ui_open()
			if id == "build_toggle":
				_toggle_build_mode()
			else:
				open_panel(id)
		)
		r3.add_child(b)

	# Status badge + compact quest tracker right below top panel
	_status_label = Label.new()
	_status_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_status_label.offset_left = 10
	_status_label.offset_right = -10
	_status_label.offset_top = 86
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color("#ffcf70"))
	_root.add_child(_status_label)

	_quest_banner = Label.new()
	_quest_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_quest_banner.offset_left = 10
	_quest_banner.offset_right = -10
	_quest_banner.offset_top = 102
	_quest_banner.add_theme_font_size_override("font_size", 10)
	_quest_banner.add_theme_color_override("font_color", Color("#aef2ff"))
	_quest_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_quest_banner.add_theme_constant_override("outline_size", 3)
	_root.add_child(_quest_banner)

	# Boss health bar
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_box.offset_left = 34
	_boss_box.offset_right = -34
	_boss_box.offset_top = 122
	_boss_box.visible = false
	_root.add_child(_boss_box)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 12)
	_boss_label.add_theme_color_override("font_color", Color("#ff9f7f"))
	_boss_box.add_child(_boss_label)
	_boss_bar = _make_bar(Color("#ff4757"), 10)
	_boss_box.add_child(_boss_bar)

func _build_controls() -> void:
	# Bottom-left Virtual Joystick
	_joystick = TouchPad.new()
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 10
	_joystick.offset_bottom = -16
	_joystick.offset_top = -132
	_joystick.offset_right = 126
	_joystick.moved.connect(func(d: Vector2):
		if world != null and world.player != null:
			world.player.move_input = d
	)
	_root.add_child(_joystick)

	# Bottom-center compact Quick Hotbar (3 usable slots)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.offset_bottom = -12
	hb.offset_top = -48
	hb.add_theme_constant_override("separation", 4)
	_root.add_child(hb)
	for i in range(3):
		var slot_idx: int = i
		var sb := _make_btn("-", Vector2(36, 36), Color(0.1, 0.14, 0.19, 0.85))
		sb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.pressed.connect(func(): _use_hotbar(slot_idx))
		hb.add_child(sb)
		_hotbar_btns.append(sb)

	# Bottom-right Action Thumb Cluster
	var cluster := Control.new()
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -136
	cluster.offset_top = -150
	cluster.offset_right = -8
	cluster.offset_bottom = -14
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(cluster)

	_atk_btn = _make_btn(GameState.t("attack"), Vector2(58, 52), Color(0.62, 0.22, 0.24, 0.88))
	_atk_btn.position = Vector2(68, 76)
	_atk_btn.pressed.connect(func():
		if world.build_mode:
			world.try_place_building()
		elif world.player != null:
			world.player.perform_attack(false)
	)
	cluster.add_child(_atk_btn)

	_act_btn = _make_btn(GameState.t("interact"), Vector2(58, 42), Color(0.18, 0.45, 0.48, 0.9))
	_act_btn.position = Vector2(68, 28)
	_act_btn.pressed.connect(func():
		if world.build_mode:
			world.try_dismantle_building()
		elif _fishing_active:
			_tap_fishing()
		else:
			world.perform_context_action()
	)
	cluster.add_child(_act_btn)

	_dodge_btn = _make_btn(GameState.t("dodge"), Vector2(54, 40), Color(0.24, 0.36, 0.56, 0.88))
	_dodge_btn.position = Vector2(6, 86)
	_dodge_btn.pressed.connect(func():
		if world.build_mode:
			_toggle_build_mode()
		elif world.player != null:
			world.player.perform_dodge()
	)
	cluster.add_child(_dodge_btn)

	_heavy_btn = _make_btn(GameState.t("heavy"), Vector2(54, 38), Color(0.55, 0.38, 0.16, 0.88))
	_heavy_btn.position = Vector2(6, 40)
	_heavy_btn.pressed.connect(func():
		if world.build_mode:
			world.build_rot = (world.build_rot + 1) % 4
			GameState.toast("Поворот %d°" % (world.build_rot * 90), Color("#ffe885"))
		elif world.player != null:
			world.player.perform_attack(true)
	)
	cluster.add_child(_heavy_btn)

func _build_build_bar() -> void:
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 8
	_build_bar.offset_right = -8
	_build_bar.offset_top = -236
	_build_bar.offset_bottom = -156
	_build_bar.visible = false
	_build_bar.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.16, 0.94), Color("#54f08c"), 8))
	_root.add_child(_build_bar)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_build_bar.add_child(v)

	var hint := Label.new()
	hint.text = "Готовые дома (ставятся целиком за ресурсы):" if GameState.lang == "ru" else "Ready homes (placed whole for resources):"
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color("#ffe082"))
	v.add_child(hint)

	var scroll_homes := ScrollContainer.new()
	scroll_homes.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_homes.custom_minimum_size = Vector2(0, 40)
	v.add_child(scroll_homes)
	var hbox_h := HBoxContainer.new()
	hbox_h.add_theme_constant_override("separation", 4)
	scroll_homes.add_child(hbox_h)
	for hid in VillageCatalog.READY_HOMES.keys():
		var id: String = str(hid)
		var hdef: Dictionary = VillageCatalog.READY_HOMES[id]
		var hb := _make_btn(str(hdef.get("name_" + GameState.lang, id)), Vector2(110, 36), Color("#3a4a2a"))
		var icon_id: String = str(hdef.get("icon", "small_house"))
		hb.icon = SkinSpriteBuilder.get_building_tex(icon_id, 1)
		hb.expand_icon = true
		hb.pressed.connect(func():
			world.selected_build_id = id
			SoundManager.play_ui_click()
			var req: Dictionary = hdef.get("req", {})
			GameState.toast(_format_reqs(req), Color("#ffe082"))
		)
		hbox_h.add_child(hb)

	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 40)
	v.add_child(scroll)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	scroll.add_child(hbox)
	for bid in GameData.BUILDINGS.keys():
		var id: String = str(bid)
		var b := _make_btn(GameData.get_building_name(id, GameState.lang), Vector2(68, 36), Color("#1f333a"))
		b.icon = SpriteFactory.get_building_tex(id)
		b.expand_icon = true
		b.pressed.connect(func():
			world.selected_build_id = id
			SoundManager.play_ui_click()
			var req: Dictionary = GameData.BUILDINGS[id].get("req", {})
			GameState.toast(_format_reqs(req), Color("#aef2ff"))
		)
		hbox.add_child(b)
	# Ready-made upgradeable Village Buildings (15+ structures!)
	for vbid in VillageCatalog.VILLAGE_BUILDINGS.keys():
		var vid: String = str(vbid)
		var vdef: Dictionary = VillageCatalog.VILLAGE_BUILDINGS[vid]
		var vb := _make_btn(str(vdef.get("name_" + GameState.lang, vid)), Vector2(76, 36), Color("#233b32"))
		vb.icon = SkinSpriteBuilder.get_building_tex(vid, 1)
		vb.expand_icon = true
		vb.pressed.connect(func():
			world.selected_build_id = vid
			SoundManager.play_ui_click()
			GameState.toast(_format_reqs(vdef.get("req", {})), Color("#9effb8"))
		)
		hbox.add_child(vb)

func _build_modal_shell() -> void:
	_modal_bg = ColorRect.new()
	_modal_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_bg.color = Color(0.02, 0.04, 0.06, 0.72)
	_modal_bg.visible = false
	_root.add_child(_modal_bg)

	_modal_panel = PanelContainer.new()
	_modal_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_panel.offset_left = 14
	_modal_panel.offset_right = -14
	_modal_panel.offset_top = 42
	_modal_panel.offset_bottom = -34
	_modal_panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.12, 0.17, 0.96), Color("#588196"), 12, 2))
	_modal_bg.add_child(_modal_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	_modal_panel.add_child(outer)

	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 15)
	_modal_title.add_theme_color_override("font_color", Color("#9eeeff"))
	hdr.add_child(_modal_title)

	var close_btn := _make_btn("X", Vector2(32, 28), Color("#4a252a"))
	close_btn.pressed.connect(close_panel)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_modal_body)

func _build_toast() -> void:
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.offset_top = 154
	_toast_label.offset_left = 18
	_toast_label.offset_right = -18
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast_label.add_theme_constant_override("outline_size", 3)
	_root.add_child(_toast_label)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""
	if _fishing_active:
		_fish_target_timer += delta
		_fish_progress = maxf(0.0, _fish_progress - delta * 18.0)
		if _fish_bar != null:
			_fish_bar.value = _fish_progress
		if _fish_target_timer >= 9.0:
			_end_fishing(false)

func _on_toast(msg: String, color: Color) -> void:
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", color)
	_toast_timer = 2.6

func _toggle_build_mode() -> void:
	if GameState.in_dungeon_id != "":
		GameState.toast("Нельзя строить в святилище" if GameState.lang == "ru" else "Cannot build in sanctum", Color("#ff8866"))
		return
	world.build_mode = not world.build_mode
	_build_bar.visible = world.build_mode
	if world.build_mode:
		_atk_btn.text = GameState.t("place")
		_act_btn.text = GameState.t("remove")
		_heavy_btn.text = GameState.t("rotate")
		_dodge_btn.text = GameState.t("cancel")
		_show_build_hint()
	else:
		_atk_btn.text = GameState.t("attack")
		_act_btn.text = GameState.t("interact")
		_heavy_btn.text = GameState.t("heavy")
		_dodge_btn.text = GameState.t("dodge")

func _show_build_hint() -> void:
	if world == null:
		return
	var bid: String = str(world.selected_build_id)
	if VillageCatalog.is_ready_home(bid):
		var h: Dictionary = VillageCatalog.get_ready_home(bid)
		var nm: String = str(h.get("name_" + GameState.lang, bid))
		GameState.toast(("Готовый дом: " if GameState.lang == "ru" else "Ready home: ") + nm, Color("#ffe082"))

func update_runtime(ctx: Dictionary, boss: GameEnemy) -> void:
	var st: Dictionary = GameState.player_stats
	_hp_bar.max_value = float(st.get("max_hp", 100.0))
	_hp_bar.value = float(st.get("hp", 100.0))
	_stam_bar.max_value = float(st.get("max_stamina", 100.0))
	_stam_bar.value = float(st.get("stamina", 100.0))
	_hunger_bar.value = float(st.get("hunger", 100.0))
	_thirst_bar.value = float(st.get("thirst", 100.0))

	var pt: Vector2i = Vector2i(int(floor(world.player.global_position.x / 24.0)), int(floor(world.player.global_position.y / 24.0)))
	var bname: String = GameState.t("biome_%d" % world.gen.get_biome(pt.x, pt.y))
	var wname: String = GameState.t("weather_%d" % GameState.weather)
	var hh: int = int(GameState.time_of_day * 24.0) % 24
	var mm: int = int(fmod(GameState.time_of_day * 24.0, 1.0) * 60.0)
	_info_label.text = "%s %d  %02d:%02d | %s | %s" % [GameState.t("day"), GameState.day_count, hh, mm, wname, bname]
	_temp_label.text = "%.1f° %d🪙" % [float(st.get("temp", 36.6)), GameState.coins]

	var flags: Array[String] = []
	if float(st.get("poison", 0.0)) > 0.0: flags.append("Яд" if GameState.lang == "ru" else "Poison")
	if float(st.get("bleed", 0.0)) > 0.0: flags.append("Кровь" if GameState.lang == "ru" else "Bleed")
	if float(st.get("temp", 36.6)) < 34.8: flags.append("Холод" if GameState.lang == "ru" else "Cold")
	if float(st.get("fatigue", 0.0)) > 82.0: flags.append("Усталость" if GameState.lang == "ru" else "Tired")
	if world.is_near_campfire(world.player.global_position): flags.append("У огня" if GameState.lang == "ru" else "Warm")
	_status_label.text = " · ".join(flags)

	# Active quest banner
	_quest_banner.text = ""
	for qid in GameState.quests.keys():
		var qs: Dictionary = GameState.quests[qid]
		if str(qs.get("state", "")) == "active":
			var qd: Dictionary = GameData.QUESTS.get(qid, {})
			_quest_banner.text = "★ %s (%d/%d)" % [GameData.get_quest_title(qid, GameState.lang), int(qs.get("progress", 0)), int(qd.get("count", 1))]
			break

	# Boss bar
	if boss != null and is_instance_valid(boss):
		_boss_box.visible = true
		_boss_label.text = "%s (%d/%d)" % [GameData.get_enemy_name(boss.enemy_id, GameState.lang), int(boss.hp), int(boss.max_hp)]
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp
	else:
		_boss_box.visible = false

	# Dynamic contextual interact button
	if not world.build_mode and not _fishing_active:
		if ctx.is_empty():
			_act_btn.text = GameState.t("interact")
			_act_btn.modulate = Color(0.7, 0.7, 0.7, 0.75)
		else:
			_act_btn.text = str(ctx.get("label", GameState.t("interact")))
			_act_btn.modulate = Color(1, 1, 1, 1)

func _refresh_hotbar() -> void:
	for i in range(3):
		var id: String = str(GameState.hotbar[i])
		var btn: Button = _hotbar_btns[i]
		if id == "" or GameState.get_item_count(id) <= 0:
			btn.icon = null
			btn.text = "-"
		else:
			btn.icon = SpriteFactory.get_item_tex(id)
			btn.expand_icon = true
			btn.text = "%d" % GameState.get_item_count(id)

func _use_hotbar(idx: int) -> void:
	var id: String = str(GameState.hotbar[idx])
	if id == "" or GameState.get_item_count(id) <= 0:
		open_panel("inv")
		return
	_use_or_equip_item(id)

func _use_or_equip_item(item_id: String) -> void:
	var def: Dictionary = GameData.get_item(item_id)
	var cat: int = int(def.get("cat", 0))
	if cat == GameConstants.ItemCategory.WEAPON:
		GameState.equipment["weapon"] = item_id
		SoundManager.play_ui_click()
		GameState.toast(GameData.get_item_name(item_id, GameState.lang), Color("#9eeeff"))
	elif cat == GameConstants.ItemCategory.TOOL:
		if bool(def.get("bag_upgrade", false)):
			if GameState.remove_item(item_id, 1):
				GameState.bag_bonus_slots += 8
				GameState.bag_bonus_weight += 18.0
				SoundManager.play_sfx("level_up")
				GameState.toast("+8 слотов, +18 кг!" if GameState.lang == "ru" else "+8 slots, +18 kg!", Color("#ffe885"))
		else:
			GameState.equipment["tool"] = item_id
			SoundManager.play_ui_click()
			GameState.toast(GameData.get_item_name(item_id, GameState.lang), Color("#9eeeff"))
	elif cat == GameConstants.ItemCategory.ARMOR:
		GameState.equipment["armor"] = item_id
		SoundManager.play_ui_click()
		GameState.toast(GameData.get_item_name(item_id, GameState.lang), Color("#9eeeff"))
	elif cat in [GameConstants.ItemCategory.FOOD, GameConstants.ItemCategory.DRINK, GameConstants.ItemCategory.POTION]:
		if not GameState.remove_item(item_id, 1):
			return
		var mult: float = 1.35 if GameState.unlocked_perks.has("alchemist") else 1.0
		var st: Dictionary = GameState.player_stats
		st["hp"] = clampf(float(st["hp"]) + float(def.get("hp", 0.0)) * mult, 0.0, float(st["max_hp"]))
		st["stamina"] = clampf(float(st["stamina"]) + float(def.get("stamina", 0.0)) * mult, 0.0, float(st["max_stamina"]))
		st["hunger"] = clampf(float(st["hunger"]) + float(def.get("hunger", 0.0)) * mult, 0.0, 100.0)
		st["thirst"] = clampf(float(st["thirst"]) + float(def.get("thirst", 0.0)) * mult, 0.0, 100.0)
		st["fatigue"] = clampf(float(st["fatigue"]) + float(def.get("fatigue", 0.0)), 0.0, 100.0)
		st["temp"] = clampf(float(st["temp"]) + float(def.get("temp", 0.0)), 32.0, 38.0)
		if bool(def.get("cure", false)):
			st["poison"] = 0.0
			st["bleed"] = 0.0
		SoundManager.play_sfx("drink" if cat == GameConstants.ItemCategory.DRINK else "eat")
		GameState.stats_changed.emit()

# === Modal Manager ===
func _clear_modal() -> void:
	for c in _modal_body.get_children():
		c.queue_free()

func open_panel(panel_id: String, chest_mode: bool = false) -> void:
	_active_panel = panel_id
	_chest_mode = chest_mode
	_modal_bg.visible = true
	world.is_paused = true
	_clear_modal()
	match panel_id:
		"inv", "inventory": _build_inventory_panel()
		"craft": _build_craft_panel()
		"map": _build_map_panel()
		"quests": _build_quests_panel()
		"skills": _build_skills_panel()
		"settings": _build_settings_panel()
		"pause": _build_pause_panel()
		"shop":
			_modal_title.text = "Магазин и скины" if GameState.lang == "ru" else "Shop & Skins"
			var sp := ShopPanel.new()
			sp.setup(close_panel)
			_modal_body.add_child(sp)
		"village":
			_modal_title.text = "Управление деревней" if GameState.lang == "ru" else "Village Management"
			var vp := VillagePanel.new()
			vp.setup(world, "overview")
			_modal_body.add_child(vp)
		"npcs":
			_modal_title.text = "Жители и задания" if GameState.lang == "ru" else "NPCs & Quests"
			var np := VillagePanel.new()
			np.setup(world, "npcs")
			_modal_body.add_child(np)

func close_panel() -> void:
	if _active_panel == "death":
		return
	SoundManager.play_ui_click()
	_modal_bg.visible = false
	_active_panel = ""
	_chest_mode = false
	world.active_chest_idx = -1
	world.is_paused = false

func _build_inventory_panel() -> void:
	var ru: bool = GameState.lang == "ru"
	_modal_title.text = ("Сундук и сумка" if ru else "Chest & Bag") if _chest_mode else "%s (%d/%d | %.1f/%.0f кг)" % [GameState.t("inv"), GameState.inventory.size(), GameState.get_max_slots(), GameState.get_inventory_weight(), GameState.get_max_weight()]

	# Equipped summary
	var eq_lbl := Label.new()
	eq_lbl.add_theme_font_size_override("font_size", 11)
	eq_lbl.add_theme_color_override("font_color", Color("#ffe082"))
	eq_lbl.text = "%s: %s | %s: %s | %s: %s" % [
		"Оруж." if ru else "Wpn", _eq_label("weapon"),
		"Инстр." if ru else "Tool", _eq_label("tool"),
		"Броня" if ru else "Arm", _eq_label("armor"),
	]
	eq_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(eq_lbl)

	# Filters + Sort
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 3)
	_modal_body.add_child(fh)
	for pair in [[-1, "Все" if ru else "All"], [0, "Рес." if ru else "Res"], [5, "Еда" if ru else "Food"], [2, "Вещи" if ru else "Gear"]]:
		var cat_v: int = int(pair[0])
		var fb := _make_btn(str(pair[1]), Vector2(0, 26), Color("#263d4d") if _inv_cat_filter == cat_v else Color("#182530"))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func(): _inv_cat_filter = cat_v; open_panel("inv", _chest_mode))
		fh.add_child(fb)
	var sort_b := _make_btn(GameState.t("sort"), Vector2(52, 26), Color("#2e3c4a"))
	sort_b.pressed.connect(func(): GameState.sort_inventory(); open_panel("inv", _chest_mode))
	fh.add_child(sort_b)

	# Chest section when open
	if _chest_mode and world.active_chest_idx >= 0 and world.active_chest_idx < GameState.placed_buildings.size():
		var chest: Array = GameState.placed_buildings[world.active_chest_idx].get("chest", [])
		var ch_lbl := Label.new()
		ch_lbl.text = ("В сундуке:" if ru else "In Chest:") + " %d" % chest.size()
		ch_lbl.add_theme_font_size_override("font_size", 11)
		ch_lbl.add_theme_color_override("font_color", Color("#9eeeff"))
		_modal_body.add_child(ch_lbl)
		for i in range(chest.size()):
			var ce: Dictionary = chest[i]
			var cid: String = str(ce["id"])
			var row := _make_item_row(cid, int(ce["qty"]), int(ce.get("dur", 0)))
			var idx_c: int = i
			var tb := _make_btn(GameState.t("take"), Vector2(56, 26), Color("#245247"))
			tb.pressed.connect(func():
				var left: int = GameState.add_item(cid, int(ce["qty"]), int(ce.get("dur", -1)))
				if left <= 0: chest.remove_at(idx_c)
				else: ce["qty"] = left
				open_panel("inv", true)
			)
			row.add_child(tb)
			_modal_body.add_child(row)

	# Player items
	for i in range(GameState.inventory.size()):
		var entry: Dictionary = GameState.inventory[i]
		var iid: String = str(entry["id"])
		var def: Dictionary = GameData.get_item(iid)
		var cat: int = int(def.get("cat", 0))
		if _inv_cat_filter == 0 and not (cat in [0, 1]): continue
		if _inv_cat_filter == 5 and not (cat in [5, 6, 7]): continue
		if _inv_cat_filter == 2 and not (cat in [2, 3, 4]): continue
		var row := _make_item_row(iid, int(entry["qty"]), int(entry.get("dur", 0)))
		if _chest_mode and world.active_chest_idx >= 0:
			var sb := _make_btn(GameState.t("store"), Vector2(58, 26), Color("#4a3b20"))
			sb.pressed.connect(func():
				var chest: Array = GameState.placed_buildings[world.active_chest_idx]["chest"]
				chest.append(entry.duplicate())
				GameState.inventory.remove_at(i)
				GameState.inventory_changed.emit()
				open_panel("inv", true)
			)
			row.add_child(sb)
		else:
			if cat in [2, 3, 4, 5, 6, 7]:
				var ub := _make_btn(GameState.t("equip") if cat in [2, 3, 4] else GameState.t("use"), Vector2(54, 26), Color("#234d44"))
				ub.pressed.connect(func():
					_use_or_equip_item(iid)
					open_panel("inv", false)
				)
				row.add_child(ub)
			if cat in [5, 6, 7]:
				var hb_b := _make_btn("★", Vector2(28, 26), Color("#383d25"))
				hb_b.pressed.connect(func():
					GameState.hotbar[0] = iid
					GameState.hotbar_changed.emit()
					GameState.toast("В быстром слоте!" if ru else "Pinned to hotbar!", Color("#ffe885"))
				)
				row.add_child(hb_b)
			var db := _make_btn("x", Vector2(26, 26), Color("#4a252a"))
			db.pressed.connect(func():
				if GameState.remove_item(iid, 1):
					world.spawn_drop(iid, 1, world.player.global_position + world.player.facing_dir * 20.0)
				open_panel("inv", false)
			)
			row.add_child(db)
		_modal_body.add_child(row)

func _eq_label(slot_name: String) -> String:
	var id: String = str(GameState.equipment.get(slot_name, ""))
	return "-" if id == "" else GameData.get_item_name(id, GameState.lang)

func _make_item_row(iid: String, qty: int, dur: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var ic := TextureRect.new()
	ic.texture = SpriteFactory.get_item_tex(iid)
	ic.custom_minimum_size = Vector2(22, 22)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var max_d: int = int(GameData.get_item(iid).get("durability", 0))
	var d_txt: String = " [%d/%d]" % [dur, max_d] if max_d > 0 else ""
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.text = "%s x%d%s" % [GameData.get_item_name(iid, GameState.lang), qty, d_txt]
	row.add_child(lbl)
	return row

func _build_craft_panel() -> void:
	var ru: bool = GameState.lang == "ru"
	_modal_title.text = GameState.t("craft")
	var stations: Array = world.get_nearby_stations()
	var st_lbl := Label.new()
	st_lbl.add_theme_font_size_override("font_size", 10)
	st_lbl.add_theme_color_override("font_color", Color("#ffe082"))
	st_lbl.text = ("Станции рядом: " if ru else "Nearby stations: ") + (", ".join(stations.filter(func(s): return s != "")) if stations.size() > 1 else ("ручной крафт" if ru else "hand craft"))
	_modal_body.add_child(st_lbl)

	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 3)
	_modal_body.add_child(fh)
	for p in [["all", "Все" if ru else "All"], ["tools", "Инстр." if ru else "Tools"], ["gear", "Снар." if ru else "Gear"], ["food", "Еда" if ru else "Food"], ["mat", "Мат." if ru else "Mat"]]:
		var key: String = str(p[0])
		var fb := _make_btn(str(p[1]), Vector2(0, 26), Color("#263d4d") if _craft_cat_filter == key else Color("#182530"))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func(): _craft_cat_filter = key; open_panel("craft"))
		fh.add_child(fb)

	for r in GameData.RECIPES:
		if _craft_cat_filter != "all" and str(r.get("cat", "")) != _craft_cat_filter:
			continue
		var need_st: String = str(r.get("station", ""))
		var st_ok: bool = (need_st == "") or stations.has(need_st)
		var req: Dictionary = r.get("req", {})
		var mat_ok: bool = GameState.has_items(req)
		var out_id: String = str(r["out"])

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color("#16212c") if (st_ok and mat_ok) else Color("#131920"), Color("#4b8075") if (st_ok and mat_ok) else Color("#34404d"), 6))
		_modal_body.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)

		var ic := TextureRect.new()
		ic.texture = SpriteFactory.get_item_tex(out_id)
		ic.custom_minimum_size = Vector2(26, 26)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info)
		var t_lbl := Label.new()
		t_lbl.text = "%s x%d" % [GameData.get_item_name(out_id, GameState.lang), int(r["qty"])]
		t_lbl.add_theme_font_size_override("font_size", 11)
		info.add_child(t_lbl)
		var r_lbl := Label.new()
		r_lbl.text = _format_reqs(req) + (" [" + need_st + "]" if need_st != "" else "")
		r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r_lbl.add_theme_font_size_override("font_size", 9)
		r_lbl.add_theme_color_override("font_color", Color("#9effb8") if (st_ok and mat_ok) else Color("#a6b4bf"))
		info.add_child(r_lbl)

		var cb := _make_btn("OK" if (st_ok and mat_ok) else "-", Vector2(46, 32), Color("#235e4a") if (st_ok and mat_ok) else Color("#283038"))
		cb.disabled = not (st_ok and mat_ok)
		cb.pressed.connect(func():
			if GameState.consume_dict(req):
				var left: int = GameState.add_item(out_id, int(r["qty"]))
				if left > 0:
					world.spawn_drop(out_id, left, world.player.global_position)
				GameState.items_crafted += 1
				GameState.add_xp(int(r.get("xp", 10)))
				GameState.advance_quest("craft", out_id, 1)
				SoundManager.play_sfx("craft")
				open_panel("craft")
		)
		hb.add_child(cb)

func _format_reqs(req: Dictionary) -> String:
	var parts: Array[String] = []
	for k in req.keys():
		if str(k) == "coins":
			var own_c: int = int(GameState.coins)
			var need_c: int = int(req[k])
			parts.append("%s %d/%d" % [("Монеты" if GameState.lang == "ru" else "Coins"), own_c, need_c])
			continue
		var own: int = GameState.get_item_count(str(k))
		var need: int = int(req[k])
		parts.append("%s %d/%d" % [GameData.get_item_name(str(k), GameState.lang), own, need])
	return ", ".join(parts)

func _build_map_panel() -> void:
	_modal_title.text = GameState.t("map")
	var mv := MapView.new()
	mv.world = world
	mv.custom_minimum_size = Vector2(290, 290)
	_modal_body.add_child(mv)
	for lm in world.gen.landmarks:
		var lbl := Label.new()
		lbl.text = "● %s" % str(lm["name_" + GameState.lang])
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", lm["color"])
		_modal_body.add_child(lbl)

func _build_quests_panel() -> void:
	var ru: bool = GameState.lang == "ru"
	_modal_title.text = "%s & %s" % [GameState.t("quests"), "Дневник" if ru else "Journal"]
	for qid in GameState.quests.keys():
		var qs: Dictionary = GameState.quests[qid]
		var qd: Dictionary = GameData.QUESTS.get(qid, {})
		var done: bool = str(qs.get("state", "")) == "done"
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color("#152420") if done else Color("#18222e"), Color("#4bc47a") if done else Color("#4a6b82"), 6))
		_modal_body.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var t_lbl := Label.new()
		t_lbl.text = "%s %s (%d/%d)" % ["✓" if done else "★", GameData.get_quest_title(qid, GameState.lang), int(qs.get("progress", 0)), int(qd.get("count", 1))]
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", Color("#80ffae") if done else Color("#ffe082"))
		vb.add_child(t_lbl)
		var d_lbl := Label.new()
		d_lbl.text = GameData.get_quest_desc(qid, GameState.lang)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 10)
		vb.add_child(d_lbl)

	if GameState.collected_notes.size() > 0:
		var nh := Label.new()
		nh.text = "Найденные записки:" if ru else "Collected Notes:"
		nh.add_theme_color_override("font_color", Color("#80eaff"))
		_modal_body.add_child(nh)
		for nid in GameState.collected_notes:
			for n in GameData.LORE_NOTES:
				if str(n["id"]) == str(nid):
					var nl := Label.new()
					nl.text = "• %s\n%s" % [str(n["title_" + GameState.lang]), str(n["text_" + GameState.lang])]
					nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					nl.add_theme_font_size_override("font_size", 10)
					_modal_body.add_child(nl)

func _build_skills_panel() -> void:
	var ru: bool = GameState.lang == "ru"
	_modal_title.text = "%s (Очков: %d)" % [GameState.t("skills"), GameState.skill_points] if ru else "%s (Pts: %d)" % [GameState.t("skills"), GameState.skill_points]
	var lv := Label.new()
	lv.text = "Уровень %d  |  XP: %d/%d  |  Врагов: %d  |  Боссов: %d/3" % [
		int(GameState.player_stats.get("level", 1)),
		int(GameState.player_stats.get("xp", 0)),
		int(GameState.player_stats.get("xp_next", 100)),
		GameState.enemies_killed,
		GameState.defeated_bosses.size(),
	]
	lv.add_theme_font_size_override("font_size", 11)
	lv.add_theme_color_override("font_color", Color("#ffe082"))
	_modal_body.add_child(lv)

	for sk in GameState.skills.keys():
		var sl := Label.new()
		sl.text = "• %s: ур. %d/10" % [GameState.t("skill_" + str(sk)), int(GameState.skills[sk])] if ru else "• %s: Lv.%d/10" % [GameState.t("skill_" + str(sk)), int(GameState.skills[sk])]
		sl.add_theme_font_size_override("font_size", 11)
		_modal_body.add_child(sl)

	var ph := Label.new()
	ph.text = "Таланты:" if ru else "Talents:"
	ph.add_theme_color_override("font_color", Color("#9eeeff"))
	_modal_body.add_child(ph)

	for perk in GameData.PERKS:
		var pid: String = str(perk["id"])
		var owned: bool = GameState.unlocked_perks.has(pid)
		var cost: int = int(perk["cost"])
		var can_buy: bool = (not owned) and GameState.skill_points >= cost
		var row := HBoxContainer.new()
		_modal_body.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nl := Label.new()
		nl.text = str(perk["name_" + GameState.lang]) + (" ✓" if owned else " (%d)" % cost)
		nl.add_theme_font_size_override("font_size", 11)
		nl.add_theme_color_override("font_color", Color("#7dffaa") if owned else Color("#ffffff"))
		info.add_child(nl)
		var dl := Label.new()
		dl.text = str(perk["desc_" + GameState.lang])
		dl.add_theme_font_size_override("font_size", 9)
		info.add_child(dl)
		var bb := _make_btn("✓" if owned else ("+" if can_buy else "-"), Vector2(40, 28), Color("#235e4a") if can_buy else Color("#283038"))
		bb.disabled = not can_buy
		bb.pressed.connect(func():
			GameState.skill_points -= cost
			GameState.unlocked_perks.append(pid)
			SoundManager.play_sfx("level_up")
			open_panel("skills")
		)
		row.add_child(bb)

func _build_settings_panel() -> void:
	_modal_title.text = GameState.t("settings")
	for pair in [["vol_music", GameState.t("vol_music")], ["vol_ambient", GameState.t("vol_ambient")], ["vol_sfx", GameState.t("vol_sfx")], ["vol_ui", GameState.t("vol_ui")], ["joystick_scale", GameState.t("joy_size")], ["joystick_opacity", GameState.t("joy_alpha")]]:
		var key: String = str(pair[0])
		var lbl := Label.new()
		lbl.text = "%s: %.2f" % [str(pair[1]), float(GameState.settings.get(key, 0.5))]
		lbl.add_theme_font_size_override("font_size", 11)
		_modal_body.add_child(lbl)
		var sl := HSlider.new()
		sl.min_value = 0.5 if key == "joystick_scale" else (0.25 if key == "joystick_opacity" else 0.0)
		sl.max_value = 1.4 if key == "joystick_scale" else 1.0
		sl.step = 0.05
		sl.value = float(GameState.settings.get(key, 0.5))
		sl.value_changed.connect(func(v: float):
			GameState.settings[key] = v
			lbl.text = "%s: %.2f" % [str(pair[1]), v]
			SoundManager.update_volumes()
			_joystick._apply_settings()
			GameState.save_settings()
		)
		_modal_body.add_child(sl)

	for tpair in [["muted", GameState.t("muted")], ["auto_pickup", GameState.t("auto_pickup")], ["low_perf", GameState.t("low_perf")], ["vibration", GameState.t("vibration")]]:
		var key: String = str(tpair[0])
		var cb := CheckBox.new()
		cb.text = str(tpair[1])
		cb.button_pressed = bool(GameState.settings.get(key, false))
		cb.toggled.connect(func(on: bool):
			GameState.settings[key] = on
			SoundManager.update_volumes()
			GameState.save_settings()
		)
		_modal_body.add_child(cb)

	var lang_btn := _make_btn("%s: %s" % [GameState.t("language"), GameState.lang.to_upper()], Vector2(0, 34), Color("#233b4d"))
	lang_btn.pressed.connect(func():
		GameState.lang = "en" if GameState.lang == "ru" else "ru"
		GameState.save_settings()
		open_panel("settings")
	)
	_modal_body.add_child(lang_btn)

func _build_pause_panel() -> void:
	_modal_title.text = GameState.t("pause")
	var b1 := _make_btn(GameState.t("resume"), Vector2(0, 38), Color("#235e4a"))
	b1.pressed.connect(close_panel)
	_modal_body.add_child(b1)
	var b2 := _make_btn(GameState.t("save"), Vector2(0, 38), Color("#24455e"))
	b2.pressed.connect(func(): world.sync_and_save(true))
	_modal_body.add_child(b2)
	var b3 := _make_btn(GameState.t("settings"), Vector2(0, 38), Color("#283545"))
	b3.pressed.connect(func(): open_panel("settings"))
	_modal_body.add_child(b3)
	var b4 := _make_btn(GameState.t("main_menu"), Vector2(0, 38), Color("#592b2f"))
	b4.pressed.connect(func():
		world.sync_and_save(false)
		world.request_main_menu.emit()
	)
	_modal_body.add_child(b4)

func open_lore_note(note_id: String) -> void:
	_active_panel = "lore"
	_modal_bg.visible = true
	world.is_paused = true
	_clear_modal()
	for n in GameData.LORE_NOTES:
		if str(n["id"]) == note_id:
			_modal_title.text = str(n["title_" + GameState.lang])
			var lbl := Label.new()
			lbl.text = str(n["text_" + GameState.lang])
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 13)
			_modal_body.add_child(lbl)
			break
	var ok_b := _make_btn(GameState.t("close"), Vector2(0, 36), Color("#245247"))
	ok_b.pressed.connect(close_panel)
	_modal_body.add_child(ok_b)

func open_village_npc_dialogue(npc_id: String) -> void:
	_active_panel = "npc"
	_modal_bg.visible = true
	world.is_paused = true
	_clear_modal()
	var ru: bool = GameState.lang == "ru"
	var def: Dictionary = VillageCatalog.get_npc_def(npc_id)
	var rel: int = int(GameState.npc_relations.get(npc_id, 10))
	_modal_title.text = "%s — %s (♥%d)" % [str(def["name_" + GameState.lang]), str(def["title_" + GameState.lang]), rel]
	var row := HBoxContainer.new()
	_modal_body.add_child(row)
	var ic := TextureRect.new()
	ic.texture = SkinSpriteBuilder.get_npc_frame(npc_id, 0)
	ic.custom_minimum_size = Vector2(44, 48)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)
	var msg := Label.new()
	msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 11)
	msg.text = ("«Рад видеть, путник! Деревня растёт. У меня есть товар и поручение для тебя.»" if ru else "'Good to see you! The village grows. I have goods and a task for you.'")
	row.add_child(msg)

	var tr_id: String = str(def.get("trade_buy", "clean_water"))
	var tr_p: int = int(def.get("trade_price", 20))
	var tb := _make_btn(("Купить %s (%d 🪙)" if ru else "Buy %s (%d 🪙)") % [GameData.get_item_name(tr_id, GameState.lang), tr_p], Vector2(0, 34), Color("#59461e"))
	tb.pressed.connect(func():
		if EconomyManager.buy_shop_item(tr_id, 1, tr_p):
			GameState.npc_relations[npc_id] = mini(100, int(GameState.npc_relations.get(npc_id, 10)) + 5)
			open_village_npc_dialogue(npc_id)
	)
	_modal_body.add_child(tb)

	var hub_b := _make_btn("Все жители и задания" if ru else "All NPCs & Quests", Vector2(0, 34), Color("#244b61"))
	hub_b.pressed.connect(func(): open_panel("npcs"))
	_modal_body.add_child(hub_b)

	var ok_b := _make_btn(GameState.t("close"), Vector2(0, 34), Color("#263847"))
	ok_b.pressed.connect(close_panel)
	_modal_body.add_child(ok_b)

func open_npc_dialogue() -> void:
	_active_panel = "npc"
	_modal_bg.visible = true
	world.is_paused = true
	_clear_modal()
	var ru: bool = GameState.lang == "ru"
	_modal_title.text = "Выживший путник" if ru else "Survivor Traveler"
	var msg := Label.new()
	msg.text = "«Ты тоже очнулся у арки? Держись костра ночью. На севере, юге и западе скрыты три святилища — победи их Стражей, чтобы пробудить Эхо. Если принесёшь 3 ягоды, обменяю на чистую воду.»" if ru else "'You woke by the arch too? Stay near fire at night. Three shrines lie north, south and west—defeat their Wardens to awaken the Echo. Bring 3 berries and I'll trade clean water.'"
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 12)
	_modal_body.add_child(msg)

	var trade_b := _make_btn("Обмен: 3 ягоды -> 2 чист. воды" if ru else "Trade: 3 berries -> 2 water", Vector2(0, 36), Color("#245247"))
	trade_b.pressed.connect(func():
		if GameState.remove_item("berries", 3):
			GameState.add_item("clean_water", 2)
			SoundManager.play_sfx("craft")
			GameState.toast("Обмен завершён!" if ru else "Trade complete!", Color("#80ffae"))
		else:
			SoundManager.play_ui_error()
			GameState.toast("Не хватает ягод" if ru else "Not enough berries", Color("#ff8866"))
	)
	_modal_body.add_child(trade_b)

	var ok_b := _make_btn(GameState.t("close"), Vector2(0, 36), Color("#263847"))
	ok_b.pressed.connect(close_panel)
	_modal_body.add_child(ok_b)

func start_fishing_minigame() -> void:
	_fishing_active = true
	_fish_progress = 32.0
	_fish_target_timer = 0.0
	_act_btn.text = "ТЯНИ!" if GameState.lang == "ru" else "PULL!"
	if _fish_bar == null:
		_fish_bar = _make_bar(Color("#4cd4ff"), 12)
		_fish_bar.set_anchors_preset(Control.PRESET_CENTER)
		_fish_bar.offset_left = -90
		_fish_bar.offset_right = 90
		_fish_bar.offset_top = 40
		_fish_bar.offset_bottom = 54
		_root.add_child(_fish_bar)
	_fish_bar.visible = true
	SoundManager.play_sfx("splash")
	GameState.toast("Нажимай кнопку действия!" if GameState.lang == "ru" else "Tap Act button!", Color("#80eaff"))

func _tap_fishing() -> void:
	_fish_progress += 22.0
	SoundManager.play_sfx("pickup", 0.1)
	if _fish_progress >= 100.0:
		_end_fishing(true)

func _end_fishing(won: bool) -> void:
	_fishing_active = false
	if _fish_bar != null:
		_fish_bar.visible = false
	_act_btn.text = GameState.t("interact")
	if won:
		world.spawn_drop("raw_fish", 1, world.player.global_position)
		GameState.add_xp(18)
		GameState.advance_quest("gather", "raw_fish", 1)
		SoundManager.play_sfx("quest_done")
		GameState.toast("Поймана рыба!" if GameState.lang == "ru" else "Caught a fish!", Color("#7dffaa"))
	else:
		GameState.toast("Рыба сорвалась..." if GameState.lang == "ru" else "Fish escaped...", Color("#ff9977"))

func show_death_screen(cause: String) -> void:
	_active_panel = "death"
	_modal_bg.visible = true
	_clear_modal()
	_modal_title.text = GameState.t("you_died")
	var c_lbl := Label.new()
	c_lbl.text = "Причина: %s\nЭкипировка сохранена. Вы возродитесь в безопасной точке." % cause if GameState.lang == "ru" else "Cause: %s\nYour gear is safe. You will respawn at your safe point." % cause
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_lbl.add_theme_font_size_override("font_size", 12)
	_modal_body.add_child(c_lbl)
	var rb := _make_btn(GameState.t("respawn"), Vector2(0, 42), Color("#235e4a"))
	rb.pressed.connect(func(): world.respawn_player())
	_modal_body.add_child(rb)

func hide_death_screen() -> void:
	_modal_bg.visible = false
	_active_panel = ""
	world.is_paused = false
