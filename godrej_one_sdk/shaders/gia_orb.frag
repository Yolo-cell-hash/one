#version 460 core

// Gia's orb: a glowing pink core inside folded veils of violet, magenta and
// blue light. Its colours run right to the edge, with no dark glass around
// them. Drawn from the still image's look.

#include <flutter/runtime_effect.glsl>

precision highp float;

// The painted square's side, and the orb's radius inside it.
uniform float uSide;
uniform float uRadius;

// Where the motion is, 0 to 2*pi. Everything below turns a whole number of
// times over that, so the loop has no seam.
uniform float uPhase;

// How much light spills past the ball, 0 to 1.
uniform float uHalo;

// The heartbeat: how swollen the orb is, 0 to 1, and how far through the beat
// it is, 0 to 1.
uniform float uPulse;
uniform float uBeat;

out vec4 fragColor;

const vec3 DEEP = vec3(0.330, 0.130, 0.800);
const vec3 EDGE_WARM = vec3(0.600, 0.300, 0.980);
const vec3 EDGE_COOL = vec3(0.360, 0.500, 1.000);
const vec3 VIOLET = vec3(0.400, 0.200, 0.960);
const vec3 MAGENTA = vec3(0.920, 0.250, 0.960);
const vec3 AZURE = vec3(0.260, 0.580, 1.000);

// How far a softly folded outline strays at angle a. Mixing folds of
// different counts keeps it from ever looking like a regular star.
float folds(float a, float five, float three, float two) {
  return 0.40 * sin(5.0 * a + five) + 0.36 * sin(3.0 * a + three) +
         0.24 * sin(2.0 * a + two);
}

// Light added by one veil whose edge is d inside of here (negative: outside):
// a fine bright rim, and a glow falling away inward with a weave in it.
vec3 veil(float d, vec3 tint, float bright, float weave) {
  float inside = smoothstep(-0.012, 0.012, d);
  float rim = exp(-abs(d) * 48.0);
  float bloom = exp(-abs(d) * 15.0);
  float body = inside * (0.16 + 0.26 * exp(-max(d, 0.0) * 6.0));
  body *= 1.0 - weave * 0.30 * (0.5 + 0.5 * sin(d * 150.0));
  return tint * (body + bloom * 0.16 * bright + rim * 0.75 * bright) +
         vec3(0.22 * rim * rim * bright);
}

