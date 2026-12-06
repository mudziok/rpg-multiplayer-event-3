shader_type canvas_item;
render_mode unshaded;

// Original post-process implementation inspired by classic
// PSX / CRT / VHS / Game Boy / thermal screen effects.
// Reference reading (CC0): godotshaders.com CRT+VHS, PSX/CRT Retro,
// Ultimate Game Boy; GodotRetro shader pack.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_texture_linear : hint_screen_texture, repeat_disable, filter_linear;
uniform float effect_time = 0.0;

// 0 = off, 1 = PSX, 2 = CRT, 3 = VHS, 4 = Game Boy, 5 = Thermal
uniform int preset = 0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer8(vec2 a) {
	return bayer2(a * 0.25) * 0.0625
		+ bayer2(a * 0.5) * 0.25
		+ bayer2(a);
}

vec3 sample_screen(vec2 uv) {
	return texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}

vec3 sample_screen_linear(vec2 uv) {
	return texture(screen_texture_linear, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = sample_screen(uv);
	float pixel_block = max(1.0, 3.0 * ((1.0 / SCREEN_PIXEL_SIZE.y) / 720.0));

	if (preset == 1) {
		// PSX: chunky pixels + 15-bit color + strong ordered dithering.
		vec2 px = SCREEN_PIXEL_SIZE * pixel_block;
		vec2 puv = (floor(uv / px) + 0.5) * px;
		color = sample_screen(puv);

		float dither = bayer8(FRAGCOORD.xy / pixel_block) - 0.5;
		color = floor(color * 31.0 + dither) / 31.0;
	} else if (preset == 2) {
		// CRT: curved glass, chromatic fringe, scanlines and vignette.
		vec2 c = uv * 2.0 - 1.0;
		c *= 1.0 + dot(c, c) * 0.045;
		uv = c * 0.5 + 0.5;

		bool outside = uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0;
		vec2 suv = clamp(uv, vec2(0.0), vec2(1.0));
		float fringe = 0.0025;

		color.r = sample_screen_linear(suv + vec2(fringe, 0.0)).r;
		color.g = sample_screen_linear(suv).g;
		color.b = sample_screen_linear(suv - vec2(fringe, 0.0)).b;

		float scan = 0.5 + 0.5 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 3.14159265);
		color *= mix(0.72, 1.0, scan);
		color *= 1.0 - smoothstep(0.35, 0.85, distance(uv, vec2(0.5))) * 0.55;

		if (outside) {
			color = vec3(0.0);
		}
	} else if (preset == 3) {
		// VHS: tape jitter, color bleed, noise and tracking bands.
		float t = effect_time;
		float band = sin(uv.y * 120.0 - t * 2.5) * 0.0015;
		float tracking = smoothstep(0.75, 1.0, sin(uv.y * 11.0 - t * 1.7)) * 0.004;
		vec2 warped = uv + vec2(band + tracking, 0.0);

		float bleed = 0.0045;
		color.r = sample_screen_linear(warped + vec2(bleed, 0.0)).r;
		color.g = sample_screen_linear(warped).g;
		color.b = sample_screen_linear(warped - vec2(bleed, 0.0)).b;

		color = pow(max(color, vec3(0.0)), vec3(0.9));
		float noise = fract(sin(dot(FRAGCOORD.xy + t, vec2(12.9898, 78.233))) * 43758.5453);
		color += (noise - 0.5) * 0.05;
		color *= 0.9 + 0.1 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 3.14159265);
		color *= 1.0 - smoothstep(0.3, 0.85, distance(uv, vec2(0.5))) * 0.35;
	} else if (preset == 4) {
		// Game Boy: chunky pixels + 4-color green palette + dithering.
		vec2 px = SCREEN_PIXEL_SIZE * pixel_block;
		vec2 puv = (floor(uv / px) + 0.5) * px;
		vec3 source = sample_screen(puv);

		float lum = pow(clamp(dot(source, vec3(0.299, 0.587, 0.114)), 0.0, 1.0), 0.65);
		float dither = bayer8(FRAGCOORD.xy / pixel_block) - 0.5;
		float idx = clamp(floor(lum * 4.0 + dither * 0.9), 0.0, 3.0);

		vec3 gb = vec3(0.07, 0.16, 0.06);
		gb = mix(gb, vec3(0.18, 0.38, 0.08), step(0.5, idx));
		gb = mix(gb, vec3(0.42, 0.68, 0.18), step(1.5, idx));
		gb = mix(gb, vec3(0.72, 0.90, 0.36), step(2.5, idx));

		color = gb;
		color *= 0.9 + 0.1 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 3.14159265);
	} else if (preset == 5) {
		// Thermal: luminance mapped to a heat palette.
		float lum = pow(clamp(dot(color, vec3(0.299, 0.587, 0.114)), 0.0, 1.0), 0.55);

		vec3 heat = mix(vec3(0.02, 0.00, 0.08), vec3(0.30, 0.00, 0.55), smoothstep(0.0, 0.25, lum));
		heat = mix(heat, vec3(0.85, 0.05, 0.12), smoothstep(0.25, 0.5, lum));
		heat = mix(heat, vec3(1.0, 0.55, 0.0), smoothstep(0.5, 0.75, lum));
		heat = mix(heat, vec3(1.0, 1.0, 0.85), smoothstep(0.75, 1.0, lum));

		float noise = fract(sin(dot(FRAGCOORD.xy + effect_time, vec2(12.9898, 78.233))) * 43758.5453);
		color = heat + (noise - 0.5) * 0.03;
	}

	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
