class_name ShopPanel
extends VBoxContainer

# Full mobile 9:16 Shop UI with 5 tabs:
# 1. Скины (30 regular coin skins)
# 2. VIP-скины (30 VIP skins — preview & try-on only, beta locked via BillingService)
# 3. Эффекты (8 visual-only VIP auras + toggle ON/OFF)
# 4. Полезные предметы (buy utility items + sell resources)
# 5. Особые предложения (special bundles)

var _tab: String = "skins"
var _preview_skin: String = "traveler"
var _preview_effect: String = "none"
var _preview_anim: String = "idle"
var _preview_sprite: TextureRect
var _preview_aura: AuraFX
var _preview_timer: float = 0.0
var _walk_frame: int = 0
var _body: VBoxContainer
var _coins_lbl: Label
var _confirm_box: PanelContainer
var _on_close: Callable

func setup(on_close: Callable) -> void:
	_on_close = on_close
	_preview_skin = GameState.selected_skin
	_preview_effect = GameState.selected_effect

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 5)

	# Header: coins + tab strip
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	add_child(hdr)
	_coins_lbl = Label.new()
	_coins_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coins_lbl.add_theme_font_size_override("font_size", 12)
	_coins_lbl.add_theme_color_override("font_color", Color("#ffd95c"))
	hdr.add_child(_coins_lbl)

	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 2)
	add_child(tabs_row)
	var ru: bool = GameState.lang == "ru"
	for p in [
		["skins", "Скины" if ru else "Skins"],
		["vip", "VIP"],
		["fx", "Эффекты" if ru else "FX"],
		["items", "Вещи" if ru else "Items"],
		["offers", "Акции" if ru else "Offers"],
	]:
		var key: String = str(p[0])
		var b := _btn(str(p[1]), Vector2(0, 26), Color("#2a4a5e") if _tab == key else Color("#182530"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(func():
			SoundManager.play_ui_click()
			_tab = key
			_rebuild()
		)
		tabs_row.add_child(b)

	# Live Preview Stage (visible on skins / vip / fx tabs)
	var stage := PanelContainer.new()
	stage.add_theme_stylebox_override("panel", _style(Color("#121a24"), Color("#426478"), 8))
	stage.name = "PreviewStage"
	add_child(stage)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	stage.add_child(sh)

	var pv_box := Control.new()
	pv_box.custom_minimum_size = Vector2(78, 76)
	sh.add_child(pv_box)

	_preview_aura = AuraFX.new()
	_preview_aura.position = Vector2(39, 44)
	_preview_aura.scale = Vector2(1.5, 1.5)
	pv_box.add_child(_preview_aura)

	_preview_sprite = TextureRect.new()
	_preview_sprite.custom_minimum_size = Vector2(64, 68)
	_preview_sprite.position = Vector2(7, 4)
	_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pv_box.add_child(_preview_sprite)

	var pv_ctrl := VBoxContainer.new()
	pv_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv_ctrl.add_theme_constant_override("separation", 3)
	sh.add_child(pv_ctrl)

	var p_title := Label.new()
	p_title.name = "PvTitle"
	p_title.add_theme_font_size_override("font_size", 11)
	p_title.add_theme_color_override("font_color", Color("#ffe082"))
	pv_ctrl.add_child(p_title)

	var anim_row := HBoxContainer.new()
	anim_row.add_theme_constant_override("separation", 2)
	pv_ctrl.add_child(anim_row)
	for ap in [["idle", "Жд." if ru else "Idle"], ["walk", "Ход" if ru else "Walk"], ["attack", "Атк" if ru else "Atk"], ["hurt", "Урн" if ru else "Hit"], ["death", "См." if ru else "Die"]]:
		var ak: String = str(ap[0])
		var ab := _btn(str(ap[1]), Vector2(0, 22), Color("#1d3140"))
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.add_theme_font_size_override("font_size", 9)
		ab.pressed.connect(func(): _preview_anim = ak; _update_preview())
		anim_row.add_child(ab)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 260)
	add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 4)
	scroll.add_child(_body)

	# Confirm purchase bar (shown when confirming coin purchase)
	_confirm_box = PanelContainer.new()
	_confirm_box.visible = false
	_confirm_box.add_theme_stylebox_override("panel", _style(Color("#1e2e24"), Color("#5be07d"), 8))
	add_child(_confirm_box)

	GameState.coins_changed.connect(_update_coins_label)
	_update_coins_label()
	_rebuild()

