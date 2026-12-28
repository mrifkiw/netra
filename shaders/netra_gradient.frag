#version 460 core
// A soft gradient that drifts in place, with a little film grain. The colours
// come in as OKLab, so blends between them stay clean.
#include <flutter/runtime_effect.glsl>

precision highp float;

// NetraGradientBox sets these in this order.
uniform vec2 uRes;
uniform float uTime;
uniform float uSeed;
uniform vec3 uS0;
uniform vec3 uS1;
uniform vec3 uS2;
uniform vec3 uS3;
uniform vec3 uS4;
uniform vec3 uS5;

out vec4 fragColor;

vec2 h2(vec2 p) {
  p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
  return -1.0 + 2.0 * fract(sin(p) * 43758.5453);
}

float gn(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  return mix(
      mix(dot(h2(i), f), dot(h2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
      mix(dot(h2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
          dot(h2(i + vec2(1.0)), f - vec2(1.0)), u.x),
      u.y);
}

float fbm(vec2 p) {
  float s = 0.55 * gn(p);
  p = vec2(1.6 * p.x - 1.2 * p.y, 1.2 * p.x + 1.6 * p.y);
  return s + 0.275 * gn(p);
}

float hash(vec2 p) {
  vec3 q = fract(vec3(p.x, p.y, p.x) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

vec3 blendStop(vec3 c, vec3 next, float x) {
  float k = clamp(x, 0.0, 1.0);
  return mix(c, next, k * k * (3.0 - 2.0 * k));
}

vec3 toSRGB(vec3 c) {
  float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
  float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
  float s = c.x - 0.0894841775 * c.y - 1.291485548 * c.z;
  l = l * l * l;
  m = m * m * m;
  s = s * s * s;
  vec3 x = clamp(
      vec3(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
           -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s),
      0.0, 1.0);
  return mix(12.92 * x, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055,
             step(vec3(0.0031308), x));
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  frag.y = uRes.y - frag.y;
  vec2 p = (frag - 0.5 * uRes) / min(uRes.x, uRes.y);
  // Flows towards the top right.
  p = vec2(0.88 * p.x - 0.47 * p.y, 0.47 * p.x + 0.88 * p.y);
  vec2 q = p * 0.65 + vec2(uSeed);
  float t = uTime;

  // The fields breathe in place instead of sliding away.
  vec2 d1 = 0.63 * vec2(sin(t * 0.11) + 0.5 * sin(t * 0.047 + 1.3),
                        cos(t * 0.093) + 0.5 * cos(t * 0.061 + 2.1));
  vec2 d2 = 0.75 * vec2(cos(t * 0.071 + 0.7), sin(t * 0.083 + 2.4));
  vec2 w1 = vec2(fbm(q * 0.8 + d1), fbm(q * 0.8 + vec2(5.2, 1.3) - d1.yx));
  vec2 w2 = vec2(fbm(q + 1.1 * w1 + vec2(1.7, 9.2) + d2),
                 fbm(q + 1.1 * w1 + vec2(8.3, 2.8) - d2));
  float sweep = p.y * 0.8 + 0.22 * sin(p.x * 1.2 + w1.x * 2.0 + uSeed);
  float x = clamp(0.5 + 1.1 * fbm(q + 1.35 * w2) + 0.5 * sweep, 0.0, 1.0) * 5.0;

  vec3 c = uS0;
  c = blendStop(c, uS1, x);
  c = blendStop(c, uS2, x - 1.0);
  c = blendStop(c, uS3, x - 2.0);
  c = blendStop(c, uS4, x - 3.0);
  c = blendStop(c, uS5, x - 4.0);
  c.x += (hash(floor(frag)) - 0.5) * 0.012;

  fragColor = vec4(toSRGB(c), 1.0);
}
