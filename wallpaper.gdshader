shader_type canvas_item;

// Three orbital traces echo the mark on the workshop terminal.
void fragment() {
	vec2 p = (UV - vec2(.73,.45))*vec2(1.7778,1.);
	float r = length(p);
	vec3 col = vec3(.025,.044,.041)+vec3(.01,.22,.13)*exp(-3.8*r);
	for (int i=0;i<3;i++) {
		float a = float(i)*1.0472;
		vec2 pt = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
		float d = abs(length(pt*vec2(1.,1.94))-.399);
		col += vec3(.12,.57,.38)*(.38*exp(-d*64.)+.37*exp(-d*600.));
	}
	COLOR = vec4(col,1.);
}
