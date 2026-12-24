// world.glsl: HOW "Tilly's Last Turn" LOOKS. Every thing is drawn by this code.
// The camera in index.html calls six things from this file:
//   ground(xz)       height of the stage floor (story.js reads it too)
//   map(p)           distance to the nearest thing, and which thing it is
//   material(p,n,id) colour, roughness, light of that thing
//   sky(d)           cold light from far away, and the fog colour
//   lampColor()      the one warm light (Tilly's clockwork key). Its place is uLight
//   sparks(o,d,t)    dust and tiny lights in the air
// Every value story.js returns in pose() arrives here as a uniform with a "u" in front.

uniform float uTime, uGlow, uExpose, uBloom, uWake;
uniform float uFrost, uSnap, uTownDark, uRelight, uTownAmb, uDawn, uChime;
uniform float uKeyInBack, uHeart, uClockGlow, uScarf, uTail;
uniform float uHourAng, uMinAng, uGearA, uGearB, uCrankOn;
uniform vec3 uLight, uKeyPos, uBodyPos, uHeadPos, uShoulderL, uShoulderR, uHandL, uHandR;
uniform vec3 uFootL, uFootR, uBrokenPos, uCrankHub, uCrankHandle;
uniform mat3 uBody, uHead, uKeyRot, uFootLTurn, uFootRTurn, uBrokenRot;
uniform vec4 uFace;                 // open, sad, happy, bright
uniform vec2 uGaze;                 // left-right, up-down, in radians

const float FOG = .030;
const vec3 WARM = vec3(1., .50, .17), WARM2 = vec3(1., .74, .42), COLD = vec3(.18, .34, .58), DAWN = vec3(1., .66, .36);
const float STAGE = 1., TOWN = 2., CLOCK = 3., RIM = 4., HAND = 5., GEAR = 6., BODY = 7., HEAD = 8., EARIN = 9.,
            EYE = 10., NOSE = 11., SCARF = 12., FOOT = 13., TAIL = 14., KEY = 15., CRANK = 16., ARM = 17., BROKEN = 18., HUB = 19.;
const vec3 CLKP = vec3(0., 3.22, -3.08);
const vec3 GEAR_A = vec3(-1.04, 1.42, -1.72), GEAR_B = vec3(1.06, 2.12, -2.04);
const float TOWNZ = -4.90;

// ---------- small tools ----------
float hash(ivec3 q) { uint n = uint(q.x) * 1597334677u ^ uint(q.y) * 3812015801u ^ uint(q.z) * 2798796415u; n = (n ^ (n >> 15)) * 2246822519u; n ^= n >> 13; return float(n >> 8) / 16777216.; }
float hash(vec2 c) { return hash(ivec3(c, 7)); }
float noise(vec2 p) {
  ivec3 i = ivec3(floor(p), 3); vec2 f = fract(p); f *= f * (3. - 2. * f); ivec2 e = ivec2(1, 0);
  return mix(mix(hash(i), hash(i + e.xyy), f.x), mix(hash(i + e.yxy), hash(i + e.xxy), f.x), f.y);
}
float noise(vec3 p) {
  ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f *= f * (3. - 2. * f); ivec2 e = ivec2(1, 0);
  return mix(mix(mix(hash(i), hash(i + e.xyy), f.x), mix(hash(i + e.yxy), hash(i + e.xxy), f.x), f.y),
             mix(mix(hash(i + e.yyx), hash(i + e.xyx), f.x), mix(hash(i + e.yxx), hash(i + e.xxx), f.x), f.y), f.z);
}
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.) / length(p / (r * r)); }
float stick(vec3 p, vec3 a, vec3 b, float ra, float rb) { vec3 q = p - a, d = b - a; float s = clamp(dot(q, d) / dot(d, d), 0., 1.); return length(q - d * s) - mix(ra, rb, s); }
void add(inout vec2 r, float d, float id) { if (d < r.x) r = vec2(d, id); }
vec2 turn2(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x + s * p.y, c * p.y - s * p.x); }
mat3 turned(float turn, float lean, float roll) {
  float a = sin(turn), b = cos(turn), c = sin(lean), d = cos(lean), e = sin(roll), f = cos(roll);
  return mat3(b * f + a * c * e, d * e, -a * f + b * c * e, -b * e + a * c * f, d * f, a * e + b * c * f, a * d, -c, b * d);
}

