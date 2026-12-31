// The vanilla sky is thrown away; deferred1 paints ours.
#ifdef VSH
void main() { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); }
#endif
#ifdef FSH
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 o;
void main() { discard; }
#endif
