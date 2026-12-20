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
