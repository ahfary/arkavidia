# MinimarketOverlay: pixel-art Shop, Kos Upgrades, and "Kasir Shift Malam" part-time cashier minigame.
class_name MinimarketOverlay
extends CanvasLayer

signal closed()
signal story_dinner_selected()
signal cashier_shift_finished(earned: int, customers_served: int)

const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const BG_MINIMARKET: Texture2D = preload("res://assets/backgrounds/bg_stage2_minimarket.png")
const SHOP_CATALOG_RES = preload("res://core/economy/shop_catalog.gd")

const DENOMINATIONS: Array[int] = [1000, 2000, 5000, 10000, 20000, 50000]
const BASKET_LABELS: Array[String] = [
	"Mi Instan + Teh Botol",
	"Roti Sobek + Kopi Kaleng",
	"Air Mineral + Keripik",
	"Susu Kotak + Biskuit",
	"Onigiri + Es Kopi",
	"Sabun + Tisu + Permen",
]
const DINNER_COST: int = 15000
const SHIFT_DURATION: float = 40.0
const SHIFT_TARGET_CUSTOMERS: int = 6

var _is_open: bool = false
var _story_dinner_mode: bool = false
var _required_item_override: Dictionary = {}
var _active_tab: String = "shop"
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _cashier_active: bool = false
var _cashier_time: float = SHIFT_DURATION
var _cashier_served: int = 0
var _cashier_combo: int = 0
var _cashier_earned: int = 0
var _order_basket: String = ""
var _order_total: int = 0
var _order_paid: int = 0
var _entered_change: int = 0

var _dim_bg: ColorRect = null
var _panel: PanelContainer = null
var _wallet_label: Label = null
var _status_label: Label = null
var _tab_buttons: Dictionary = {}
var _shop_container: VBoxContainer = null
var _upgrades_container: VBoxContainer = null
var _cashier_panel: VBoxContainer = null

var _cashier_stats_label: Label = null
var _cashier_order_label: Label = null
var _cashier_change_label: Label = null
var _cashier_feedback_label: Label = null
var _cashier_start_btn: Button = null
var _cashier_controls_box: VBoxContainer = null

var _style_card: StyleBoxTexture = null
var _style_btn_n: StyleBoxTexture = null
var _style_btn_a: StyleBoxTexture = null

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_init_styles()
	_build_ui()
	hide()
	if GameState != null:
		if not GameState.money_changed.is_connected(_on_economy_updated):
			GameState.money_changed.connect(_on_economy_updated)
		if not GameState.inventory_changed.is_connected(_on_inventory_updated):
			GameState.inventory_changed.connect(_on_inventory_updated)
		if not GameState.room_upgrade_purchased.is_connected(_on_upgrade_updated):
			GameState.room_upgrade_purchased.connect(_on_upgrade_updated)
		if not GameState.buff_changed.is_connected(_on_buff_updated):
			GameState.buff_changed.connect(_on_buff_updated)

func _exit_tree() -> void:
	if GameState != null:
		if _cashier_active:
			GameState.minigame_active = false
		if _is_open:
			GameState.menu_active = false

func _process(delta: float) -> void:
	if not _is_open or not _cashier_active:
		return
	var time_mult: float = 0.35 if (TimeManager != null and TimeManager.is_slow_mo_active()) else 1.0
	_cashier_time = maxf(0.0, _cashier_time - delta * time_mult)
	_refresh_cashier_labels()
	if _cashier_time <= 0.0:
		_finish_cashier_shift("Waktu habis!")

func _input(event: InputEvent) -> void:
	if not _is_open or not (event is InputEventKey):
		return
	if DialogueManager != null and DialogueManager.is_dialogue_open():
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if key_ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_minimarket()
		return
	if not _cashier_active:
		return
	if event.is_action_pressed("skill_2"):
		if SkillManager != null and SkillManager.can_activate_skill("hyper_focus"):
			SkillManager.activate_skill("hyper_focus")
			_refresh_cashier_labels()
			get_viewport().set_input_as_handled()
			return
	match key_ev.keycode:
		KEY_1:
			add_change_bill(DENOMINATIONS[0])
		KEY_2:
			add_change_bill(DENOMINATIONS[1])
		KEY_3:
			add_change_bill(DENOMINATIONS[2])
		KEY_4:
			add_change_bill(DENOMINATIONS[3])
		KEY_5:
			add_change_bill(DENOMINATIONS[4])
		KEY_6:
			add_change_bill(DENOMINATIONS[5])
		KEY_BACKSPACE:
			clear_change()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			submit_change()
		_:
			return
	get_viewport().set_input_as_handled()

