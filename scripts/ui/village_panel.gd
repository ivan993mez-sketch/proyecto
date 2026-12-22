class_name VillagePanel
extends VBoxContainer

# Full mobile 9:16 Village Management & NPC Hub:
# - Overview (stats, food, materials, daily income/upkeep, happiness, defense, events)
# - Buildings (placed village buildings with Level 1 -> 2 -> 3 upgrades!)
# - Villagers (invite residents, assign/cycle workplace!)
# - NPCs & Quests (12 distinct NPCs with trades, quests & relations!)

var world: Node = null
var _tab: String = "overview"
var _body: VBoxContainer

func setup(p_world: Node, initial_tab: String = "overview") -> void:
	world = p_world
	_tab = initial_tab

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 5)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	add_child(tabs)
	var ru: bool = GameState.lang == "ru"
	for p in [
		["overview", "Обзор" if ru else "Info"],
		["buildings", "Здания" if ru else "Build"],
		["villagers", "Жители" if ru else "Folk"],
		["npcs", "NPC" if ru else "NPCs"],
	]:
		var key: String = str(p[0])
		var b := _btn(str(p[1]), Vector2(0, 26), Color("#2a4a5e") if _tab == key else Color("#182530"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): SoundManager.play_ui_click(); _tab = key; _rebuild())
		tabs.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 320)
	add_child(scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 5)
	scroll.add_child(_body)
	_rebuild()

func _rebuild() -> void:
	for c in _body.get_children(): c.queue_free()
	match _tab:
		"overview": _fill_overview()
		"buildings": _fill_buildings()
		"villagers": _fill_villagers()
		"npcs": _fill_npcs()

func _fill_overview() -> void:
	var ru: bool = GameState.lang == "ru"
	var s: Dictionary = EconomyManager.calc_village_summary()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style(Color("#15222c"), Color("#58968a"), 8))
	_body.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var title := Label.new()
	title.text = ("Деревня «%s» (Ур. %d)" if ru else "Village '%s' (Lv.%d)") % [GameState.village_name, int(s["level"])]
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("#9eeeff"))
	vb.add_child(title)

	var lines: Array[String] = [
		("Жители: %d / %d" if ru else "Residents: %d / %d") % [int(s["population"]), int(s["housing_cap"])],
		("Здания: %d" if ru else "Buildings: %d") % int(s["buildings"]),
		("Еда: %d (+%d / -%d в день)" if ru else "Food: %d (+%d / -%d /day)") % [GameState.village_food, int(s["food_prod"]), int(s["food_need"])],
		("Материалы: %d (+%d в день)" if ru else "Materials: %d (+%d /day)") % [GameState.village_materials, int(s["mat_prod"])],
		("Доход: +%d  |  Расходы: -%d  |  Итог: %d 🪙" if ru else "Income: +%d | Upkeep: -%d | Net: %d 🪙") % [int(s["income"]), int(s["upkeep"]), int(s["net_income"])],
		("Счастье: %d%%  |  Защита: %d" if ru else "Happiness: %d%% | Defense: %d") % [int(s["happiness"]), int(s["defense"])],
	]
	for ln in lines:
		var l := Label.new()
		l.text = ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 11)
		vb.add_child(l)

	if not GameState.active_village_event.is_empty():
		var ev_l := Label.new()
		ev_l.text = ("Событие: %s\n%s" if ru else "Event: %s\n%s") % [
			str(GameState.active_village_event.get("name_" + GameState.lang, "")),
			str(GameState.active_village_event.get("desc_" + GameState.lang, "")),
		]
		ev_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ev_l.add_theme_font_size_override("font_size", 11)
		ev_l.add_theme_color_override("font_color", Color("#ffd95c"))
		_body.add_child(ev_l)

	var inv_b := _btn("Пригласить жителя (45 🪙)" if ru else "Invite Villager (45 🪙)", Vector2(0, 34), Color("#235e4a"))
	inv_b.pressed.connect(func():
		if EconomyManager.invite_villager(false):
			world.refresh_building_visuals()
			_rebuild()
	)
	_body.add_child(inv_b)

	var raid_b := _btn("Защитить деревню (вызвать рейд)" if ru else "Defend Village (Start Raid)", Vector2(0, 32), Color("#592b2f"))
	raid_b.pressed.connect(func():
		world.hud.close_panel()
		world.spawn_village_raid()
	)
	_body.add_child(raid_b)

