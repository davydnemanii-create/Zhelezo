shader_type sky;

void sky() {
    vec3 d = EYEDIR;
    vec3 base = mix(vec3(0.08, 0.09, 0.11), vec3(0.52,0.57,0.64), smoothstep(-0.5, 0.9, d.y));
    float key = smoothstep(0.86,0.92,dot(d,normalize(vec3(-0.5, 0.9, 0.45))));
    float strip = smoothstep(0.88,0.92,d.x) * (1.0-smoothstep(0.13,0.18,abs(d.z)));
    float rim = smoothstep(0.83,0.9,-d.z) * smoothstep(0.12,0.2,d.y);
    COLOR = base + 2.8*key + vec3(2.7,2.9,3.4)*strip + vec3(2.4,2.2,1.95)*rim;
}
