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
            EYE = 10., NOSE = 11., SCARF = 12., FOOT = 13., TAIL = 14., KEY = 15., CRANK = 16., ARM = 17., BROKEN = 18., HUB = 19., LEG = 20.;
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
  float bd = length(p - uBodyPos - vec3(0., .88, 0.)) - 1.25;
  if (bd > .25) { r.x = min(r.x, bd); return; }
  vec3 b = (p - uBodyPos) * uBody;
  // hips, waist, chest: a little body that stands on legs, with a flared coat hem
  float torso = ball(b - vec3(0., .43, 0.), vec3(.295, .220, .250));
  torso = smin(torso, ball(b - vec3(0., .65, -.005), vec3(.268, .275, .232)), .10);
  torso = smin(torso, ball(b - vec3(0., .84, 0.), vec3(.300, .175, .215)), .09);
  add(r, torso * .88, BODY);
  vec3 hq = b - vec3(0., .348, 0.);
  add(r, (length(vec2(length(hq.xz * vec2(1., 1.07)) - .258, hq.y)) - .021) * .9, BODY);
  // legs: fur trousers from each hip down to the planted boot
  for (int i = 0; i < 2; i++) {
    vec3 foot = i == 0 ? uFootL : uFootR;
    vec3 hip = uBodyPos + uBody * vec3(i == 0 ? .130 : -.130, .375, 0.);
    vec3 ank = foot + vec3(0., .105, 0.);
    vec3 mid = mix(hip, ank, .52) + vec3(0., 0., .032);
    float leg = min(stick(p, hip, mid, .100, .086), stick(p, mid, ank, .086, .078));
    add(r, leg * .9, LEG);
  }
  // scarf wrapped round her neck, with a knot and two loose ends
  vec3 sq = b - vec3(0., 1.000, .005);
  add(r, (length(vec2(length(sq.xz * vec2(1., .94)) - .248, sq.y)) - .068 + .010 * sin(atan(sq.z, sq.x) * 3. + sq.y * 40.)) * .85, SCARF);
  add(r, ball(b - vec3(-.200, .972, .195), vec3(.086, .076, .076)) * .88, SCARF);
  vec3 s0 = vec3(-.212, .962, .205), s1 = vec3(-.272 + uScarf * .05, .79, .286), s2 = vec3(-.302 + uScarf * .11, .575, .316);
  vec3 s3 = vec3(-.092, .952, .232), s4 = vec3(-.082 + uScarf * .04, .80, .300), s5 = vec3(-.062 + uScarf * .08, .685, .330);
  add(r, min(stick(b, s0, s1, .062, .056), stick(b, s1, s2, .056, .046)) * .88, SCARF);
  add(r, min(stick(b, s3, s4, .052, .048), stick(b, s4, s5, .046, .038)) * .88, SCARF);
  // long tail curling behind her
  vec3 t0 = vec3(.0, .38, -.24), t1 = vec3(.0 + uTail * .04, .26, -.47), t2 = vec3(.25 + uTail * .10, .21, -.62),
       t3 = vec3(.45 + uTail * .17, .34, -.55), t4 = vec3(.51 + uTail * .23, .53, -.39);
  float tailD = min(min(stick(b, t0, t1, .056, .047), stick(b, t1, t2, .047, .037)),
                    min(stick(b, t2, t3, .037, .028), stick(b, t3, t4, .028, .019)));
  add(r, min(tailD, length(b - t4) - .021) * .85, TAIL);
  // boots: toe, heel, fur cuff — locked to the floor
  for (int i = 0; i < 2; i++) {
    vec3 foot = i == 0 ? uFootL : uFootR; mat3 FT = i == 0 ? uFootLTurn : uFootRTurn;
    vec3 f = (p - foot) * FT;
    float boot = ball(f - vec3(0., .062, .030), vec3(.102, .064, .172));
    boot = smin(boot, ball(f - vec3(0., .074, -.070), vec3(.078, .078, .082)), .05);
    add(r, boot * .86, FOOT);
    add(r, ball(f - vec3(0., .150, -.062), vec3(.092, .034, .094)) * .88, FOOT);
  }
  // arms: puffed sleeve, cuff and paw
  for (int i = 0; i < 2; i++) {
    vec3 sh = i == 0 ? uShoulderL : uShoulderR, hd = i == 0 ? uHandL : uHandR;
    vec3 d = normalize(hd - sh);
    float arm = smin(ball(p - (sh + d * .035), vec3(.100, .095, .100)), stick(p, sh + d * .03, hd, .082, .062), .05);
    add(r, arm * .88, ARM);
    add(r, ball(p - (hd - d * .060), vec3(.074, .074, .074)) * .90, ARM);
    add(r, ball(p - hd, vec3(.082, .076, .078)) * .88, ARM);
  }
  // head: round skull, white muzzle, fluffy cheeks, ears, eyes, little nose, eyebrows and whiskers
  vec3 q = (p - uHeadPos) * uHead;
  float hd = length(q) - .56;
  if (hd < .16) {
    float head = smin(ball(q, vec3(.288, .278, .272)), ball(q - vec3(0., -.060, .205), vec3(.190, .150, .205)), .11);
    head = smin(head, ball(q - vec3(.150, -.085, .130), vec3(.135, .115, .130)), .09);
    head = smin(head, ball(q - vec3(-.150, -.085, .130), vec3(.135, .115, .130)), .09);
    add(r, head * .86, HEAD);
    for (int i = 0; i < 2; i++) {
      float s = float(i) * 2. - 1.;
      add(r, ball(q - vec3(s * .228, .292, -.040), vec3(.132, .190, .054)) * .86, HEAD);
      add(r, ball(q - vec3(s * .240, .288, .003), vec3(.082, .130, .034)) * .86, EARIN);
      float op = clamp(uFace.x, 0., 1.15);
      vec3 er = vec3(.056, max(.010, .062 * op), .046);
      add(r, ball(q - vec3(s * .128, .066, .262), er) * .84, EYE);
      add(r, ball(q - vec3(s * .132, .156, .212), vec3(.070, .019, .026)) * .9, HEAD);
    }
    add(r, ball(q - vec3(0., -.040, .403), vec3(.039, .032, .035)) * .85, NOSE);
    for (int i = 0; i < 3; i++) {
      float k = float(i) - 1.;
      add(r, stick(q, vec3(.100, -.100 + k * .020, .335), vec3(.300, -.075 + k * .045 - .012 * k * k, .258 + k * .010), .0040, .0016) * .9, HEAD);
      add(r, stick(q, vec3(-.100, -.100 + k * .020, .335), vec3(-.300, -.075 + k * .045 - .012 * k * k, .258 + k * .010), .0040, .0016) * .9, HEAD);
    }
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
vec3 furBump(vec3 n, vec3 q, vec3 sc, float amt) {
  vec3 p = q * sc; float k = noise(p);
  vec3 g = vec3(noise(p + vec3(.15, 0, 0)), noise(p + vec3(0, .15, 0)), noise(p + vec3(0, 0, .15))) - k;
  return normalize(n - amt * 22. * (g - n * dot(g, n)));
}
vec3 lampColor() { return WARM * uGlow * 6.0; }

// ---- the town: two rows of crooked timber houses, snowy gables, chimneys, mullioned windows, a church spire and quay lamps
void townRow(float x, float y, float w, float seed, float far, out vec3 col, out vec3 em, out float a) {
  col = vec3(0.); em = vec3(0.); a = 0.;
  float sx = x / w + seed * 5.37, i = floor(sx), f = fract(sx);
  float h1 = hash(vec2(i, seed + 1.)), h2 = hash(vec2(i, seed + 2.)), h3 = hash(vec2(i, seed + 3.)),
        h4 = hash(vec2(i, seed + 4.)), h5 = hash(vec2(i, seed + 5.)), h6 = hash(vec2(i, seed + 6.)), h7 = hash(vec2(i, seed + 7.));
  float gapL = .045 + .05 * h2, hw = .76 + .14 * h3;
  float u = (f - gapL) / hw;
  if (u < -.01 || u > 1.01) return;
  float base = -1.30 + far * .06;
  float wh = far > .5 ? 1.10 + 1.65 * h1 : .62 + 1.02 * h1 * h1 + .20 * h3;
  float rh = far > .5 ? .30 + .42 * h4 : .27 + .26 * h4;
  float gable = step(.24, h5);
  float wallY = base + wh;
  float top = mix(wallY + .055 + .03 * h2, wallY + rh * (1. - abs(2. * u - 1.)), gable);
  float aa = .004;
  float inX = smoothstep(-aa, aa, u * w) * smoothstep(-aa, aa, (1. - u) * w);
  float inY = smoothstep(-aa, aa, y - base) * smoothstep(-aa, aa, top - y);
  float house = inX * inY;
  float fine = noise(vec2(x * 34., y * 34.)) * .6 + noise(vec2(x * 91., y * 77.)) * .4;
  float stain = noise(vec2(x * 7. + i * 3.1, y * 2.5));
  vec3 snow = mix(vec3(.48, .62, .82), vec3(.82, .89, .98), .6 + .4 * noise(vec2(x * 16., y * 16.)));

  // facade
  vec3 hc;
  float brickHouse = (far < .5 && h6 > .88) ? 1. : 0.;
  if (far > .5) {
    hc = mix(vec3(.040, .058, .098), vec3(.078, .098, .138), h6) * (.85 + .3 * h1) * (.86 + .26 * fine);
  } else if (brickHouse > .5) {
    float rowb = floor((y - base) / .041), ryb = fract((y - base) / .041);
    float bxv = x / .086 + .5 * mod(rowb, 2.); float rxb = fract(bxv);
    float bh = hash(vec2(floor(bxv), rowb + seed));
    float mortar = clamp(smoothstep(.09, .0, min(ryb, 1. - ryb)) + smoothstep(.07, .0, min(rxb, 1. - rxb)), 0., 1.);
    hc = mix(vec3(.21, .105, .072) * (.62 + .58 * bh), vec3(.070, .058, .052), mortar * .75);
    hc *= .86 + .26 * stain;
  } else {
    vec3 plaster;
    if (h6 < .20) plaster = vec3(.155, .185, .235);
    else if (h6 < .40) plaster = vec3(.115, .190, .205);
    else if (h6 < .58) plaster = vec3(.225, .205, .185);
    else if (h6 < .74) plaster = vec3(.190, .150, .125);
    else plaster = vec3(.135, .155, .205);
    hc = plaster * (.72 + .34 * fine + .18 * stain) * (.86 + .22 * fine);
  }
  float onRoof = smoothstep(-.008, .012, y - wallY) * gable;

  // timber frame on the plaster houses
  if (far < .5 && brickHouse < .5) {
    float beamH = smoothstep(.020, .007, abs(fract((y - base) / .42 + .5) - .5) * .42);
    float beamB = smoothstep(.018, .006, abs(y - base - .022));
    float beamT = smoothstep(.018, .006, abs(y - wallY + .018));
    float post = smoothstep(.026, .009, abs(u - .055) * w * hw) + smoothstep(.026, .009, abs(u - .945) * w * hw);
    if (h7 > .55) post += smoothstep(.018, .007, abs(u - .5) * w * hw);
    float beams = clamp(beamH + beamB + beamT + post, 0., 1.);
    hc = mix(hc, vec3(.050, .031, .020) * (.8 + .4 * fine), beams * .92 * (1. - onRoof));
  }

  // roof, tiles and snow
  if (gable > .5) {
    float tr = (y - wallY) / .060, tiles = fract(tr);
    float th = hash(vec2(floor(x / .075 + .5 * floor(tr)), floor(tr)));
    vec3 slate = mix(vec3(.052, .064, .094), vec3(.088, .104, .142), th) * (.74 + .22 * smoothstep(.0, .5, tiles));
    slate *= .80 + .24 * step(.55, tiles);
    float depth = top - y;
    float drift = .5 + .5 * noise(vec2(x * 11., y * 17.));
    float snowMask = smoothstep(.070 + .090 * drift, .010 + .020 * drift, depth) * (.84 + .16 * smoothstep(.3, .7, noise(vec2(x * 20., y * 20.))));
    vec3 roofC = mix(slate, snow, snowMask);
    hc = mix(hc, roofC, onRoof);
    hc *= 1. - .35 * smoothstep(-.035, .0, y - wallY) * (1. - onRoof);
  } else {
    float corn = smoothstep(.050, .0, abs(y - wallY - .022));
    hc = mix(hc, vec3(.10, .11, .14) * (.8 + .4 * fine), corn * .6);
    hc = mix(hc, snow, smoothstep(wallY + .040, wallY + .024, y));
  }

  vec3 he = vec3(0.);
  float chimA = 0.;

  if (far > .5) {
    // tiny distant windows
    for (int j = 0; j < 2; j++) for (int k = 0; k < 3; k++) {
      float ux = .30 + .40 * float(j), yc = base + .34 * (float(k) + .55);
      float dx = (u - ux) * w * hw, dy = y - yc;
      if (abs(dx) > .036 || abs(dy) > .052 || yc + .05 > wallY - .03) continue;
      float open = step(abs(dx), .030) * step(abs(dy), .046);
      float seedw = i * 3.1 + float(j) * 4.3 + float(k) * 6.7 + seed;
      float w1 = hash(vec2(seedw, 2.3)), w2 = hash(vec2(seedw, 8.8));
      float onN = step(uTownDark, w1 * .92 + .04);
      float lit = mix(onN, smoothstep(w2, w2 + .05, uRelight), step(.001, uRelight));
      vec3 wc = vec3(1., .62, .28);
      hc = mix(hc, mix(vec3(.020, .030, .060), wc * .55, lit), open);
      he += wc * 1.15 * lit * open;
    }
  } else {
    // windows on every floor: stone surround, mullions, shutters, curtains and warm rooms
    int cols = h5 > .62 ? 3 : 2;
    float ww = .060 + .012 * h7, whh = .090 + .010 * h2;
    vec3 shutterCol = h3 > .5 ? vec3(.045, .085, .085) : vec3(.075, .050, .080);
    for (int j = 0; j < 3; j++) {
      if (j >= cols) break;
      float ux = .22 + .56 * (float(j) + .5) / float(cols);
      float dx = (u - ux) * w * hw;
      for (int k = 0; k < 3; k++) {
        float yc = base + .42 * (float(k) + .52);
        if (yc + whh > wallY - .045) break;
        if (k == 0 && abs(ux - .5) < .19) continue;
        float dy = y - yc;
        float adx = abs(dx), ady = abs(dy);
        if (adx > ww + .085 || ady > whh + .060) continue;
        float sh = step(ww, adx) * step(adx, ww + .040) * step(ady, whh + .004) * step(.42, h4);
        float slat = .68 + .32 * step(.5, fract(dy * 95.));
        float open = step(adx, ww) * step(ady, whh);
        float inner = step(adx, ww - .013) * step(ady, whh - .013);
        float surround = step(adx, ww + .022) * step(ady, whh + .026) * (1. - open);
        float sill = step(adx, ww + .030) * step(-whh - .022, dy) * step(dy, -whh - .006);
        float mull = clamp((step(adx, .0065) + step(ady, .0065)) * inner, 0., 1.);
        float seedw = i * 7.31 + float(j) * 3.17 + float(k) * 5.53 + seed;
        float w1 = hash(vec2(seedw, 1.7)), w2 = hash(vec2(seedw, 9.3));
        float onN = step(uTownDark, w1 * .93 + .03);
        float lit = mix(onN, smoothstep(w2, w2 + .045, uRelight), step(.001, uRelight));
        vec2 sub = floor(vec2(dx / (ww * .5), dy / (whh * .5)));
        float ph = hash(vec2(seedw + sub.x * 3.7 + sub.y * 8.1, 4.2));
        float curtain = .70 + .20 * smoothstep(-whh, whh, dy) + .18 * ph;
        vec3 wc = mix(vec3(1., .50, .17), vec3(1., .80, .46), w1);
        float br = 1.12 + 1.62 * uRelight + .10 * sin(uTime * 1.9 + w1 * 30.) * (1. - step(.01, uRelight));
        vec3 wcL = wc * br * curtain;
        vec3 glass = vec3(.012, .020, .042) + COLD * .05 * smoothstep(-whh, whh, dy) + vec3(.025, .045, .080) * step(.55, fract((dx + dy) * 9.));
        vec3 cover = mix(hc, shutterCol * slat, sh * .95);
        cover = mix(cover, vec3(.24, .26, .30) * (.8 + .3 * fine), clamp(surround + sill, 0., 1.));
        cover = mix(cover, vec3(.62, .70, .82), sill * (.6 + .4 * noise(vec2(x * 30., y * 30.))));
        cover = mix(cover, mix(glass, wc * .30, lit * .85), inner);
        cover = mix(cover, vec3(.050, .040, .038), mull * inner * .92);
        float cm = clamp(open + sh + surround + sill, 0., 1.) * (1. - onRoof);
        hc = mix(hc, cover, cm);
        he += wcL * inner * (1. - mull) * (1. - onRoof);
      }
    }
    // arched front door with a stone surround and brass knob
    {
      float dxd = (u - .5) * w * hw, dyd = y - base;
      float rect = max(abs(dxd) - .056, max(-dyd, dyd - .200));
      float circ = length(vec2(dxd, dyd - .200)) - .056;
      float door = smoothstep(.003, -.003, min(rect, circ));
      float fram = smoothstep(.003, -.003, min(max(abs(dxd) - .076, max(-dyd, dyd - .200)), length(vec2(dxd, dyd - .200)) - .076)) * (1. - door);
      float planks = .72 + .28 * step(.5, fract(dxd * 55.));
      vec3 wood = mix(vec3(.10, .050, .026), vec3(.18, .095, .050), planks * (.7 + .3 * fine));
      float knob = smoothstep(.017, .008, length(vec2(dxd - .032, dyd - .115)));
      wood = mix(wood, vec3(.62, .42, .14), knob);
      hc = mix(hc, vec3(.21, .22, .26) * (.8 + .3 * fine), fram * .9);
      hc = mix(hc, wood, door);
      he *= 1. - door;
    }
  }

  // chimney stack with a snow cap and a little pot (near row)
  if (far < .5) {
    float cu = .25 + .50 * h3, cdx = (u - cu) * w * hw;
    float cw = .050 + .020 * h7;
    float chTop = wallY + rh * (1. - abs(2. * cu - 1.)) + .20 + .16 * h4;
    if (h2 > .22 && abs(cdx) < cw + .004 && y > wallY - .10 && y < chTop + .075) {
      float ca = smoothstep(cw + .003, cw - .003, abs(cdx)) * smoothstep(chTop + .003, chTop - .003, y);
      float pot = smoothstep(.020, .014, abs(cdx)) * smoothstep(chTop + .065, chTop + .060, y) * smoothstep(chTop - .02, chTop - .012, y);
      vec3 cc = brickHouse > .5 ? vec3(.20, .105, .075) * (.62 + .5 * hash(vec2(floor(x / .08), floor(y / .04)))) : mix(vec3(.14, .080, .065), vec3(.22, .14, .105), fine) * (.75 + .35 * h1);
      cc = mix(cc, vec3(.19, .20, .23), smoothstep(chTop - .050, chTop - .035, y) * .8);
      cc = mix(cc, snow, smoothstep(chTop - .024, chTop - .008, y) * (.7 + .3 * noise(vec2(x * 32., y * 32.))));
      cc = mix(cc, vec3(.035, .032, .038), pot);
      hc = mix(hc, cc, ca);
      chimA = ca;
    }
  }

  col = hc; em = he; a = max(house, chimA);
}

Mat townMat(vec3 p, vec3 n) {
  Mat m = Mat(vec3(.05), .80, 0., 0., vec3(0), n);
  float x = p.x, y = p.y;
  // night sky, stars, and the dawn behind the roofs
  vec3 skyc = mix(vec3(.050, .088, .170), vec3(.007, .016, .050), smoothstep(-1.1, 4.2, y));
  vec2 sc = floor(vec2(x, y) * 30.);
  float star = step(.994, hash(sc + 7.)) * smoothstep(.25, .85, fract(x * 30.)) * smoothstep(.25, .85, fract(y * 30.));
  skyc += vec3(.70, .82, 1.) * star * .55 * (1. - uDawn);
  vec3 dawnc = mix(vec3(.34, .17, .16), vec3(.98, .52, .27), smoothstep(2.8, -1.2, y));
  skyc = mix(skyc, dawnc * 1.12, uDawn);
  vec3 col = skyc, em = vec3(0.);

  // far skyline
  vec3 fc, fe; float fa;
  townRow(x, y, .56, .37, 1., fc, fe, fa);
  col = mix(col, fc, fa); em += fe;

  // a church spire and its glowing clock face rising behind the far roofs
  {
    float cx = x + 2.55;
    vec3 tc = vec3(.052, .068, .105) * (.85 + .3 * noise(vec2(x * 22., y * 22.)));
    float tower = smoothstep(.30, .284, abs(cx)) * smoothstep(.55, .75, y) * smoothstep(2.02, 1.98, y);
    float sp = max(0., 1. - (y - 2.0) / .95);
    float spire = smoothstep(.30 * sp + .004, .30 * sp - .004, abs(cx)) * step(2.0, y) * step(y, 2.95);
    float spA = clamp(tower + spire, 0., 1.);
    float snowS = (smoothstep(2.12, 2.02, y) + smoothstep(2.95, 2.82, y) * .6) * spire;
    tc = mix(tc, vec3(.72, .82, .95), clamp(snowS * .55, 0., 1.));
    col = mix(col, tc, spA);
    em *= 1. - spA;
    vec2 cq = vec2(cx, y - 1.58);
    float rr = length(cq);
    float face = smoothstep(.130, .118, rr);
    float ringB = smoothstep(.018, .006, abs(rr - .132));
    float hand1 = smoothstep(.012, .004, abs(cq.x)) * step(abs(cq.y), .080) * step(0., cq.y);
    float hand2 = smoothstep(.010, .004, abs(cq.y - .012)) * step(abs(cq.x), .058) * step(cq.x, 0.);
    float marks = 0.;
    for (int q = 0; q < 4; q++) { float qa = float(q) * 1.5708; marks += smoothstep(.020, .008, length(cq - vec2(sin(qa), cos(qa)) * .098)); }
    vec3 fcol = vec3(.78, .70, .52) * (.62 + .38 * smoothstep(.12, .0, rr));
    fcol = mix(fcol, vec3(.05, .05, .06), clamp(hand1 + hand2 + marks, 0., 1.) * .9);
    float on = 1. - uTownDark * .85;
    col = mix(col, fcol, face * tower);
    em += (vec3(1., .72, .38) * face * .55 + vec3(1., .6, .25) * ringB * .35) * tower * on;
  }

  // near row of houses, in front
  vec3 nc, ne; float na;
  townRow(x, y, .80, .71, 0., nc, ne, na);
  col = mix(col, nc, na); em = mix(em, ne, na);

  // quay lanterns along the street
  {
    float lw = .84, lx = x / lw + .23, li = floor(lx), lf = fract(lx);
    float cx = (lf - .5) * lw, py = y + .45;
    float pole = smoothstep(.016, .009, abs(cx)) * smoothstep(-1.42, -1.34, y) * smoothstep(-.46, -.54, y);
    float baseF = smoothstep(.070, .052, abs(cx)) * smoothstep(-.60, -.56, y);
    float lampOn = (.58 + .42 * (1. - uTownDark * .55)) * (1. - .45 * uDawn);
    vec3 metal = vec3(.030, .032, .040);
    col = mix(col, metal, clamp(pole + baseF, 0., 1.) * .95);
    // lantern body: a little glass box with a peaked cap and snow
    float gl = smoothstep(.052, .038, abs(cx)) * smoothstep(.072, .054, abs(py)) ;
    float cap = smoothstep(.082, .052, abs(cx)) * smoothstep(.085, .110, py) * smoothstep(.165, .135, py);
    float capSnow = smoothstep(.088, .060, abs(cx)) * smoothstep(.118, .102, py) * smoothstep(.160, .140, py);
    col = mix(col, metal, clamp(cap, 0., 1.) * .95);
    col = mix(col, vec3(.80, .88, .98), capSnow * .8);
    col = mix(col, vec3(1., .74, .38), gl * .85);
    em += vec3(1., .64, .28) * (gl * 1.35 + .30 * exp(-dot(vec2(cx * 1.8, py), vec2(cx * 1.8, py)) * 140.)) * lampOn;
  }

  m.color = col; m.emit = em; m.rough = .78;
  return m;
}

Mat material(vec3 p, vec3 n, float id) {
  Mat m = Mat(vec3(.2), .6, .02, 0., vec3(0), n); float k = noise(p * 4.), f = noise(p * 30.);
  if (id == STAGE) {
    vec2 q = p.xz; float r = length(q);
    float plank = smoothstep(.42, .49, abs(fract(q.x * 4.2 + .13 * sin(q.y * 7.)) - .5));
    m.color = mix(vec3(.115, .070, .040), vec3(.060, .036, .022), plank) * (.75 + .35 * noise(q * 8.));
    m.color *= .7 + .3 * smoothstep(1.55, .5, r);
    float ring = smoothstep(.035, .012, abs(r - 1.40)) + .55 * smoothstep(.022, .006, abs(r - 1.475));
    m.color = mix(m.color, vec3(.42, .28, .10), ring);
    m.rough = mix(.55, .28, ring); m.wet = .03;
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
    // lathed brass: fine concentric turning rings, brushed spiral, darker recesses
    float groove = .5 + .5 * sin(r * 165.);
    float brushed = noise(vec2(a * 3. + 2. * sin(a * 8.), r * 24.));
    vec3 brass = mix(vec3(.255, .145, .052), vec3(.62, .405, .145), smoothstep(.15, .85, noise(p * 5.) * .62 + groove * .10 + brushed * .28));
    float edge = smoothstep(.80, .985, r / (.66 + .2 * smoothstep(.5, 1., r)));
    brass = mix(brass, vec3(.86, .66, .34), edge * .55);
    float rust = smoothstep(.55, .8, noise(p * 11. + 2.)); brass = mix(brass, vec3(.16, .085, .045), rust * .5);
    m.color = brass; m.rough = .30; m.wet = .05; m.thin = .08;
    float fr = smoothstep(.36, .74, noise(p * 6.5 + 3.) + .25 * noise(p * 23.)) * uFrost;
    m.color = mix(m.color, vec3(.60, .80, .96), fr * .72);
    m.emit = COLD * fr * (.30 + .25 * uWake) + WARM * (uChime * .10 + .05 * uWake) * smoothstep(.0, .12, q.z);
  } else if (id == BODY) {
    vec3 q = (p - uBodyPos) * uBody;
    float ang = atan(q.x, q.z);
    // felted wool coat
    vec3 coat = mix(vec3(.215, .105, .052), vec3(.345, .178, .086), noise(vec2(ang * 6., q.y * 9.)));
    coat *= .86 + .20 * noise(q.xy * 90.) + .12 * noise(q.zy * 34.);
    coat *= .84 + .26 * smoothstep(.20, .95, q.y);
    float front = smoothstep(.02, .10, q.z);
    // coat opening over her cream chest fur
    float halfW = .048 + .038 * smoothstep(.95, .45, q.y);
    float openC = smoothstep(halfW + .016, halfW - .008, abs(q.x - .012)) * front * smoothstep(.375, .43, q.y) * smoothstep(1.02, .92, q.y);
    vec3 chest = mix(vec3(.74, .58, .38), vec3(.96, .84, .63), noise(vec2(q.x * 44., q.y * 11.)) * .6 + noise(vec2(q.x * 30., q.y * 6.)) * .4);
    chest *= .82 + .26 * noise(vec2(q.x * 70., q.y * 13.));
    float lap = smoothstep(.026, .008, abs(abs(q.x - .012) - (halfW + .016))) * front * smoothstep(.40, .48, q.y) * smoothstep(1.0, .90, q.y);
    vec3 col = mix(coat, vec3(.43, .240, .118) * (.86 + .22 * noise(q.xy * 80.)), lap * .85);
    col = mix(col, chest, openC);
    // hem piping and pocket flaps
    float hem = smoothstep(.020, .006, abs(q.y - .368)) * smoothstep(-.10, .0, q.z);
    col = mix(col, vec3(.40, .225, .110), hem * .75);
    float pocket = smoothstep(.022, .008, abs(q.y - .492)) * smoothstep(.130, .105, abs(abs(q.x) - .150)) * front;
    col = mix(col, vec3(.135, .068, .035), pocket * .85);
    // three brass buttons
    float bd3 = min(min(length(vec2(q.x - .105, q.y - .855)), length(vec2(q.x - .112, q.y - .735))), length(vec2(q.x - .112, q.y - .615)));
    float button = smoothstep(.036, .028, bd3) * smoothstep(.03, .10, q.z);
    float brim = smoothstep(.036, .030, bd3) * (1. - smoothstep(.027, .022, bd3)) * smoothstep(.03, .10, q.z);
    col = mix(col, vec3(.50, .32, .10), button);
    col = mix(col, vec3(.80, .58, .21), brim);
    // the brass keyhole plate on her back
    float sock = length(vec2(q.x, q.y - .70)); float backm = smoothstep(-.04, -.14, q.z);
    float plate = smoothstep(.150, .132, sock) * backm;
    col = mix(col, vec3(.24, .15, .060) * (.82 + .3 * noise(q.xy * 44.)), plate * .90);
    float pring = smoothstep(.150, .141, sock) * (1. - smoothstep(.131, .125, sock)) * backm;
    col = mix(col, vec3(.62, .42, .15), pring);
    float hole = smoothstep(.078, .058, sock) * backm;
    float ring = smoothstep(.030, .012, abs(sock - .098)) * backm;
    col = mix(col, vec3(.012, .010, .014), hole);
    col = mix(col, vec3(.50, .33, .12), ring);
    m.color = col; m.rough = .60; m.wet = .025; m.thin = .18;
    m.n = mix(furBump(n, q, vec3(36., 15., 36.), .035), furBump(n, q, vec3(56., 12., 56.), .07), openC);
    m.emit = WARM * ring * uHeart * (1.3 + 1.7 * uHeart) + WARM * hole * uHeart * .20;
  } else if (id == HEAD) {
    vec3 q = (p - uHeadPos) * uHead;
    float ang = atan(q.x, q.z);
    // ginger-brown fur: soft patches, then fine directional strands
    float patch1 = noise(vec2(ang * 5., q.y * 12.));
    float strand = noise(vec2(ang * 34., q.y * 20.)) * .55 + noise(vec2(q.x * 80., q.y * 24.)) * .45;
    vec3 fur = mix(vec3(.345, .165, .078), vec3(.515, .275, .132), patch1);
    fur *= .80 + .32 * strand;
    fur *= .86 + .22 * smoothstep(-.18, .22, q.y);
    // white muzzle and cheek fluff
    float muz = smoothstep(.36, .16, length((q - vec3(0., -.062, .208)) / vec3(.195, .152, .208))) * smoothstep(.05, .16, q.z);
    float cheek = smoothstep(.16, .04, length(q.xy - vec2(sign(q.x) * .175, -.065))) * smoothstep(.06, .16, q.z);
    vec3 pale = mix(vec3(.74, .62, .45), vec3(.96, .88, .72), strand);
    vec3 col = mix(fur, pale, clamp(muz * .95 + cheek * .40, 0., 1.));
    // rosy blush when she is happy
    float blush = smoothstep(.13, .03, length(q.xy - vec2(sign(q.x) * .185, -.03))) * smoothstep(.14, .22, q.z);
    col = mix(col, vec3(.84, .42, .34), blush * (.10 + .42 * clamp(uFace.z, 0., 1.)));
    // dark liner round each eye
    float ed = length(vec2(abs(q.x) - .128, (q.y - .066) * .92)) - .064;
    col = mix(col, vec3(.10, .052, .034), smoothstep(.008, .0, abs(ed)) * smoothstep(.20, .25, q.z) * .7);
    // lighter brow tufts
    col = mix(col, vec3(.50, .33, .20), smoothstep(.075, .045, length((q - vec3(sign(q.x) * .132, .156, .232)) / vec3(.072, .020, .030))) * .55);
    // small dark smile under the nose
    float mo = abs(q.y - (-.150 + 1.25 * q.x * q.x));
    float mouth = smoothstep(.014, .005, mo) * smoothstep(.130, .075, abs(q.x)) * smoothstep(.32, .37, q.z);
    col = mix(col, vec3(.16, .075, .060), mouth * .88);
    // whiskers
    float wk = 0.;
    for (int i = 0; i < 3; i++) {
      float kk = float(i) - 1.;
      float sgn = sign(q.x);
      vec3 a2 = vec3(.100 * sgn, -.100 + kk * .020, .335), b2 = vec3(.300 * sgn, -.075 + kk * .045 - .012 * kk * kk, .258 + kk * .010), d2 = b2 - a2;
      float s1 = clamp(dot(q - a2, d2) / dot(d2, d2), 0., 1.);
      float dist = length(q - a2 - d2 * s1) - mix(.0044, .0020, s1);
      wk = max(wk, smoothstep(.0034, .0, dist) * step(.09, abs(q.x)));
    }
    col = mix(col, vec3(.93, .86, .74), wk * .9);
    m.color = col; m.rough = .56; m.wet = .025; m.thin = .30;
    m.n = furBump(n, q, vec3(34., 17., 34.), .045 + .035 * muz);
  } else if (id == EARIN) {
    vec3 q = (p - uHeadPos) * uHead;
    float rr = length(vec2(abs(q.x) - .240, q.y - .288));
    vec3 col = mix(vec3(.78, .36, .32), vec3(.94, .62, .55), smoothstep(.10, .015, rr));
    col *= .82 + .20 * noise(vec2(atan(q.x, q.z) * 26., q.y * 30.));
    m.color = col; m.rough = .62; m.thin = .48;
  } else if (id == EYE) {
    vec3 q = (p - uHeadPos) * uHead; float op = clamp(uFace.x, 0., 1.15);
    vec3 ec = vec3(sign(q.x) * .128, .066, .262), er = vec3(.056, max(.010, .062 * op), .046);
    vec3 v = normalize((q - ec) / er);
    vec2 g = vec2(sin(uGaze.x), sin(uGaze.y) * .8);
    vec2 d = v.xy - g * .52; float rr = length(d);
    vec3 iris = mix(vec3(.25, .30, .08), vec3(.92, .60, .18), smoothstep(.58, .20, rr));
    iris *= .82 + .25 * smoothstep(.5, .0, rr);
    vec3 col = mix(vec3(.93, .90, .84), vec3(.62, .54, .48), smoothstep(.64, 1.0, rr));         // warm white of the eye
    col = mix(col, vec3(.035, .028, .022), smoothstep(.70, .62, rr));                              // limbal ring
    col = mix(col, iris, smoothstep(.64, .58, rr));
    col = mix(col, vec3(.012, .009, .010), smoothstep(.30, .25, rr));                              // pupil
    col *= mix(.62, 1., smoothstep(.55, .05, v.y));                                                // soft lid shadow
    float hl = smoothstep(.16, .06, length(d - vec2(-.19, .24))) + .55 * smoothstep(.09, .035, length(d - vec2(.21, -.16)));
    col += vec3(1., .97, .90) * hl * 1.15;
    col = mix(col * .8, col, smoothstep(.08, .22, op));                                            // sleeping eye
    m.color = col; m.rough = .04; m.wet = .05; m.thin = .10;
    m.emit = iris * .14 * clamp(uFace.w, 0., 1.2) * (1. - smoothstep(.40, .70, rr)) + vec3(1., .95, .84) * hl * (.8 + .6 * clamp(uFace.w, 0., 1.2));
  } else if (id == NOSE) {
    vec3 q = (p - uHeadPos) * uHead;
    vec3 nc = mix(vec3(.24, .080, .072), vec3(.42, .155, .135), smoothstep(-.02, .03, q.z + q.y * .4));
    m.color = nc; m.rough = .10; m.wet = .12; m.emit = vec3(.3, .1, .08) * .04;
  } else if (id == SCARF) {
    vec3 q = (p - uBodyPos) * uBody;
    float rib = .5 + .5 * sin(atan(q.z, q.x) * 42. + q.y * 90.);
    float stripe = smoothstep(.82, .94, abs(fract(q.y * 7.5 - q.x * 3.2 + q.z * 2.) - .5) * 2.);
    vec3 teal = mix(vec3(.028, .26, .30), vec3(.085, .39, .42), noise(q * 16.));
    vec3 cream = vec3(.80, .70, .47) * (.86 + .18 * rib);
    vec3 col = mix(teal * (.84 + .22 * rib), cream, stripe * .85);
    m.color = col; m.rough = .66; m.thin = .38;
    m.n = furBump(n, q, vec3(52., 34., 52.), .05);
    m.emit = vec3(.03, .13, .15) * .08;
  } else if (id == FOOT) {
    float dl = length(p - uFootL), dr = length(p - uFootR);
    vec3 foot = dl < dr ? uFootL : uFootR; mat3 FT = dl < dr ? uFootLTurn : uFootRTurn;
    vec3 fq = (p - foot) * FT;
    vec3 leather = mix(vec3(.105, .052, .028), vec3(.27, .145, .068), noise(fq * 26.)) * (.84 + .22 * noise(fq * 80.));
    float toe = smoothstep(.085, .115, fq.z);
    leather *= .82 + .30 * toe;
    float sole = smoothstep(.030, .006, fq.y);
    leather = mix(leather, vec3(.020, .016, .014), sole);
    float cuff = smoothstep(.36, .06, length((fq - vec3(0., .150, -.062)) / vec3(.092, .034, .094)) - .45);
    vec3 cfur = mix(vec3(.55, .38, .21), vec3(.82, .66, .44), noise(fq * 38.));
    vec3 col = mix(leather, cfur, cuff * .92);
    m.color = col; m.rough = mix(.36, .62, cuff); m.wet = .06 * (1. - cuff); m.thin = .10;
    m.n = furBump(n, fq, vec3(36., 36., 36.), .03);
  } else if (id == LEG) {
    vec3 q = (p - uBodyPos) * uBody;
    vec3 col = mix(vec3(.185, .090, .045), vec3(.30, .155, .075), noise(vec2(atan(q.x, q.z) * 8., q.y * 14.))) * (.82 + .28 * noise(q * 60.));
    m.color = col; m.rough = .62; m.thin = .15;
    m.n = furBump(n, q, vec3(34., 18., 34.), .045);
  } else if (id == TAIL) {
    vec3 q = (p - uBodyPos) * uBody;
    float curl = atan(q.z + .45, q.x - .15);
    vec3 col = mix(vec3(.38, .20, .12), vec3(.60, .37, .24), noise(vec2(curl * 15., q.y * 24.)));
    col *= .80 + .30 * noise(vec2(curl * 46., q.x * 30.));
    col = mix(col, vec3(.70, .50, .40), smoothstep(.64, .54, q.x + q.y * .22) * .22);
    m.color = col; m.rough = .50; m.thin = .38;
    m.n = furBump(n, q, vec3(40., 40., 30.), .05);
  } else if (id == KEY) {
    vec3 q = (p - uKeyPos) * uKeyRot;
    float gemT = smoothstep(.062, .042, length(q - vec3(0., .112, 0.))) + smoothstep(.052, .034, length(q - vec3(0., 0., 0.)));
    vec3 gold = mix(vec3(.74, .48, .15), vec3(1., .76, .34), noise(q * 28.));
    m.color = mix(gold, vec3(.92, .90, .84), gemT * .7); m.rough = .22; m.wet = .07;
    float pulse = .82 + .18 * sin(uTime * 5.5);
    vec3 warmE = mix(WARM, WARM2, smoothstep(0., .3, q.z)) * (.72 + .40 * pulse);
    vec3 gemE = mix(vec3(1., .78, .40), vec3(1., .93, .78), .5 + .5 * sin(uTime * 4.5));
    m.emit = mix(warmE, gemE * 1.0, gemT) * uGlow * (.82 + .42 * gemT);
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
    float hL = length(p - uHandL), hR = length(p - uHandR);
    float hd = min(hL, hR);
    vec3 sleeve = mix(vec3(.205, .100, .050), vec3(.325, .168, .082), noise(p * 14.)) * (.86 + .22 * noise(p * 70.));
    float cuffM = smoothstep(.190, .160, hd) * smoothstep(.095, .125, hd);
    float pawM = smoothstep(.128, .092, hd);
    vec3 cfur = mix(vec3(.56, .40, .23), vec3(.86, .70, .48), noise(p * 40.));
    vec3 paw = mix(vec3(.74, .58, .40), vec3(.95, .84, .65), noise(p * 55.));
    vec3 col = mix(sleeve, cfur, cuffM * .9);
    col = mix(col, paw, pawM * .95);
    float toe = smoothstep(.060, .03, hd);
    col *= 1. - .18 * toe * pawM * step(.5, fract(p.x * 190. + p.y * 40.));   // little finger grooves on the paws
    m.color = col; m.rough = .56; m.thin = .22;
    m.n = furBump(n, p, vec3(42., 42., 42.), .045);
  }
  return m;
}

// Cold night air over the town, warming a little from its windows, and turning gold at dawn.
vec3 sky(vec3 d) {
  vec3 nite = mix(vec3(.030, .062, .13), vec3(.012, .022, .055), smoothstep(-.4, .9, d.y));
  float tw = max(dot(d, normalize(vec3(0., .10, -1.))), 0.);
  nite += WARM2 * uTownAmb * .015 * pow(tw, 10.);
  vec3 sd = normalize(vec3(-.58, .40, .70));
  float sa = max(dot(d, sd), 0.);
  vec3 day = mix(vec3(.52, .29, .17), vec3(.10, .19, .36), smoothstep(.0, .8, d.y));
  day += DAWN * (.32 * pow(sa, 6.) + 2.2 * pow(sa, 80.));
  return mix(nite, day, uDawn);
}

// Dust in the clock tower: warm near the key, cold and blue away from it, gold in the dawn.
vec3 sparks(vec3 o, vec3 d, float t) {
  vec3 s = vec3(0);
  for (int i = 0; i < 18; i++) {
    vec3 h = vec3(hash(vec2(i, 1)), hash(vec2(i, 2)), hash(vec2(i, 3)));
    vec3 c = vec3(-1.7, .15, -1.0) + vec3(3.4, 2.6, 2.4) * fract(h + uTime * vec3(.004, .005, .003) * (h.zxy + .3)) + .04 * sin(uTime * .8 + h * 40.);
    vec3 v = c - o; float k = dot(v, d), q = length(v - d * k);
    if (k > .1 && k < t) {
      float prox = 1. / (length(c - uKeyPos) * length(c - uKeyPos) + .30);
      s += (WARM * (uGlow * 1.15 * prox) + COLD * .26 + DAWN * (uDawn * .55)) * exp(-q * q / (.00030 + .00048 * h.x));
    }
  }
  return s;
}