func _fill_buildings() -> void:
	var ru: bool = GameState.lang == "ru"
	var found: int = 0
	for i in range(GameState.placed_buildings.size()):
		var b: Dictionary = GameState.placed_buildings[i]
		var bid: String = str(b.get("id", ""))
		if not VillageCatalog.is_village_building(bid):
			continue
		found += 1
		var lv: int = int(b.get("level", 1))
		var def: Dictionary = VillageCatalog.get_building_def(bid)
		var workers: int = EconomyManager.get_building_worker_count(i)
		var max_w: int = int(def.get("max_workers", 0))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#15202b"), Color("#4b6c80"), 6))
		_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)
		var ic := TextureRect.new()
		ic.texture = SkinSpriteBuilder.get_building_tex(bid, lv)
		ic.custom_minimum_size = Vector2(36, 36)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nm := Label.new()
		nm.text = "%s (Ур. %d/3)" % [str(def.get("name_" + GameState.lang, bid)), lv]
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", Color("#ffe082"))
		info.add_child(nm)
		var ds := Label.new()
		ds.text = ("Раб.: %d/%d  |  Доход: %d 🪙" if ru else "Work: %d/%d | Inc: %d 🪙") % [workers, max_w, int(round(float(def.get("income", 0)) * VillageCatalog.get_level_mult(lv)))]
		ds.add_theme_font_size_override("font_size", 9)
		info.add_child(ds)
		if lv < 3:
			var up_b := _btn("Улучш." if ru else "Upgr.", Vector2(58, 28), Color("#235e4a"))
			var idx_b: int = i
			up_b.pressed.connect(func():
				if EconomyManager.upgrade_building(idx_b):
					world.refresh_building_visuals()
					_rebuild()
			)
			row.add_child(up_b)
		else:
			var mx := _btn("MAX", Vector2(46, 28), Color("#283038"))
			mx.disabled = true
			row.add_child(mx)

	if found == 0:
		var empty := Label.new()
		empty.text = "Постройте здания деревни через меню «Стройка» (Дом, Ферма, Магазин, Кузница, Таверна и др.)." if ru else "Place village buildings via Build mode (House, Farm, Shop, Smithy, Tavern, etc.)."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 11)
		_body.add_child(empty)

func _fill_villagers() -> void:
	var ru: bool = GameState.lang == "ru"
	var work_blds: Array[int] = []
	for i in range(GameState.placed_buildings.size()):
		var bid: String = str(GameState.placed_buildings[i]["id"])
		if int(VillageCatalog.get_building_def(bid).get("max_workers", 0)) > 0:
			work_blds.append(i)

	for vi in range(GameState.villagers.size()):
		var v: Dictionary = GameState.villagers[vi]
		var nid: String = str(v.get("npc_id", "merchant"))
		var wp_idx: int = int(v.get("workplace_idx", -1))
		var wp_name: String = "Отдыхает" if ru else "Idle"
		if wp_idx >= 0 and wp_idx < GameState.placed_buildings.size():
			var bid: String = str(GameState.placed_buildings[wp_idx]["id"])
			wp_name = str(VillageCatalog.get_building_def(bid).get("name_" + GameState.lang, bid))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#15202b"), Color("#4b6c80"), 6))
		_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)
		var ic := TextureRect.new()
		ic.texture = SkinSpriteBuilder.get_npc_frame(nid, 0)
		ic.custom_minimum_size = Vector2(30, 32)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nm := Label.new()
		nm.text = "%s — %s" % [str(v.get("name_" + GameState.lang, nid)), str(VillageCatalog.get_npc_def(nid).get("title_" + GameState.lang, ""))]
		nm.add_theme_font_size_override("font_size", 11)
		info.add_child(nm)
		var wl := Label.new()
		wl.text = ("Место: %s | Счастье: %d%%" if ru else "Job: %s | Happy: %d%%") % [wp_name, int(v.get("happiness", 80))]
		wl.add_theme_font_size_override("font_size", 9)
		wl.add_theme_color_override("font_color", Color("#9effb8"))
		info.add_child(wl)
		var ab := _btn("Назн." if ru else "Job", Vector2(54, 26), Color("#244b61"))
		var v_index: int = vi
		ab.pressed.connect(func():
			if work_blds.is_empty():
				GameState.toast("Постройте рабочее здание (Ферма/Кузница/Магазин)" if ru else "Build a workplace first", Color("#ff9977"))
				return
			var cur_pos: int = work_blds.find(wp_idx)
			var next_idx: int = -1 if cur_pos >= work_blds.size() - 1 else work_blds[cur_pos + 1]
			GameState.villagers[v_index]["workplace_idx"] = next_idx
			world.refresh_building_visuals()
			SoundManager.play_ui_click()
			_rebuild()
		)
		row.add_child(ab)

