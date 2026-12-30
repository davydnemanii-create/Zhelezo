shader_type spatial;
uniform vec4 finish : source_color;
uniform float polish;
uniform float rough;
varying vec3 position_mm;

float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float grain(vec2 p) {
    vec2 f = fract(p);
    vec2 i = floor(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y)-.5;
}

void vertex() {
    position_mm = VERTEX*1000.0;
}

void fragment() {
    vec2 p = position_mm.xz + vec2(.31,.61)*position_mm.y;
    float fade = 1.0-smoothstep(.16,.62,length(fwidth(p)));
    float brushed = grain(p*vec2(.36,5.0))*fade;
    float fine = grain(p*8.0)*fade;
    float broad = grain(p*.12);
    ALBEDO = finish.rgb*(.89 + .08*broad + .19*brushed + .17*fine);
    METALLIC = polish;
    ROUGHNESS = rough+.07*broad+.11*brushed+.13*fine;
}
