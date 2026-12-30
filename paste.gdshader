shader_type spatial;
render_mode cull_disabled;
uniform vec3 beads[24];
uniform int count;

float noise_at(vec2 point) {
    vec2 p = floor(point);
    vec3 v = fract(p.xyx*vec3(.1031,.1030,.0973));
    v += dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}

void fragment() {
    vec2 p = (UV-.5)*56.0;
    float border = 50.0;
    float thickness = 0.0;
    for (int i=0; i<count; ++i){
        float d = length(p-beads[i].xy)-beads[i].z*3.74;
        float blend = max(2.6-abs(border-d),0.0);
        border = min(d,border)-blend*blend/10.4;
        thickness += max(-d,0.0);
    }
    float edge = sin(p.y*3.0+sin(p.x*1.8))*sin(p.x*3.2);
    float grain = noise_at(p*9.0)-.5;
    float ripple = sin(thickness*2.6+edge*2.0+grain+sin(p.x*.9)*sin(p.y)*5.0)*.5;
    float d = border+.21*edge+grain*.42;
    vec2 q = abs(p);
    float core = max(q.x,q.y)-13.7;
    float ridge = min(q.x,q.y);
    float arm = max(max(q.x,q.y)-18.6,min(abs(ridge-11.0)-2.55,ridge-3.5));
    float overflow = max(.0, -d-3.5)*.35;
    d = max(d,min(core,arm)-overflow-.13*edge);
    if (d>0.0) discard;
    float gloss = smoothstep(-.52,0.0,d);
    ALBEDO = vec3(.115,.135,.15)*(.93+.16*grain+.09*ripple+.34*gloss);
    ROUGHNESS = .52+.12*ripple-.18*gloss;
}