func is_open() -> bool:
	return _is_open

func open_minimarket(options: Dictionary = {}) -> void:
	_story_dinner_mode = bool(options.get("story_dinner_mode", false))
	var req_var: Variant = options.get("required_item", {})
	_required_item_override = (req_var as Dictionary).duplicate(true) if req_var is Dictionary else {}
	var initial_tab: String = String(options.get("initial_tab", "shop"))
	if _story_dinner_mode:
		initial_tab = "shop"
	for opt_tab: String in ["upgrades", "cashier"]:
		var opt_btn: Button = _tab_buttons.get(opt_tab, null) as Button
		if opt_btn != null:
			opt_btn.visible = not _story_dinner_mode
			opt_btn.disabled = _story_dinner_mode
	_is_open = true
	_cashier_active = false
	if GameState != null:
		GameState.minigame_active = false
		GameState.menu_active = true
	_set_status("")
	switch_tab(initial_tab)
	_refresh_header_and_lists()
	show()

func close_minimarket() -> void:
	if not _is_open:
		return
	var was_cashier: bool = _cashier_active
	_cashier_active = false
	_is_open = false
	if was_cashier and TimeManager != null and TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if GameState != null:
		GameState.minigame_active = false
		GameState.menu_active = false
	hide()
	closed.emit()

func switch_tab(tab_id: String) -> void:
	var prev_tab: String = _active_tab
	if _cashier_active and tab_id != "cashier":
		_finish_cashier_shift("Shift dijeda.")
	if _story_dinner_mode and tab_id != "shop":
		tab_id = "shop"
	if tab_id != "shop" and tab_id != "upgrades" and tab_id != "cashier":
		tab_id = "shop"
	_active_tab = tab_id
	if _is_open and prev_tab != _active_tab and AudioManager != null:
		AudioManager.play_sfx_id("ui_click", -6.0, 0.05)
	for k: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[k]
		if btn != null:
			btn.add_theme_stylebox_override("normal", _style_btn_a if k == _active_tab else _style_btn_n)
	if _shop_container != null and _shop_container.get_parent() != null:
		(_shop_container.get_parent() as Control).visible = (_active_tab == "shop")
	if _upgrades_container != null and _upgrades_container.get_parent() != null:
		(_upgrades_container.get_parent() as Control).visible = (_active_tab == "upgrades")
	if _cashier_panel != null:
		_cashier_panel.visible = (_active_tab == "cashier")
	_refresh_header_and_lists()

func start_cashier_shift() -> void:
	if _story_dinner_mode:
		return
	if GameState != null and bool(GameState.get_flag("beta_free_roam", false)):
		if not GameState.spend_energy(15):
			_set_cashier_feedback("Energi kurang (%d/%d)! Istirahat di kos atau minum Kopi/Roti di Tas [I]." % [GameState.get_energy(), GameState.get_max_energy()], Color(0.68, 0.14, 0.14, 1.0))
			return
	_is_open = true
	show()
	_active_tab = "cashier"
	switch_tab("cashier")
	_cashier_active = true
	var t_mult: float = GameState.get_minigame_time_multiplier() if GameState != null else 1.0
	_cashier_time = SHIFT_DURATION * minf(t_mult, 1.35)
	_cashier_served = 0
	_cashier_combo = 0
	_cashier_earned = 0
	if GameState != null:
		GameState.menu_active = false
		GameState.minigame_active = true
	if _cashier_start_btn != null:
		_cashier_start_btn.hide()
	if _cashier_controls_box != null:
		_cashier_controls_box.show()
	_spawn_next_cashier_order()
	_set_cashier_feedback("Hitung kembalian pas! [1-6] tambah, [Space] serahkan.", Color(0.2, 0.25, 0.35, 1.0))

