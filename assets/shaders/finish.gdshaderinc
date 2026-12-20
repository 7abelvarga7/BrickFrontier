// Parcel buffers hold display-space swatches. The terrain palette is already linear.
vec3 swatch(vec3 c){
	return mix(c/12.92,pow((c+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),c));
}