func _fill_npcs() -> void:
	var ru: bool = GameState.lang == "ru"
	for n in VillageCatalog.NPCS:
		var nid: String = str(n["id"])
		var rel: int = int(GameState.npc_relations.get(nid, 10))
		var qs: Dictionary = GameState.npc_quests.get(nid, {"state": "avail", "progress": 0})
		var qstate: String = str(qs.get("state", "avail"))
		var q: Dictionary = n.get("quest", {})
		var req_cnt: int = int(q.get("count", 1))
		var cur_prog: int = int(qs.get("progress", 0))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(Color("#15202b"), Color("#4b6c80"), 6))
		_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)
		var ic := TextureRect.new()
		ic.texture = SkinSpriteBuilder.get_npc_frame(nid, 0)
		ic.custom_minimum_size = Vector2(30, 32)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var nm := Label.new()
		nm.text = "%s (%s) ♥%d" % [str(n["name_" + GameState.lang]), str(n["title_" + GameState.lang]), rel]
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", Color("#ffe082"))
		info.add_child(nm)
		var q_lbl := Label.new()
		q_lbl.text = "%s (%d/%d) +%d 🪙" % [str(q.get("desc_" + GameState.lang, "")), cur_prog, req_cnt, int(q.get("reward_coins", 50))]
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_size_override("font_size", 9)
		info.add_child(q_lbl)

		var btns := VBoxContainer.new()
		btns.add_theme_constant_override("separation", 2)
		row.add_child(btns)
		var tr_id: String = str(n.get("trade_buy", "clean_water"))
		var tr_p: int = int(n.get("trade_price", 20))
		var tb := _btn("Куп. %d🪙" % tr_p, Vector2(68, 22), Color("#59461e"))
		tb.add_theme_font_size_override("font_size", 9)
		tb.pressed.connect(func():
			if EconomyManager.buy_shop_item(tr_id, 1, tr_p):
				GameState.npc_relations[nid] = mini(100, int(GameState.npc_relations.get(nid, 10)) + 4)
				_rebuild()
		)
		btns.add_child(tb)

		if qstate == "avail":
			var qb := _btn("Взять" if ru else "Accept", Vector2(68, 22), Color("#244b61"))
			qb.pressed.connect(func():
				GameState.npc_quests[nid] = {"state": "active", "progress": 0}
				SoundManager.play_ui_click()
				_rebuild()
			)
			btns.add_child(qb)
		elif qstate == "active":
			var ready: bool = _can_claim_npc_quest(q, cur_prog)
			var cb := _btn(("Сдать" if ru else "Claim") if ready else ("Идёт" if ru else "Active"), Vector2(68, 22), Color("#236647") if ready else Color("#283038"))
			cb.disabled = not ready
			cb.pressed.connect(func():
				if str(q.get("goal", "")) == "gather":
					GameState.remove_item(str(q.get("target", "")), req_cnt)
				GameState.npc_quests[nid] = {"state": "done", "progress": req_cnt}
				GameState.npc_relations[nid] = mini(100, int(GameState.npc_relations.get(nid, 10)) + 15)
				EconomyManager.add_coins(int(q.get("reward_coins", 60)), str(n["name_" + GameState.lang]))
				GameState.add_xp(40)
				SoundManager.play_sfx("quest_done")
				_rebuild()
			)
			btns.add_child(cb)
		else:
			var dn := _btn("✓", Vector2(68, 22), Color("#1d4032"))
			dn.disabled = true
			btns.add_child(dn)

func _can_claim_npc_quest(q: Dictionary, cur_prog: int) -> bool:
	var req_cnt: int = int(q.get("count", 1))
	if str(q.get("goal", "")) == "gather":
		return GameState.get_item_count(str(q.get("target", ""))) >= req_cnt
	return cur_prog >= req_cnt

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