func add_change_bill(amount: int) -> void:
	if not _cashier_active or amount <= 0:
		return
	_entered_change += amount
	if AudioManager != null:
		AudioManager.play_sfx_id("coin_lay", -3.0, 0.06)
	_refresh_cashier_labels()

func clear_change() -> void:
	if not _cashier_active:
		return
	_entered_change = 0
	if AudioManager != null:
		AudioManager.play_sfx_id("card_slide", -5.0, 0.06)
	_refresh_cashier_labels()

func submit_change() -> bool:
	if not _cashier_active:
		return false
	var expected: int = maxi(0, _order_paid - _order_total)
	if _entered_change == expected:
		var mult: float = GameState.get_payout_multiplier("cashier") if GameState != null else 1.0
		var pay: int = int(round(float(7000 + _cashier_combo * 1500) * mult))
		_cashier_combo += 1
		_cashier_served += 1
		_cashier_earned += pay
		if GameState != null:
			GameState.add_money(pay, "kasir_shift")
		if AudioManager != null:
			AudioManager.play_sfx_id("coin_stack", -2.0, 0.05)
		_set_cashier_feedback("Pas! +%s (Combo x%d)" % [_fmt_rp(pay), _cashier_combo], Color(0.1, 0.48, 0.18, 1.0))
		if _cashier_served >= SHIFT_TARGET_CUSTOMERS:
			_finish_cashier_shift("Shift Kasir selesai! Semua pelanggan terlayani.")
		else:
			_spawn_next_cashier_order()
		return true

	_cashier_combo = 0
	_entered_change = 0
	if AudioManager != null:
		AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	_set_cashier_feedback("Kurang pas! Harusnya %s. Coba lagi." % _fmt_rp(expected), Color(0.68, 0.14, 0.14, 1.0))
	_refresh_cashier_labels()
	return false

func get_cashier_state() -> Dictionary:
	return {
		"active": _cashier_active,
		"time": _cashier_time,
		"served": _cashier_served,
		"combo": _cashier_combo,
		"earned": _cashier_earned,
		"order_total": _order_total,
		"order_paid": _order_paid,
		"expected_change": maxi(0, _order_paid - _order_total),
		"entered_change": _entered_change,
	}

func _finish_cashier_shift(reason: String) -> void:
	if not _cashier_active:
		return
	var earned_snap: int = _cashier_earned
	var served_snap: int = _cashier_served
	_cashier_active = false
	if TimeManager != null and TimeManager.is_slow_mo_active():
		TimeManager.deactivate_slow_mo()
	if GameState != null:
		GameState.minigame_active = false
		if _is_open:
			GameState.menu_active = true
		if served_snap > 0:
			GameState.record_part_time_shift()
	if _cashier_start_btn != null:
		_cashier_start_btn.text = "Mulai Shift Kasir Lagi (40 dtk)"
		_cashier_start_btn.show()
	if _cashier_controls_box != null:
		_cashier_controls_box.hide()
	_set_cashier_feedback("%s Total hasil: %s (%d pelanggan)" % [reason, _fmt_rp(earned_snap), served_snap], Color(0.28, 0.22, 0.08, 1.0))
	_refresh_cashier_labels()
	cashier_shift_finished.emit(earned_snap, served_snap)

func _spawn_next_cashier_order() -> void:
	_order_basket = BASKET_LABELS[_rng.randi_range(0, BASKET_LABELS.size() - 1)]
	_order_total = _rng.randi_range(7, 44) * 1000
	var bills: Array[int] = [10000, 20000, 50000, 100000]
	var candidates: Array[int] = []
	for b: int in bills:
		if b > _order_total:
			candidates.append(b)
	_order_paid = candidates[_rng.randi_range(0, candidates.size() - 1)] if not candidates.is_empty() else 100000
	_entered_change = 0
	_refresh_cashier_labels()

