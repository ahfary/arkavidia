# PhoneMenu autoload: global [I] Phone & Bag overlay for inspecting Bonds, Stress, Inventory consumables, and Messages.
extends CanvasLayer

signal phone_opened()
signal phone_closed()

const BLOCKED_SCENES: Array[String] = [
	"res://ui/menus/main_menu.tscn",
	"res://ui/menus/credits_screen.tscn",
]

var _is_open: bool = false
var _active_tab: String = "bonds"
var _prev_menu_active: bool = false

var _root: Control = null
var _card: PanelContainer = null
var _title_label: Label = null
var _status_label: Label = null
var _tab_buttons: Dictionary = {}
var _content_box: VBoxContainer = null

func _ready() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.hide()

	if GameState != null:
		if not GameState.money_changed.is_connected(_on_state_updated_3):
			GameState.money_changed.connect(_on_state_updated_3)
		if not GameState.inventory_changed.is_connected(_on_inventory_updated):
			GameState.inventory_changed.connect(_on_inventory_updated)
		if not GameState.economy_stat_changed.is_connected(_on_economy_updated):
			GameState.economy_stat_changed.connect(_on_economy_updated)
		if not GameState.buff_changed.is_connected(_on_buff_updated):
			GameState.buff_changed.connect(_on_buff_updated)
		if not GameState.room_upgrade_purchased.is_connected(_on_upgrade_updated):
			GameState.room_upgrade_purchased.connect(_on_upgrade_updated)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _is_open:
		if event.is_action_pressed("pause") or event.is_action_pressed("open_phone"):
			get_viewport().set_input_as_handled()
			close_phone()
		return
	if event.is_action_pressed("open_phone") and can_open_phone():
		get_viewport().set_input_as_handled()
		open_phone()

func can_open_phone() -> bool:
	if _is_open:
		return false
	var pause_node: Node = get_node_or_null("/root/PauseMenu")
	if pause_node != null and bool(pause_node.call("is_open")):
		return false
	var dev_node: Node = get_node_or_null("/root/DevTools")
	if dev_node != null and bool(dev_node.call("is_menu_open")):
		return false
	if DialogueManager != null and DialogueManager.is_dialogue_open():
		return false
	if GameState != null and (GameState.minigame_active or GameState.menu_active):
		return false
	if Director != null and bool(Director.busy):
		return false
	var tree: SceneTree = get_tree()
	if tree == null or tree.current_scene == null:
		return false
	var scene_path: String = tree.current_scene.scene_file_path
	if scene_path.is_empty() or BLOCKED_SCENES.has(scene_path) or scene_path.begins_with("res://tests/"):
		return false
	return true

func is_open() -> bool:
	return _is_open

func get_active_tab() -> String:
	return _active_tab

func open_phone(tab_id: String = "bonds") -> void:
	if _is_open:
		switch_tab(tab_id)
		return
	_is_open = true
	_prev_menu_active = GameState.menu_active if GameState != null else false
	if GameState != null:
		GameState.menu_active = true
	if _title_label != null and GameState != null:
		_title_label.text = GameState.translate_key("UI_PHONE_TITLE", "Ponsel & Tas Raka")
	_set_status("")
	if AudioManager != null:
		AudioManager.play_sfx_id("ui_click", -6.0, 0.05)
	_active_tab = ""
	switch_tab(tab_id)
	_root.show()
	if QuestManager != null:
		QuestManager.notify_control_used("ctrl_phone")
	phone_opened.emit()

func close_phone() -> void:
	if not _is_open:
		return
	_is_open = false
	_root.hide()
	if AudioManager != null:
		AudioManager.play_sfx_id("ui_click", -6.0, 0.05)
	if GameState != null:
		GameState.menu_active = _prev_menu_active
	phone_closed.emit()