void main() {
  vec2 p = (FlutterFragCoord().xy - 0.5 * uSide) / uRadius;
  float px = 1.0 / uRadius;
  float r = length(p);
  float t = uPhase;

  float breath = uPulse;

  // Outside the ball: a faint violet halo that swells with the beat.
  float reach = max(r - 1.0, 0.0);
  float halo = exp(-reach * (11.0 - 4.5 * breath)) * (0.14 + 0.30 * breath) *
               (1.0 - smoothstep(0.20, 0.40, reach)) * uHalo;
  vec4 outside = vec4(vec3(0.62, 0.30, 0.98) * halo, halo);

  float ball = 1.0 - smoothstep(1.0 - max(0.035, 1.5 * px), 1.0, r);
  if (ball <= 0.0) {
    fragColor = outside;
    return;
  }

  // The glass bends what is near its edge, which gives the light depth.
  vec2 q = p * (1.0 - 0.06 * (1.0 - r * r));

  // The veils float around centres of their own.
  vec2 q1 = q - 0.050 * vec2(sin(2.0 * t), cos(3.0 * t));
  vec2 q2 = q - 0.070 * vec2(cos(3.0 * t + 1.0), sin(2.0 * t + 0.5));
  vec2 q3 = q - 0.070 * vec2(sin(3.0 * t + 3.5), cos(2.0 * t + 2.0));
  vec2 qc = q - 0.045 * vec2(cos(2.0 * t + 2.6), sin(3.0 * t + 1.2));

  float a = atan(q.y, q.x + 1e-5);
  float a1 = atan(q1.y, q1.x + 1e-5);
  float a2 = atan(q2.y, q2.x + 1e-5);
  float a3 = atan(q3.y, q3.x + 1e-5);
  float ac = atan(qc.y, qc.x + 1e-5);
  float s = length(qc);

  // The weave is only drawn where it is wider than a few pixels.
  float weave = smoothstep(55.0, 110.0, uRadius);

  // Which side of the ball faces the blue light: one side, slowly circling.
  float cool = smoothstep(-0.35, 1.0, sin(a + 1.2 + t));
  float swell = 0.050 * breath;

  vec3 col = mix(DEEP, mix(EDGE_WARM, EDGE_COOL, cool), smoothstep(0.55, 1.0, r));

  float d1 = 0.900 + swell - length(q1) +
             0.150 * folds(a1, 0.4 + 3.0 * t, 1.1 - 2.0 * t, 2.0 * t);
  float d2 = 0.810 + swell - length(q2) +
             0.185 * folds(a2, 3.4 - 4.0 * t, 2.6 + 3.0 * t, 1.0 - 2.0 * t);
  float d3 = 0.780 + swell - length(q3) +
             0.165 * folds(a3, 5.2 + 4.0 * t, 0.2 - 3.0 * t, 3.0 + 2.0 * t);

  // Each rim catches the light along part of its length only.
  float l1 = 0.35 + 0.35 * sin(a1 * 2.0 + 1.0 + 2.0 * t);
  float l2 = 0.45 + 0.45 * sin(a2 * 2.0 - 0.6 - 3.0 * t);
  float l3 = 0.45 + 0.45 * sin(a3 + 3.6 - 2.0 * t);

  col += veil(d1, mix(VIOLET, AZURE, 0.80 * cool), l1, weave) * 0.80;
  col += veil(d2, mix(MAGENTA, VIOLET, 0.60 - 0.40 * l2), l2, weave) * 0.78;
  col += veil(d3, mix(MAGENTA, AZURE, 0.25 + 0.75 * cool), l3, weave) * 0.80;

  // The core: an uneven, breathing shape of vivid pink light.
  float d = 0.570 + 0.085 * breath - s +
            0.085 * folds(ac, 2.4 + 3.0 * t, 5.1 - 2.0 * t, 0.7 + 2.0 * t);
  float fill = smoothstep(-0.02, 0.06, d);

  // Slow clouds inside it, from hot magenta to pale orchid.
  float cloud = sin(q.x * 4.0 + 3.0 * t + 1.7 * sin(q.y * 3.3 - 2.0 * t)) *
                sin(q.y * 4.4 - 2.0 * t + 1.4 * sin(q.x * 3.1 + 4.0 * t));
  vec3 heart = mix(vec3(0.945, 0.350, 0.945), vec3(0.930, 0.610, 0.935),
                   0.5 + 0.5 * cloud);
  heart = mix(heart, vec3(0.640, 0.640, 0.985),
              0.60 * cool * smoothstep(0.15, 0.55, s));
  heart *= 1.0 - 0.05 * weave * sin(s * 190.0);
  col = mix(col, heart, fill * 0.95);

  // Its edge burns white along two uneven stretches, fine everywhere else.
  float arc = smoothstep(-0.55, 1.0,
                         0.65 * sin(ac * 2.0 + 1.1 - 2.0 * t) +
                         0.35 * sin(ac * 3.0 + 0.4 + 3.0 * t));
  vec3 flare = mix(vec3(1.0, 0.72, 1.0), vec3(0.62, 0.90, 1.0), cool);
  float wide = exp(-abs(d) * mix(30.0, 9.5, arc));
  col += flare * wide * (0.20 + 0.66 * arc + 0.30 * breath);
  col += vec3(exp(-abs(d) * 55.0) * (0.35 + 0.65 * arc));

  // Each beat sends a soft wave of light from the core out to the glass.
  float wave = smoothstep(0.06, 0.20, uBeat) * (1.0 - smoothstep(0.35, 0.72, uBeat));
  float front = mix(0.58, 1.06, smoothstep(0.06, 0.72, uBeat));
  col += mix(vec3(0.72, 0.36, 1.0), AZURE, 0.6 * cool) *
         exp(-abs(r - front) * 16.0) * wave * 0.75 * uHalo;

  // A soft reflection of the room at the upper left.
  vec2 h = p - vec2(-0.42, -0.68);
  col += vec3(0.75, 0.80, 1.0) * 0.12 * exp(-dot(h, h) * 24.0);

  // Colours stay true up to bright, then ease into white.
  vec3 over = max(col - 0.80, 0.0);
  col = min(col, 0.80) + 0.20 * (1.0 - exp(-over * 5.0));

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * ball + outside * (1.0 - ball);
}
