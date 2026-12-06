# QuestHUD: displays active quest objectives, countdown timer, inventory summary, and completion/fail toast notifications.
class_name QuestHUD
extends CanvasLayer

@onready var quest_panel: PanelContainer = $Root/TopLeftPanel
@onready var quest_list_box: VBoxContainer = $Root/TopLeftPanel/Margin/QuestList
@onready var timer_panel: PanelContainer = $Root/TimerPanel
@onready var timer_label: Label = $Root/TimerPanel/Margin/TimerLabel
@onready var bag_panel: PanelContainer = $Root/TopRightPanel
@onready var money_label: Label = get_node_or_null("Root/TopRightPanel/Margin/VBox/MoneyLabel") as Label
@onready var bag_label: Label = $Root/TopRightPanel/Margin/VBox/BagLabel
@onready var buff_label: Label = get_node_or_null("Root/TopRightPanel/Margin/VBox/BuffLabel") as Label
@onready var skill_label: Label = get_node_or_null("Root/TopRightPanel/Margin/VBox/SkillLabel") as Label
@onready var dash_skill_label: Label = get_node_or_null("Root/TopRightPanel/Margin/VBox/DashSkillLabel") as Label
@onready var restart_hint_label: Label = $Root/TopRightPanel/Margin/VBox/RestartHintLabel
@onready var controls_hint: Label = $Root/ControlsHint
@onready var toast_panel: PanelContainer = $Root/ToastPanel
@onready var toast_label: Label = $Root/ToastPanel/Margin/ToastLabel

var _toast_tween: Tween = null
var _quests_minimized: bool = false

func _ready() -> void:
	toast_panel.hide()
	toast_panel.modulate.a = 0.0
	restart_hint_label.text = GameState.translate_key("UI_RESTART_HINT", "[F5] Ulang")
	_refresh_controls_hint()

	QuestManager.quests_changed.connect(_refresh_quests)
	QuestManager.quest_started.connect(_on_quest_started)
	QuestManager.objective_completed.connect(_on_objective_completed)
	QuestManager.quest_completed.connect(_on_quest_completed)
	QuestManager.quest_failed.connect(_on_quest_failed)
	QuestManager.quest_timer_updated.connect(_on_timer_updated)
	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.money_changed.connect(_on_money_changed)
	GameState.buff_changed.connect(_on_buff_changed)
	GameState.economy_stat_changed.connect(_on_economy_stat_changed)
	GameState.skill_unlocked.connect(_on_skill_unlocked)
	GameState.skill_locked.connect(_on_skill_locked)
	GameState.dev_mode_changed.connect(_on_dev_mode_changed)
	GameState.outfit_changed.connect(_on_outfit_changed)
	DialogueManager.dialogue_started.connect(_on_dialogue_toggled)
	DialogueManager.dialogue_finished.connect(_on_dialogue_toggled)

	_refresh_quests()
	_refresh_money()
	_refresh_inventory()
	_refresh_buffs()
	_refresh_skill_status()

func _process(_delta: float) -> void:
	controls_hint.visible = not DialogueManager.is_dialogue_open()
	_refresh_timer_pause_state()
	_refresh_skill_status()

func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager.is_dialogue_open():
		return
	if event.is_action_pressed("toggle_quest_hud"):
		get_viewport().set_input_as_handled()
		set_quests_minimized(not _quests_minimized)

func is_quests_minimized() -> bool:
	return _quests_minimized

func set_quests_minimized(minimized: bool) -> void:
	if _quests_minimized == minimized:
		return
	_quests_minimized = minimized
	_refresh_quests()

