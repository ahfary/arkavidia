# DialogueBox UI: renders cozy bottom dialogue panel with typewriter reveal, speaker portrait, and numbered choices.
class_name DialogueBox
extends CanvasLayer

signal advance_requested()
signal choice_selected(choice_index: int)

@export var chars_per_second: float = 48.0

@onready var panel: PanelContainer = $Root/Panel
@onready var portrait_frame: PanelContainer = $Root/Panel/Margin/HBox/PortraitFrame
@onready var portrait_rect: TextureRect = $Root/Panel/Margin/HBox/PortraitFrame/PortraitRect
@onready var speaker_label: Label = $Root/Panel/Margin/HBox/Content/SpeakerLabel
@onready var body_label: Label = $Root/Panel/Margin/HBox/Content/BodyLabel
@onready var choices_box: VBoxContainer = $Root/Panel/Margin/HBox/Content/ChoicesBox
@onready var hint_label: Label = $Root/Panel/Margin/HBox/Content/FooterHBox/HintLabel
@onready var continue_arrow: TextureRect = $Root/Panel/Margin/HBox/Content/FooterHBox/ContinueArrow

const CHOICE_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const CHOICE_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")

const PORTRAIT_ATLASES: Dictionary = {
	"mc": {
		"path": "res://assets/sprites/characters/protagonist_interview_spritesheet.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"mc_worried": {
		"path": "res://assets/sprites/characters/protagonist_interview_spritesheet.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"boss": {
		"path": "res://assets/sprites/characters/npc_hrd.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"butterfly": {
		"path": "res://assets/sprites/characters/entity_angel_butterfly_spritesheet.png",
		"region": Rect2(0, 0, 32, 32),
	},
	"ibu_kos": {
		"path": "res://assets/sprites/characters/npc_ibu_kos_idle_spritesheet.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"copet": {
		"path": "res://assets/sprites/characters/npc_pickpocket_spritesheet.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"korban": {
		"path": "res://assets/sprites/characters/npc_street_pedestrians.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"laura": {
		"path": "res://assets/sprites/characters/protagonist_female_spritesheet.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"preman": {
		"path": "res://assets/sprites/characters/npc_thug_1.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"boss_preman": {
		"path": "res://assets/sprites/characters/npc_boss_preman.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"dimas": {
		"path": "res://assets/sprites/characters/npc_office_coworkers_revised.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"rekan": {
		"path": "res://assets/sprites/characters/npc_office_coworkers_revised.png",
		"region": Rect2(14, 68, 34, 34),
	},
	"atasan": {
		"path": "res://assets/sprites/characters/npc_boss_revised.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"rekan_b": {
		"path": "res://assets/sprites/characters/npc_street_pedestrians.png",
		"region": Rect2(14, 4, 34, 34),
	},
	"barista": {
		"path": "res://assets/sprites/characters/npc_street_pedestrians.png",
		"region": Rect2(14, 4, 34, 34),
	},
}

var _full_text: String = ""
var _visible_float: float = 0.0
var _pre_delay_remaining: float = 0.0
var _pre_delay_total: float = 0.0
var _typing: bool = false
var _choices: Array[String] = []
var _is_showing: bool = false
var _arrow_timer: float = 0.0
var _arrow_frame: int = 0

func _ready() -> void:
	hide_box()

func _exit_tree() -> void:
	if AudioManager != null:
		AudioManager.set_typing_loop_active(false)