// ---------- the stage ----------
float ground(vec2 p) { return 0.; }

float sdStage(vec3 p) {
  float r = length(p.xz);
  vec2 d = vec2(r - 1.56, abs(p.y + .17) - .17);
  return min(max(d.x, d.y), 0.) + length(max(d, 0.));
}

float sdGear(vec3 q, float R, float teeth, float ang) {
  q.xy = turn2(q.xy, ang);
  float r = length(q.xy), a = atan(q.y, q.x);
  float tooth = smoothstep(-.35, .35, cos(a * teeth));
  float outer = R * (.85 + .15 * tooth);
  float d = r - outer;
  d = max(d, -(r - R * .16));                                    // centre hole
  for (int i = 0; i < 5; i++) {                                  // five round windows in the gear
    float a0 = float(i) * 1.25664 + (R > .7 ? .3 : 0.);
    vec2 c = vec2(cos(a0), sin(a0)) * R * .56;
    d = max(d, -(length(q.xy - c) - R * .20));
  }
  return max(d * .8, abs(q.z) - .105);
}

float sdClock(vec3 p, inout vec2 r) {
  vec3 q = p - CLKP;
  float bd = length(q) - 1.7; if (bd > .12) { r.x = min(r.x, bd); return bd; }
  add(r, max(length(q.xy) - 1.235, abs(q.z) - .10), CLOCK);
  add(r, max(abs(length(q.xy) - 1.32) - .085, abs(q.z) - .185) * .9, RIM);
  // the two hands, in the plane of the dial
  vec3 hq = q; hq.z -= .205;
  for (int i = 0; i < 2; i++) {
    float a = i == 0 ? uHourAng : uMinAng, len = i == 0 ? .68 : 1.02, th = i == 0 ? .060 : .044;
    vec2 dir = vec2(sin(a), cos(a)), side = vec2(dir.y, -dir.x);
    float u = dot(hq.xy, dir), v = dot(hq.xy, side);
    float uc = clamp(u, -.14, len), w = mix(th, th * .45, clamp(u / len, 0., 1.));
    float dd = length(vec2(u - uc, v)) - w;
    add(r, max(dd, abs(hq.z) - .035) * .9, HAND);
  }
  add(r, length(hq - vec3(0., 0., .015)) - .105, RIM);
  return bd;
}

void tilly(vec3 p, inout vec2 r) {
  float bd = length(p - uBodyPos - vec3(0., .88, 0.)) - 1.22;
  if (bd > .25) { r.x = min(r.x, bd); return; }
  vec3 b = (p - uBodyPos) * uBody;
  add(r, ball(b - vec3(0., .64, 0.), vec3(.35, .45, .32)) * .88, BODY);
  // teal scarf, with a loose end in front
  vec3 sq = b - vec3(0., .995, 0.);
  add(r, (length(vec2(length(sq.xz) - .265, sq.y)) - .058) * .85, SCARF);
  vec3 s0 = vec3(-.185, .985, .195), s1 = vec3(-.26 + uScarf * .05, .79, .27), s2 = vec3(-.29 + uScarf * .11, .58, .30);
  add(r, min(stick(b, s0, s1, .056, .050), stick(b, s1, s2, .050, .037)) * .9, SCARF);
  // long tail curling behind her
  vec3 t0 = vec3(.0, .36, -.30), t1 = vec3(.0 + uTail * .04, .25, -.52), t2 = vec3(.25 + uTail * .10, .21, -.66),
       t3 = vec3(.45 + uTail * .17, .34, -.58), t4 = vec3(.51 + uTail * .23, .53, -.41);
  add(r, min(min(stick(b, t0, t1, .045, .038), stick(b, t1, t2, .038, .031)),
             min(stick(b, t2, t3, .031, .024), stick(b, t3, t4, .024, .014))) * .85, TAIL);
  // feet (ball of the foot is the locked point)
  vec3 fL = (p - uFootL) * uFootLTurn, fR = (p - uFootR) * uFootRTurn;
  add(r, min(ball(fL - vec3(0., .060, .025), vec3(.095, .060, .165)),
             ball(fR - vec3(0., .060, .025), vec3(.095, .060, .165))) * .85, FOOT);
  // arms and paws
  add(r, min(stick(p, uShoulderL, uHandL, .070, .055), length(p - uHandL) - .080) * .9, ARM);
  add(r, min(stick(p, uShoulderR, uHandR, .070, .055), length(p - uHandR) - .080) * .9, ARM);

  // head
  vec3 q = (p - uHeadPos) * uHead;
  float hd = length(q) - .52;
  if (hd < .15) {
    float head = smin(ball(q, vec3(.295, .285, .28)), ball(q - vec3(0., -.055, .215), vec3(.185, .155, .20)), .10);
    add(r, head * .88, HEAD);
    for (int i = 0; i < 2; i++) {
      float s = float(i) * 2. - 1.;
      add(r, ball(q - vec3(s * .235, .275, -.035), vec3(.130, .180, .058)) * .88, HEAD);
      add(r, ball(q - vec3(s * .245, .270, .010), vec3(.082, .125, .036)) * .85, EARIN);
      float op = clamp(uFace.x, 0., 1.15);
      vec3 er = vec3(.064, max(.012, .072 * op), .050);
      add(r, ball(q - vec3(s * .135, .060, .252), er) * .85, EYE);
    }
    add(r, length(q - vec3(0., -.038, .425)) - .050, NOSE);
  } else r.x = min(r.x, hd);
}

