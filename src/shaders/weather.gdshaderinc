global uniform float u_time_of_day;
global uniform float u_night_glow;
global uniform float u_wetness;
global uniform float u_snow_cover;

float frost(float up) {
	return u_snow_cover * smoothstep(0.52,0.93,up);
}

vec3 weather_color(vec3 pigment,float up) {
	return mix(pigment * (1.0 - 0.13*u_wetness),vec3(0.85,0.92,1.0),0.9*frost(up));
}

float weather_finish(float polish,float up) {
	return mix(mix(polish,0.09,u_wetness),0.72,frost(up));
}