func _process(delta: float) -> void:
	if not _is_showing:
		return
	if continue_arrow != null and continue_arrow.visible:
		_arrow_timer += delta
		if _arrow_timer >= 0.35:
			_arrow_timer = 0.0
			_arrow_frame = (_arrow_frame + 1) % 2
			var atlas: AtlasTexture = continue_arrow.texture as AtlasTexture
			if atlas != null:
				atlas.region = Rect2(_arrow_frame * 12, 0, 12, 12)
	if not _typing:
		return
	if _pre_delay_remaining > 0.0:
		var consumed: float = minf(delta, _pre_delay_remaining)
		_pre_delay_remaining = maxf(0.0, _pre_delay_remaining - consumed)
		delta -= consumed
		if _pre_delay_remaining > 0.0001:
			var progress: float = clampf((_pre_delay_total - _pre_delay_remaining) / maxf(0.01, _pre_delay_total), 0.0, 1.0)
			if progress < 0.34:
				body_label.text = "."
			elif progress < 0.67:
				body_label.text = ".."
			else:
				body_label.text = "..."
			return
		_pre_delay_remaining = 0.0
		body_label.text = _full_text
		body_label.visible_characters = 0
		_visible_float = 0.0
		if AudioManager != null:
			AudioManager.set_typing_loop_active(true, "typewriter")
		if delta <= 0.0001:
			return
	var speed: float = 4.0 if _full_text == "..." else chars_per_second
	_visible_float += speed * delta
	var target_chars: int = mini(int(_visible_float), _full_text.length())
	body_label.visible_characters = target_chars
	if target_chars >= _full_text.length():
		_finish_typing()

func _input(event: InputEvent) -> void:
	if not _is_showing or not _choices.is_empty():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			if _typing or _pre_delay_remaining > 0.0:
				_pre_delay_remaining = 0.0
				_pre_delay_total = 0.0
				_finish_typing()
			else:
				if AudioManager != null:
					AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
				advance_requested.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_showing:
		return

	if not _typing and not _choices.is_empty():
		if event.is_action_pressed("choice_1") and _choices.size() >= 1:
			get_viewport().set_input_as_handled()
			if AudioManager != null:
				AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
			choice_selected.emit(0)
			return
		if event.is_action_pressed("choice_2") and _choices.size() >= 2:
			get_viewport().set_input_as_handled()
			if AudioManager != null:
				AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
			choice_selected.emit(1)
			return
		if event.is_action_pressed("choice_3") and _choices.size() >= 3:
			get_viewport().set_input_as_handled()
			if AudioManager != null:
				AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
			choice_selected.emit(2)
			return

	var is_advance: bool = (
		event.is_action_pressed("skip_dialogue")
		or event.is_action_pressed("confirm")
		or event.is_action_pressed("interact")
	)
	if is_advance:
		get_viewport().set_input_as_handled()
		if _typing or _pre_delay_remaining > 0.0:
			_pre_delay_remaining = 0.0
			_pre_delay_total = 0.0
			_finish_typing()
		elif _choices.is_empty():
			if AudioManager != null:
				AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
			advance_requested.emit()

func show_line(speaker: String, text: String, portrait_id: String, choices: Array[String], pre_delay: float = 0.0) -> void:
	_is_showing = true
	if has_node("Root"):
		$Root.visible = true
		$Root.mouse_filter = Control.MOUSE_FILTER_STOP
	speaker_label.text = speaker
	speaker_label.visible = not speaker.is_empty()

	_update_portrait(portrait_id)

	_full_text = text
	_choices = choices.duplicate()
	_clear_choices()

	_pre_delay_total = maxf(0.0, pre_delay)
	_pre_delay_remaining = _pre_delay_total
	_visible_float = 0.0
	_typing = _full_text.length() > 0
	if _pre_delay_remaining > 0.0:
		body_label.text = "."
		body_label.visible_characters = -1
		if AudioManager != null:
			AudioManager.set_typing_loop_active(false)
	else:
		body_label.text = _full_text
		body_label.visible_characters = 0
		if _typing and AudioManager != null:
			AudioManager.set_typing_loop_active(true, "typewriter")
	hint_label.text = GameState.translate_key("UI_DIALOGUE_SKIP", "[Space / E] Lewati")
	hint_label.visible = true
	if continue_arrow != null:
		continue_arrow.visible = false

	if not _typing:
		_finish_typing()

