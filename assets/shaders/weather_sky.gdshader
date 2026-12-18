shader_type sky;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform float yaw_offset = 0.0;
uniform bool distant_landscape = false;
uniform float energy = 0.5;
uniform float saturation = 0.95;
uniform bool rainy = false;
uniform bool night = false;

float landscape_hash(vec2 cell) {
	vec3 p = fract(cell.xyx * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float landscape_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(landscape_hash(cell), landscape_hash(cell + vec2(1.0, 0.0)), t.x),
		mix(landscape_hash(cell + vec2(0.0, 1.0)), landscape_hash(cell + vec2(1.0)), t.x),
		t.y
	);
}

float ridge_height(vec2 direction, vec2 seed) {
	return 0.65 * landscape_noise(direction * 4.0 + seed)
		+ 0.26 * landscape_noise(direction * 13.0 + seed)
		+ 0.09 * landscape_noise(direction * 48.0 + seed);
}

vec3 wooded_slope(vec2 direction, float elevation, float ridge, vec3 foliage, vec3 haze, float distance_haze) {
	float depth = max(0.0, ridge - elevation);
	vec2 slope_uv = direction * (20.0 + depth * 24.0) + vec2(depth * 116.0, -depth * 80.0);
	float hollows = landscape_noise(slope_uv);
	float canopy = landscape_noise(slope_uv * 3.2 + vec2(6.0, 19.0));
	vec3 shade = foliage * mix(0.70, 1.19, hollows * 0.74 + canopy * 0.26);
	float aerial = distance_haze + 0.13 * (1.0 - smoothstep(0.0, 0.036, depth));
	return mix(shade, haze, aerial);
}

vec3 interlagos_horizon(vec3 sky_color, float u, float elevation) {
	if (elevation > 0.045) {
		return sky_color;
	}
	float angle = u * TAU;
	vec2 direction = vec2(cos(angle), sin(angle));
	vec3 haze = mix(sky_color, rainy ? vec3(0.37, 0.44, 0.49) : vec3(0.49, 0.60, 0.67), 0.65);
	vec3 foliage = vec3(0.13, 0.23, 0.15);
	if (elevation < -0.14) {
		return mix(foliage * 0.78, haze, 0.20);
	}
	float far_ridge = -0.012 + 0.034 * ridge_height(direction, vec2(2.1, 9.2));
	float middle_ridge = -0.039 + 0.049 * ridge_height(direction, vec2(13.7, 4.3));
	float near_ridge = -0.075 + 0.070 * ridge_height(direction, vec2(23.6, 17.4));
	vec3 far_hills = wooded_slope(direction, elevation, far_ridge, vec3(0.23, 0.32, 0.33), haze, 0.69);
	vec3 color = mix(sky_color, far_hills, 1.0 - smoothstep(far_ridge - 0.0028, far_ridge + 0.0020, elevation));

	// Small groups of buildings rise behind the nearer green ridges.
	float lot = u * 720.0;
	float seed = fract(sin(floor(lot) * 47.53 + 2.91) * 17371.39);
	float district = smoothstep(0.43, 0.73, landscape_noise(direction * 4.5 + vec2(7.0, 4.0)));
	float roof = far_ridge + district * mix(0.001, 0.011, seed * seed);
	float facade = 1.0 - smoothstep(0.28, 0.47, abs(fract(lot) - 0.5));
	float skyline = facade * district * (1.0 - smoothstep(roof - 0.0008, roof + 0.0008, elevation));
	skyline *= smoothstep(far_ridge - 0.003, far_ridge + 0.001, elevation);
	color = mix(color, mix(far_hills, haze, 0.12 + seed * 0.18), skyline * 0.80);
	if (elevation < middle_ridge + 0.0015) {
		vec3 middle_hills = wooded_slope(direction, elevation, middle_ridge, vec3(0.19, 0.29, 0.22), haze, 0.48);
		color = mix(color, middle_hills, 1.0 - smoothstep(middle_ridge - 0.0025, middle_ridge + 0.0015, elevation));
	}
	if (elevation < near_ridge + 0.0010) {
		vec3 near_hills = wooded_slope(direction, elevation, near_ridge, foliage, haze, 0.28);
		near_hills = mix(near_hills, mix(foliage * 0.78, haze, 0.20), smoothstep(0.07, 0.14, -elevation));
		color = mix(color, near_hills, 1.0 - smoothstep(near_ridge - 0.0020, near_ridge + 0.0010, elevation));
	}
	return color;
}

void sky() {
	float u = fract(atan(EYEDIR.x,EYEDIR.z)/TAU+0.5+yaw_offset);
	float v = acos(clamp(EYEDIR.y,-1.0,1.0))/PI;
	float source_v = distant_landscape ? clamp(v * 0.89, 0.001, 0.443) : v;
	vec3 color = texture(panorama,vec2(u,source_v)).rgb;
	if (distant_landscape) {
		color = interlagos_horizon(color, u, EYEDIR.y);
	}
	float light = dot(color,vec3(.2126,.7152,.0722));
	// The directional light provides the direct solar highlight. Limit the
	// panoramic disc to avoid counting its extreme radiance twice in the car.
	color *= min(1.0,(rainy ? 4.0 : 6.0)/max(light,0.001));
	light = dot(color,vec3(.2126,.7152,.0722));
	if (rainy) {
		// Retain the photographic cloud shapes, soften the direct solar disc.
		color *= min(1.0,6.0/max(light,0.001));
		light = dot(color,vec3(.2126,.7152,.0722));
		color = mix(color,vec3(light)*vec3(.86,.92,1.0),.45);
	}
	if (night) {
		// The source panorama is already a real night exposure. Preserve its
		// distant city glow instead of flattening it into an empty dark sky.
		color = mix(color, vec3(.025, .055, .12), .18);
	}
	// Compress HDR highlights before the display tonemapper, preserving hue.
	// Apply to cached sky radiance too: static skies may display that cache.
	{
		float shoulder = rainy ? 2.0 : (night ? 1.5 : 1.0);
		color /= 1.0+light/shoulder;
		if (!rainy) {
			vec3 haze = mix(vec3(.46,.58,.70),vec3(.12,.30,.58),smoothstep(0.0,.75,EYEDIR.y));
			color = mix(color,haze,smoothstep(.8,4.0,light)*.38);
		}
		light = dot(color,vec3(.2126,.7152,.0722));
	}
	COLOR = mix(vec3(light),color,saturation)*energy;
}
