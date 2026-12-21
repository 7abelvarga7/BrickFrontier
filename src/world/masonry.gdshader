shader_type spatial;
#include "res://src/shaders/weather.gdshaderinc"
#include "res://assets/shaders/finish.gdshaderinc"
uniform sampler2D finish_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D road_map : repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 side;
varying float up;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	side=abs(facing);
	up=facing.y;
}
void fragment(){
	vec2 coord=side.y>0.5 ? point.xz : vec2(side.x>side.z?point.z:point.x,point.y-13.2);
	coord/=vec2(2.,side.y>0.5?2.:1.2);
	vec2 gx=dFdx(coord);
	vec2 gy=dFdy(coord);
	vec2 pixel=max(abs(gx)+abs(gy),vec2(0.0001));
	vec2 edge=abs(fract(coord+0.5)-0.5);
	vec2 line=1.-smoothstep(vec2(0.002),vec2(0.011)+pixel,edge);
	float seam=max(line.x,line.y)*(1.-smoothstep(0.015,0.11,max(pixel.x,pixel.y)));
	vec3 finish=texture(finish_map,coord).rgb;
	vec2 slope=(finish.rg-0.5)*(1.-smoothstep(0.012,0.15,max(pixel.x,pixel.y)));
	vec3 relief=side.y>0.5?vec3(slope.x,0.,slope.y):(side.x>side.z?vec3(0.,slope.y,slope.x):vec3(slope,0.));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief*u_stud_detail);
	float footprint=max(pixel.x,pixel.y);
	float close_up=1.-smoothstep(0.055,0.28,footprint);
	float rough=finish.b;
	float film=0.;
	float asphalt=0.;
	float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 pigment=swatch(COLOR.rgb);
	if(side.y>0.9 && abs(COLOR.a-0.5)<0.01){
		float tactile=textureGrad(road_map,fract(coord*vec2(2.,2.))*0.5+0.5,gx,gy).r;
		pigment*=1.-0.07*tactile*(1.-smoothstep(0.02,0.09,max(pixel.x,pixel.y)));
	}
	// The dark street swatch gets satin tire lanes and a wetter shoulder.
	// Sidewalks and painted stripes retain their own molded plastic finish.
	vec3 delta=COLOR.rgb-vec3(0.2392,0.2667,0.3059);
	if(up>0.90 && dot(delta,delta)<0.00015){
		vec2 grid=abs(mod(point.xz+vec2(0.,60.),120.)-60.);
		float lane=abs(min(grid.x,grid.y)-3.);
		float track=(1.-smoothstep(0.12,0.47,abs(lane-1.02)))*close_up;
		float grain=fract(52.982*fract(dot(floor(point.xz*4.),vec2(0.06711,0.00584))));
		pigment*=1.0-0.09*track+(grain-0.5)*0.064*close_up;
		rough=0.49-0.13*track;
		seam*=0.42;
		if(u_wetness>0.){
			// Project in world space across intersections. Leave wheel paths drier.
			asphalt=u_wetness*close_up;
			float pool=textureGrad(road_map,point.xz/19.,gx*0.105,gy*0.105).g;
			film=smoothstep(0.47,0.68,pool-0.11*track)*u_wetness*close_up;
			pigment*=1.-film*0.18;
		}
	} else {
		float lot=fract(dot(floor(coord),vec2(0.371,0.597)));
		pigment*=1.0+(lot-0.5)*0.054*close_up;
	}
	ALBEDO=weather_color(pigment*(1.-0.26*seam*u_stud_detail),up);
	ALBEDO+=vec3(0.017,0.022,0.028)*rim*rim*rim*u_abs_gloss;
	ROUGHNESS=mix(weather_finish(rough,up),0.44,0.48*(1.-close_up));
	if(asphalt>0.){
		ROUGHNESS=mix(ROUGHNESS,0.23,asphalt)-0.134*film;
		float elevation=(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y;
		ALBEDO+=reflected_band(elevation)*film*(0.024+0.19*rim*rim);
	}
	SPECULAR=0.32+0.1*u_abs_gloss+0.26*u_wetness;
	AO=1.0-0.23*seam;
}