func _process(delta: float) -> void:
	if _preview_anim == "walk":
		_preview_timer += delta
		if _preview_timer >= 0.24:
			_preview_timer = 0.0
			_walk_frame = 1 - _walk_frame
			_update_preview()

func _update_coins_label() -> void:
	if _coins_lbl != null:
		_coins_lbl.text = ("Монеты: %d 🪙" if GameState.lang == "ru" else "Coins: %d 🪙") % GameState.coins

func _update_preview() -> void:
	if _preview_sprite == null:
		return
	var anim_key: String = ("walk_%d" % _walk_frame) if _preview_anim == "walk" else _preview_anim
	_preview_sprite.texture = SkinSpriteBuilder.get_skin_frame(_preview_skin, anim_key)
	_preview_aura.set_effect(_preview_effect, GameState.effect_enabled or _tab == "fx")
	var sdef: Dictionary = SkinCatalog.get_skin(_preview_skin)
	var lbl := get_node_or_null("PreviewStage/HBoxContainer/VBoxContainer/PvTitle") as Label
	if lbl == null:
		# Find by child walk
		for c in find_children("PvTitle", "Label", true, false):
			lbl = c as Label
	if lbl != null:
		lbl.text = "%s (%s)" % [str(sdef.get("name_" + GameState.lang, _preview_skin)), SkinCatalog.get_rarity_name(int(sdef.get("rarity", 0)), GameState.lang)]

func _rebuild() -> void:
	for c in _body.get_children():
		c.queue_free()
	_confirm_box.visible = false
	var st := get_node_or_null("PreviewStage") as Control
	if st != null:
		st.visible = _tab in ["skins", "vip", "fx"]
	_update_preview()
	match _tab:
		"skins": _fill_skins(false)
		"vip": _fill_skins(true)
		"fx": _fill_effects()
		"items": _fill_items()
		"offers": _fill_offers()

func _fill_skins(vip_only: bool) -> void:
	var ru: bool = GameState.lang == "ru"
	if vip_only:
		var note := Label.new()
		note.text = "Бета-режим: просмотр и примерка доступны. Оплата отключена до релиза." if ru else "Beta mode: preview & try-on available. Payments unlock after release."
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 10)
		note.add_theme_color_override("font_color", Color("#ffd95c"))
		_body.add_child(note)

	for s in SkinCatalog.SKINS:
		if bool(s.get("vip", false)) != vip_only:
			continue
		var sid: String = str(s["id"])
		var r: int = int(s.get("rarity", 0))
		var rcol: Color = SkinCatalog.get_rarity_color(r)
		var owned: bool = GameState.owned_skins.has(sid)
		var equipped: bool = GameState.selected_skin == sid

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#15202b"), rcol.darkened(0.25), 6))
		_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var ic := TextureRect.new()
		ic.texture = SkinSpriteBuilder.get_skin_frame(sid, "idle")
		ic.custom_minimum_size = Vector2(36, 36)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nm := Label.new()
		nm.text = str(s["name_" + GameState.lang])
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", rcol)
		info.add_child(nm)
		var ds := Label.new()
		ds.text = "[%s] %s" % [SkinCatalog.get_rarity_name(r, GameState.lang), str(s["desc_" + GameState.lang])]
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 9)
		info.add_child(ds)

		var btns := VBoxContainer.new()
		btns.add_theme_constant_override("separation", 2)
		row.add_child(btns)
		var try_b := _btn("Примерка" if ru else "Try", Vector2(68, 22), Color("#263f54"))
		try_b.add_theme_font_size_override("font_size", 9)
		try_b.pressed.connect(func():
			_preview_skin = sid
			_update_preview()
			SoundManager.play_ui_click()
		)
		btns.add_child(try_b)

		if vip_only:
			var vip_b := _btn(BillingService.get_vip_button_text(GameState.lang), Vector2(88, 24), Color("#3d3320"))
			vip_b.add_theme_font_size_override("font_size", 8)
			vip_b.pressed.connect(func():
				var res: Dictionary = BillingService.request_vip_purchase(sid)
				SoundManager.play_ui_error()
				GameState.toast(str(res.get("message_" + GameState.lang, "")), Color("#ffd95c"))
			)
			btns.add_child(vip_b)
		elif equipped:
			var eq_b := _btn("Надет" if ru else "On", Vector2(68, 22), Color("#1d543e"))
			eq_b.disabled = true
			btns.add_child(eq_b)
		elif owned:
			var eq_b := _btn("Надеть" if ru else "Equip", Vector2(68, 22), Color("#245e47"))
			eq_b.pressed.connect(func():
				EconomyManager.buy_skin(sid)
				_preview_skin = sid
				_rebuild()
			)
			btns.add_child(eq_b)
		else:
			var price: int = int(s.get("price", 100))
			var buy_b := _btn("%d 🪙" % price, Vector2(68, 22), Color("#59461e"))
			buy_b.pressed.connect(func(): _ask_confirm_skin(sid, str(s["name_" + GameState.lang]), price))
			btns.add_child(buy_b)

