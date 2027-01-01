// Flüssiges Glas für die Leiste unten: Was dahinter liegt, wird leicht
// verschwommen, am Rand wie durch eine gewölbte Kante gebogen und unter der
// Linse etwas vergrößert. Alles in Bildpunkten des Bildschirms.
#version 460 core
#include <flutter/runtime_effect.glsl>

// Setzt Flutter selbst: Größe des Bilds dahinter.
uniform vec2 uSize;
// Leiste: links, oben, Breite, Höhe, dann der Eckenradius.
uniform vec4 uBar;
uniform float uBarRadius;
// Linse, gleich aufgebaut.
uniform vec4 uLens;
uniform float uLensRadius;
// Bildpunkte je logischem Punkt.
uniform float uDpr;
// 0 liegt auf, 1 vom Finger angehoben.
uniform float uLift;
// Tönung: Farbe und wie stark.
uniform vec4 uTint;
// Stärke der Unschärfe in logischen Punkten.
uniform float uFrost;

uniform sampler2D uTexture;

out vec4 fragColor;

// So oft wird das Bild dahinter für die Unschärfe gelesen.
const int POINTS = 12;

// Abstand zum Rand eines abgerundeten Rechtecks, innen negativ.
float box(vec2 p, vec4 r, float radius) {
  vec2 h = r.zw * 0.5;
  vec2 q = abs(p - (r.xy + h)) - h + radius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Richtung nach außen.
vec2 outward(vec2 p, vec4 r, float radius) {
  vec2 h = r.zw * 0.5;
  vec2 d = p - (r.xy + h);
  vec2 q = abs(d) - h + radius;
  vec2 n = (q.x > 0.0 && q.y > 0.0) ? q
      : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
  vec2 s = vec2(d.x < 0.0 ? -1.0 : 1.0, d.y < 0.0 ? -1.0 : 1.0);
  return normalize(n + 1e-5) * s;
}

// Die Kante holt das Bild von weiter innen, wie eine gewölbte Glaskante.
vec2 bend(vec2 p, vec4 r, float radius, float width, float amount) {
  float inside = -box(p, r, radius);
  if (inside >= width) return p;
  float t = clamp(1.0 - inside / width, 0.0, 1.0);
  return p - outward(p, r, radius) * amount * (1.0 - sqrt(1.0 - t * t));
}

vec3 look(vec2 p) {
  vec2 uv = clamp(p, vec2(0.5), uSize - 0.5) / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uTexture, uv).rgb;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float shortSide = min(uBar.z, uBar.w);
  vec2 q = bend(p, uBar, uBarRadius, min(16.0 * uDpr, shortSide * 0.3),
      12.0 * uDpr);

  // Unter der Linse: vergrößert und mit eigener Kante.
  float lensEdge = box(p, uLens, uLensRadius);
  float inLens = 1.0 - smoothstep(-uDpr, uDpr, lensEdge);
  if (inLens > 0.0) {
    vec2 c = uLens.xy + uLens.zw * 0.5;
    vec2 l = bend(p, uLens, uLensRadius,
        min(12.0 * uDpr, min(uLens.z, uLens.w) * 0.3), 9.0 * uDpr);
    l = c + (l - c) / (1.08 + 0.07 * uLift);
    q = mix(q, l, inLens);
  }

  // Unschärfe: Punkte auf einer Spirale um q. Teuer ist das Lesen des Bilds,
  // daher nur wenige. Jeder Bildpunkt dreht die Spirale anders, sonst sähe man
  // Schrift dahinter mehrfach als blasse Kopie.
  float radius = uFrost * uDpr;
  float turn = 6.2831853 *
      fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
  vec2 dir = vec2(cos(turn), sin(turn));
  vec3 sum = vec3(0.0);
  for (int i = 0; i < POINTS; i++) {
    sum += look(q + dir * (sqrt((float(i) + 0.5) / float(POINTS)) * radius));
    // Weiter um den goldenen Winkel.
    dir = vec2(-0.7373688 * dir.x - 0.6754903 * dir.y,
        0.6754903 * dir.x - 0.7373688 * dir.y);
  }
  vec3 color = sum / float(POINTS);

  // Etwas kräftiger, dann getönt, damit die Schrift lesbar bleibt.
  float gray = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = clamp(mix(vec3(gray), color, 1.2), 0.0, 1.0);
  color = mix(color, uTint.rgb, uTint.a);

  // Licht auf der Kante, oben links stärker.
  float inside = -box(p, uBar, uBarRadius);
  if (inside < 2.5 * uDpr) {
    float rim = 1.0 - smoothstep(0.0, 2.5 * uDpr, inside);
    vec2 n = outward(p, uBar, uBarRadius);
    float light = max(dot(n, normalize(vec2(-0.45, -1.0))), 0.0);
    float back = max(dot(n, normalize(vec2(0.45, 1.0))), 0.0);
    color += rim * (0.22 * light * light + 0.08 * back * back);
  }

  fragColor = vec4(color, 1.0);
}
