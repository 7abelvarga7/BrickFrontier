shader_type spatial;
varying vec3 point;
varying vec3 side;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	side=abs(normalize(mat3(MODEL_MATRIX)*NORMAL));
}
void fragment(){
	vec2 coord=side.y>0.5 ? point.xz : vec2(side.x>side.z?point.z:point.x,point.y-13.2);
	coord/=vec2(2.,side.y>0.5?2.:1.2);
	vec2 pixel=max(fwidth(coord),vec2(0.0001));
	vec2 edge=abs(fract(coord+0.5)-0.5);
	vec2 line=1.-smoothstep(vec2(0.002),vec2(0.011)+pixel,edge);
	float seam=max(line.x,line.y)*(1.-smoothstep(0.015,0.11,max(pixel.x,pixel.y)));
	ALBEDO=COLOR.rgb*(1.-0.26*seam);
	ROUGHNESS=0.36+seam*0.25;
}