func switch_tab(tab_id: String) -> void:
	if tab_id != "bonds" and tab_id != "bag" and tab_id != "messages":
		tab_id = "bonds"
	var changed: bool = not _active_tab.is_empty() and _active_tab != tab_id
	_active_tab = tab_id
	if _is_open and changed and AudioManager != null:
		AudioManager.play_sfx_id("ui_click", -6.0, 0.05)
	_refresh_tab_styles()
	_refresh_content()

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.05, 0.04, 0.09, 0.56)
	_root.add_child(dimmer)

	_card = PanelContainer.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.offset_left = -220.0
	_card.offset_top = -126.0
	_card.offset_right = 220.0
	_card.offset_bottom = 126.0
	_card.add_theme_stylebox_override("panel", MenuStyles.make_parchment_panel_style())
	_root.add_child(_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_card.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "Ponsel & Tas Raka"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_override("font", MenuStyles.FONT_BOLD)
	_title_label.add_theme_font_size_override("font_size", 9)
	_title_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	header.add_child(_title_label)

	var close_btn: Button = Button.new()
	close_btn.text = "[I/Esc] Tutup"
	MenuStyles.style_menu_button(close_btn, 7)
	close_btn.pressed.connect(close_phone)
	header.add_child(close_btn)

	var tabs_row: HBoxContainer = HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 5)
	vbox.add_child(tabs_row)

	for pair: Array in [
		["bonds", "Relasi & Profil"],
		["bag", "Tas & Item"],
		["messages", "Pesan & Info"],
	]:
		var tid: String = String(pair[0])
		var tbtn: Button = Button.new()
		tbtn.text = String(pair[1])
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		MenuStyles.style_menu_button(tbtn, 7)
		tbtn.pressed.connect(switch_tab.bind(tid))
		tabs_row.add_child(tbtn)
		_tab_buttons[tid] = tbtn

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_content_box)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_override("font", MenuStyles.FONT_REG)
	_status_label.add_theme_font_size_override("font_size", 7)
	_status_label.add_theme_color_override("font_color", MenuStyles.INK_ACCENT)
	vbox.add_child(_status_label)

func _refresh_tab_styles() -> void:
	var active_sb: StyleBoxTexture = MenuStyles.make_button_style(MenuStyles.BTN_ACTIVE_TEX)
	var normal_sb: StyleBoxTexture = MenuStyles.make_button_style(MenuStyles.BTN_NORMAL_TEX)
	for tid: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid] as Button
		if btn != null:
			btn.add_theme_stylebox_override("normal", active_sb if tid == _active_tab else normal_sb)

func _refresh_content() -> void:
	if _content_box == null or GameState == null:
		return
	for ch: Node in _content_box.get_children():
		_content_box.remove_child(ch)
		ch.queue_free()

	if _active_tab == "bonds":
		_build_bonds_tab()
	elif _active_tab == "bag":
		_build_bag_tab()
	else:
		_build_messages_tab()

