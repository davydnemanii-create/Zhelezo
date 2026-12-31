shader_type spatial;
varying vec2 uv_mm;
void vertex(){ uv_mm = VERTEX.xz*1000.; }

float hash(vec2 p){
    vec3 v = fract(p.xyx*vec3(.1031,.1030,.0973));
    v += dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
    vec2 q = floor(p), f = smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(hash(q),hash(q+vec2(1.,0.)),f.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),f.x),f.y);
}
void fragment(){
    vec2 p = uv_mm;
    float plank = floor((p.y+509.)/164.);
    p.x += plank*311.;
    float wave = noise(p*vec2(.003,.01));
    p.y += 14.*wave + 2.*noise(p*vec2(.014,.04));
    float fibers = noise(p*vec2(.011,.37))*.31+noise(p*vec2(.07,1.6))*.14;
    float rings = sin(p.y*.38+wave*15.)*.036;
    float g = fibers + rings + wave*.22+hash(vec2(plank))*.24;
    ALBEDO = mix(vec3(.056,.025,.015), vec3(.29,.13,.066), g);
    ROUGHNESS = .53+fibers*.25;
}
