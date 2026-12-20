shader_type sky;
uniform vec3 zenith : source_color = vec3(0.08,0.42,0.8);
uniform vec3 horizon : source_color = vec3(0.75,0.85,0.95);
uniform vec3 ground : source_color = vec3(0.35,0.36,0.4);
global uniform float u_atmosphere;
global uniform float u_sun_strength;
uniform float planet_scale = 1.0;
void sky() {
	vec3 d=EYEDIR;
	vec3 sky_color=mix(horizon,d.y>0.0?zenith:ground,pow(abs(d.y),0.52));
	vec3 center=normalize(vec3(0.51,1.48,-0.69));
	float facing=dot(center,d);
	if(facing>0.91) {
		vec3 east=normalize(cross(center,vec3(0.,1.,0.)));
		vec2 uv=vec2(dot(east,d),dot(cross(east,center),d))/(0.068*planet_scale);
		uv=mat2(vec2(0.954,-0.3),vec2(0.3,0.954))*uv;
		float dist=length(uv);
		float annulus=length(uv*vec2(1.,3.7));
		float band=smoothstep(1.47,1.51,annulus)*(1.-smoothstep(2.06,2.1,annulus));
		vec3 base=mix(vec3(0.93,0.62,0.27),vec3(0.7,0.86,0.97),smoothstep(1.74,1.8,annulus));
		sky_color=mix(sky_color,base,band*0.77);
		vec3 n=vec3(uv,sqrt(max(0.,1.-dist*dist)));
		vec3 tint=mix(vec3(0.045,0.24,0.42),vec3(0.11,0.55,0.73),0.5+0.5*sin(uv.y*24.));
		vec3 disk=tint*(0.39+0.75*max(dot(n,normalize(vec3(-0.7,0.6,0.4))),0.));
		disk+=vec3(0.22,0.4,0.5)*pow(1.-n.z,3.);
		sky_color=mix(sky_color,disk,1.-smoothstep(0.982,1.015,dist));
		if(uv.y<0.) sky_color=mix(sky_color,base,band*0.88);
	}
	if(LIGHT0_ENABLED){
		float a=max(dot(d,LIGHT0_DIRECTION),0.);
		// Broad forward scattering around a tight solar disc. Directional
		// energy already contains the user's sunlight multiplier.
		float haze = u_atmosphere * (1.0-smoothstep(0.0,0.48,abs(d.y)));
		float disc = smoothstep(0.99976,0.99988,a);
		float aureole = pow(a,64.)*0.14 + pow(a,740.)*0.31;
		sky_color+=LIGHT0_COLOR*LIGHT0_ENERGY*(aureole + 0.19*haze*pow(a,8.) + 1.4*disc);
		sky_color += vec3(0.07,0.038,0.016)*haze*max(d.y,0.)*u_sun_strength;
	}
	COLOR=sky_color;
}