float sdKeyB(vec3 q) {
  float ring = length(vec2(length(q.xy) - .112, q.z)) - .032;
  float shaft = stick(q, vec3(0., 0., -.02), vec3(0., 0., .42), .036, .026);
  vec3 b1 = q - vec3(.052, 0., .355); float bit1 = max(max(abs(b1.x) - .032, abs(b1.y) - .022), abs(b1.z) - .050);
  vec3 b2 = q - vec3(.068, 0., .285); float bit2 = max(max(abs(b2.x) - .026, abs(b2.y) - .019), abs(b2.z) - .032);
  return min(min(ring, shaft), min(bit1, bit2));
}

vec2 map(vec3 p) {
  vec2 r = vec2(sdStage(p), STAGE);
  add(r, p.z - TOWNZ, TOWN);
  sdClock(p, r);
  float gd = length(p - GEAR_A) - .92; if (gd < .2) add(r, sdGear(p - GEAR_A, .66, 11., uGearA), GEAR); else r.x = min(r.x, gd);
  gd = length(p - GEAR_B) - 1.08; if (gd < .2) add(r, sdGear(p - GEAR_B, .80, 15., uGearB), GEAR); else r.x = min(r.x, gd);
  tilly(p, r);

  // the warm clockwork key
  vec3 kq = (p - uKeyPos) * uKeyRot; float kb = length(kq) - .55;
  if (kb < .15) add(r, sdKeyB(kq) * .85, KEY); else r.x = min(r.x, kb);

  // crank: the hub set in the clock wall, the axle behind it, the arm and its red grip, and the piece that snaps off
  float hub = max(length(p.xy - uCrankHub.xy) - .134, abs(p.z - uCrankHub.z) - .072) * .85;
  add(r, hub, HUB);
  add(r, stick(p, uCrankHub, uCrankHub + vec3(.18, .35, -2.65), .056, .105) * .9, HUB);
  if (uCrankOn > .01) {
    add(r, stick(p, uCrankHub, uCrankHandle, .062, .048) * .9, CRANK);
    add(r, length(p - uCrankHandle) - .098, CRANK);
  }
  if (uSnap > .01) {
    vec3 bq = (p - uBrokenPos) * uBrokenRot; float bb = length(bq) - .38;
    if (bb < .15) {
      float piece = min(length(bq) - .094, stick(bq, vec3(0., -.025, 0.), vec3(0., -.24, 0.), .050, .040) * .9);
      add(r, piece, BROKEN);
    } else r.x = min(r.x, bb);
  }
  return r;
}

// ---------- surfaces ----------
struct Mat { vec3 color; float rough, wet, thin; vec3 emit; vec3 n; };
vec3 bump(vec3 n, vec3 p, float size, float amount) {
  p /= size; float k = noise(p); vec3 g = vec3(noise(p + vec3(.1, 0, 0)), noise(p + vec3(0, .1, 0)), noise(p + vec3(0, 0, .1))) - k;
  return normalize(n - amount * 10. * (g - n * dot(g, n)));
}
vec3 lampColor() { return WARM * uGlow * 6.0; }

