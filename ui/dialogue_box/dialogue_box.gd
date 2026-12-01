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
@onready var hint_label: Label = $Root/Panel/Margin/HBox/Content/HintLabel

const PORTRAIT_PATHS: Dictionary = {
	"pak_budi": "res://assets/char.png",
	"ibu_kos": "res://assets/sprites/placeholder_ibu_kos.png",
}

var _full_text: String = ""
var _visible_float: float = 0.0
var _typing: bool = false
var _choices: Array[String] = []
var _is_showing: bool = false

func _ready() -> void:
	hide_box()

func _process(delta: float) -> void:
	if not _is_showing or not _typing:
		return
	_visible_float += chars_per_second * delta
	var target_chars: int = mini(int(_visible_float), _full_text.length())
	body_label.visible_characters = target_chars
	if target_chars >= _full_text.length():
		_finish_typing()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_showing:
		return

	if not _typing and not _choices.is_empty():
		if event.is_action_pressed("choice_1") and _choices.size() >= 1:
			get_viewport().set_input_as_handled()
			choice_selected.emit(0)
			return
		if event.is_action_pressed("choice_2") and _choices.size() >= 2:
			get_viewport().set_input_as_handled()
			choice_selected.emit(1)
			return
		if event.is_action_pressed("choice_3") and _choices.size() >= 3:
			get_viewport().set_input_as_handled()
			choice_selected.emit(2)
			return

	var is_advance: bool = (
		event.is_action_pressed("skip_dialogue")
		or event.is_action_pressed("confirm")
		or event.is_action_pressed("interact")
	)
	if is_advance:
		get_viewport().set_input_as_handled()
		if _typing:
			_finish_typing()
		elif _choices.is_empty():
			advance_requested.emit()

func show_line(speaker: String, text: String, portrait_id: String, choices: Array[String]) -> void:
	_is_showing = true
	$Root.visible = true
	speaker_label.text = speaker
	speaker_label.visible = not speaker.is_empty()

	_update_portrait(portrait_id)

	_full_text = text
	_choices = choices.duplicate()
	_clear_choices()

	body_label.text = _full_text
	body_label.visible_characters = 0
	_visible_float = 0.0
	_typing = _full_text.length() > 0
	hint_label.text = GameState.translate_key("UI_DIALOGUE_SKIP", "[Space / E] Lewati")
	hint_label.visible = true

	if not _typing:
		_finish_typing()

func hide_box() -> void:
	_is_showing = false
	_typing = false
	_choices.clear()
	_clear_choices()
	if has_node("Root"):
		$Root.visible = false

func _finish_typing() -> void:
	_typing = false
	body_label.visible_characters = -1
	if _choices.is_empty():
		hint_label.text = GameState.translate_key("UI_DIALOGUE_NEXT", "[Space / E] Lanjut")
		hint_label.visible = true
	else:
		hint_label.visible = false
		_populate_choices()

func _populate_choices() -> void:
	_clear_choices()
	for i: int in range(_choices.size()):
		var btn: Button = Button.new()
		btn.text = "[%d] %s" % [i + 1, _choices[i]]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 8)
		var idx: int = i
		btn.pressed.connect(func() -> void: choice_selected.emit(idx))
		choices_box.add_child(btn)
	choices_box.visible = true

func _clear_choices() -> void:
	choices_box.visible = false
	for child: Node in choices_box.get_children():
		child.queue_free()

func _update_portrait(portrait_id: String) -> void:
	if portrait_id.is_empty() or not PORTRAIT_PATHS.has(portrait_id):
		portrait_frame.visible = false
		portrait_rect.texture = null
		return
	var tex_path: String = String(PORTRAIT_PATHS[portrait_id])
	if ResourceLoader.exists(tex_path):
		portrait_rect.texture = load(tex_path) as Texture2D
		portrait_frame.visible = portrait_rect.texture != null
	else:
		portrait_frame.visible = false