func _refresh_cashier_labels() -> void:
	if _cashier_stats_label != null:
		var slow_tag: String = " [FOKUS AKTIF]" if (TimeManager != null and TimeManager.is_slow_mo_active()) else ""
		_cashier_stats_label.text = "Waktu: %.1fs | Pelanggan: %d/%d | Combo: x%d | Hasil: %s%s" % [
			_cashier_time,
			_cashier_served,
			SHIFT_TARGET_CUSTOMERS,
			_cashier_combo,
			_fmt_rp(_cashier_earned),
			slow_tag,
		]
	if _cashier_order_label != null:
		if _cashier_active:
			_cashier_order_label.text = "%s  |  Total: %s  |  Bayar: %s" % [_order_basket, _fmt_rp(_order_total), _fmt_rp(_order_paid)]
		else:
			_cashier_order_label.text = "Layani pembeli & hitung kembalian cepat untuk tambah uang jajan!"
	if _cashier_change_label != null:
		var exp_chg: int = maxi(0, _order_paid - _order_total)
		_cashier_change_label.text = "Kembalian Terpilih: %s   (Tagihan selisih: ? )" % _fmt_rp(_entered_change) if _cashier_active else "Kembalian: Rp 0"
		if not _cashier_active and exp_chg > 0:
			_cashier_change_label.text = "Siap mulai shift kasir?"

func _set_cashier_feedback(txt: String, col: Color) -> void:
	if _cashier_feedback_label != null:
		_cashier_feedback_label.text = txt
		_cashier_feedback_label.add_theme_color_override("font_color", col)

func _init_styles() -> void:
	_style_card = StyleBoxTexture.new()
	_style_card.texture = PANEL_TEX
	_style_card.texture_margin_left = 6
	_style_card.texture_margin_top = 6
	_style_card.texture_margin_right = 6
	_style_card.texture_margin_bottom = 6
	_style_card.content_margin_left = 10
	_style_card.content_margin_top = 8
	_style_card.content_margin_right = 10
	_style_card.content_margin_bottom = 8

	_style_btn_n = StyleBoxTexture.new()
	_style_btn_n.texture = BTN_NORMAL_TEX
	_style_btn_n.texture_margin_left = 8
	_style_btn_n.texture_margin_top = 4
	_style_btn_n.texture_margin_right = 6
	_style_btn_n.texture_margin_bottom = 4
	_style_btn_n.content_margin_left = 8
	_style_btn_n.content_margin_top = 3
	_style_btn_n.content_margin_right = 8
	_style_btn_n.content_margin_bottom = 3

	_style_btn_a = StyleBoxTexture.new()
	_style_btn_a.texture = BTN_ACTIVE_TEX
	_style_btn_a.texture_margin_left = 8
	_style_btn_a.texture_margin_top = 4
	_style_btn_a.texture_margin_right = 6
	_style_btn_a.texture_margin_bottom = 4
	_style_btn_a.content_margin_left = 8
	_style_btn_a.content_margin_top = 3
	_style_btn_a.content_margin_right = 8
	_style_btn_a.content_margin_bottom = 3

