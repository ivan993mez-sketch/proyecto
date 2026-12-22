extends Node2D

# Root scene controller: cohesive animated Main Menu, Save Slots & Difficulty Picker,
# Settings overlay, and seamless transition to the live WorldScene.

var _ui_layer: CanvasLayer
var _menu_root: Control
var _panel: PanelContainer
var _content: VBoxContainer
var _world: WorldScene = null
var _selected_diff: int = GameConstants.Difficulty.NORMAL
var _selected_slot: int = 0

func _ready() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	_show_main_menu()

func _clear_ui() -> void:
	if _menu_root != null and is_instance_valid(_menu_root):
		_menu_root.queue_free()
		_menu_root = null

func _make_style(bg: Color, border: Color = Color("#4a6b80"), radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _make_btn(txt: String, bg: Color = Color("#1e3140")) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", _make_style(bg, Color("#568299"), 10))
	b.add_theme_stylebox_override("pressed", _make_style(bg.lightened(0.2), Color("#7ce8ff"), 10))
	b.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.1), Color("#74c5de"), 10))
	return b

func _show_main_menu() -> void:
	if _world != null and is_instance_valid(_world):
		_world.queue_free()
		_world = null
	_clear_ui()

	_menu_root = Control.new()
	_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_menu_root)

	# Atmospheric pixel-inspired backdrop
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#101a24")
	_menu_root.add_child(bg)

	# Soft radial cyan glow behind the ancient arch icon
	var glow := TextureRect.new()
	glow.texture = SpriteFactory.light_tex
	glow.modulate = Color(0.32, 0.88, 1.0, 0.38)
	glow.set_anchors_preset(Control.PRESET_CENTER_TOP)
	glow.offset_left = -120
	glow.offset_right = 120
	glow.offset_top = 44
	glow.offset_bottom = 284
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu_root.add_child(glow)

	var arch := TextureRect.new()
	arch.texture = SpriteFactory.get_prop_tex(GameConstants.PropType.ANCIENT_ARCH)
	arch.set_anchors_preset(Control.PRESET_CENTER_TOP)
	arch.offset_left = -56
	arch.offset_right = 56
	arch.offset_top = 92
	arch.offset_bottom = 196
	arch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_menu_root.add_child(arch)

	var title := Label.new()
	title.text = GameState.t("game_title")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_top = 212
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#9eeeff"))
	title.add_theme_color_override("font_outline_color", Color("#081018"))
	title.add_theme_constant_override("outline_size", 5)
	_menu_root.add_child(title)

	var sub := Label.new()
	sub.text = GameState.t("game_sub")
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.offset_top = 248
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color("#c2d6e0"))
	_menu_root.add_child(sub)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_top = -310
	_panel.offset_bottom = -38
	_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.17, 0.88), Color("#3f6275"), 12))
	_menu_root.add_child(_panel)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	_panel.add_child(_content)

	_render_menu_buttons()

func _render_menu_buttons() -> void:
	for c in _content.get_children(): c.queue_free()
	var latest_slot: int = -1
	for s in range(GameConstants.MAX_SAVE_SLOTS):
		if not GameState.get_slot_summary(s).is_empty():
			latest_slot = s
			break
	if latest_slot >= 0:
		var cont := _make_btn(GameState.t("continue_game"), Color("#1f5946"))
		cont.pressed.connect(func():
			SoundManager.play_ui_open()
			if GameState.load_game(latest_slot):
				_start_world()
		)
		_content.add_child(cont)

	var new_b := _make_btn(GameState.t("new_game"), Color("#244b61"))
	new_b.pressed.connect(func(): SoundManager.play_ui_open(); _render_new_game_picker())
	_content.add_child(new_b)

	var slots_b := _make_btn(GameState.t("load_slot"), Color("#1f3342"))
	slots_b.pressed.connect(func(): SoundManager.play_ui_open(); _render_slot_loader())
	_content.add_child(slots_b)

	var set_b := _make_btn(GameState.t("settings"), Color("#1d2b38"))
	set_b.pressed.connect(func(): SoundManager.play_ui_open(); _render_menu_settings())
	_content.add_child(set_b)