func _build_bonds_tab() -> void:
	var outfit_txt: String = "Formal" if GameState.get_outfit() == "formal" else "Santai"
	var free_roam: bool = bool(GameState.get_flag("beta_free_roam", false))
	var tod: String = GameState.free_roam_time_of_day
	var tod_txt: String = " | Hari %d (%s)" % [GameState.day_number, "Pagi" if tod == "morning" else ("Malam" if tod == "evening" else "Sore")] if free_roam else ""
	_add_info_line(
		"Dompet: %s | Energi: %d/%d | Stres: %d%s" % [
			GameState.format_rupiah(GameState.get_money()),
			GameState.get_energy(),
			GameState.get_max_energy(),
			GameState.work_stress,
			tod_txt,
		],
		true,
		MenuStyles.INK_DARK
	)
	_add_info_line(
		"Baju: %s | Rewind: %d vs Terima: %d | Favor Selesai: %d/4" % [
			outfit_txt,
			GameState.manual_rewinds,
			GameState.accepted_mistakes,
			GameState.get_completed_favors_count(),
		],
		false,
		MenuStyles.INK_MUTED
	)

	var buffs: Array[String] = []
	if GameState.has_buff("kopi_instan"):
		buffs.append("Kopi (-35% CD, +Waktu)")
	if GameState.has_buff("fokus_tajam"):
		buffs.append("Fokus Tajam (+35% Zona & Perisai)")
	if GameState.has_buff("percaya_diri"):
		buffs.append("Percaya Diri (+1 Bond & Perisai)")
	if GameState.has_buff("bangun_segar"):
		buffs.append("Bangun Segar (+15% Fokus)")
	if GameState.has_buff("tahan_banting"):
		buffs.append("Tahan Banting (-50% Energi)")
	if not buffs.is_empty():
		_add_info_line("Buff Aktif: " + ", ".join(buffs), false, Color(0.14, 0.48, 0.22, 1.0))

	_content_box.add_child(HSeparator.new())

	_add_bond_card(
		"Laura [Favor: %s]" % _favor_status_text("laura"),
		GameState.laura_bond,
		GameState.get_bond_title("laura"),
		"Di Taman | Lv2: QTE Kafe santai | Favor: Beri makan Kucing + Kopi Instan"
	)
	_add_bond_card(
		"Tim Kantor [Favor Dimas: %s | Rina: %s]" % [_favor_status_text("dimas"), _favor_status_text("rina")],
		GameState.coworker_bond,
		GameState.get_bond_title("coworker"),
		"Dimas di Jalan, Rina di Taman | Favor: Lembur/Traktir (+30% Gaji) & Set Sketsa (-1 Stres)"
	)
	_add_bond_card(
		"Ibu Kos [Favor: %s]" % _favor_status_text("ibu_kos"),
		GameState.ibu_kos_bond,
		GameState.get_bond_title("ibu_kos"),
		"Depan Kos | Lv2+: Diskon sewa kos Rp 80k | Favor: Rapikan kamar / Lunasi sewa"
	)

func _favor_status_text(npc_id: String) -> String:
	var st: int = GameState.get_favor_stage(npc_id)
	if st >= 2:
		return "Selesai"
	if st == 1:
		return "Aktif"
	return "Belum"

func _add_bond_card(npc_name: String, bond_val: int, tier_title: String, perk_desc: String) -> void:
	_add_info_line("%s — Bond %d (%s)" % [npc_name, bond_val, tier_title], true, MenuStyles.INK_ACCENT)
	_add_info_line(perk_desc, false, MenuStyles.INK_MUTED)

