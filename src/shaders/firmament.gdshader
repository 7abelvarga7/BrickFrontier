shader_type sky;
uniform vec3 zenith : source_color = vec3(0.08,0.42,0.8);
uniform vec3 horizon : source_color = vec3(0.75,0.85,0.95);
uniform vec3 ground : source_color = vec3(0.35,0.36,0.4);
global uniform float u_atmosphere;
global uniform float u_sun_strength;
uniform float planet_scale = 1.0;
// Ground atmosphere, daylight, sunset and weather coverage.
uniform vec4 air=vec4(1.,1.,0.,0.);
uniform vec3 sky_mix=vec3(1.0);
uniform float drift=0.;
uniform vec3 moon_dir=vec3(0.,-1.,0.);

float spark(vec2 p) {
	vec3 v=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float field(vec2 p) {
	vec2 cell=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(spark(cell),spark(cell+vec2(1.,0.)),t.x),
		mix(spark(cell+vec2(0.,1.)),spark(cell+vec2(1.)),t.x),t.y);
}
void sky() {
	vec3 d=EYEDIR;
	vec3 sky_color=mix(horizon,d.y>0.0?zenith:ground,pow(abs(d.y),0.52));
	float air_depth=air.x;
	float night=(1.-air.y*air_depth);
	if(d.y>0. && night>0.01 && !AT_CUBEMAP_PASS) {
		vec2 chart=346.*d.xz/(1.+d.y);
		vec2 cell=floor(chart);
		float rank=spark(cell);
		float star=(1.-smoothstep(0.025,0.21,length(fract(chart)-0.5)));
		float glitter=0.8+0.2*sin(2.4*drift+rank*3700.);
		sky_color+=mix(vec3(0.68,0.83,1.),vec3(1.,0.85,0.68),spark(cell+12.))
			*star*smoothstep(0.973,1.,rank)*glitter*night*sky_mix.y*smoothstep(0.,0.2,d.y)*2.1;
		float silver=max(dot(d,moon_dir),0.);
		float disk_light=smoothstep(0.99932,0.99945,silver);
		float maria=field(d.xz*123.);
		sky_color+=air_depth*vec3(0.59,0.75,1.)*(0.14*pow(silver,220.)+disk_light*(0.82+maria*0.52));
	}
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
		// Separate the warm solar horizon from the violet anti-solar side.
		float band_weight=air.z*air_depth*(1.-smoothstep(0.,0.34,abs(d.y)))*(1.-air.w);
		vec3 belt=mix(vec3(0.22,0.17,0.39),vec3(1.14,0.43,0.11),a*a);
		sky_color=mix(sky_color,belt,0.46*band_weight);
		float disc = smoothstep(0.99976,0.99988,a);
		float aureole = pow(a,64.)*0.14 + pow(a,740.)*0.31;
		sky_color+=LIGHT0_COLOR*LIGHT0_ENERGY*(aureole*sky_mix.z + 0.19*haze*pow(a,8.) + 1.4*disc);
		sky_color += vec3(0.07,0.038,0.016)*haze*max(d.y,0.)*u_sun_strength;
	}
	if(d.y>0. && air_depth>0.001 && sky_mix.x>0.) {
		// Two wind speeds shear the bright top layer across a darker base.
		vec2 uv=d.xz*2.35/(d.y+0.13);
		vec2 wind=vec2(drift*0.013,drift*0.005);
		vec2 q=uv+wind;
		// Use the broad cloud mass for environmental reflections. The camera
		// sees full detail, with a second layer and wind-sheared edges.
		float bank=field(q);
		float high=0.5;
		if (!AT_CUBEMAP_PASS) {
			bank=bank*0.58+field(q*2.13-wind*0.33)*0.29+field(q*5.2)*0.13;
			high=field(uv*vec2(1.5,6.)+wind*2.);
		} else {
			bank=0.5+(bank-0.5)*0.68;
		}
		float floor_level=0.55-air.w*0.34+(1.-sky_mix.x)*0.23;
		float cloud=smoothstep(floor_level,floor_level+0.19,bank);
		float veil=0.32*smoothstep(0.54,0.89,high);
		float rim=1.-smoothstep(floor_level+0.07,floor_level+0.24,bank);
		vec3 shade=mix(vec3(0.019,0.027,0.066),vec3(0.44,0.61,0.84),air.y);
		vec3 lit=mix(vec3(0.064,0.091,0.15),vec3(1.13,1.15,1.2),air.y);
		lit=mix(lit,vec3(1.1,0.43,0.19),air.z);
		vec3 vapor=mix(shade,lit,clamp(rim*0.66+high*0.32,0.,1.));
		// Backlit edges use the existing cloud samples and solar direction.
		if(LIGHT0_ENABLED){
			float forward_light=max(0.,dot(d,LIGHT0_DIRECTION));
			vapor+=LIGHT0_COLOR*LIGHT0_ENERGY*rim*rim*forward_light*forward_light*0.29*sky_mix.z;
		}
		vapor*=1.-air.w*0.63;
		sky_color=mix(sky_color,vapor,clamp(veil+cloud,0.,1.)*smoothstep(0.,0.16,d.y)*air_depth*min(1.,sky_mix.x));
	}
	COLOR=sky_color;
}