func _build_ui() -> void:
	_dim_bg = ColorRect.new()
	_dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_bg.color = Color(0.03, 0.04, 0.08, 0.62)
	add_child(_dim_bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -280
	_panel.offset_top = -142
	_panel.offset_right = 280
	_panel.offset_bottom = 142
	_panel.add_theme_stylebox_override("panel", _style_card)
	add_child(_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 4)
	_panel.add_child(root_vbox)

	# Header banner with cropped storefront preview + wallet & close button.
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header_row)

	var banner_tex: AtlasTexture = AtlasTexture.new()
	banner_tex.atlas = BG_MINIMARKET
	banner_tex.region = Rect2(64, 72, 512, 168)
	var thumb: TextureRect = TextureRect.new()
	thumb.texture = banner_tex
	thumb.custom_minimum_size = Vector2(58, 22)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	header_row.add_child(thumb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Minimarket Malam — Belanja & Part-Time"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", FONT_BOLD)
	title_lbl.add_theme_font_size_override("font_size", 9)
	title_lbl.add_theme_color_override("font_color", Color(0.32, 0.15, 0.06, 1.0))
	header_row.add_child(title_lbl)

	_wallet_label = Label.new()
	_wallet_label.text = "Rp 35.000"
	_wallet_label.add_theme_font_override("font", FONT_BOLD)
	_wallet_label.add_theme_font_size_override("font_size", 9)
	_wallet_label.add_theme_color_override("font_color", Color(0.12, 0.44, 0.16, 1.0))
	header_row.add_child(_wallet_label)

	var close_btn: Button = _make_btn("[ESC] Tutup", false)
	close_btn.pressed.connect(close_minimarket)
	header_row.add_child(close_btn)

	# Tabs row.
	var tabs_row: HBoxContainer = HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(tabs_row)

	for pair: Array in [["shop", "Belanja Item"], ["upgrades", "Upgrade Kos"], ["cashier", "Shift Kasir (+Rp)"]]:
		var tid: String = String(pair[0])
		var tlabel: String = String(pair[1])
		var tbtn: Button = _make_btn(tlabel, false)
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.pressed.connect(switch_tab.bind(tid))
		tabs_row.add_child(tbtn)
		_tab_buttons[tid] = tbtn

	# Shop scroll list.
	var shop_scroll: ScrollContainer = ScrollContainer.new()
	shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(shop_scroll)
	_shop_container = VBoxContainer.new()
	_shop_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_container.add_theme_constant_override("separation", 4)
	shop_scroll.add_child(_shop_container)

	# Upgrades scroll list.
	var upg_scroll: ScrollContainer = ScrollContainer.new()
	upg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_scroll.visible = false
	root_vbox.add_child(upg_scroll)
	_upgrades_container = VBoxContainer.new()
	_upgrades_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrades_container.add_theme_constant_override("separation", 4)
	upg_scroll.add_child(_upgrades_container)

	# Cashier panel.
	_cashier_panel = VBoxContainer.new()
	_cashier_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cashier_panel.add_theme_constant_override("separation", 5)
	_cashier_panel.visible = false
	root_vbox.add_child(_cashier_panel)

	_cashier_stats_label = _make_label("", Color(0.22, 0.18, 0.12, 1.0), true)
	_cashier_panel.add_child(_cashier_stats_label)

	_cashier_order_label = _make_label("", Color(0.14, 0.2, 0.38, 1.0), true)
	_cashier_panel.add_child(_cashier_order_label)

	_cashier_change_label = _make_label("", Color(0.1, 0.36, 0.14, 1.0), false)
	_cashier_panel.add_child(_cashier_change_label)

	_cashier_start_btn = _make_btn("Mulai Shift Kasir Malam (40 dtk)", true)
	_cashier_start_btn.pressed.connect(start_cashier_shift)
	_cashier_panel.add_child(_cashier_start_btn)

	_cashier_controls_box = VBoxContainer.new()
	_cashier_controls_box.visible = false
	_cashier_controls_box.add_theme_constant_override("separation", 4)
	_cashier_panel.add_child(_cashier_controls_box)

	var bills_row: HBoxContainer = HBoxContainer.new()
	bills_row.add_theme_constant_override("separation", 4)
	_cashier_controls_box.add_child(bills_row)
	for i: int in range(DENOMINATIONS.size()):
		var amt: int = DENOMINATIONS[i]
		@warning_ignore("integer_division")
		var b_txt: String = "[%d] +%dk" % [i + 1, amt / 1000]
		var bill_btn: Button = _make_btn(b_txt, false)
		bill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bill_btn.pressed.connect(add_change_bill.bind(amt))
		bills_row.add_child(bill_btn)

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_cashier_controls_box.add_child(act_row)
	var rst_btn: Button = _make_btn("[Bksp] Reset", false)
	rst_btn.pressed.connect(clear_change)
	act_row.add_child(rst_btn)
	var sub_btn: Button = _make_btn("[Space] Serahkan Kembalian", true)
	sub_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_btn.pressed.connect(submit_change)
	act_row.add_child(sub_btn)

	_cashier_feedback_label = _make_label("", Color(0.24, 0.2, 0.12, 1.0), false)
	_cashier_panel.add_child(_cashier_feedback_label)

	_status_label = _make_label("", Color(0.28, 0.2, 0.1, 1.0), false)
	root_vbox.add_child(_status_label)

