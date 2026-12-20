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
	vec2 pixel=max(fwidth(coord),vec2(0.0001));
	vec2 edge=abs(fract(coord+0.5)-0.5);
	vec2 line=1.-smoothstep(vec2(0.002),vec2(0.011)+pixel,edge);
	float seam=max(line.x,line.y)*(1.-smoothstep(0.015,0.11,max(pixel.x,pixel.y)));
	vec3 finish=texture(finish_map,coord).rgb;
	vec2 slope=(finish.rg-0.5)*(1.-smoothstep(0.012,0.15,max(pixel.x,pixel.y)));
	vec3 relief=side.y>0.5?vec3(slope.x,0.,slope.y):(side.x>side.z?vec3(0.,slope.y,slope.x):vec3(slope,0.));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*relief);
	vec3 pigment=swatch(COLOR.rgb);
	if(side.y>0.9 && abs(COLOR.a-0.5)<0.01){
		float tactile=texture(road_map,fract(coord*vec2(2.,2.))*0.5+0.5).r;
		pigment*=1.-0.07*tactile*(1.-smoothstep(0.02,0.09,max(pixel.x,pixel.y)));
	}
	ALBEDO=weather_color(pigment*(1.-0.26*seam),up);
	ROUGHNESS=weather_finish(finish.b,up);
	SPECULAR=0.38+0.36*u_wetness;
}
