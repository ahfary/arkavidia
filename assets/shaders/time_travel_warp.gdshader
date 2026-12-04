shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float direction : hint_range(-1.0, 1.0) = 1.0;
uniform float chromatic_strength : hint_range(0.0, 0.05) = 0.018;
uniform float swirl_strength : hint_range(0.0, 3.0) = 1.15;
uniform vec4 tint_color : source_color = vec4(0.14, 0.56, 1.0, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.72;

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	vec2 offset_uv = SCREEN_UV - center;
	float dist = length(offset_uv);
	float angle = atan(offset_uv.y, offset_uv.x);

	// Radial temporal swirl + ripple that tightens smoothly with progress.
	float active = sin(clamp(progress, 0.0, 1.0) * 3.14159265 * 0.5);
	float ripple = sin(dist * 26.0 - direction * progress * 14.0) * 0.008 * progress;
	float swirl_angle = angle + direction * swirl_strength * progress * (1.0 - smoothstep(0.0, 0.75, dist));
	vec2 warped_uv = center + vec2(cos(swirl_angle), sin(swirl_angle)) * max(0.0, dist + ripple);

	// Subtle pixel-friendly zoom pull toward center at peak surge.
	vec2 zoomed_uv = mix(warped_uv, center + (warped_uv - center) * (1.0 - 0.12 * progress), active);
	vec2 dir_uv = normalize(offset_uv + vec2(0.0001));
	float chroma = chromatic_strength * progress * (0.4 + dist * 1.4);

	float r = texture(screen_texture, clamp(zoomed_uv + dir_uv * chroma, vec2(0.0), vec2(1.0))).r;
	float g = texture(screen_texture, clamp(zoomed_uv, vec2(0.0), vec2(1.0))).g;
	float b = texture(screen_texture, clamp(zoomed_uv - dir_uv * chroma, vec2(0.0), vec2(1.0))).b;
	vec3 col = vec3(r, g, b);

	// Concentric glowing temporal pulse rings + soft edge vignette.
	float ring_wave = smoothstep(0.75, 1.0, sin(dist * 24.0 - direction * progress * 16.0));
	float vignette = smoothstep(0.22, 0.88, dist) * vignette_strength * progress;
	col = mix(col, tint_color.rgb, clamp(vignette * 0.65 + ring_wave * 0.22 * progress, 0.0, 0.82));

	COLOR = vec4(col, progress > 0.001 ? 1.0 : 0.0);
}