func _build_bag_tab() -> void:
	var all_items: Dictionary = GameState.get_all_items()
	if all_items.is_empty():
		_add_info_line("Tas masih kosong. Kunjungi Minimarket di Jalan untuk belanja perlengkapan!", false, MenuStyles.INK_MUTED)
		return

	for item_id_var: Variant in all_items.keys():
		var iid: String = String(item_id_var)
		var count: int = int(all_items[item_id_var])
		if count <= 0:
			continue
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_content_box.add_child(row)

		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var name_lbl: Label = Label.new()
		name_lbl.text = "%s x%d" % [GameState.get_item_display_name(iid), count]
		name_lbl.add_theme_font_override("font", MenuStyles.FONT_BOLD)
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_color_override("font_color", MenuStyles.INK_DARK)
		col.add_child(name_lbl)

		var hint: String = _get_item_usage_hint(iid)
		if not hint.is_empty():
			var hint_lbl: Label = Label.new()
			hint_lbl.text = hint
			hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint_lbl.add_theme_font_override("font", MenuStyles.FONT_REG)
			hint_lbl.add_theme_font_size_override("font_size", 7)
			hint_lbl.add_theme_color_override("font_color", MenuStyles.INK_MUTED)
			col.add_child(hint_lbl)

		if iid == "kopi_instan":
			var drink_btn: Button = Button.new()
			drink_btn.name = "PhoneDrinkCoffeeBtn"
			drink_btn.text = "Minum"
			drink_btn.disabled = GameState.has_buff("kopi_instan")
			MenuStyles.style_menu_button(drink_btn, 7)
			drink_btn.pressed.connect(_on_drink_coffee_pressed)
			row.add_child(drink_btn)
		elif iid == "roti_hangat":
			var roti_btn: Button = Button.new()
			roti_btn.name = "PhoneEatRotiBtn"
			roti_btn.text = "Makan"
			MenuStyles.style_menu_button(roti_btn, 7)
			roti_btn.pressed.connect(_on_eat_roti_pressed)
			row.add_child(roti_btn)
		elif iid == "energi_mint":
			var mint_btn: Button = Button.new()
			mint_btn.name = "PhoneUseMintBtn"
			mint_btn.text = "Pakai"
			mint_btn.disabled = GameState.has_buff("fokus_tajam")
			MenuStyles.style_menu_button(mint_btn, 7)
			mint_btn.pressed.connect(_on_use_mint_pressed)
			row.add_child(mint_btn)
		elif iid == "perban_tangan":
			var perban_btn: Button = Button.new()
			perban_btn.name = "PhoneUsePerbanBtn"
			perban_btn.text = "Pakai"
			perban_btn.disabled = GameState.has_buff("tahan_banting")
			MenuStyles.style_menu_button(perban_btn, 7)
			perban_btn.pressed.connect(_on_use_perban_pressed)
			row.add_child(perban_btn)

func _build_messages_tab() -> void:
	var msgs: Array[Array] = []
	if GameState.get_favor_stage("laura") == 1:
		msgs.append(["Laura (Favor Aktif)", "Jangan lupa beri makan Kucing Taman dengan Biskuit Ikan dan bagikan Kopi Instan di bangku taman ya!"])
	elif bool(GameState.get_flag("s4_gave_laura_gift", false)):
		msgs.append(["Laura", "Gantungan kupu-kupu darimu masih kupasang di tas lho. Makasih ya, Raka!"])
	elif GameState.has_item("hadiah_laura", 1):
		msgs.append(["Catatan Raka", "Aku sudah bawa Gantungan Kupu-Kupu di tas — nanti kuberikan saat kencan di Kopi & Chill!"])
	else:
		msgs.append(["Laura", "Sore ini cuacanya adem. Kalau jalan ke Taman, sapa aku di bangku dekat pohon ya."])

	if GameState.get_favor_stage("ibu_kos") == 1:
		msgs.append(["Ibu Kos (Favor Aktif)", "Rapikan barang berserakan di kamar kos atau lunasi catatan sewa, nanti Ibu kasih bonus spesial!"])
	elif GameState.ibu_kos_bond >= 2 and not bool(GameState.get_flag("ibu_kos_paid_early", false)):
		msgs.append(["Ibu Kos", "Karena kita udah akrab, sewa kosmu Ibu kasih diskon jadi Rp 80.000 aja di Catatan Kos!"])
	else:
		msgs.append(["Ibu Kos", "Nak Raka, Ibu lagi santai di depan kos. Di kamarmu juga ada Papan Cerita buat lanjut bab kapan pun!"])

	if GameState.get_favor_stage("dimas") == 1:
		msgs.append(["Dimas (Favor Aktif)", "Coba ambil 1 Shift Lembur di Pintu Kantor atau bawakan aku Kopi Traktiran (+30% Gaji Kantor permanen)!"])
	elif GameState.get_favor_stage("rina") == 1:
		msgs.append(["Rina (Favor Aktif)", "Kalau mampir ke Minimarket, tolong belikan Set Spidol & Sketsa lalu temui aku di Taman ya!"])
	elif GameState.coworker_bond >= 2:
		msgs.append(["Dimas & Rina", "Tim solid! Nanti di kantor kami bakal bantu cover laporan & kasih rekomendasi ke Bos."])
	else:
		msgs.append(["Dimas", "Aku lagi nongkrong dekat Kafe Kopi & Chill, Rina lagi gambar di Taman. Cek Pintu Kantor buat 3 jenis Lembur!"])

	for pair: Array in msgs:
		_add_info_line("Dari: %s" % String(pair[0]), true, MenuStyles.INK_ACCENT)
		_add_info_line(String(pair[1]), false, MenuStyles.INK_DARK)
		_content_box.add_child(HSeparator.new())