func _refresh_quests() -> void:
	for child: Node in quest_list_box.get_children():
		quest_list_box.remove_child(child)
		child.queue_free()

	var active: Array[QuestProgress] = QuestManager.get_active_quests_list()
	var header_key: String = "UI_QUEST_HEADER_CLOSED" if _quests_minimized else "UI_QUEST_HEADER_OPEN"
	var header_fallback: String = "Misi [Tab] v" if _quests_minimized else "Misi [Tab] ^"
	var header_txt: String = GameState.translate_key(header_key, header_fallback)
	if _quests_minimized and not active.is_empty():
		header_txt = "%s (%d)" % [header_txt, active.size()]
	var header_lbl: Label = _make_label(header_txt, Color(0.82, 0.78, 0.68, 1.0))
	if _quests_minimized:
		header_lbl.custom_minimum_size = Vector2(96.0, 0.0)
	quest_list_box.add_child(header_lbl)

	if _quests_minimized:
		var focused_min: QuestProgress = QuestManager.get_focused_quest()
		_update_timer_display(focused_min)
		quest_panel.reset_size()
		return

	if active.is_empty():
		var empty_lbl: Label = _make_label(
			GameState.translate_key("UI_NO_ACTIVE_QUEST", "Tidak ada misi aktif"),
			Color(0.75, 0.75, 0.78, 1.0)
		)
		quest_list_box.add_child(empty_lbl)
		timer_panel.hide()
		quest_panel.reset_size()
		return

	# Ensure focused quest appears first.
	var focused: QuestProgress = QuestManager.get_focused_quest()
	var ordered: Array[QuestProgress] = []
	if focused != null:
		ordered.append(focused)
	for p: QuestProgress in active:
		if p != focused:
			ordered.append(p)

	for i: int in range(ordered.size()):
		var progress: QuestProgress = ordered[i]
		var quest: QuestData = progress.quest
		var title_txt: String = GameState.translate_key(quest.title_key, quest.id)
		if not quest.stage_tag.is_empty():
			title_txt = "%s • %s" % [quest.stage_tag, title_txt]
		var title_lbl: Label = _make_label(title_txt, Color(1.0, 0.85, 0.42, 1.0))
		quest_list_box.add_child(title_lbl)

		if progress.status == QuestProgress.Status.READY_TO_TURN_IN:
			var turn_in_txt: String = "* " + GameState.translate_key(quest.turn_in_prompt_key, "Bicara untuk selesaikan")
			quest_list_box.add_child(_make_label(turn_in_txt, Color(0.55, 0.96, 0.62, 1.0)))
		else:
			var visible_objs: Array[QuestObjective] = progress.get_visible_objectives()
			for obj: QuestObjective in visible_objs:
				var done: bool = progress.is_objective_completed(obj.id)
				var unlocked: bool = progress.is_objective_unlocked(obj)
				var prefix: String = "[v] " if done else ("[ ] " if unlocked else "[-] ")
				var line_txt: String = prefix + QuestManager.get_objective_display_text(progress, obj)
				var col: Color = Color(0.55, 0.92, 0.62, 1.0) if done else (
					Color(0.95, 0.94, 0.9, 1.0) if unlocked else Color(0.62, 0.62, 0.68, 1.0)
				)
				quest_list_box.add_child(_make_label(line_txt, col))

		if i < ordered.size() - 1:
			var sep: HSeparator = HSeparator.new()
			quest_list_box.add_child(sep)

	_update_timer_display(focused)
	quest_panel.reset_size()

func _update_timer_display(focused: QuestProgress) -> void:
	if focused == null or focused.quest.time_limit_seconds <= 0.0:
		timer_panel.hide()
		return
	timer_panel.show()
	var total_sec: int = ceili(focused.time_remaining)
	@warning_ignore("integer_division")
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	var text: String = "%02d:%02d" % [mins, secs]
	if GameState.is_input_locked():
		text += " (%s)" % GameState.translate_key("UI_TIMER_PAUSED", "JEDA")
	timer_label.text = text
	var urgent: bool = focused.time_remaining <= 20.0
	timer_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.42, 0.38, 1.0) if urgent else Color(0.98, 0.94, 0.86, 1.0)
	)

func _refresh_timer_pause_state() -> void:
	var focused: QuestProgress = QuestManager.get_focused_quest()
	if focused != null and focused.quest.time_limit_seconds > 0.0:
		_update_timer_display(focused)

func _refresh_inventory() -> void:
	var all_items: Dictionary = GameState.get_all_items()
	var bag_title: String = GameState.translate_key("UI_INVENTORY_LABEL", "Tas")
	if all_items.is_empty():
		bag_label.text = "%s: -" % bag_title
		return
	var parts: PackedStringArray = PackedStringArray()
	for item_id_var: Variant in all_items.keys():
		var item_id: String = String(item_id_var)
		var count: int = int(all_items[item_id_var])
		var item_name: String = GameState.get_item_display_name(item_id)
		parts.append("%s x%d" % [item_name, count] if count > 1 else item_name)
	bag_label.text = "%s: %s" % [bag_title, ", ".join(parts)]

