shader_type canvas_item;

// Layered paper landscape for the simulated desktop.
float ridge(float x, float seed) {
	return sin(x * 4.4 + seed) * 0.092 + sin(x * 9.7 + seed*1.2) * 0.043
		+ sin(x*27.0+seed) * 0.009 + sin(x*49.0-seed) * 0.005;
}

void fragment() {
	vec2 p = UV;
	vec2 d = (p - vec2(0.72,0.33)) * vec2(1.77778,1.0);
	float r = length(d);
	vec3 col = mix(vec3(0.056,0.141,0.26), vec3(0.33,0.73,0.78),smoothstep(-0.3,0.7,p.y));
	col += 0.46 * vec3(1.0,0.67,0.36) * exp(-4.3*r);
	col = mix(col,vec3(1.0,0.875,0.66),1.0-smoothstep(0.101,0.103,r));
	for (int i=0;i<6;i++) {
		float k=float(i);
		float h=0.42+k*0.08+ridge(p.x,1.6*k+3.0);
		float u=p.y-h;
		vec3 m=mix(vec3(0.258,0.538,0.595),vec3(0.018,0.056,0.127),k*.19);
		m+=vec3(0.22,0.135,0.084)*exp(-abs(p.x-0.72)*4.9-k*.4);
		m*=1.0-0.24*smoothstep(0.0,0.18,u);
		col=mix(col,m,smoothstep(0.,.002,u));
	}
	col*=mix(0.57,1.0,smoothstep(0.,.54,p.x));
	COLOR=vec4(col,1.);
}