Mat townMat(vec3 p, vec3 n) {
  Mat m = Mat(vec3(.05), .8, 0., 0., vec3(0), n);
  float x = p.x, y = p.y;
  // narrow crooked rooftops, built from columns
  float bw = .31, bx = (x + 5.0) / bw, bi = floor(bx), fx = fract(bx);
  float hgt = hash(vec2(bi, 13.)), top = -1.28 + 3.20 * (hgt * hgt * .58 + hgt * .42) + .24 * (1. - abs(fx * 2. - 1.));
  float bmask = smoothstep(top + .015, top - .015, y);
  float brick = noise(vec2(x * 26., y * 26.)) * .5 + noise(vec2(x * 71., y * 7.)) * .5;
  float roof = smoothstep(top + .035, top - .01, y) * smoothstep(top - .16, top - .035, y);
  vec3 wall = mix(vec3(.048, .070, .118), vec3(.094, .118, .170), hgt) * (.64 + .42 * brick);
  wall *= .72 + .38 * smoothstep(-1.25, 1.2, y);
  wall += COLD * roof * .52;
  // sky behind the roofs: a little lighter near the horizon so the dark roofs read
  vec3 skyc = mix(vec3(.058, .096, .180), vec3(.010, .022, .060), smoothstep(-1.1, 4.4, y));
  vec2 sc = floor(vec2(x, y) * 22.); float star = step(.992, hash(sc)) * smoothstep(.3, .8, fract(x * 22.)) * smoothstep(.3, .8, fract(y * 22.));
  skyc += vec3(.65, .78, 1.) * star * (.35 + .3 * noise(vec2(x * 3., y * 3. + uTime * .1))) * (1. - uDawn);
  vec3 dawnc = mix(vec3(.34, .17, .16), vec3(.98, .52, .27), smoothstep(2.8, -1.2, y));
  skyc = mix(skyc, dawnc * 1.15, uDawn);
  vec3 col = mix(skyc, wall, bmask);
  vec3 em = vec3(0);
  // small windows, aligned to each house
  float wy = (y + 1.8) / .155 + .37 * hash(vec2(bi, 5.)) + .17;
  vec2 cell = vec2(floor(x / .102), floor(wy));
  vec2 fw = vec2(fract(x / .102), fract(wy));
  float inside = smoothstep(.27, .32, fw.x) * smoothstep(.73, .68, fw.x) * smoothstep(.27, .32, fw.y) * smoothstep(.73, .68, fw.y);
  float edge = smoothstep(.11, .17, fx) * smoothstep(.89, .83, fx) * step(y, top - .10);
  float wh = hash(cell * 1.31 + bi * 17.7);
  float w2 = hash(cell * 2.17 + bi * 5.3 + 11.);
  float onNight = step(uTownDark, wh * .94 + .025);
  float onDawn = smoothstep(w2, w2 + .045, uRelight);
  float lit = mix(onNight, onDawn, step(.001, uRelight));
  float under = smoothstep(-.30, -.95, y);
  float win = inside * edge * bmask * (1. - .95 * under);
  vec3 wc = mix(vec3(1., .50, .16), vec3(1., .80, .46), wh);
  float bright = 1.3 + 1.5 * uRelight + .15 * sin(uTime * 1.7 + wh * 30.) * (1. - step(.01, uRelight) * .5);
  em += win * lit * wc * bright;
  col = mix(col, vec3(.010, .014, .028), win * bmask);
  // faint sills catch the cold moonlight, even when every room is dark
  float sill = smoothstep(.02, .0, abs(fw.y - .25)) * smoothstep(.18, .30, fw.x) * smoothstep(.82, .70, fw.x) * edge * bmask;
  col += COLD * sill * .16 * (1. - uDawn * .7);
  // a soft warm haze around the lit windows
  col += win * lit * vec3(.35, .16, .05) * .5;
  col = mix(col, vec3(.018, .028, .050), under * .9); em *= 1. - under * .96;
  m.color = col; m.emit = em; m.rough = .8;
  return m;
}

