#include "/lib/settings.glsl"
#ifdef VSH
in vec4 mc_Entity;
out vec2 uv;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    gl_Position = gl_ProjectionMatrix * (gl_ModelViewMatrix * gl_Vertex);
    gl_Position.xyz = vec3(gl_Position.xy / (length(gl_Position.xy) * 0.88 + 0.12), gl_Position.z * 0.25);
    if (abs(mc_Entity.x - 10008.0) < 0.5) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
}
#endif
#ifdef FSH
uniform sampler2D gtexture;
in vec2 uv;
layout(location = 0) out vec4 o;
void main() {
    o = texture(gtexture, uv);
    if (o.a < 0.1) discard;
}
#endif