func hide_box() -> void:
	_is_showing = false
	_typing = false
	if AudioManager != null:
		AudioManager.set_typing_loop_active(false)
	_pre_delay_remaining = 0.0
	_pre_delay_total = 0.0
	_choices.clear()
	_clear_choices()
	if continue_arrow != null:
		continue_arrow.visible = false
	if has_node("Root"):
		$Root.visible = false
		$Root.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _finish_typing() -> void:
	_typing = false
	if AudioManager != null:
		AudioManager.set_typing_loop_active(false)
	_pre_delay_remaining = 0.0
	_pre_delay_total = 0.0
	body_label.text = _full_text
	body_label.visible_characters = -1
	if _choices.is_empty():
		hint_label.text = GameState.translate_key("UI_DIALOGUE_NEXT", "[Space / E] Lanjut")
		hint_label.visible = true
		if continue_arrow != null:
			continue_arrow.visible = true
	else:
		hint_label.visible = false
		if continue_arrow != null:
			continue_arrow.visible = false
		_populate_choices()

func _populate_choices() -> void:
	_clear_choices()
	var normal_style: StyleBoxTexture = _make_choice_style(CHOICE_NORMAL_TEX)
	var active_style: StyleBoxTexture = _make_choice_style(CHOICE_ACTIVE_TEX)
	for i: int in range(_choices.size()):
		choices_box.add_child(_create_choice_button(i, _choices[i], normal_style, active_style))
	choices_box.visible = true

func _create_choice_button(index: int, label_text: String, normal_style: StyleBoxTexture, active_style: StyleBoxTexture) -> Button:
	var btn: Button = Button.new()
	btn.text = "[%d] %s" % [index + 1, label_text]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 8)
	btn.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(0.32, 0.14, 0.05, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.32, 0.14, 0.05, 1.0))
	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", active_style)
	btn.add_theme_stylebox_override("pressed", active_style)
	btn.pressed.connect(func() -> void:
		if AudioManager != null:
			AudioManager.play_sfx_id("ui_click", -7.0, 0.04)
		choice_selected.emit(index)
	)
	return btn

func _make_choice_style(tex: Texture2D) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 4.0
	sb.content_margin_left = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 3.0
	return sb

func _clear_choices() -> void:
	choices_box.visible = false
	for child: Node in choices_box.get_children():
		child.queue_free()

func _update_portrait(portrait_id: String) -> void:
	if portrait_id.is_empty() or not PORTRAIT_ATLASES.has(portrait_id):
		portrait_frame.visible = false
		portrait_rect.texture = null
		return
	var spec: Dictionary = PORTRAIT_ATLASES[portrait_id] as Dictionary
	var atlas_path: String = String(spec.get("path", ""))
	var region: Rect2 = spec.get("region", Rect2(0, 0, 32, 32)) as Rect2
	if portrait_id == "mc" or portrait_id == "mc_worried":
		var is_casual: bool = GameState != null and GameState.get_outfit() == "casual"
		var variant: String = ""
		var player_node: Node = get_tree().get_first_node_in_group("player") if get_tree() != null else null
		if player_node != null and player_node.has_method("get_visual_variant"):
			variant = String(player_node.call("get_visual_variant"))
		match variant:
			"messy":
				atlas_path = "res://assets/sprites/characters/protagonist_casual_messy.png" if is_casual else "res://assets/sprites/characters/protagonist_formal_messy.png"
				region = Rect2(14, 2, 34, 34)
			"topeng":
				atlas_path = "res://assets/sprites/characters/protagonist_casual_topeng.png" if is_casual else "res://assets/sprites/characters/protagonist_formal_topeng.png"
			_:
				if is_casual:
					atlas_path = "res://assets/sprites/characters/protagonist_casual_spritesheet.png"
	if ResourceLoader.exists(atlas_path):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = load(atlas_path) as Texture2D
		atlas.region = region
		portrait_rect.texture = atlas
		portrait_frame.visible = atlas.atlas != null
	else:
		portrait_frame.visible = false
		portrait_rect.texture = null