func _render_new_game_picker() -> void:
	for c in _content.get_children(): c.queue_free()
	var ru: bool = GameState.lang == "ru"
	var l1 := Label.new()
	l1.text = "Сложность:" if ru else "Difficulty:"
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(l1)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 4)
	_content.add_child(dh)
	for d in [0, 1, 2]:
		var dv: int = d
		var db := _make_btn(GameState.t("diff_%d" % dv), Color("#265e4c") if _selected_diff == dv else Color("#182530"))
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.add_theme_font_size_override("font_size", 11)
		db.pressed.connect(func(): _selected_diff = dv; _render_new_game_picker())
		dh.add_child(db)

	var l2 := Label.new()
	l2.text = "Слот сохранения:" if ru else "Save slot:"
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(l2)

	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	_content.add_child(sh)
	for s in range(GameConstants.MAX_SAVE_SLOTS):
		var sv: int = s
		var sb := _make_btn("#%d" % (sv + 1), Color("#265e4c") if _selected_slot == sv else Color("#182530"))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func(): _selected_slot = sv; _render_new_game_picker())
		sh.add_child(sb)

	var go := _make_btn(GameState.t("start"), Color("#24694f"))
	go.pressed.connect(func():
		SoundManager.play_sfx("quest_done")
		GameState.new_game(_selected_slot, _selected_diff)
		_start_world()
	)
	_content.add_child(go)

	var bk := _make_btn(GameState.t("back"), Color("#26303b"))
	bk.pressed.connect(_render_menu_buttons)
	_content.add_child(bk)

func _render_slot_loader() -> void:
	for c in _content.get_children(): c.queue_free()
	for s in range(GameConstants.MAX_SAVE_SLOTS):
		var sv: int = s
		var sum: Dictionary = GameState.get_slot_summary(sv)
		if sum.is_empty():
			var eb := _make_btn("#%d — %s" % [sv + 1, GameState.t("slot_empty")], Color("#1a222b"))
			eb.disabled = true
			_content.add_child(eb)
		else:
			var txt := "#%d | %s %d | Lv.%d" % [sv + 1, GameState.t("day"), int(sum["day"]), int(sum["level"])]
			var lb := _make_btn(txt, Color("#244b61"))
			lb.pressed.connect(func():
				if GameState.load_game(sv):
					_start_world()
			)
			_content.add_child(lb)
	var bk := _make_btn(GameState.t("back"), Color("#26303b"))
	bk.pressed.connect(_render_menu_buttons)
	_content.add_child(bk)

func _render_menu_settings() -> void:
	for c in _content.get_children(): c.queue_free()
	var mute_cb := CheckBox.new()
	mute_cb.text = GameState.t("muted")
	mute_cb.button_pressed = bool(GameState.settings.get("muted", false))
	mute_cb.toggled.connect(func(v: bool):
		GameState.settings["muted"] = v
		SoundManager.update_volumes()
		GameState.save_settings()
	)
	_content.add_child(mute_cb)

	var low_cb := CheckBox.new()
	low_cb.text = GameState.t("low_perf")
	low_cb.button_pressed = bool(GameState.settings.get("low_perf", false))
	low_cb.toggled.connect(func(v: bool):
		GameState.settings["low_perf"] = v
		GameState.save_settings()
	)
	_content.add_child(low_cb)

	var lang_b := _make_btn("%s: %s" % [GameState.t("language"), GameState.lang.to_upper()], Color("#233b4d"))
	lang_b.pressed.connect(func():
		GameState.lang = "en" if GameState.lang == "ru" else "ru"
		GameState.save_settings()
		_show_main_menu()
	)
	_content.add_child(lang_b)

	var bk := _make_btn(GameState.t("back"), Color("#26303b"))
	bk.pressed.connect(_render_menu_buttons)
	_content.add_child(bk)

func _start_world() -> void:
	_clear_ui()
	_world = WorldScene.new()
	_world.request_main_menu.connect(_show_main_menu)
	add_child(_world)
