global uniform float u_time_of_day;
global uniform float u_night_glow;
global uniform float u_wetness;
global uniform float u_snow_cover;
global uniform float u_abs_gloss;
global uniform float u_stud_detail;
global uniform float u_window_glow;

float frost(float up) {
	return u_snow_cover * smoothstep(0.52,0.93,up);
}

vec3 weather_color(vec3 pigment,float up) {
	return mix(pigment * (1.0 - 0.13*u_wetness),vec3(0.85,0.92,1.0),0.9*frost(up));
}

float weather_finish(float polish,float up) {
	float dry = clamp(polish + (1.0-u_abs_gloss)*0.20,0.105,0.92);
	float wet = u_wetness * (0.32 + 0.68*smoothstep(0.1,0.94,up));
	return mix(mix(dry,0.13,wet),0.72,frost(up));
}

// Low-frequency horizon tint shared by glazing, clear tiles and rain films.
// Fade out at night using the same clock that controls the city light pools.
vec3 reflected_band(float height) {
	float elevation=clamp(height*1.35,0.,1.);
	float sunset=1.-smoothstep(0.01,0.09,min(abs(u_time_of_day-0.25),abs(u_time_of_day-0.75)));
	vec3 sky=mix(vec3(0.54,0.74,0.97),vec3(0.055,0.23,0.54),elevation);
	sky=mix(sky,vec3(1.,0.43,0.14),sunset*(1.-elevation));
	sky=mix(sky,vec3(0.31,0.42,0.58),0.66*u_wetness+0.39*u_snow_cover);
	return mix(sky,vec3(0.021,0.047,0.11),u_night_glow);
}