func _make_label(text_val: String, color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(186.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _show_toast(message: String, color: Color) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", color)
	toast_panel.show()
	toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(toast_panel.hide)

func _on_quest_started(quest_id: String) -> void:
	var q: QuestData = QuestManager.get_quest_data(quest_id)
	if q == null:
		return
	var title: String = GameState.translate_key(q.title_key, q.id)
	var fmt: String = GameState.translate_key("TOAST_QUEST_STARTED", "Misi Baru: %s")
	_show_toast(fmt % title, Color(0.45, 0.22, 0.06, 1.0))

func _on_objective_completed(quest_id: String, objective_id: String) -> void:
	var progress: QuestProgress = QuestManager.get_quest_progress(quest_id)
	if progress == null:
		return
	var obj: QuestObjective = progress.get_objective(objective_id)
	if obj == null:
		return
	var obj_text: String = GameState.translate_key(obj.description_key, obj.id)
	var fmt: String = GameState.translate_key("TOAST_OBJECTIVE_DONE", "Target Selesai: %s")
	_show_toast(fmt % obj_text, Color(0.12, 0.45, 0.2, 1.0))

func _on_quest_completed(quest_id: String, outcome: int) -> void:
	var q: QuestData = QuestManager.get_quest_data(quest_id)
	var title: String = GameState.translate_key(q.title_key, quest_id) if q != null else quest_id
	match outcome:
		QuestProgress.Outcome.PERFECT:
			var fmt: String = GameState.translate_key("TOAST_QUEST_PERFECT", "Misi Selesai — Sempurna! (%s)")
			_show_toast(fmt % title, Color(0.55, 0.34, 0.04, 1.0))
		QuestProgress.Outcome.PARTIAL:
			var fmt: String = GameState.translate_key("TOAST_QUEST_PARTIAL", "Waktu Habis — Sebagian (%s)")
			_show_toast(fmt % title, Color(0.55, 0.26, 0.05, 1.0))
		_:
			var fmt: String = GameState.translate_key("TOAST_QUEST_SUCCESS", "Misi Selesai — Berhasil (%s)")
			_show_toast(fmt % title, Color(0.12, 0.45, 0.2, 1.0))

func _on_quest_failed(quest_id: String, _outcome: int) -> void:
	var q: QuestData = QuestManager.get_quest_data(quest_id)
	var title: String = GameState.translate_key(q.title_key, quest_id) if q != null else quest_id
	var fmt: String = GameState.translate_key("TOAST_QUEST_FAIL", "Misi Gagal! Tekan [F5] untuk ulang (%s)")
	_show_toast(fmt % title, Color(0.65, 0.14, 0.14, 1.0))

func _on_timer_updated(quest_id: String, _remaining: float, _limit: float) -> void:
	var focused: QuestProgress = QuestManager.get_focused_quest()
	if focused != null and focused.quest.id == quest_id:
		_update_timer_display(focused)

func _on_inventory_changed(_item_id: String, _new_count: int) -> void:
	_refresh_inventory()

func _refresh_money() -> void:
	if money_label == null:
		return
	var wallet_str: String = GameState.format_rupiah(GameState.get_money())
	if bool(GameState.get_flag("beta_free_roam", false)):
		money_label.text = "%s | H%d | E:%d/%d" % [wallet_str, GameState.day_number, GameState.get_energy(), GameState.get_max_energy()]
	else:
		money_label.text = "%s | E:%d" % [wallet_str, GameState.get_energy()]

func _on_economy_stat_changed(_stat_name: String, _new_val: int) -> void:
	_refresh_money()

func _refresh_buffs() -> void:
	if buff_label == null:
		return
	var active: Array[String] = []
	if GameState.has_buff("kopi_instan"):
		active.append("Kopi")
	if GameState.has_buff("fokus_tajam"):
		active.append("Fokus Tajam")
	if GameState.has_buff("percaya_diri"):
		active.append("Percaya Diri")
	if GameState.has_buff("bangun_segar"):
		active.append("Bangun Segar")
	if GameState.has_buff("tahan_banting"):
		active.append("Tahan Banting")
	if not active.is_empty():
		buff_label.text = "Buff: " + ", ".join(active)
		buff_label.show()
	else:
		buff_label.hide()

func _on_money_changed(_new_amount: int, delta: int) -> void:
	_refresh_money()
	if delta > 0:
		_show_toast("+" + GameState.format_rupiah(delta), Color(0.14, 0.48, 0.22, 1.0))
	elif delta < 0:
		_show_toast("-" + GameState.format_rupiah(absi(delta)), Color(0.55, 0.32, 0.08, 1.0))

func _on_buff_changed(_buff_id: String, _active: bool) -> void:
	_refresh_buffs()

func _on_dialogue_toggled(_dialogue_id: String) -> void:
	controls_hint.visible = not DialogueManager.is_dialogue_open()

func _on_skill_unlocked(skill_id: String) -> void:
	_refresh_controls_hint()
	_refresh_skill_status()
	if skill_id == "run":
		_show_toast(
			GameState.translate_key("TOAST_RUN_UNLOCKED", "Skill Baru Terbuka: Lari [Shift]!"),
			Color(0.18, 0.42, 0.62, 1.0)
		)
	elif skill_id == "dash":
		_show_toast(
			GameState.translate_key("TOAST_DASH_UNLOCKED", "Skill Baru Terbuka: Dash [R] & Serang [Space]!"),
			Color(0.62, 0.42, 0.14, 1.0)
		)
	elif skill_id == "hyper_focus":
		_show_toast(
			GameState.translate_key("TOAST_FOCUS_UNLOCKED", "Skill Baru Terbuka: Fokus Tajam [Q]!"),
			Color(0.24, 0.48, 0.78, 1.0)
		)

func _on_skill_locked(_skill_id: String) -> void:
	_refresh_controls_hint()
	_refresh_skill_status()

func _on_dev_mode_changed(enabled: bool) -> void:
	_refresh_controls_hint()
	_refresh_skill_status()
	if enabled:
		_show_toast(
			GameState.translate_key("TOAST_DEV_ON", "Dev Mode Aktif [P]: Lari, Fokus & Dash terbuka"),
			Color(0.14, 0.42, 0.62, 1.0)
		)
	else:
		_show_toast(
			GameState.translate_key("TOAST_DEV_OFF", "Dev Mode Nonaktif [P]"),
			Color(0.38, 0.34, 0.3, 1.0)
		)

func _on_outfit_changed(outfit_id: String) -> void:
	if outfit_id == "formal":
		_show_toast(
			GameState.translate_key("TOAST_OUTFIT_FORMAL", "Berganti ke pakaian formal"),
			Color(0.18, 0.36, 0.56, 1.0)
		)
	else:
		_show_toast(
			GameState.translate_key("TOAST_OUTFIT_CASUAL", "Berganti ke pakaian santai"),
			Color(0.45, 0.32, 0.16, 1.0)
		)

func _refresh_controls_hint() -> void:
	if GameState.is_dev_mode():
		controls_hint.text = GameState.translate_key("UI_DEV_CONTROLS", "[DEV] [WASD] Gerak   [Shift] Lari   [R] Dash   [Q] Fokus   [E] Interaksi   [P] Dev") + "   [I] HP"
	elif GameState.has_skill("dash"):
		controls_hint.text = GameState.translate_key("UI_COMBAT_CONTROLS", "[WASD] Gerak   [Space] Serang   [R] Dash   [Q] Fokus   [E] Interaksi   [F5] Ulang") + "   [I] HP"
	elif GameState.can_run() or SkillManager.is_skill_unlocked("hyper_focus"):
		controls_hint.text = GameState.translate_key("UI_CONTROLS_HINT", "[WASD] Gerak   [Shift] Lari   [Q] Fokus   [E] Interaksi   [F5] Ulang") + "   [I] HP"
	else:
		controls_hint.text = GameState.translate_key("UI_BASIC_CONTROLS", "[WASD] Gerak   [E] Interaksi   [F5] Ulang   [P] Dev Tool") + "   [I] HP"

func _refresh_skill_status() -> void:
	_update_skill_label(
		skill_label,
		"hyper_focus",
		"UI_SKILL_READY",
		"[Q] Fokus: Siap",
		"UI_SKILL_ACTIVE",
		"[Q] Fokus: Aktif (%.1fs)",
		"UI_SKILL_COOLDOWN",
		"[Q] Fokus: %.1fs",
		true,
		Color(0.45, 0.85, 1.0, 1.0),
		Color(0.96, 0.9, 0.55, 1.0)
	)
	_update_skill_label(
		dash_skill_label,
		"dash",
		"UI_DASH_SKILL_READY",
		"[R] Dash: Siap",
		"UI_DASH_SKILL_ACTIVE",
		"[R] Dash: Aktif",
		"UI_DASH_SKILL_COOLDOWN",
		"[R] Dash: %.1fs",
		false,
		Color(1.0, 0.92, 0.35, 1.0),
		Color(1.0, 0.88, 0.48, 1.0)
	)

func _update_skill_label(
	lbl: Label,
	skill_id: String,
	ready_key: String,
	ready_fallback: String,
	active_key: String,
	active_fallback: String,
	cd_key: String,
	cd_fallback: String,
	show_active_timer: bool,
	active_color: Color,
	ready_color: Color
) -> void:
	if lbl == null:
		return
	if not SkillManager.is_skill_unlocked(skill_id):
		lbl.hide()
		return
	lbl.show()
	if SkillManager.is_skill_active(skill_id):
		if show_active_timer:
			var rem: float = SkillManager.get_active_remaining(skill_id)
			lbl.text = GameState.translate_key(active_key, active_fallback) % rem
		else:
			lbl.text = GameState.translate_key(active_key, active_fallback)
		lbl.add_theme_color_override("font_color", active_color)
	else:
		var cd: float = SkillManager.get_cooldown_remaining(skill_id)
		if cd > 0.05:
			lbl.text = GameState.translate_key(cd_key, cd_fallback) % cd
			lbl.add_theme_color_override("font_color", Color(0.72, 0.74, 0.82, 1.0))
		else:
			lbl.text = GameState.translate_key(ready_key, ready_fallback)
			lbl.add_theme_color_override("font_color", ready_color)
