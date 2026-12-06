# MenuStyles: shared cozy pixel-art UI styling for MainMenu, PauseMenu, PhoneMenu, and CreditsScreen.
class_name MenuStyles
extends RefCounted

const FONT_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const FONT_REG: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const PANEL_TEX: Texture2D = preload("res://assets/ui/dialogue_panel_9patch.png")
const BTN_NORMAL_TEX: Texture2D = preload("res://assets/ui/choice_button_normal_9patch.png")
const BTN_ACTIVE_TEX: Texture2D = preload("res://assets/ui/choice_button_active_9patch.png")
const DARK_BAR_TEX: Texture2D = preload("res://assets/ui/controls_hint_bar_9patch.png")
const CALLOUT_TEX: Texture2D = preload("res://assets/ui/callout_tag_9patch.png")

const INK_DARK: Color = Color(0.16, 0.11, 0.08, 1.0)
const INK_ACCENT: Color = Color(0.48, 0.21, 0.07, 1.0)
const INK_MUTED: Color = Color(0.45, 0.36, 0.28, 1.0)

static func make_parchment_panel_style() -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = PANEL_TEX
	sb.texture_margin_left = 6.0
	sb.texture_margin_top = 6.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 6.0
	sb.content_margin_left = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_right = 10.0
	sb.content_margin_bottom = 8.0
	return sb

static func make_dark_bar_style() -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = DARK_BAR_TEX
	sb.texture_margin_left = 4.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 4.0
	sb.texture_margin_bottom = 4.0
	sb.content_margin_left = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 6.0
	return sb

static func make_callout_style() -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = CALLOUT_TEX
	sb.texture_margin_left = 10.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 5.0
	sb.texture_margin_bottom = 4.0
	sb.content_margin_left = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 4.0
	return sb

static func make_button_style(tex: Texture2D) -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8.0
	sb.texture_margin_top = 4.0
	sb.texture_margin_right = 6.0
	sb.texture_margin_bottom = 4.0
	sb.content_margin_left = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_right = 10.0
	sb.content_margin_bottom = 5.0
	return sb

static func style_menu_button(btn: Button, font_size: int = 8) -> void:
	if btn == null:
		return
	var normal_sb: StyleBoxTexture = make_button_style(BTN_NORMAL_TEX)
	var active_sb: StyleBoxTexture = make_button_style(BTN_ACTIVE_TEX)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_BOLD)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", INK_DARK)
	btn.add_theme_color_override("font_hover_color", INK_ACCENT)
	btn.add_theme_color_override("font_pressed_color", INK_ACCENT)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.48, 0.42, 0.8))
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", active_sb)
	btn.add_theme_stylebox_override("pressed", active_sb)
	btn.add_theme_stylebox_override("disabled", normal_sb)

static func style_check_button(cb: CheckButton, font_size: int = 7) -> void:
	if cb == null:
		return
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_override("font", FONT_BOLD)
	cb.add_theme_font_size_override("font_size", font_size)
	cb.add_theme_color_override("font_color", INK_DARK)
	cb.add_theme_color_override("font_hover_color", INK_ACCENT)
	cb.add_theme_color_override("font_pressed_color", INK_ACCENT)
	cb.add_theme_color_override("font_hover_pressed_color", INK_ACCENT)

static func style_slider(slider: HSlider) -> void:
	if slider == null:
		return
	slider.focus_mode = Control.FOCUS_NONE
	var track_sb: StyleBoxFlat = StyleBoxFlat.new()
	track_sb.bg_color = Color(0.76, 0.68, 0.56, 1.0)
	track_sb.border_color = INK_DARK
	track_sb.set_border_width_all(1)
	track_sb.content_margin_top = 3.0
	track_sb.content_margin_bottom = 3.0

	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = INK_ACCENT
	fill_sb.content_margin_top = 3.0
	fill_sb.content_margin_bottom = 3.0

	slider.add_theme_stylebox_override("slider", track_sb)
	slider.add_theme_stylebox_override("grabber_area", fill_sb)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