func _add_info_line(txt: String, bold: bool, col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", MenuStyles.FONT_BOLD if bold else MenuStyles.FONT_REG)
	lbl.add_theme_font_size_override("font_size", 8 if bold else 7)
	lbl.add_theme_color_override("font_color", col)
	_content_box.add_child(lbl)

func _get_item_usage_hint(iid: String) -> String:
	match iid:
		"kopi_instan":
			return "Minum untuk +35 Energi, -35% cooldown & minigame lebih santai."
		"roti_hangat":
			return "Makan untuk +45 Energi & -2 Stres, atau berikan ke Ibu Kos (+1 Bond)."
		"energi_mint":
			return "Kunyah untuk Buff Fokus Tajam (+35% zona/waktu minigame & +1 perisai salah)."
		"koin_pancing":
			return "Tekan [C] di Gang Stage 2 untuk mengalihkan preman."
		"perban_tangan":
			return "+1 HP di Gang Stage 2, atau pakai di sini untuk Buff Tahan Banting (-50% Energi kerja)."
		"kopi_traktiran":
			return "Berikan ke Dimas di Jalan atau tim di Stage 3/5 (+2 Bond & bonus gaji kantor)."
		"buku_sketsa":
			return "Favor Rina di Taman (+2 Bond, +Rp 35k & bebas stres saat lembur)."
		"payung_lipat":
			return "Jaga penampilan di Stage 4 tanpa rewind + bonus +20% shift sore/malam."
		"hadiah_laura":
			return "Berikan ke Laura saat kencan di kafe Kopi & Chill (+2 Bond)."
		"snack_kucing":
			return "Berikan ke Kucing Taman (-2 Stres, +1 Bond Laura & bonus Rp 20k/hari)."
		_:
			return ""

func _on_drink_coffee_pressed() -> void:
	if GameState != null and GameState.use_kopi_instan():
		_set_status("Kopi Instan diminum! +35 Energi, CD -35% & fokus santai.")
		_refresh_content()

func _on_eat_roti_pressed() -> void:
	if GameState != null and GameState.use_roti_hangat():
		_set_status("Roti & Susu hangat dinikmati! +45 Energi & Stres -2.")
		_refresh_content()

func _on_use_mint_pressed() -> void:
	if GameState != null and GameState.use_energi_mint():
		_set_status("Fokus Tajam aktif! Minigame +35% zona/waktu & 1 perisai salah.")
		_refresh_content()

func _on_use_perban_pressed() -> void:
	if GameState != null and GameState.use_perban_buff():
		_set_status("Tahan Banting aktif! Biaya Energi lembur/shift turun 50%.")
		_refresh_content()

func _set_status(txt: String) -> void:
	if _status_label != null:
		_status_label.text = txt

func _on_state_updated_3(_a: Variant, _b: Variant) -> void:
	if _is_open:
		_refresh_content()

func _on_inventory_updated(_item_id: String, _count: int) -> void:
	if _is_open:
		_refresh_content()

func _on_economy_updated(_stat: String, _val: int) -> void:
	if _is_open:
		_refresh_content()

func _on_buff_updated(_buff_id: String, _active: bool) -> void:
	if _is_open:
		_refresh_content()

func _on_upgrade_updated(_upgrade_id: String) -> void:
	if _is_open:
		_refresh_content()