Mat material(vec3 p, vec3 n, float id) {
  Mat m = Mat(vec3(.2), .6, .02, 0., vec3(0), n); float k = noise(p * 4.), f = noise(p * 30.);
  if (id == STAGE) {
    vec2 q = p.xz; float r = length(q);
    float plank = smoothstep(.42, .49, abs(fract(q.x * 4.2 + .13 * sin(q.y * 7.)) - .5));
    m.color = mix(vec3(.115, .070, .040), vec3(.060, .036, .022), plank) * (.75 + .35 * noise(q * 8.));
    m.color *= .7 + .3 * smoothstep(1.55, .5, r);
    // a brass ring inlaid near the edge
    float ring = smoothstep(.035, .012, abs(r - 1.40)) + .55 * smoothstep(.022, .006, abs(r - 1.475));
    m.color = mix(m.color, vec3(.42, .28, .10), ring);
    m.rough = mix(.55, .28, ring); m.wet = .03;
    // frost creeping over the edge of the floor
    float fr = smoothstep(.55, .9, noise(q * 3. + 4.) + .35 * uFrost + .35 * smoothstep(.9, 1.5, r)) * uFrost;
    m.color = mix(m.color, vec3(.48, .66, .82), fr * .45);
  } else if (id == TOWN) { return townMat(p, n); }
  else if (id == CLOCK) {
    vec3 q = p - CLKP; float r = length(q.xy), a = atan(q.x, q.y);
    vec3 dial = mix(vec3(.74, .70, .57), vec3(.86, .82, .68), noise(q.xy * 5.));
    float hstep = 6.28318 / 12., mstep = 6.28318 / 60.;
    float ha = abs(fract(a / hstep + .5) - .5) * hstep * r, ma = abs(fract(a / mstep + .5) - .5) * mstep * r;
    float hmark = smoothstep(.036, .024, ha) * smoothstep(.96, 1.00, r) * smoothstep(1.16, 1.12, r);
    float mmark = smoothstep(.018, .010, ma) * smoothstep(1.09, 1.12, r) * smoothstep(1.20, 1.17, r);
    float rings = smoothstep(.018, .008, abs(r - .94)) + smoothstep(.014, .006, abs(r - .50)) + smoothstep(.020, .009, abs(r - 1.225));
    float mark = clamp(hmark + .65 * mmark + .8 * rings, 0., 1.);
    vec3 dark = vec3(.055, .060, .075);
    dial = mix(dial, dark, mark * .88);
    // little brass studs at the half-hours
    float stud = 0.;
    for (int i = 0; i < 4; i++) { float sa = float(i) * 1.5708; stud += smoothstep(.070, .050, length(q.xy - vec2(sin(sa), cos(sa)) * .70)); }
    dial = mix(dial, vec3(.52, .34, .10), clamp(stud, 0., 1.));
    m.color = dial; m.rough = .42; m.thin = .15;
    float ripple = .5 + .5 * sin((r - uTime * 1.4) * 26.);
    m.emit = dial * (.10 + .08 * uClockGlow) * (1. - mark * .7);
    m.emit += WARM * (uChime * (.30 + .45 * ripple) + .12 * uClockGlow) * smoothstep(.55, 1.15, r);
    float fr = smoothstep(.45, .85, noise(q.xy * 6. + 11.)) * uFrost * smoothstep(2.7, 3.4, p.y) * smoothstep(.72, 1.1, r);
    m.color = mix(m.color, vec3(.62, .80, .95), fr * .6); m.emit += COLD * fr * .35;
  } else if (id == RIM) {
    m.color = mix(vec3(.42, .27, .09), vec3(.72, .50, .20), noise(p * 16.)) * (.7 + .5 * f);
    float bolt = smoothstep(.45, .2, abs(fract(atan(p.x - CLKP.x, p.y - CLKP.y) / 6.28318 * 12. + .5) - .5));
    m.color *= 1. - .35 * bolt * smoothstep(.12, .0, abs(length(p.xy - CLKP.xy) - 1.32));
    m.rough = .28; m.wet = .06;
    m.emit = WARM * (uChime * .55 + .10 * uClockGlow) * (.55 + .45 * bolt);
    float fr = smoothstep(.48, .85, noise(p * 9. + 3.)) * uFrost;
    m.color = mix(m.color, vec3(.56, .76, .93), fr * .6);
  } else if (id == HAND) {
    m.color = vec3(.060, .075, .105) * (.8 + .4 * f); m.rough = .28; m.wet = .05;
    m.emit = vec3(.75, .82, .95) * .05;
  } else if (id == GEAR) {
    float ang = length(p - GEAR_A) < length(p - GEAR_B) ? uGearA : uGearB; vec3 c = length(p - GEAR_A) < length(p - GEAR_B) ? GEAR_A : GEAR_B;
    vec3 q = p - c; q.xy = turn2(q.xy, ang); float r = length(q.xy), a = atan(q.y, q.x);
    float groove = .5 + .5 * sin(r * 85. + 2. * sin(a * 8.));
    vec3 brass = mix(vec3(.26, .15, .055), vec3(.62, .40, .14), smoothstep(.25, .8, noise(p * 5.) * .6 + groove * .5));
    brass = mix(brass, vec3(.78, .58, .28), smoothstep(.80, .97, r / (length(p - c) > 0. ? (.66 + .2 * smoothstep(.5, 1., r)) : 1.)));
    float rust = smoothstep(.55, .8, noise(p * 11. + 2.)); brass = mix(brass, vec3(.16, .085, .045), rust * .5);
    m.color = brass; m.rough = .30; m.wet = .05; m.thin = .08;
    float fr = smoothstep(.36, .74, noise(p * 6.5 + 3.) + .25 * noise(p * 23.)) * uFrost;
    m.color = mix(m.color, vec3(.60, .80, .96), fr * .72);
    m.emit = COLD * fr * (.30 + .25 * uWake) + WARM * (uChime * .10 + .05 * uWake) * smoothstep(.0, .12, q.z);
  } else if (id == BODY) {
    vec3 q = (p - uBodyPos) * uBody;
    vec3 fur = mix(vec3(.34, .17, .085), vec3(.54, .30, .15), noise(vec2(atan(q.x, q.z) * 5., q.y * 22.)));
    float belly = smoothstep(.10, .22, q.z) * smoothstep(.31, .17, length(vec2(q.x * .95, (q.y - .58) * 1.15)));
    vec3 col = mix(fur, vec3(.86, .73, .54), belly * .9);
    // three brass buttons on her little jacket
    vec3 bt = vec3(0., 0., 0.036);
    float b3 = min(length(q - vec3(0., .82, .305)), min(length(q - vec3(0., .69, .325)), length(q - vec3(.0, .56, .320))));
    float button = smoothstep(.045, .030, b3) * smoothstep(.15, .25, q.z);
    col = mix(col, vec3(.58, .38, .11), button);
    // the keyhole in her back
    float sock = length(vec2(q.x, q.y - .70)); float backm = smoothstep(-.12, -.25, q.z);
    float hole = smoothstep(.085, .060, sock) * backm;
    float ring = smoothstep(.032, .012, abs(sock - .102)) * backm;
    col = mix(col, vec3(.015, .012, .016), hole);
    col = mix(col, vec3(.42, .27, .10), ring);
    m.color = col; m.rough = .55; m.wet = .025; m.thin = .22; m.n = bump(n, p, .035, .05);
    m.emit = WARM * ring * uHeart * (1.3 + 1.7 * uHeart) + WARM * hole * uHeart * .25;
  } else if (id == HEAD) {
    vec3 q = (p - uHeadPos) * uHead;
    vec3 fur = mix(vec3(.34, .17, .085), vec3(.54, .30, .15), noise(vec2(atan(q.x, q.z) * 5., q.y * 22.)));
    float muz = smoothstep(.16, .30, q.z) * smoothstep(.06, -.09, q.y);
    vec3 col = mix(fur, vec3(.88, .76, .58), muz * .9);
    float cheek = smoothstep(.14, .05, length(q.xy - vec2(sign(q.x) * .175, -.005))) * smoothstep(.15, .22, q.z);
    col = mix(col, vec3(.82, .38, .32), cheek * (.20 + .45 * clamp(uFace.z, 0., 1.)));
    // eyelid line: a soft dark edge around each eye
    float ed = length(vec2(abs(q.x) - .135, q.y - .060)) - .086;
    col *= 1. - .35 * smoothstep(.018, .0, abs(ed)) * smoothstep(.15, .22, q.z);
    m.color = col; m.rough = .52; m.wet = .025; m.thin = .25; m.n = bump(n, p, .04, .04);
  } else if (id == EARIN) {
    vec3 q = (p - uHeadPos) * uHead;
    float rr = length(vec2(abs(q.x) - .245, q.y - .270));
    m.color = mix(vec3(.82, .40, .35), vec3(.92, .58, .50), smoothstep(.10, .02, rr)); m.rough = .6; m.thin = .45;
  } else if (id == EYE) {
    vec3 q = (p - uHeadPos) * uHead; float op = clamp(uFace.x, 0., 1.15);
    vec3 ec = vec3(sign(q.x) * .135, .060, .252), er = vec3(.064, max(.012, .072 * op), .050);
    vec3 v = normalize((q - ec) / er);
    vec2 g = vec2(sin(uGaze.x), sin(uGaze.y) * .8);
    vec2 d = v.xy - g * .55; float rr = length(d);
    vec3 iris = mix(vec3(.34, .40, .13), vec3(.95, .62, .19), smoothstep(.70, .26, rr));
    vec3 col = mix(iris, vec3(.018, .012, .014), smoothstep(.37, .30, rr));
    col = mix(col, vec3(.86, .83, .76), smoothstep(.72, .79, rr));
    float hl = smoothstep(.17, .07, length(d - vec2(-.22, .26))) + .6 * smoothstep(.09, .04, length(d - vec2(.23, -.17)));
    col += vec3(1., .96, .88) * hl * 1.3;
    if (op < .16) col = mix(vec3(.07, .04, .035), col, smoothstep(.03, .16, op));
    m.color = col; m.rough = .04; m.wet = .05; m.thin = .10;
    m.emit = iris * .16 * clamp(uFace.w, 0., 1.2) * (1. - smoothstep(.42, .74, rr)) + vec3(1., .95, .84) * hl * (.9 + .7 * clamp(uFace.w, 0., 1.2));
  } else if (id == NOSE) {
    m.color = vec3(.30, .11, .10); m.rough = .12; m.wet = .10; m.emit = vec3(.3, .1, .08) * .06;
  } else if (id == SCARF) {
    vec3 q = (p - uBodyPos) * uBody;
    float stripe = smoothstep(.82, .94, abs(fract(length(q.xz) * 8.5 + q.y * 2.4) - .5) * 2.);
    m.color = mix(vec3(.035, .30, .34), vec3(.82, .72, .48), stripe * .8) * (.8 + .35 * noise(q * 22.));
    m.rough = .62; m.thin = .35; m.n = bump(n, p, .04, .07);
    m.emit = vec3(.04, .16, .18) * .10;
  } else if (id == FOOT) {
    m.color = mix(vec3(.55, .35, .26), vec3(.79, .63, .49), noise(p * 22.)); m.rough = .5; m.thin = .2;
  } else if (id == TAIL) {
    m.color = vec3(.63, .39, .33) * (.82 + .25 * noise(p * 25.)); m.rough = .42; m.thin = .3;
  } else if (id == KEY) {
    vec3 q = (p - uKeyPos) * uKeyRot;
    float gemT = smoothstep(.062, .042, length(q - vec3(0., .112, 0.))) + smoothstep(.052, .034, length(q - vec3(0., 0., 0.)));
    vec3 gold = mix(vec3(.74, .48, .15), vec3(1., .76, .34), noise(q * 28.));
    m.color = mix(gold, vec3(.80, .92, 1.), gemT); m.rough = .22; m.wet = .07;
    float pulse = .82 + .18 * sin(uTime * 5.5);
    vec3 warmE = mix(WARM, WARM2, smoothstep(0., .3, q.z)) * (.75 + .45 * pulse);
    m.emit = mix(warmE, vec3(.86, .95, 1.) * 1.35, gemT) * uGlow * (1.0 + .7 * gemT);
  } else if (id == CRANK) {
    float grip = smoothstep(.112, .074, length(p - uCrankHandle));
    vec3 brass = mix(vec3(.40, .23, .065), vec3(.90, .62, .20), noise(p * 26.));
    vec3 red = mix(vec3(.42, .055, .028), vec3(.88, .19, .060), noise(p * 38.));
    m.color = mix(brass, red, grip); m.rough = .27; m.wet = .07;
    m.emit = WARM * (.05 + .09 * grip) * (.4 + .6 * uGlow);
  } else if (id == BROKEN) {
    vec3 bq = (p - uBrokenPos) * uBrokenRot;
    float grip = smoothstep(.122, .074, length(bq));
    vec3 brass = mix(vec3(.40, .23, .065), vec3(.90, .62, .20), noise(p * 26.));
    vec3 red = mix(vec3(.42, .055, .028), vec3(.88, .19, .060), noise(p * 38.));
    m.color = mix(brass, red, grip); m.rough = .27; m.wet = .07;
    m.emit = WARM * (.05 + .10 * grip) * (.4 + .6 * uGlow);
  } else if (id == HUB) {
    vec2 hq = p.xy - uCrankHub.xy; float rr = length(hq), sq = max(abs(hq.x), abs(hq.y));
    float rim = smoothstep(.084, .100, rr) * smoothstep(.139, .131, rr);
    float edge = smoothstep(.040, .050, sq) * smoothstep(.070, .058, sq);
    float front = smoothstep(.10, .045, abs(p.z - uCrankHub.z));
    vec3 iron = mix(vec3(.040, .032, .028), vec3(.135, .100, .068), noise(p * 28.));
    vec3 brass = mix(vec3(.38, .22, .060), vec3(.80, .54, .17), noise(p * 23.));
    vec3 col = mix(iron, brass, rim);
    float socket = smoothstep(.060, .040, sq) * front;
    col = mix(col, vec3(.008, .007, .009), socket);
    m.color = col; m.rough = .27; m.wet = .07;
    m.emit = WARM * (.018 + .055 * rim + .06 * edge + .05 * socket) * (.35 + .65 * uGlow);
  } else if (id == ARM) {
    float hd = min(length(p - uHandL), length(p - uHandR));
    m.color = mix(vec3(.38, .20, .10), vec3(.83, .69, .50), smoothstep(.16, .06, hd)) * (.85 + .25 * noise(p * 24.));
    m.rough = .52; m.thin = .25;
  }
  return m;
}