func _get_effective_required_item() -> Dictionary:
	if not _required_item_override.is_empty():
		return _required_item_override
	if _story_dinner_mode and (GameState == null or not bool(GameState.get_flag("stage1_dinner_bought", false))):
		return SHOP_CATALOG_RES.get_item("makan_malam")
	if GameState != null:
		return GameState.get_required_mission_purchase()
	return {}

func _refresh_header_and_lists() -> void:
	if _wallet_label != null and GameState != null:
		_wallet_label.text = GameState.format_rupiah(GameState.get_money())
	_rebuild_catalog_rows(_shop_container, ["consumable", "story"])
	_rebuild_catalog_rows(_upgrades_container, ["upgrade"])
	_refresh_cashier_labels()

func _rebuild_catalog_rows(box: VBoxContainer, cats: Array[String]) -> void:
	if box == null:
		return
	for ch: Node in box.get_children():
		box.remove_child(ch)
		ch.queue_free()

	var req_item: Dictionary = _get_effective_required_item()
	var req_id: String = String(req_item.get("id", ""))
	var rendered_req: bool = false
	if box == _shop_container and not req_id.is_empty():
		var cat_entry: Dictionary = SHOP_CATALOG_RES.get_item(req_id)
		if not cat_entry.is_empty():
			_append_catalog_row(box, cat_entry, true)
			rendered_req = true

	for cat: String in cats:
		for entry: Dictionary in SHOP_CATALOG_RES.get_items_by_category(cat):
			var iid: String = String(entry.get("id", ""))
			if rendered_req and iid == req_id:
				continue
			_append_catalog_row(box, entry, false)

func _append_catalog_row(box: VBoxContainer, entry: Dictionary, is_mission_highlight: bool) -> void:
	var iid: String = String(entry.get("id", ""))
	var cat: String = String(entry.get("category", "consumable"))
	var iname: String = String(entry.get("name", iid))
	var price: int = int(entry.get("price", 0))
	var desc: String = String(entry.get("desc", ""))
	var owned_upg: bool = (cat == "upgrade" and GameState != null and GameState.has_room_upgrade(iid))
	var owned_story: bool = (cat == "story" and GameState != null and GameState.has_item(iid, 1))
	var count: int = GameState.get_item_count(iid) if GameState != null else 0

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	if is_mission_highlight:
		var hl_panel: PanelContainer = PanelContainer.new()
		hl_panel.name = "MissionHighlightRow"
		hl_panel.set_meta("mission_item_id", iid)
		var hl_sb: StyleBoxFlat = StyleBoxFlat.new()
		hl_sb.bg_color = Color(1.0, 0.92, 0.56, 1.0)
		hl_sb.border_color = Color(0.84, 0.52, 0.06, 1.0)
		hl_sb.set_border_width_all(2)
		hl_sb.set_corner_radius_all(3)
		hl_sb.content_margin_left = 6
		hl_sb.content_margin_right = 6
		hl_sb.content_margin_top = 4
		hl_sb.content_margin_bottom = 4
		hl_panel.add_theme_stylebox_override("panel", hl_sb)
		hl_panel.add_child(row)
		box.add_child(hl_panel)
	else:
		box.add_child(row)

	var info_col: VBoxContainer = VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 1)
	row.add_child(info_col)

	var prefix: String = "[MISI] " if is_mission_highlight else ""
	var qty_tag: String = " [Terpasang]" if owned_upg else (" [Dimiliki]" if owned_story else (" (x%d)" % count if count > 0 else ""))
	var title_col: Color = Color(0.45, 0.22, 0.02, 1.0) if is_mission_highlight else Color(0.24, 0.14, 0.06, 1.0)
	var top_lbl: Label = _make_label("%s%s — %s%s" % [prefix, iname, _fmt_rp(price), qty_tag], title_col, true)
	info_col.add_child(top_lbl)
	var desc_lbl: Label = _make_label(desc, Color(0.32, 0.26, 0.2, 1.0), false)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(desc_lbl)

	if iid == "kopi_instan" and count > 0:
		var use_btn: Button = _make_btn("Minum", false)
		use_btn.disabled = GameState.has_buff("kopi_instan")
		use_btn.pressed.connect(_on_drink_coffee_pressed)
		row.add_child(use_btn)

	var btn_text: String = "Terpasang" if owned_upg else ("Dimiliki" if owned_story else ("Beli Misi" if is_mission_highlight else "Beli"))
	var buy_btn: Button = _make_btn(btn_text, true)
	buy_btn.name = "BuyBtn_%s" % iid
	buy_btn.disabled = owned_upg or owned_story or (GameState != null and not GameState.can_afford(price))
	buy_btn.pressed.connect(_on_buy_pressed.bind(iid))
	row.add_child(buy_btn)

