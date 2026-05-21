#version 460 core
#include <flutter/runtime_effect.glsl>

uniform float uHeight;
uniform float uWidth;

out vec4 fragColor;

void main() {
  vec2 xy = FlutterFragCoord().xy;
  vec2 uv = vec2(xy.x / max(uWidth, 1.0), xy.y / max(uHeight, 1.0));

  float wave = sin(uv.x * 6.28318 * 4.5 + uv.y * 11.0) * 0.11 + 0.35;
  float bands = cos(uv.y * 6.28318 * 3.8 + uv.x * 14.5) * 0.035;
  float ripple = clamp(wave + bands, 0.0, 1.0);
  vec3 teal = vec3(0.10, 0.36, 0.96);
  float lift = clamp(sqrt(uv.y) * ripple, 0.0, 1.0);

  vec3 rgb = teal * ripple * (0.9 + uv.y * 0.85);
  float alpha = clamp(0.42 * lift + 0.06, 0.0, 1.0);
  fragColor = vec4(rgb * alpha + rgb * (1.0 - alpha) * 0.2, alpha);
}
