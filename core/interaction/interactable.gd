# Interactable component: base Area2D for world objects, pickups, and NPCs with nearest-highlight prompt and decoupled signal emission.
class_name Interactable
extends Area2D

signal interacted(actor: Node2D)
signal highlight_changed(highlighted: bool)

@export var interactable_id: String = ""
@export var display_name_key: String = ""
@export var prompt_action_key: String = "PROMPT_INTERACT"
@export var interaction_priority: int = 0
@export var required_flag: String = ""
@export var required_item_id: String = ""
@export var notify_quest_on_interact: bool = false
@export var prompt_offset: Vector2 = Vector2(0, -28)
@export var enabled: bool = true

const BADGE_TEX: Texture2D = preload("res://assets/ui/interaction_badge_9patch.png")
const KEYCAP_E_TEX: Texture2D = preload("res://assets/ui/keycap_e.png")

var _is_highlighted: bool = false
var _prompt_label: Label = null
var _keycap_icon: TextureRect = null

func _ready() -> void:
	monitoring = false
	monitorable = true
	_ensure_prompt_label()
	_update_prompt_visibility()

func can_interact(_actor: Node2D) -> bool:
	if not enabled:
		return false
	if not required_flag.is_empty() and not bool(GameState.get_flag(required_flag, false)):
		return false
	if not required_item_id.is_empty() and not GameState.has_item(required_item_id, 1):
		return false
	return true

func interact(actor: Node2D) -> void:
	if not can_interact(actor):
		return
	interacted.emit(actor)
	if notify_quest_on_interact and not interactable_id.is_empty():
		QuestManager.notify_object_interacted(interactable_id)

func set_highlighted(highlighted: bool) -> void:
	if _is_highlighted == highlighted:
		return
	_is_highlighted = highlighted
	_update_prompt_visibility()
	highlight_changed.emit(_is_highlighted)

func is_highlighted() -> bool:
	return _is_highlighted

func get_prompt_text() -> String:
	var action_txt: String = GameState.translate_key(prompt_action_key, prompt_action_key)
	var name_txt: String = GameState.translate_key(display_name_key, display_name_key)
	if _keycap_icon != null:
		return action_txt if name_txt.is_empty() else "%s %s" % [action_txt, name_txt]
	if name_txt.is_empty():
		return "[E] %s" % action_txt
	var fmt: String = GameState.translate_key("PROMPT_FORMAT", "[E] %s %s")
	return fmt % [action_txt, name_txt]

func refresh_prompt() -> void:
	if _prompt_label != null:
		_prompt_label.text = get_prompt_text()

func _ensure_prompt_label() -> void:
	_prompt_label = get_node_or_null("PromptLabel") as Label
	if _prompt_label == null and get_parent() != null:
		_prompt_label = get_parent().get_node_or_null("PromptLabel") as Label
	if _prompt_label == null:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.z_index = 12
		_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_label.position = Vector2(-70, prompt_offset.y)
		_prompt_label.size = Vector2(140, 16)
		_prompt_label.add_theme_font_size_override("font_size", 8)
		add_child(_prompt_label)

	var badge_style: StyleBoxTexture = StyleBoxTexture.new()
	badge_style.texture = BADGE_TEX
	badge_style.texture_margin_left = 5.0
	badge_style.texture_margin_top = 4.0
	badge_style.texture_margin_right = 5.0
	badge_style.texture_margin_bottom = 4.0
	badge_style.content_margin_left = 20.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_right = 6.0
	badge_style.content_margin_bottom = 3.0
	_prompt_label.add_theme_stylebox_override("normal", badge_style)
	_prompt_label.add_theme_color_override("font_color", Color(0.16, 0.12, 0.09, 1.0))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))

	_keycap_icon = _prompt_label.get_node_or_null("KeycapIcon") as TextureRect
	if _keycap_icon == null:
		_keycap_icon = TextureRect.new()
		_keycap_icon.name = "KeycapIcon"
		_keycap_icon.texture = KEYCAP_E_TEX
		_keycap_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		_keycap_icon.position = Vector2(3.0, 1.0)
		_keycap_icon.size = Vector2(15.0, 15.0)
		_keycap_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt_label.add_child(_keycap_icon)

func _update_prompt_visibility() -> void:
	if _prompt_label == null:
		return
	_prompt_label.text = get_prompt_text()
	_prompt_label.visible = _is_highlighted and enabled