func _ask_confirm_skin(sid: String, sname: String, price: int) -> void:
	for c in _confirm_box.get_children(): c.queue_free()
	_confirm_box.visible = true
	var ru: bool = GameState.lang == "ru"
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_confirm_box.add_child(hb)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.text = ("Купить «%s» за %d 🪙?" if ru else "Buy '%s' for %d 🪙?") % [sname, price]
	hb.add_child(lbl)
	var ok_b := _btn("Да" if ru else "Yes", Vector2(46, 26), Color("#236647"))
	ok_b.pressed.connect(func():
		var res: Dictionary = EconomyManager.buy_skin(sid)
		GameState.toast(str(res.get("msg_" + GameState.lang, "")), Color("#9effb8") if bool(res.get("ok", false)) else Color("#ff7675"))
		_confirm_box.visible = false
		_preview_skin = GameState.selected_skin
		_rebuild()
	)
	hb.add_child(ok_b)
	var no_b := _btn("Нет" if ru else "No", Vector2(46, 26), Color("#4a252a"))
	no_b.pressed.connect(func(): _confirm_box.visible = false)
	hb.add_child(no_b)

func _fill_effects() -> void:
	var ru: bool = GameState.lang == "ru"
	var tog := CheckBox.new()
	tog.text = "Отображать ауру на персонаже" if ru else "Show aura on character"
	tog.button_pressed = GameState.effect_enabled
	tog.toggled.connect(func(v: bool):
		GameState.effect_enabled = v
		GameState.appearance_changed.emit()
		_update_preview()
	)
	_body.add_child(tog)

	for eff in SkinCatalog.VIP_EFFECTS:
		var eid: String = str(eff["id"])
		var col: Color = eff["color"]
		var active: bool = GameState.selected_effect == eid
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#15202b"), col.darkened(0.15), 6))
		_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nm := Label.new()
		nm.text = str(eff["name_" + GameState.lang]) + (" (VIP)" if bool(eff.get("vip", false)) else "")
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", col)
		info.add_child(nm)
		var ds := Label.new()
		ds.text = str(eff["desc_" + GameState.lang])
		ds.add_theme_font_size_override("font_size", 9)
		info.add_child(ds)
		var prev_b := _btn("Тест" if ru else "Test", Vector2(46, 26), Color("#263f54"))
		prev_b.pressed.connect(func():
			_preview_effect = eid
			_update_preview()
			SoundManager.play_ui_click()
		)
		row.add_child(prev_b)
		var eq_b := _btn("✓" if active else ("Выбр." if ru else "Use"), Vector2(54, 26), Color("#1d5942") if active else Color("#244b61"))
		eq_b.pressed.connect(func():
			GameState.selected_effect = eid
			_preview_effect = eid
			GameState.effect_enabled = (eid != "none")
			GameState.appearance_changed.emit()
			SoundManager.play_ui_click()
			_rebuild()
		)
		row.add_child(eq_b)