func attempt_buy_item(item_id: String) -> Dictionary:
	if GameState == null:
		return {"ok": false}
	var req_item: Dictionary = _get_effective_required_item()
	var res: Dictionary = GameState.buy_shop_item(item_id, req_item)
	_set_status(String(res.get("reason", "")))
	if bool(res.get("blocked_by_reserve", false)):
		if AudioManager != null:
			AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
		var blk_req: Dictionary = res.get("required_item", req_item) as Dictionary
		var req_name: String = String(blk_req.get("name", "barang misi"))
		var req_price: int = int(blk_req.get("price", 0))
		if DialogueManager != null and not DialogueManager.is_dialogue_open():
			DialogueManager.play_dynamic_line(
				"Raka",
				"mc_worried",
				"Tahan dulu... aku harus simpan uang buat %s (%s). Jangan sampai uangku kurang nanti!" % [req_name, _fmt_rp(req_price)]
			)
		return res
	if AudioManager != null:
		if bool(res.get("ok", false)):
			AudioManager.play_sfx_id("coin_stack", -2.0, 0.05)
		else:
			AudioManager.play_sfx_id("puzzle_error", -2.0, 0.04)
	if bool(res.get("ok", false)) and item_id == "makan_malam":
		close_minimarket()
		story_dinner_selected.emit()
		return res
	_refresh_header_and_lists()
	return res

func _on_buy_pressed(item_id: String) -> void:
	attempt_buy_item(item_id)

func _on_drink_coffee_pressed() -> void:
	if GameState != null and GameState.use_kopi_instan():
		_set_status("Kopi Instan diminum! Cooldown -35% & fokus lebih santai.")
		_refresh_header_and_lists()

func _on_economy_updated(_new_amount: int, _delta: int) -> void:
	if _is_open:
		_refresh_header_and_lists()

func _on_inventory_updated(_item_id: String, _new_count: int) -> void:
	if _is_open:
		_refresh_header_and_lists()

func _on_upgrade_updated(_upgrade_id: String) -> void:
	if _is_open:
		_refresh_header_and_lists()

func _on_buff_updated(_buff_id: String, _active: bool) -> void:
	if _is_open:
		_refresh_header_and_lists()

func _set_status(txt: String) -> void:
	if _status_label != null:
		_status_label.text = txt

func _make_btn(text_val: String, active_style: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = text_val
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_BOLD if active_style else FONT_REG)
	btn.add_theme_font_size_override("font_size", 7)
	btn.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.38, 0.15, 0.04, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.44, 0.4, 1.0))
	btn.add_theme_stylebox_override("normal", _style_btn_a if active_style else _style_btn_n)
	btn.add_theme_stylebox_override("hover", _style_btn_a)
	btn.add_theme_stylebox_override("pressed", _style_btn_a)
	btn.add_theme_stylebox_override("disabled", _style_btn_n)
	return btn

func _make_label(text_val: String, col: Color, bold: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_font_override("font", FONT_BOLD if bold else FONT_REG)
	lbl.add_theme_font_size_override("font_size", 7 if not bold else 8)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _fmt_rp(amount: int) -> String:
	if GameState != null:
		return GameState.format_rupiah(amount)
	return "Rp " + str(amount)
