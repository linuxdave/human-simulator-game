shader_type spatial;
// Little coloured lamps on a tree. By day they are only bright; when it gets dark they shine. Each keeps its own time.
global uniform float lights_on;
varying flat vec3 tone; varying flat float own;
void vertex() { tone = COLOR.rgb; own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453); }
void fragment() { float t = 0.62 + 0.38 * sin(TIME * mix(0.8, 2.6, own) + own * 60.0); ALBEDO = tone * 0.6; ROUGHNESS = 0.15; SPECULAR = 0.6; EMISSION = tone * t * mix(0.5, 1.9, lights_on); }