func _fill_items() -> void:
	var ru: bool = GameState.lang == "ru"
	var h1 := Label.new()
	h1.text = "Купить за монеты:" if ru else "Buy with coins:"
	h1.add_theme_color_override("font_color", Color("#9eeeff"))
	_body.add_child(h1)

	for it in VillageCatalog.SHOP_ITEMS:
		var iid: String = str(it["id"])
		var qty: int = int(it["qty"])
		var price: int = int(it["price"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_body.add_child(row)
		var ic := TextureRect.new()
		ic.texture = SpriteFactory.get_item_tex(iid)
		ic.custom_minimum_size = Vector2(22, 22)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "%s x%d" % [GameData.get_item_name(iid, GameState.lang), qty]
		row.add_child(lbl)
		var bb := _btn("%d 🪙" % price, Vector2(68, 26), Color("#59461e"))
		bb.pressed.connect(func():
			EconomyManager.buy_shop_item(iid, qty, price)
			_update_coins_label()
		)
		row.add_child(bb)

	var h2 := Label.new()
	h2.text = "Продать ресурсы из сумки:" if ru else "Sell resources from bag:"
	h2.add_theme_color_override("font_color", Color("#ffe082"))
	_body.add_child(h2)
	for iid in VillageCatalog.SELL_PRICES.keys():
		var cnt: int = GameState.get_item_count(str(iid))
		if cnt <= 0:
			continue
		var unit_p: int = int(VillageCatalog.SELL_PRICES[iid])
		var row := HBoxContainer.new()
		_body.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.text = "%s (x%d) — +%d 🪙" % [GameData.get_item_name(str(iid), GameState.lang), cnt, unit_p]
		row.add_child(lbl)
		var sb := _btn("Прод." if ru else "Sell", Vector2(58, 24), Color("#235e4a"))
		sb.pressed.connect(func():
			EconomyManager.sell_item(str(iid), 1)
			_rebuild()
		)
		row.add_child(sb)

func _fill_offers() -> void:
	var ru: bool = GameState.lang == "ru"
	for o in VillageCatalog.SPECIAL_OFFERS:
		var oid: String = str(o["id"])
		var bought: bool = GameState.special_offers_bought.has(oid)
		var price: int = int(o.get("price", 100))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#1e232e"), Color("#ffd447"), 8))
		_body.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var nm := Label.new()
		nm.text = str(o["name_" + GameState.lang]) + (" ✓" if bought else "")
		nm.add_theme_font_size_override("font_size", 12)
		nm.add_theme_color_override("font_color", Color("#ffd447"))
		vb.add_child(nm)
		var ds := Label.new()
		ds.text = str(o["desc_" + GameState.lang])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 10)
		vb.add_child(ds)
		var bb := _btn("Куплено" if (bought and ru) else ("Bought" if bought else "%d 🪙" % price), Vector2(0, 30), Color("#283038") if bought else Color("#6e521e"))
		bb.disabled = bought
		bb.pressed.connect(func():
			if EconomyManager.buy_special_offer(oid):
				_rebuild()
		)
		vb.add_child(bb)

func _style(bg: Color, border: Color, rad: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(rad)
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

func _btn(txt: String, min_sz: Vector2, bg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_stylebox_override("normal", _style(bg, Color("#4e6a7d"), 6))
	b.add_theme_stylebox_override("pressed", _style(bg.lightened(0.2), Color("#7ce8ff"), 6))
	return b