// Cold night air over the town, warming a little from its windows, and turning gold at dawn.
vec3 sky(vec3 d) {
  vec3 nite = mix(vec3(.030, .062, .13), vec3(.012, .022, .055), smoothstep(-.4, .9, d.y));
  float tw = max(dot(d, normalize(vec3(0., .10, -1.))), 0.);
  nite += WARM2 * uTownAmb * (.10 + .55 * pow(tw, 8.));
  vec3 sd = normalize(vec3(-.58, .40, .70));
  float sa = max(dot(d, sd), 0.);
  vec3 day = mix(vec3(.95, .55, .30), vec3(.22, .36, .62), smoothstep(.0, .8, d.y));
  day += DAWN * (1.1 * pow(sa, 6.) + 4.5 * pow(sa, 80.));
  return mix(nite, day, uDawn);
}

// Dust in the clock tower: warm near the key, cold and blue away from it, gold in the dawn.
vec3 sparks(vec3 o, vec3 d, float t) {
  vec3 s = vec3(0);
  for (int i = 0; i < 12; i++) {
    vec3 h = vec3(hash(vec2(i, 1)), hash(vec2(i, 2)), hash(vec2(i, 3)));
    vec3 c = vec3(-1.7, .15, -1.0) + vec3(3.4, 2.6, 2.4) * fract(h + uTime * vec3(.004, .005, .003) * (h.zxy + .3)) + .04 * sin(uTime * .8 + h * 40.);
    vec3 v = c - o; float k = dot(v, d), q = length(v - d * k);
    if (k > .1 && k < t) {
      float prox = 1. / (length(c - uKeyPos) * length(c - uKeyPos) + .35);
      s += (WARM * (uGlow * 1.3 * prox) + COLD * .28 + DAWN * (uDawn * .75)) * exp(-q * q / (.0035 + .004 * h.x));
    }
  }
  return s;
}
