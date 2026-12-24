// world.glsl: HOW "Tilly's Last Turn" LOOKS. Every thing is drawn by this code.
// The camera in index.html calls six things from this file:
//   ground(xz)       height of the stage floor (story.js reads it too)
//   map(p)           distance to the nearest thing, and which thing it is
//   material(p,n,id) colour, roughness, light of that thing
//   sky(d)           cold light from far away, and the fog colour
//   lampColor()      the one warm light (Tilly's clockwork key). Its place is uLight
//   sparks(o,d,t)    snow and dust in the air
// Every value story.js returns in pose() arrives here as a uniform with a "u" in front.
//
// The place: the open belfry at the top of the town clock. Tilly works on the frosty stone
// terrace under the great dial, its brass gear train and a steep tiled hood. Below her the
// roofs of the sleeping town climb the hill, and at the end the sun comes up behind them.

uniform float uTime, uGlow, uExpose, uBloom, uWake;
uniform float uFrost, uSnap, uTownDark, uRelight, uTownAmb, uDawn, uChime;
uniform float uKeyInBack, uHeart, uClockGlow, uScarf, uTail;
uniform float uHourAng, uMinAng, uGearA, uGearB, uCrankOn;
uniform vec3 uLight, uKeyPos, uBodyPos, uHeadPos, uShoulderL, uShoulderR, uHandL, uHandR;
uniform vec3 uFootL, uFootR, uBrokenPos, uCrankHub, uCrankHandle;
uniform mat3 uBody, uHead, uKeyRot, uFootLTurn, uFootRTurn, uBrokenRot;
uniform vec4 uFace;                 // open, sad, happy, bright
uniform vec2 uGaze;                 // left-right, up-down, in radians

const float FOG = .024;
const vec3 WARM = vec3(1., .52, .19), WARM2 = vec3(1., .76, .46), COLD = vec3(.17, .33, .58), DAWN = vec3(1., .64, .34);
const float STAGE = 1., TOWN = 2., CLOCK = 3., RIM = 4., HAND = 5., GEAR = 6., BODY = 7., HEAD = 8., EARIN = 9.,
            EYE = 10., NOSE = 11., SCARF = 12., FOOT = 13., TAIL = 14., KEY = 15., CRANK = 16., ARM = 17.,
            BROKEN = 18., HUB = 19., LEG = 20., IRON = 21., WOOD = 22., STONE = 23., SNOW = 24., ICE = 25.,
            PROP = 26., LAMP = 27., BROW = 28., LID = 29.;
const vec3 CLKP = vec3(0., 3.22, -3.08);
const vec3 GEAR_A = vec3(-1.04, 1.42, -1.72), GEAR_B = vec3(1.06, 2.12, -2.04);
const float TOWNZ = -8.8;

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
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.) - r; }
float stick(vec3 p, vec3 a, vec3 b, float ra, float rb) { vec3 q = p - a, d = b - a; float s = clamp(dot(q, d) / dot(d, d), 0., 1.); return length(q - d * s) - mix(ra, rb, s); }
float headZ(float x, float y) { return .272 * sqrt(max(0., 1. - (x / .288) * (x / .288) - (y / .278) * (y / .278))) + .006; }
void add(inout vec2 r, float d, float id) { if (d < r.x) r = vec2(d, id); }
vec2 turn2(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x + s * p.y, c * p.y - s * p.x); }
mat3 turned(float turn, float lean, float roll) {
  float a = sin(turn), b = cos(turn), c = sin(lean), d = cos(lean), e = sin(roll), f = cos(roll);
  return mat3(b * f + a * c * e, d * e, -a * f + b * c * e, -b * e + a * c * f, d * f, a * e + b * c * f, a * d, -c, b * d);
}

// ---------- the terrace ----------
float ground(vec2 p) { return 0.; }

// a thick frost-worn flagstone deck on top of the belfry, with a carved stone lip
float sdDeck(vec3 p) {
  float d = box(p - vec3(0., -.13, -.85), vec3(2.17, .13, 2.57), .05);
  d = min(d, box(p - vec3(0., -.275, -.85), vec3(2.26, .055, 2.66), .04));          // moulded cornice
  d = min(d, box(p - vec3(0., -.37, -.85), vec3(2.10, .055, 2.50), .03));            // lower fillet
  return d;
}

// a gear with a toothed rim, five curved spokes and a hub (side = z, axis = z)
float sdGear(vec3 q, float R, float teeth, float ang) {
  q.xy = turn2(q.xy, ang);
  float r = length(q.xy), a = atan(q.y, q.x);
  float tooth = smoothstep(-.30, .30, cos(a * teeth));
  float rimIn = R * (.80 - .025 * tooth), rimOut = R * (.86 + .14 * tooth);
  float rim = max(r - rimOut, rimIn - r);
  float hub = max(r - R * .26, -(r - R * .10));
  float spoke = 1e3;                                                               // five fat spokes with a gentle curve
  for (int i = 0; i < 5; i++) {
    float a0 = float(i) * 1.25664 + .22 * (r / R - .55) * 2.2;
    vec2 d = vec2(cos(a0), sin(a0));
    vec2 rel = q.xy - d * R * .52; rel -= d * dot(rel, d);
    spoke = min(spoke, max(abs(dot(rel, vec2(-d.y, d.x))) - R * .070, abs(dot(q.xy, d)) - R * .40));
  }
  float body = min(rim, min(hub, spoke));
  float z = abs(q.z) - .060 - .018 * smoothstep(R * .8, R, r);
  return max(body * .92, z * .9) * .86;
}

float sdClock(vec3 p, inout vec2 r) {
  vec3 q = p - CLKP;
  float bd = length(q) - 1.72; if (bd > .15) { r.x = min(r.x, bd); return bd; }
  // enamel dial with a bevelled edge
  add(r, max(length(q.xy) - 1.235, abs(q.z) - .095) * .95, CLOCK);
  add(r, max(abs(length(q.xy) - 1.31) - .085, abs(q.z + .01) - .165) * .92, RIM);
  // the two hands, in the plane above the dial
  vec3 hq = q; hq.z -= .195;
  for (int i = 0; i < 2; i++) {
    float a = i == 0 ? uHourAng : uMinAng, len = i == 0 ? .66 : 1.02, th = i == 0 ? .058 : .042;
    vec2 dir = vec2(sin(a), cos(a)), side = vec2(dir.y, -dir.x);
    float u = dot(hq.xy, dir), v = dot(hq.xy, side);
    float uc = clamp(u, -.17, len), w = mix(th, th * .40, clamp(u / len, 0., 1.));
    // spade tip on the hour hand, a slim point on the minute hand
    float tip = length(vec2(u - len, v * 1.6)) - (i == 0 ? .072 : .045);
    float dd = min(length(vec2(u - uc, v)) - w, tip);
    add(r, max(dd, abs(hq.z) - .032) * .9, HAND);
  }
  add(r, length(hq - vec3(0., 0., .012)) - .098, RIM);
  add(r, ball(hq - vec3(0., 0., .065), vec3(.044, .044, .036)), RIM);
  return bd;
}

void tilly(vec3 p, inout vec2 r) {
  float bd = length(p - uBodyPos - vec3(0., .88, 0.)) - 1.28;
  if (bd > .25) { r.x = min(r.x, bd); return; }
  vec3 b = (p - uBodyPos) * uBody;
  // tailored coat: shoulders, cinched waist, flared skirt, hem
  float torso = ball(b - vec3(0., .845, 0.), vec3(.292, .175, .205));
  torso = smin(torso, ball(b - vec3(0., .675, -.005), vec3(.232, .155, .186)), .105);
  torso = smin(torso, ball(b - vec3(0., .485, 0.), vec3(.312, .215, .248)), .085);
  add(r, torso * .88, BODY);
  vec3 hq = b - vec3(0., .322, 0.);
  add(r, (length(vec2(length(hq.xz * vec2(1., 1.06)) - .307, hq.y)) - .026) * .9, BODY);
  // the coat's rolled collar behind the scarf
  vec3 cq = b - vec3(0., .985, -.03);
  add(r, (length(vec2(length(cq.xz * vec2(1., .90)) - .205, cq.y * 1.2)) - .050) * .88, BODY);
  // legs: fur trousers from each hip down to the planted boot
  for (int i = 0; i < 2; i++) {
    vec3 foot = i == 0 ? uFootL : uFootR;
    vec3 hip = uBodyPos + uBody * vec3(i == 0 ? .128 : -.128, .36, 0.);
    vec3 ank = foot + vec3(0., .105, 0.);
    vec3 mid = mix(hip, ank, .52) + vec3(0., 0., .034);
    float leg = min(stick(p, hip, mid, .098, .084), stick(p, mid, ank, .084, .076));
    add(r, leg * .9, LEG);
  }
  // scarf wrapped round her neck, with a knot and two loose ends
  vec3 sq = b - vec3(0., 1.000, .005);
  add(r, (length(vec2(length(sq.xz * vec2(1., .94)) - .238, sq.y)) - .070 + .009 * sin(atan(sq.z, sq.x) * 3. + sq.y * 40.)) * .85, SCARF);
  add(r, ball(b - vec3(-.192, .966, .190), vec3(.090, .078, .078)) * .88, SCARF);
  vec3 s0 = vec3(-.205, .956, .202), s1 = vec3(-.262 + uScarf * .05, .79, .286), s2 = vec3(-.294 + uScarf * .11, .575, .316);
  vec3 s3 = vec3(-.088, .946, .228), s4 = vec3(-.078 + uScarf * .04, .80, .300), s5 = vec3(-.058 + uScarf * .08, .685, .330);
  add(r, min(stick(b, s0, s1, .064, .056), stick(b, s1, s2, .056, .046)) * .88, SCARF);
  add(r, min(stick(b, s3, s4, .054, .048), stick(b, s4, s5, .046, .038)) * .88, SCARF);
  // long tail curling behind her
  vec3 t0 = vec3(.0, .38, -.24), t1 = vec3(.0 + uTail * .04, .26, -.47), t2 = vec3(.25 + uTail * .10, .21, -.62),
       t3 = vec3(.45 + uTail * .17, .34, -.55), t4 = vec3(.51 + uTail * .23, .53, -.39);
  float tailD = min(min(stick(b, t0, t1, .060, .050), stick(b, t1, t2, .050, .040)),
                    min(stick(b, t2, t3, .040, .031), stick(b, t3, t4, .031, .022)));
  add(r, min(tailD, length(b - t4) - .025) * .85, TAIL);
  // boots: toe, heel, folded cuff — locked to the floor
  for (int i = 0; i < 2; i++) {
    vec3 foot = i == 0 ? uFootL : uFootR; mat3 FT = i == 0 ? uFootLTurn : uFootRTurn;
    vec3 f = (p - foot) * FT;
    float boot = ball(f - vec3(0., .062, .030), vec3(.104, .064, .174));
    boot = smin(boot, ball(f - vec3(0., .078, -.072), vec3(.080, .082, .084)), .05);
    boot = smin(boot, ball(f - vec3(0., .130, -.028), vec3(.075, .060, .074)), .04);
    add(r, boot * .86, FOOT);
    add(r, ball(f - vec3(0., .152, -.050), vec3(.096, .034, .098)) * .88, FOOT);
  }
  // arms: puffed sleeve from the shoulder, fur cuff, soft paw with three finger lobes and a thumb
  for (int i = 0; i < 2; i++) {
    vec3 sh = i == 0 ? uShoulderL : uShoulderR, hd = i == 0 ? uHandL : uHandR;
    vec3 d = normalize(hd - sh), side = normalize(cross(d, vec3(0., 1., 0.))), up2 = cross(side, d);
    float arm = smin(ball(p - (sh + d * .040), vec3(.112, .104, .108)), stick(p, sh + d * .035, hd - d * .062, .090, .062), .055);
    add(r, arm * .88, ARM);
    add(r, ball(p - (hd - d * .080), vec3(.074, .070, .074)) * .88, ARM);
    float paw = ball(p - hd, vec3(.062, .058, .060));
    for (int k = 0; k < 3; k++) {
      float kk = float(k) - 1.;
      paw = smin(paw, stick(p, hd + d * .018 + up2 * (kk * .025), hd + d * .055 + up2 * (kk * .036) - side * .004, .022, .017), .015);
    }
    float ts = i == 0 ? 1. : -1.;
    paw = smin(paw, stick(p, hd + side * ts * .044 - d * .010, hd + side * ts * .070 + d * .016, .025, .017), .017);
    add(r, paw * .88, ARM);
  }
  // head: round skull, white muzzle, fluffy cheeks, ears, eyes, little nose, eyebrows and whiskers
  vec3 q = (p - uHeadPos) * uHead;
  float hd = length(q) - .58;
  if (hd < .16) {
    float head = smin(ball(q, vec3(.288, .278, .272)), ball(q - vec3(0., -.062, .205), vec3(.190, .148, .202)), .11);
    head = smin(head, ball(q - vec3(.152, -.086, .128), vec3(.132, .112, .128)), .09);
    head = smin(head, ball(q - vec3(-.152, -.086, .128), vec3(.132, .112, .128)), .09);
    // soft scalloped cheek fluff and a little rounded crown tuft (blended into the skull, never spiky)
    for (int i = 0; i < 2; i++) {
      float s = i == 0 ? 1. : -1.;
      head = smin(head, ball(q - vec3(s * .258, -.052, .086), vec3(.072, .068, .078)), .042);
      head = smin(head, ball(q - vec3(s * .282, -.116, .066), vec3(.058, .052, .062)), .038);
      head = smin(head, ball(q - vec3(s * .274, .002, .070), vec3(.054, .052, .060)), .038);
    }
    head = smin(head, ball(q - vec3(.004, .290, .034), vec3(.050, .032, .048)), .034);
    head = smin(head, ball(q - vec3(.062, .270, .012), vec3(.040, .028, .040)), .032);
    add(r, head * .86, HEAD);
    for (int i = 0; i < 2; i++) {
      float s = float(i) * 2. - 1.;
      add(r, ball(q - vec3(s * .228, .290, -.040), vec3(.126, .180, .052)) * .86, HEAD);
      add(r, ball(q - vec3(s * .238, .286, .003), vec3(.076, .122, .032)) * .86, EARIN);
      add(r, stick(q, vec3(s * .195, .230, .030), vec3(s * .170, .300, .052), .032, .006) * .9, HEAD);
      add(r, stick(q, vec3(s * .250, .225, .028), vec3(s * .290, .300, .045), .030, .006) * .9, HEAD);
      float op = clamp(uFace.x, 0., 1.15), shut = 1. - smoothstep(0., .58, op), wide = clamp((op - 1.) * 2.5, 0., 1.);
      vec3 le = q - vec3(s * .125, .064, .226), er = vec3(.054, max(.011, .058 * op), .044), lr = vec3(.058, .060, .047);
      add(r, ball(le, er) * .84, EYE);
      float hU = mix(.66 - .06 * uFace.y + .12 * wide + .04 * uFace.z, -.58, shut), hL = mix(-.86 + .42 * clamp(uFace.z, 0., 1.) - .06 * uFace.y, .58, shut);
      add(r, max(ball(le, lr), hU * lr.y - le.y) * .88, LID);
      add(r, max(ball(le, lr), le.y - hL * lr.y) * .88, HEAD);
      // arched brows riding the forehead: the inner ends lift when she is sad, the arch lifts when she smiles
      float bx0 = .056, by0 = .150 + .013 * uFace.y - .004 * uFace.z, bx1 = .124, by1 = .178 + .006 * uFace.z - .004 * uFace.y,
            bx2 = .186, by2 = .146 - .018 * uFace.y + .008 * uFace.z;
      vec3 B0 = vec3(s * bx0, by0, headZ(bx0, by0)), B1 = vec3(s * bx1, by1, headZ(bx1, by1)), B2 = vec3(s * bx2, by2, headZ(bx2, by2));
      add(r, min(stick(q, B0, B1, .0088, .0082), stick(q, B1, B2, .0082, .0042)) * .9, BROW);
      vec3 tb = q - vec3(s * .0095, -.140, .372);
      add(r, box(tb, vec3(.0078, .0135, .0070), .004) * .9, HEAD);
    }
    add(r, ball(q - vec3(0., -.040, .404), vec3(.039, .031, .033)) * .85, NOSE);
    for (int i = 0; i < 3; i++) {
      float k = float(i) - 1.;
      add(r, stick(q, vec3(.100, -.100 + k * .020, .335), vec3(.304, -.076 + k * .045 - .012 * k * k, .252 + k * .010), .0032, .0010) * .9, HEAD);
      add(r, stick(q, vec3(-.100, -.100 + k * .020, .335), vec3(-.304, -.076 + k * .045 - .012 * k * k, .252 + k * .010), .0032, .0010) * .9, HEAD);
    }
  } else r.x = min(r.x, hd);
}

float sdKeyB(vec3 q) {
  float rr = length(q.xy);
  float ring = length(vec2(rr - .120, q.z)) - .028;
  float collar = length(vec2(rr - .054, q.z)) - .015;
  float stud = min(min(length(q.xy - vec2(.058, .058)), length(q.xy - vec2(-.058, .058))),
                   min(length(q.xy - vec2(.058, -.058)), length(q.xy - vec2(-.058, -.058)))) - .017;
  stud = length(vec2(stud, q.z)) - .014;
  float shaft = stick(q, vec3(0., 0., .02), vec3(0., 0., .435), .034, .025);
  vec3 b1 = q - vec3(.050, 0., .365); float bit1 = max(max(abs(b1.x) - .032, abs(b1.y) - .022), abs(b1.z) - .048);
  vec3 b2 = q - vec3(.066, 0., .292); float bit2 = max(max(abs(b2.x) - .026, abs(b2.y) - .019), abs(b2.z) - .030);
  float pearl = length(q) - .030;
  return min(min(min(ring, collar), min(stud, shaft)), min(min(bit1, bit2), pearl));
}

// ---------- the belfry around the clock ----------
void belfry(vec3 p, inout vec2 r) {
  float bb = length(p - vec3(0., 3.4, -3.0)) - 4.25;
  if (bb > .3) { r.x = min(r.x, bb); return; }
  // big carved oak posts, top beam, sill beam and braces
  float wood = box(p - vec3(1.72, 2.50, -3.02), vec3(.105, 2.55, .115), .022);
  wood = min(wood, box(p - vec3(-1.72, 2.50, -3.02), vec3(.105, 2.55, .115), .022));
  wood = min(wood, box(p - vec3(0., 4.86, -3.02), vec3(2.10, .125, .130), .028));
  wood = min(wood, box(p - vec3(0., .085, -2.98), vec3(2.06, .095, .115), .025));
  wood = min(wood, stick(p, vec3(1.72, 4.02, -3.03), vec3(.62, 4.80, -3.03), .072, .062) * .9);
  wood = min(wood, stick(p, vec3(-1.72, 4.02, -3.03), vec3(-.62, 4.80, -3.03), .072, .062) * .9);
  if (wood < .22) add(r, wood * .92, WOOD); else r.x = min(r.x, wood);
  // square stone plinths under the posts
  for (int i = 0; i < 2; i++) {
    float sx = i == 0 ? 1.72 : -1.72;
    float pl = box(p - vec3(sx, .13, -3.02), vec3(.17, .15, .17), .03);
    add(r, pl * .9, STONE);
    add(r, ball(p - vec3(sx, .315, -3.02), vec3(.155, .075, .158)) * .9, SNOW);
  }
  // roof hood: steep snowy tiles over the dial, bargeboards and a little iron finial
  if (abs(p.x) < 2.55 && p.y > 4.55 && p.y < 6.75 && p.z > -3.9 && p.z < -2.25) {
    float surf = 6.18 - .61 * abs(p.x);
    float slab = max(abs(p.y - surf + .055) * .82 - .050, abs(p.z + 3.12) - .56);
    slab = max(slab, abs(p.x) - 2.32);
    add(r, slab * .9, STONE);                                                     // dark tiles / underside
    // snow blanket on the roof
    float sn = max(abs(p.y - surf - .055) * .82 - (.045 + .018 * sin(p.x * 7. + p.z * 9.)), abs(p.z + 3.12) - .53);
    sn = max(sn, abs(p.x) - 2.28);
    add(r, sn * .85, SNOW);
    // bargeboard timber rim along the gable edge
    float bg = max(abs(abs(p.y - surf + .04) * .82 - .0) - .065, abs(p.z + 2.575) - .050);
    bg = max(bg, abs(p.x) - 2.34);
    add(r, bg * .9, WOOD);
  }
  add(r, stick(p, vec3(0., 6.23, -3.10), vec3(0., 6.72, -3.10), .026, .012) * .9, IRON);
  add(r, length(p - vec3(0., 6.74, -3.10)) - .045, IRON);
  // carved circular stone rosette that holds the dial like a rose window
  vec3 rq = p - vec3(0., 3.22, -3.23);
  float rr = length(rq.xy);
  float ring = max(abs(rr - 1.71) - .155, abs(rq.z) - .135) * .9;
  add(r, ring, STONE);
  float back = max(rr - 1.60, abs(rq.z + .075) - .060) * .9;
  add(r, back, STONE);
  // eight little carved bosses round the rosette
  if (rr > 1.45 && rr < 2.02 && abs(rq.z) < .3) {
    float aa = atan(rq.y, rq.x), seg = 6.28318 / 16.;
    float off = (fract(aa / seg + .5) - .5) * seg * rr;
    add(r, ball(rq - vec3(cos(floor(aa / seg + .5) * seg), sin(floor(aa / seg + .5) * seg), .0) * 1.71 + vec3(0., 0., .12), vec3(.070, .070, .050)), STONE);
    float bead = length(vec2(off, abs(rr - 1.86) - .0)) - .0;
    add(r, max(abs(off) - .060, max(abs(rr - 1.71) - .185, abs(rq.z - .12) - .045)) * .9, STONE);
  }
  // axles and bearing plates for the two gear wheels
  for (int i = 0; i < 2; i++) {
    vec3 gc = i == 0 ? GEAR_A : GEAR_B;
    float ax = stick(p, gc + vec3(0., 0., .05), gc + vec3(0., 0., -1.47), i == 0 ? .098 : .118, .090) * .9;
    add(r, ax, IRON);
    float plate = max(length(p.xy - gc.xy) - (i == 0 ? .20 : .25), abs(p.z + 3.115) - .045) * .9;
    add(r, plate, IRON);
    float boss = max(length(p.xy - gc.xy) - (i == 0 ? .10 : .125), abs(p.z + 2.86) - .24) * .9;
    add(r, boss, IRON);
  }
  // the crank's tall iron pedestal on the terrace, with its bearing block under the hub
  float ped = max(length(p.xz - vec2(.68, -.325)) - .165, abs(p.y - .045) - .045) * .85;
  ped = min(ped, stick(p, vec3(.68, .09, -.325), vec3(.68, 1.02, -.325), .066, .046) * .9);
  float knop = ball(p - vec3(.68, .56, -.325), vec3(.090, .055, .090));
  ped = min(ped, knop * .9);
  ped = min(ped, box(p - vec3(.68, 1.16, -.345), vec3(.105, .105, .058), .028) * .9);
  ped = min(ped, max(length(p.xy - vec2(.68, 1.16)) - .155, abs(p.z + .305) - .025) * .9);
  if (ped < .22) add(r, ped, IRON); else r.x = min(r.x, ped);
  // a shaft from the hub back up to the gear frame, with turned collars
  vec3 sa = uCrankHub, sb = uCrankHub + vec3(.18, .35, -2.65);
  vec3 sdv = normalize(sb - sa);
  float shft = stick(p, sa + sdv * .10, sb, .052, .086) * .9;
  float coll = 1e3;
  for (int i = 0; i < 4; i++) coll = min(coll, stick(p, sa + sdv * (.22 + .42 * float(i)), sa + sdv * (.34 + .42 * float(i)), .082, .082) * .9);
  add(r, min(shft, coll), IRON);
  // dangling chains and counterweights either side of the dial
  for (int i = 0; i < 2; i++) {
    float cx = i == 0 ? -1.92 : 1.92, cz = -2.82;
    if (abs(p.x - cx) < .22 && abs(p.z - cz) < .20 && p.y > 2.15 && p.y < 4.85) {
      float chain = stick(p, vec3(cx, 4.78, cz), vec3(cx, 2.64, cz), .020, .020);
      float wt = max(length(p.xz - vec2(cx, cz)) - .105, abs(p.y - 2.50) - .16);
      float cap = max(length(p.xz - vec2(cx, cz)) - .120, abs(p.y - 2.69) - .026);
      add(r, min(chain, min(wt, cap)) * .9, IRON);
      add(r, ball(p - vec3(cx, 2.695, cz), vec3(.118, .040, .118)) * .9, SNOW);
    }
  }
  // icicles hanging from the hood's front eave
  if (p.z > -2.75 && p.z < -2.45 && p.y < 4.90 && p.y > 4.10 && abs(p.x) < 2.28) {
    for (int i = 0; i < 10; i++) {
      float fi = float(i), hx = -2.08 + fi * .46 + .09 * sin(fi * 3.1 + .7);
      float len = .10 + .13 * fract(sin(fi * 7.3 + 1.7) * 4375.5);
      vec3 top = vec3(hx, 6.18 - .61 * abs(hx) - .145, -2.565);
      add(r, stick(p, top, top - vec3(0., len, 0.), .030, .004) * .8, ICE);
    }
  }
  // hanging storm lanterns from the top beam
  for (int i = 0; i < 2; i++) {
    float lx = i == 0 ? -1.28 : 1.28, lz = -2.70;
    float chain = stick(p, vec3(lx, 4.77, -2.86), vec3(lx, 3.72, lz), .012, .012) * .9;
    add(r, chain, IRON);
    float cap = max(length(p.xz - vec2(lx, lz)) - .125, abs(p.y - 3.63) - .060) * .9;
    cap = min(cap, max(length(p.xz - vec2(lx, lz)) - .055 + .035 * smoothstep(3.70, 3.82, p.y), abs(p.y - 3.745) - .070) * .9);
    float glass = max(length(p.xz - vec2(lx, lz)) - .088, abs(p.y - 3.51) - .105) * .9;
    float basep = max(length(p.xz - vec2(lx, lz)) - .100, abs(p.y - 3.40) - .022) * .9;
    add(r, min(cap, basep), IRON);
    add(r, glass, LAMP);
    add(r, ball(p - vec3(lx, 3.795, lz), vec3(.075, .035, .075)) * .9, SNOW);
  }
  // snow banked on the top beam and the sill
  if (abs(p.x) < 2.05 && p.y > 4.93 && p.y < 5.16 && p.z > -3.2 && p.z < -2.82) {
    for (int i = 0; i < 5; i++) {
      float fi = float(i), hx = -1.62 + fi * .81 + .10 * sin(fi * 2.3);
      add(r, ball(p - vec3(hx, 5.005, -3.01), vec3(.42 + .08 * fract(fi * .41), .055 + .02 * fract(fi * .73), .13)) * .9, SNOW);
    }
  }
}

// loose things on the terrace: books, an oil can, a cog, a lantern and a coil of chain
void props(vec3 p, inout vec2 r) {
  if (p.y > .55 || p.z > .2 || p.z < -2.95 || abs(p.x) > 2.05) { r.x = min(r.x, max(.2, max(p.y - .55, max(p.z - .2, -2.95 - p.z)))); return; }
  // two stacked books
  mat3 br = turned(.35, 0., 0.);
  vec3 b1 = (p - vec3(-1.42, .045, -1.05)) * br; float book = box(b1, vec3(.15, .035, .21), .012);
  vec3 b2 = (p - vec3(-1.39, .110, -1.02)) * turned(.55, 0., 0.); book = min(book, box(b2, vec3(.13, .030, .185), .012));
  // little oil can
  float can = max(length(p.xz - vec2(1.38, -.80)) - .075, abs(p.y - .085) - .085) * .9;
  can = min(can, stick(p, vec3(1.38, .165, -.80), vec3(1.30, .27, -.77), .026, .010) * .9);
  can = min(can, max(length(p.xz - vec2(1.38, -.80)) - .045, abs(p.y - .185) - .030) * .9);
  // a spare cog lying flat, half snowed in
  vec3 cg = p - vec3(-.98, .045, -1.62);
  vec3 cgt = vec3(cg.x, -cg.z, cg.y); float cog = sdGear(cgt, .165, 12., .4);
  // a coil of chain at the foot of the back post
  vec3 chq = p - vec3(1.46, .045, -2.35);
  float coil = length(vec2(length(chq.xz * vec2(1., 1.08)) - .135, chq.y)) - .032;
  coil = min(coil, length(vec2(length((chq - vec3(0., .055, 0.)).xz) - .118, chq.y - .055)) - .030);
  // small storm lantern, lit, near the left post
  vec3 lq = p - vec3(-1.62, 0., -2.42);
  float lbase = max(length(lq.xz) - .090, abs(lq.y - .025) - .025) * .9;
  float lglass = max(length(lq.xz) - .062, abs(lq.y - .135) - .085) * .9;
  float lcap = max(length(lq.xz) - .085, abs(lq.y - .235) - .025) * .9;
  float lring = length(vec2(length(lq.xz) - .07, lq.y - .285)) - .010;
  add(r, book * .95, PROP);
  add(r, can * .92, PROP);
  add(r, cog, PROP);
  add(r, coil * .9, IRON);
  add(r, min(lbase, min(lcap, lring)) * .9, IRON);
  add(r, lglass, LAMP);
}

vec2 map(vec3 p) {
  vec2 r = vec2(sdDeck(p), STAGE);
  // the terrace edge drops into the night: only pad the outside
  if (p.y < -.55) r.x = min(r.x, p.y + .55);
  // snow drifted against the back corners and the posts
  if (abs(p.x) < 2.1 && p.z < 1.65 && p.z > -3.35 && p.y > -.02 && p.y < .22) {
    float sn = ball(p - vec3(-1.92, .02, -1.35), vec3(.26, .105, .95));
    sn = min(sn, ball(p - vec3(1.93, .02, -1.55), vec3(.24, .095, .85)));
    sn = min(sn, ball(p - vec3(-.95, .015, -2.88), vec3(.95, .085, .26)));
    sn = min(sn, ball(p - vec3(1.05, .015, -2.84), vec3(.80, .075, .28)));
    sn = min(sn, ball(p - vec3(-1.20, .015, 1.48), vec3(.80, .050, .20)));
    sn = min(sn, ball(p - vec3(-1.68, .02, -2.25), vec3(.22, .09, .40)));
    add(r, sn * .9, SNOW);
  }
  add(r, p.z - TOWNZ, TOWN);
  belfry(p, r);
  sdClock(p, r);
  // the two great wheels of the clock train
  float gd = length(p - GEAR_A) - .96; if (gd < .22) add(r, sdGear(p - GEAR_A, .66, 11., uGearA), GEAR); else r.x = min(r.x, gd);
  gd = length(p - GEAR_B) - 1.10; if (gd < .22) add(r, sdGear(p - GEAR_B, .80, 15., uGearB), GEAR); else r.x = min(r.x, gd);
  tilly(p, r);
  props(p, r);
  // the warm clockwork key
  vec3 kq = (p - uKeyPos) * uKeyRot; float kb = length(kq) - .56;
  if (kb < .15) add(r, sdKeyB(kq) * .85, KEY); else r.x = min(r.x, kb);
  // the crank: its hub, the handle (which snaps off), and later the bare hub
  float hub = max(length(p.xy - uCrankHub.xy) - .134, abs(p.z - uCrankHub.z) - .072) * .85;
  add(r, hub, HUB);
  if (uCrankOn > .01) {
    add(r, stick(p, uCrankHub, uCrankHandle, .046, .040) * .9, CRANK);
    add(r, stick(p, uCrankHandle - vec3(0., 0., .055), uCrankHandle + vec3(0., 0., .075), .086, .082) * .9, CRANK);
  }
  if (uSnap > .01) {
    vec3 bq = (p - uBrokenPos) * uBrokenRot; float bb = length(bq) - .38;
    if (bb < .15) {
      float piece = min(stick(bq, vec3(0., 0., 0.), vec3(0., -.075, 0.), .052, .048) * .9, stick(bq, vec3(0., -.075, -.045), vec3(0., -.075, .075), .080, .078) * .9);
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
vec3 lampColor() { return WARM * uGlow * 5.6; }

// ---------- the town below the belfry, painted on the far night ----------
vec3 townWall(float h) {
  if (h < .15) return vec3(.070, .105, .165);
  if (h < .29) return vec3(.065, .135, .150);
  if (h < .45) return vec3(.235, .195, .140);
  if (h < .60) return vec3(.210, .125, .105);
  if (h < .77) return vec3(.135, .160, .205);
  if (h < .89) return vec3(.180, .135, .095);
  return vec3(.110, .080, .060);
}

// One row of crooked gabled houses. p is the place on the far plane; w = house pitch.
// base = foot of the walls, wh = wall height range, rh = roof height range.
void rowPaint(vec2 p, float w, float seed, float base, vec2 wh, vec2 rh, float haze, float detail, float scale,
              out vec3 rc, out vec3 re, out float a) {
  rc = vec3(0.); re = vec3(0.); a = 0.;
  float x = p.x, y = p.y;
  float sx = x / w + seed * 5.37, i = floor(sx), f = fract(sx);
  float h1 = hash(vec2(i, seed + 1.)), h2 = hash(vec2(i, seed + 2.)), h3 = hash(vec2(i, seed + 3.)),
        h4 = hash(vec2(i, seed + 4.)), h5 = hash(vec2(i, seed + 5.)), h6 = hash(vec2(i, seed + 6.)),
        h7 = hash(vec2(i, seed + 7.)), h8 = hash(vec2(i, seed + 8.));
  float gapL = .035 + .06 * h2, hw = .80 + .15 * h3; float u = (f - gapL) / hw;
  if (u < -.02 || u > 1.02) return;
  float wallH = mix(wh.x, wh.y, h1 * h1 * .6 + .4 * h1);
  float roofH = mix(rh.x, rh.y, h4);
  float gable = step(.26, h5);
  float wallY = base + wallH;
  float top = mix(wallY + .030 + .030 * h2, wallY + roofH * (1. - abs(2. * u - 1.)), gable);
  if (y < base - .01 || y > top + .01) return;
  float e = .007;
  float inX = smoothstep(-e, e, u * w) * smoothstep(-e, e, (1. - u) * w);
  float inY = smoothstep(-e, e, y - base) * smoothstep(-e, e, top - y);
  float body = inX * inY;
  if (body < .002) return;
  float xl = u * w * hw;                                                           // place across this house
  float dy = y - base;
  float fine = noise(vec2(x * 42., y * 42.)) * .55 + noise(vec2(x * 110., y * 95.)) * .45;
  float stain = noise(vec2(x * 7. + i * 3.1, y * 2.3));

  // wall: plaster, stone or brick, with timber framing
  vec3 wall = townWall(h6) * (.74 + .30 * fine + .22 * stain);
  float timberHouse = step(.45, h7) * (1. - step(.5, detail - .5) * 0.);        // detail is 0 far, 1 near
  if (detail > .5 && h6 < .09) {                                                // brick house
    float rowb = floor(dy / (.040 * scale)), ryb = fract(dy / (.040 * scale));
    float bx = xl / (.085 * scale) + .5 * mod(rowb, 2.); float rxb = fract(bx);
    float bh = hash(vec2(floor(bx), rowb + seed));
    float mortar = clamp(smoothstep(.10, .0, min(ryb, 1. - ryb)) + smoothstep(.08, .0, min(rxb, 1. - rxb)), 0., 1.);
    wall = mix(vec3(.24, .115, .075) * (.60 + .60 * bh), vec3(.070, .058, .052), mortar * .7);
    timberHouse = 0.;
  }
  if (detail > .5 && h7 > .42 && h6 >= .09) {
    float beamH = smoothstep(.016, .006, abs(fract(dy / (.36 * scale) + .5) - .5) * .36 * scale);
    float beamB = smoothstep(.018, .006, abs(dy - .025));
    float beamT = smoothstep(.016, .006, abs(y - wallY + .018));
    float post = smoothstep(.022, .008, abs(u - .055) * w * hw) + smoothstep(.022, .008, abs(u - .945) * w * hw);
    if (h8 > .5) post += smoothstep(.018, .007, abs(u - .5) * w * hw);
    float beams = clamp(beamH + beamB + beamT + post, 0., 1.);
    wall = mix(wall, vec3(.048, .030, .020) * (.8 + .4 * fine), beams * .90);
  }

  // roof with old tiles and a thick white cover of snow
  float onRoof = smoothstep(-.008, .012, y - wallY) * gable;
  float tr = (y - wallY) / (.050 * scale);
  float th = hash(vec2(floor(x / (.068 * scale) + .5 * floor(tr)), floor(tr)));
  vec3 slate = mix(vec3(.045, .058, .090), vec3(.085, .100, .140), th) * (.72 + .22 * smoothstep(0., .5, fract(tr)));
  vec3 snow = mix(vec3(.46, .60, .82), vec3(.80, .88, .98), .55 + .45 * noise(vec2(x * 22., y * 22.)));
  float depth = top - y;
  float drift = .5 + .5 * noise(vec2(x * 11., y * 17.));
  float snowMask = smoothstep(.065 * scale + .085 * drift, .010 + .015 * drift, depth) * (.86 + .14 * noise(vec2(x * 30., y * 30.)));
  vec3 roofC = mix(slate, snow, snowMask);
  // rim of snow catches the moon along the top
  roofC += vec3(.20, .26, .34) * smoothstep(.055 * scale, .012, depth) * .5;
  vec3 col = mix(wall, roofC, onRoof);
  col *= 1. - .40 * smoothstep(-.045, .0, y - wallY) * (1. - onRoof);            // eave shadow
  if (gable < .5) col = mix(col, snow, smoothstep(wallY + .034, wallY + .020, y) * .9);

  vec3 em = vec3(.0);
  float chimA = 0.;

  // windows: stone surround, shutters, mullions and warm rooms
  if (detail > .35) {
    int cols = (h5 > .60 || w > .80) ? 3 : 2;
    float ww = .046 * scale, whh = .066 * scale, spY = .33 * scale;
    vec3 shutterCol = h3 > .5 ? vec3(.040, .075, .075) : vec3(.065, .045, .070);
    for (int j = 0; j < 3; j++) {
      if (j >= cols) break;
      float ux = .22 + .56 * (float(j) + .5) / float(cols);
      float dxw = (u - ux) * w * hw;
      for (int k = 0; k < 3; k++) {
        float yc = base + (.37 + .34 * float(k)) * scale;
        if (yc + whh > wallY - .035 || yc - whh < base + .02) break;
        if (k == 0 && abs(ux - .5) < .20) continue;
        float ddy = y - yc, adx = abs(dxw), ady = abs(ddy);
        if (adx > ww + .075 || ady > whh + .040) continue;
        float sh = step(ww - .004, adx) * step(adx, ww + .030) * step(ady, whh + .006) * step(.42, h4);
        float slat = .68 + .32 * step(.5, fract(ddy / (.024 * scale)));
        float open = step(adx, ww) * step(ady, whh);
        float inner = step(adx, ww - .010) * step(ady, whh - .010);
        float surround = step(adx, ww + .016) * step(ady, whh + .020) * (1. - open);
        float sill = step(adx, ww + .026) * step(-whh - .018, ddy) * step(ddy, -whh - .004);
        float mull = clamp((step(adx, .0045) + step(ady, .0045)) * inner, 0., 1.);
        float seedw = i * 7.31 + float(j) * 3.17 + float(k) * 5.53 + seed;
        float w1 = hash(vec2(seedw, 1.7)), w2 = hash(vec2(seedw, 9.3));
        float litN = step(.60, w2) * (1. - uTownDark);
        float litR = smoothstep(w1, w1 + .05, uRelight) * step(.001, uRelight) * step(.18, w2);
        float lit = clamp(max(litN, litR), 0., 1.);
        vec2 sub = floor(vec2(dxw / (ww * .5), ddy / (whh * .5)));
        float ph = hash(vec2(seedw + sub.x * 3.7 + sub.y * 8.1, 4.2));
        float curtain = .70 + .20 * smoothstep(-whh, whh, ddy) + .16 * ph;
        vec3 wc = mix(vec3(1., .48, .16), vec3(1., .78, .42), w1);
        vec3 wcL = wc * (1.45 + .55 * w2) * curtain * lit;
        vec3 glass = vec3(.012, .022, .045) + COLD * .05 * smoothstep(-whh, whh, ddy) + vec3(.020, .038, .065) * step(.55, fract((dxw + ddy) * 9. / scale));
        vec3 cover = mix(col, shutterCol * slat, sh * .95);
        cover = mix(cover, vec3(.25, .27, .31) * (.8 + .3 * fine), clamp(surround + sill, 0., 1.));
        cover = mix(cover, mix(glass, wc * .26, lit * .85), inner);
        cover = mix(cover, vec3(.045, .036, .034), mull * inner * .92);
        cover = mix(cover, vec3(.60, .68, .82), sill * (.5 + .5 * noise(vec2(x * 30., y * 30.))) * .7);   // snow on the sill
        float wm = clamp(open + sh + surround + sill, 0., 1.) * (1. - onRoof);
        col = mix(col, cover, wm);
        em += wcL * inner * (1. - mull) * (1. - onRoof);
        em += wc * .10 * lit * wm * smoothstep(ww + .09, ww, adx) * smoothstep(whh + .07, whh, ady);       // soft spill on the wall
      }
    }
  }
  if (detail > .35) {                                                             // an arched door with a stone step
    float dxd = (u - .5) * w * hw, dyd = dy;
    float rect = max(abs(dxd) - .040 * scale, max(-dyd, dyd - .150 * scale));
    float circ = length(vec2(dxd, dyd - .150 * scale)) - .040 * scale;
    float door = smoothstep(.003, -.003, min(rect, circ)) * (1. - onRoof);
    float planks = .72 + .28 * step(.5, fract(dxd * 62. / scale));
    vec3 wood = mix(vec3(.09, .045, .024), vec3(.17, .090, .048), planks * (.7 + .3 * fine));
    float lampDoor = smoothstep(.020 * scale, .008 * scale, length(vec2(dxd, dyd - .17 * scale)));
    wood = mix(wood, vec3(1., .66, .30) * 1.7, lampDoor * .9);
    col = mix(col, wood, door);
    em += vec3(1., .6, .24) * 1.5 * lampDoor * door;
    em *= 1. - .85 * door;
  }

  // chimney stack with a snow cap
  if (detail > .2) {
    float cu = .24 + .50 * h3, cdx = (u - cu) * w * hw, cw = .042 * scale + .012 * scale * h7;
    float chTop = wallY + (gable > .5 ? roofH * (1. - abs(2. * cu - 1.)) : .03) + .15 * scale + .12 * scale * h4;
    if (h2 > .28 && abs(cdx) < cw + .004 && y > wallY - .10 && y < chTop + .060 * scale) {
      float ca = smoothstep(cw + .003, cw - .003, abs(cdx)) * smoothstep(chTop + .003, chTop - .003, y);
      float pot = smoothstep(.016 * scale, .010 * scale, abs(cdx)) * smoothstep(chTop + .050 * scale, chTop + .044 * scale, y) * smoothstep(chTop - .02, chTop - .012, y);
      vec3 cc = mix(vec3(.15, .085, .065), vec3(.23, .14, .10), fine) * (.75 + .35 * h1);
      cc = mix(cc, vec3(.19, .20, .23), smoothstep(chTop - .05 * scale, chTop - .032 * scale, y) * .8);
      cc = mix(cc, snow, smoothstep(chTop - .030 * scale, chTop - .008 * scale, y) * (.75 + .25 * noise(vec2(x * 32., y * 32.))));
      cc = mix(cc, vec3(.035, .032, .038), pot);
      col = mix(col, cc, ca);
      chimA = ca;
    }
  }

  // distance haze and night shade
  vec3 hazeCol = mix(vec3(.085, .125, .215), vec3(.12, .16, .24), stain);
  hazeCol = mix(hazeCol, vec3(.36, .22, .16), uDawn * .75);
  col = mix(col, hazeCol, haze);
  rc = col; re = em; a = max(body, chimA);
}

Mat townMat(vec3 p, vec3 n) {
  Mat m = Mat(vec3(.05), .88, 0., 0., vec3(0), n);
  vec2 p2 = p.xy;
  float x = p2.x, y = p2.y;

  // ---- night sky, stars, moon and slow clouds ----
  vec3 nite = mix(vec3(.050, .085, .165), vec3(.012, .026, .075), smoothstep(-.8, 3.2, y));
  nite += vec3(.030, .045, .070) * smoothstep(-1.5, 1.4, y) * .4;
  vec2 sc = floor(vec2(x, y) * 34.);
  float st = hash(sc + 11.);
  float star = step(.982, st) * smoothstep(.15, .75, fract(x * 34.)) * smoothstep(.15, .75, fract(y * 34.));
  nite += vec3(.72, .84, 1.) * star * (.35 + .65 * hash(sc + 3.)) * smoothstep(.6, 2.6, y);
  // moon: pale disc with a soft halo, high on the left
  vec2 mo = p2 - vec2(-3.35, 4.15);
  float mr = length(mo);
  float disc = smoothstep(.40, .365, mr);
  float crat = .88 + .12 * noise(mo * 24. + 4.) - .10 * noise(mo * 9. + 1.);
  vec3 moonC = vec3(.92, .93, .88) * 3.2 * crat;
  nite += vec3(.30, .42, .62) * (disc * 1.2 + exp(-mr * 1.5) * .28);
  nite = mix(nite, moonC, disc);
  // thin drifting cloud bands lit by the moon
  float cl = noise(vec2(x * .55 + uTime * .012, y * 1.5)) * .62 + noise(vec2(x * 1.4 + 7., y * 3.2 + uTime * .02)) * .38;
  float clouds = smoothstep(.48, .78, cl) * smoothstep(-1.0, 1.8, y);
  vec3 cloudC = mix(vec3(.045, .062, .105), vec3(.36, .44, .60), smoothstep(.3, 1.6, y) + .3 * exp(-mr * .6));
  nite = mix(nite, cloudC, clouds * .58);
  // first gold of morning along the horizon, and a warmer, brighter sky
  vec3 dawnSky = mix(vec3(.92, .56, .32), vec3(.16, .27, .50), smoothstep(-.3, 3.6, y));
  dawnSky += vec3(1.1, .62, .30) * exp(-max(y - 1.0, 0.) * .8) * .40;
  dawnSky += vec3(1.3, .78, .42) * exp(-length(vec2(x + 1.6, (y - .2) * 2.2)) * .55) * .65;
  vec3 skyC = mix(nite, dawnSky, uDawn);

  vec3 col = skyC, em = skyC * .96 + vec3(.72, .84, 1.) * star * .25 * (1. - uDawn);

  // ---- far hills, two ridges ----
  float hill1 = .52 + .32 * noise(vec2(x * .22 + 4., 1.)) + .10 * sin(x * .8);
  float a1 = smoothstep(.01, -.01, y - hill1);
  vec3 hc1 = mix(vec3(.070, .105, .190), vec3(.80, .48, .28), uDawn * .8) * (.86 + .20 * noise(vec2(x * 3., y * 3.)));
  col = mix(col, hc1, a1); em = mix(em, hc1 * .75, a1);
  float hill2 = .20 + .24 * noise(vec2(x * .34 + 9., 2.)) + .07 * sin(x * 1.3 + 1.);
  float a2 = smoothstep(.01, -.01, y - hill2);
  vec3 hc2 = mix(vec3(.050, .078, .140), vec3(.62, .34, .20), uDawn * .7) * (.85 + .25 * noise(vec2(x * 5., y * 5.)));
  col = mix(col, hc2, a2); em = mix(em, hc2 * .75, a2);

  // ---- far roofs on the horizon, tiny lights ----
  vec3 rc, re; float ra;
  rowPaint(p2, .40, .37, -.72, vec2(.34, .55), vec2(.14, .22), .46, 0., .62, rc, re, ra);
  col = mix(col, rc, ra); em = mix(em, re * .9 + rc * .55, ra);
  rowPaint(p2, .48, .61, -1.15, vec2(.46, .70), vec2(.17, .26), .32, 0., .68, rc, re, ra);
  col = mix(col, rc, ra); em = mix(em, re * 1.1 + rc * .55, ra);

  // ---- the church tower and its needle spire, left of the clock ----
  {
    float cx = x + 2.30, cy = y;
    vec3 tc = vec3(.070, .088, .135) * (.82 + .32 * noise(vec2(x * 26., y * 26.)));
    float tower = smoothstep(.285, .272, abs(cx)) * smoothstep(-2.25, -2.21, cy) * smoothstep(.36, .32, cy);
    // string courses
    tower *= 1. - .35 * smoothstep(.020, .004, abs(fract((cy + 2.25) / .42) - .5) * .42);
    float spH = .36 - cy;                                                         // spire from y=.36 up to 1.38
    float spw = .285 * clamp(spH / 1.02, 0., 1.);
    float spire = smoothstep(spw + .004, spw - .004, abs(cx)) * step(.36, cy) * step(cy, 1.40);
    float spA = clamp(tower + spire, 0., 1.);
    tc = mix(tc, vec3(.060, .075, .115) * (.8 + .35 * noise(vec2(x * 30., y * 30.))), spire);
    // snow on the ledges and along the spire's windward edge
    float snowL = smoothstep(.050, .012, abs(cy - .36)) * smoothstep(.30, .27, abs(cx)) + smoothstep(.050, .012, abs(cy + .52)) * smoothstep(.30, .27, abs(cx));
    snowL = max(snowL, smoothstep(1.38, 1.20, cy) * spire * smoothstep(.10, .0, abs(cx)));
    snowL = max(snowL, smoothstep(.040, .008, abs(cx + spw * .8)) * spire * .5);
    tc = mix(tc, vec3(.64, .75, .92), clamp(snowL, 0., 1.) * .72);
    col = mix(col, tc, spA);
    em = mix(em, tc * .55, spA);
    // belfry louvres and the glowing tower clock
    float lv = smoothstep(.060, .050, abs(cx)) * smoothstep(.050, .0, abs(cy - .04)) * (1. - step(.5, fract(cy * 30.)));
    col = mix(col, vec3(.020, .025, .040), lv * tower * .9); em *= 1. - lv * tower * .8;
    vec2 cq = vec2(cx, cy + .17);
    float cr = length(cq), face = smoothstep(.150, .136, cr), ringB = smoothstep(.022, .008, abs(cr - .155));
    float hand1 = smoothstep(.014, .005, abs(cq.x - .02)) * step(abs(cq.y), .085) * step(0., cq.y);
    float hand2 = smoothstep(.012, .005, abs(cq.y + .02)) * step(abs(cq.x), .062) * step(cq.x, 0.);
    vec3 fcol = vec3(.82, .72, .52) * (.60 + .40 * smoothstep(.15, 0., cr));
    fcol = mix(fcol, vec3(.05, .05, .06), clamp(hand1 + hand2, 0., 1.) * .9);
    float onC = 1. - uTownDark * .8;
    col = mix(col, fcol, face * tower); em = mix(em, fcol * .45, face * tower);
    float glowC = (ringB * .9 + face * .45) * onC;
    em += vec3(1., .70, .36) * glowC * tower * 1.1;
    // a gold weathercock on the tip
    if (cy > 1.36 && cy < 1.56 && abs(cx) < .06) { col = mix(col, vec3(.55, .38, .13), smoothstep(.06, .03, abs(cx))); em += vec3(.5, .33, .10) * .2; }
  }

  // ---- main skyline: dark crooked houses with snow on their backs ----
  rowPaint(p2, .66, .71, -2.32, vec2(1.02, 1.42), vec2(.26, .40), .14, 1., .96, rc, re, ra);
  col = mix(col, rc, ra); em = mix(em, re * 1.2 + rc * .50, ra);
  // ---- second row just below, wide roofs seen from the tower ----
  rowPaint(p2, .88, .23, -4.10, vec2(1.55, 2.05), vec2(.36, .52), .10, 1., .98, rc, re, ra);
  col = mix(col, rc, ra); em = mix(em, re * 1.15 + rc * .42, ra);
  // ---- lowest foreground roofs for the corners of the frame ----
  rowPaint(p2, 1.12, .83, -6.45, vec2(1.85, 2.35), vec2(.40, .58), .06, 1., 1.02, rc, re, ra);
  col = mix(col, rc, ra); em = mix(em, re * 1.1 + rc * .38, ra);

  // ---- chimney smoke, curling up and drifting right ----
  for (int i = 0; i < 4; i++) {
    float fi = float(i), bx = -3.4 + fi * 1.95 + .5 * sin(fi * 3.1);
    vec2 q = p2 - vec2(bx, -1.55 - .2 * fi);
    q.x -= .28 * smoothstep(0., 1.8, q.y) + .10 * sin(q.y * 2.6 + fi + uTime * .18);   // drifting with the wind
    float plume = 0.;
    for (int j = 0; j < 5; j++) {
      vec2 c = vec2(.14 * sin(q.y * 2.6 + float(j) * 1.7 + uTime * .22), .42 * float(j) + .07);
      plume += exp(-dot(q - c, q - c) / (.075 + .035 * float(j)));
    }
    float sm = clamp(plume * .16, 0., .6) * smoothstep(-1.45, -.95, y) * smoothstep(1.4, .3, y);
    vec3 smc = mix(vec3(.24, .29, .42), vec3(1., .66, .40), uDawn * .8);
    col = mix(col, smc, sm); em = mix(em, smc * (.55 + .5 * uDawn), sm);
  }

  // ---- thin ground mist that swallows the lowest roofs ----
  float mist = smoothstep(-2.4, -5.6, y) * (.5 + .5 * noise(vec2(x * .5, y * .8 + 3.)));
  vec3 mistC = mix(vec3(.055, .085, .150), vec3(.66, .44, .32), uDawn * .75);
  col = mix(col, mistC, mist * .62); em = mix(em, mistC * .8, mist * .62);

  // window light should dim/relight with the story; the whole town warms at dawn
  em *= .82 + .40 * uDawn;
  col *= .85 + .30 * uDawn;
  m.color = col * .22; m.emit = em * .92; m.rough = .95;
  return m;
}

// ---------- every surface: colour, roughness, wet sheen, thin light, glow ----------
Mat material(vec3 p, vec3 n, float id) {
  Mat m = Mat(vec3(.2), .6, .02, 0., vec3(0), n);
  float k = noise(p * 4.), f = noise(p * 30.);
  if (id == TOWN) return townMat(p, n);
  else if (id == STAGE) {
    vec2 q = p.xz;
    float row = floor(q.y / .35);
    float fx = q.x / .45 + .5 * mod(row, 2.) + .05 * sin(row * 3.7 + q.y * 1.3);
    float cx = floor(fx), ux = fract(fx) - .5, uy = fract(q.y / .35) - .5;
    float edge = max(abs(ux) - .455, abs(uy) - .46);
    float joint = smoothstep(-.045, -.012, edge);
    float tone = hash(vec2(cx, row + 3.)), tone2 = hash(vec2(cx * 1.7, row + 11.));
    float grain = noise(q * vec2(5., 22.)) * .5 + noise(q * 60.) * .5;
    float crack = smoothstep(.47, .5, noise(q * vec2(2.1, 4.5) + tone * 9.)) * smoothstep(.5, .44, noise(q * 5.5 + 3.)) * (1. - joint);
    vec3 stone = mix(vec3(.135, .150, .180), vec3(.285, .275, .250), tone) * (.78 + .30 * grain) * (.86 + .24 * tone2);
    float worn = smoothstep(.95, .0, length(q - vec2(.25, .55))) * smoothstep(.30, .95, noise(q * 1.6 + 2.));
    stone = mix(stone, stone * 1.16 + .02, worn * .5);
    vec3 col = mix(stone, vec3(.030, .034, .045), joint * .92);
    col = mix(col, col * .42, crack * .8);
    // frost creeping out of the joints, snow banked to the back and round the posts
    float r = length(q - vec2(0., -.85));
    float fr = smoothstep(.46, .84, noise(q * 2.4 + 4.) + .30 * uFrost + .25 * joint + .28 * smoothstep(1.25, 2.2, r));
    fr *= clamp(.28 + .62 * uFrost + .55 * smoothstep(-1.5, -3.0, q.y), 0., 1.);
    vec3 frostC = mix(vec3(.56, .68, .86), vec3(.88, .93, 1.), noise(q * 18.));
    col = mix(col, frostC, fr * .85);
    // wet, iced-over pools that catch the lantern and the key
    float pool = smoothstep(.55, .78, noise(q * 1.9 + 13.)) * smoothstep(-.2, .7, n.y) * (1. - fr);
    col = mix(col, vec3(.018, .024, .036), pool * .86);
    m.color = col; m.rough = mix(mix(.42, .82, joint), .05, pool); m.wet = mix(.05, .36, pool) + fr * .04; m.thin = .04;
    m.n = bump(n, p, .06, .18 + .22 * (1. - pool));
    m.emit = frostC * fr * .05 + COLD * pool * .025;
  } else if (id == CLOCK) {
    vec3 q = p - CLKP; float r = length(q.xy), a = atan(q.x, q.y);
    vec3 dial = mix(vec3(.80, .77, .66), vec3(.62, .59, .50), smoothstep(.30, 1.22, r));
    dial *= .92 + .12 * noise(q.xy * 9.) + .05 * noise(q.xy * 34.);
    float hstep = 6.28318 / 12., mstep = 6.28318 / 60.;
    float ha = abs(fract(a / hstep + .5) - .5) * hstep * r, ma = abs(fract(a / mstep + .5) - .5) * mstep * r;
    float hmark = smoothstep(.040, .026, ha) * smoothstep(.94, .99, r) * smoothstep(1.17, 1.13, r);
    float mmark = smoothstep(.019, .010, ma) * smoothstep(1.08, 1.11, r) * smoothstep(1.21, 1.18, r);
    float qm = smoothstep(.014, .006, ma) * smoothstep(.94, .97, r) * smoothstep(1.02, .99, r);
    float rings = smoothstep(.020, .007, abs(r - .93)) + smoothstep(.013, .005, abs(r - .62)) + smoothstep(.014, .005, abs(r - .30))
                + smoothstep(.022, .010, abs(r - 1.235));
    float mark = clamp(hmark + .62 * mmark + .38 * qm + .8 * rings, 0., 1.);
    vec3 ink = vec3(.050, .055, .070);
    dial = mix(dial, ink, mark * .90);
    // little engraved flowers between the hour ticks
    float pet = 0.;
    for (int i = 0; i < 1; i++) { float aa = fract(a / hstep + .5) - .5; float rr2 = length(vec2(aa * hstep * r, r - 1.045)); pet = smoothstep(.034, .020, rr2); }
    dial = mix(dial, vec3(.30, .25, .16), pet * .35 * (1. - mark));
    float stud = 0.;
    for (int i = 0; i < 4; i++) { float sa = float(i) * 1.5708 + .7854; stud += smoothstep(.072, .052, length(q.xy - vec2(sin(sa), cos(sa)) * .76)); }
    dial = mix(dial, vec3(.56, .37, .11), clamp(stud, 0., 1.) * (1. - .5 * mark));
    // hairline cracks and frost creeping in from the rim
    float crk = smoothstep(.492, .5, noise(q.xy * 3.1 + 7.)) * smoothstep(.5, .485, noise(q.xy * 8.3 + 1.)) * smoothstep(.35, .8, r);
    dial = mix(dial, dial * .55, crk * .8);
    float fr = smoothstep(.42, .84, noise(q.xy * 4.5 + 3.) + .20 * noise(q.xy * 17.)) * smoothstep(.45, 1.20, r) * uFrost;
    fr = max(fr, smoothstep(.55, .9, noise(q.xy * 2.3 + 9.)) * smoothstep(.10, .9, r) * uFrost * .55);
    vec3 frostC = mix(vec3(.66, .82, .96), vec3(.92, .96, 1.), noise(q.xy * 22.));
    float msnow = smoothstep(.55, .95, fract(a / hstep + .5) + .25 * sin(r * 9.)) * smoothstep(.03, .0, abs(r - 1.16)) + 0.;
    m.color = mix(dial, frostC, fr * .78);
    m.rough = mix(.44, .16, clamp(fr * .8 + stud * .5, 0., 1.)); m.wet = .04 + .08 * fr; m.thin = .18;
    m.n = bump(n, p, .05, .10);
    float ripple = .5 + .5 * sin((r - uTime * 1.5) * 26.);
    vec3 glowC = mix(WARM2, vec3(1., .86, .62), smoothstep(.2, 1.1, r));
    m.emit = dial * (.12 + .10 * uClockGlow) * (1. - mark * .65) * (1. - fr * .5);
    m.emit += glowC * (uChime * (.40 + .42 * ripple) + .13 * uClockGlow) * smoothstep(.15, 1.1, r) * (1. - mark * .5);
    m.emit += COLD * fr * (.55 + .25 * uFrost) + frostC * fr * .18;
  } else if (id == RIM) {
    float pat = noise(p * 17.) * .6 + noise(p * 50.) * .4;
    m.color = mix(vec3(.34, .21, .07), vec3(.78, .55, .22), pat) * (.74 + .40 * f);
    float aa = atan(p.x - CLKP.x, p.y - CLKP.y);
    float bolt = smoothstep(.16, .05, abs(fract(aa / 6.28318 * 24. + .5) - .5) * .7);
    m.color = mix(m.color, vec3(.90, .70, .34), bolt * .75);
    m.color *= 1. - .30 * smoothstep(.18, .06, abs(fract(aa / 6.28318 * 12. + .5) - .5) * .55);
    m.rough = mix(.26, .40, 1. - pat); m.wet = .07;
    m.emit = WARM * (uChime * .70 + .14 * uClockGlow + .03 * uGlow) * (.55 + .45 * bolt);
    // frost on the upper half and edges of the rim
    float fr = smoothstep(.46, .84, noise(p * 9. + 3.) + .18 * noise(p * 26.)) * uFrost * smoothstep(-.6, .9, n.y + .3 * bolt);
    m.color = mix(m.color, vec3(.64, .80, .95), fr * .55);
    m.emit += COLD * fr * .16;
  } else if (id == HAND) {
    m.color = vec3(.050, .062, .095) * (.8 + .4 * f); m.rough = .26; m.wet = .06;
    m.emit = vec3(.75, .82, .95) * (.04 + .30 * uChime);
  } else if (id == GEAR) {
    float dl = length(p - GEAR_A), dr = length(p - GEAR_B);
    float ang = dl < dr ? uGearA : uGearB; vec3 c = dl < dr ? GEAR_A : GEAR_B;
    vec3 q = p - c; q.xy = turn2(q.xy, ang); float r = length(q.xy), a = atan(q.y, q.x), rr = dl < dr ? .66 : .80;
    float groove = .5 + .5 * sin(r * 170.);
    float brushed = noise(vec2(a * 3. + 2. * sin(a * 8.), r * 26.));
    vec3 brass = mix(vec3(.235, .130, .045), vec3(.66, .43, .155), smoothstep(.12, .86, noise(q * 5.5) * .58 + groove * .12 + brushed * .30));
    float edge = smoothstep(.78, .98, r / rr);
    brass = mix(brass, vec3(.90, .70, .38), edge * .55);
    float spoke = smoothstep(.62, .86, r / rr);
    brass *= mix(.76, 1.06, spoke);                                                 // spokes sit a little brighter than the web
    float rust = smoothstep(.54, .80, noise(q * 11. + 2.));
    brass = mix(brass, vec3(.17, .085, .040), rust * .50);
    m.color = brass; m.rough = .30; m.wet = .06; m.thin = .07;
    float fr = smoothstep(.38, .76, noise(q * 6.5 + 3.) + .22 * noise(q * 23.) + .18 * uFrost) * uFrost;
    fr = max(fr, smoothstep(.62, .92, noise(q * 3.1 + 7.)) * uFrost * .65);
    m.color = mix(m.color, vec3(.66, .83, .97), fr * .78);
    m.rough = mix(m.rough, .18, fr * .8);
    m.emit = COLD * fr * (.55 + .30 * uWake) + WARM * (uChime * .12 + .06 * uWake) * smoothstep(-.05, .10, q.z) * (.5 + .5 * spoke)
           + vec3(.22, .30, .46) * edge * .05;
  } else if (id == BODY) {
    vec3 q = (p - uBodyPos) * uBody; float ang = atan(q.x, q.z);
    float wool = noise(q * 90.) * .5 + noise(vec2(ang * 22., q.y * 30.)) * .5;
    float felt = noise(vec2(ang * 6., q.y * 9.));
    vec3 coat = mix(vec3(.180, .082, .038), vec3(.330, .160, .074), felt) * (.82 + .26 * wool);
    coat *= .80 + .32 * smoothstep(.24, .95, q.y);
    float front = smoothstep(.02, .12, q.z);
    float halfW = .028 + .088 * smoothstep(.42, .95, q.y);
    float open = smoothstep(halfW + .014, halfW - .010, abs(q.x - .012)) * front * smoothstep(.38, .43, q.y) * smoothstep(1.05, .95, q.y);
    coat = mix(coat, vec3(.040, .022, .015), open * .88);
    vec3 chest = mix(vec3(.72, .55, .34), vec3(.97, .85, .62), noise(vec2(q.x * 42., q.y * 12.)) * .6 + noise(vec2(q.x * 28., q.y * 70.)) * .4);
    chest *= .82 + .24 * noise(vec2(q.x * 70., q.y * 14.));
    vec3 col = mix(coat, chest, open);
    // folded lapels along both sides of the opening
    float lapD = abs(abs(q.x - .012) - (halfW + .034));
    float lapBand = smoothstep(.050, .012, lapD) * front * smoothstep(.50, .60, q.y) * smoothstep(1.04, .92, q.y);
    col = mix(col, mix(coat * 1.30, vec3(.40, .22, .11), .55), lapBand * .92);
    float lapEdge = smoothstep(.009, .002, abs(lapD - .040)) * front * smoothstep(.50, .60, q.y) * smoothstep(1.04, .92, q.y);
    col = mix(col, vec3(.54, .33, .16), lapEdge * .55);
    // two columns of brass buttons
    float yy = (q.y - .565) / .088, fy = fract(yy) - .5, bx = abs(q.x) - .155;
    float bv = step(0., yy) * step(yy, 4.) * front;
    float bd = length(vec2(bx, fy * .088));
    float button = smoothstep(.028, .021, bd) * bv, brim = smoothstep(.028, .024, bd) * (1. - smoothstep(.022, .017, bd)) * bv;
    col = mix(col, vec3(.46, .29, .09), button * .95);
    col = mix(col, vec3(.86, .64, .26), brim * .9);
    col = mix(col, vec3(.72, .50, .18), smoothstep(.006, .002, length(vec2(bx, fy * .088))) * bv * .8);
    // leather belt with a brass buckle
    float beltB = smoothstep(.040, .030, abs(q.y - .505 + .012 * sin(ang * 2.))) * smoothstep(.10, .02, q.z) ;
    col = mix(col, vec3(.048, .026, .015) * (.8 + .4 * noise(q.xy * 60.)), beltB * .95);
    col = mix(col, vec3(.46, .30, .12), smoothstep(.006, .002, abs(abs(q.y - .505) - .032)) * beltB * .5);
    float bk = max(abs(q.x) - .054, abs(q.y - .505) - .046);
    float buckle = smoothstep(.006, -.004, bk) * smoothstep(.05, .12, q.z);
    float bh = max(abs(q.x) - .034, abs(q.y - .505) - .026);
    col = mix(col, vec3(.62, .43, .16), buckle);
    col = mix(col, vec3(.10, .055, .025), smoothstep(.004, -.003, bh) * smoothstep(.06, .12, q.z));
    col = mix(col, vec3(.64, .45, .18), smoothstep(.010, .004, abs(q.x)) * smoothstep(.022, .012, abs(q.y - .505)) * buckle);
    // hip pocket flaps, stitched hem and seams
    float pk = smoothstep(.024, .010, abs(q.y - .448)) * smoothstep(.130, .105, abs(abs(q.x) - .178)) * front;
    col = mix(col, coat * .72, pk * .9);
    col = mix(col, vec3(.44, .25, .11), smoothstep(.006, .002, abs(abs(q.y - .448) - .024)) * smoothstep(.130, .105, abs(abs(q.x) - .178)) * front * .5);
    float hem = smoothstep(.018, .005, abs(q.y - .368)) * smoothstep(.15, -.05, q.z);
    col = mix(col, vec3(.36, .19, .09), hem * .55);
    float seamB = smoothstep(.006, .002, abs(q.x)) * smoothstep(0., -.12, q.z) * smoothstep(.40, .50, q.y);
    col = mix(col, coat * .60, seamB * .7);
    float seamS = smoothstep(.008, .002, abs(abs(ang) - 1.15)) * smoothstep(.45, .55, q.y);
    col = mix(col, coat * .68, seamS * .6);
    // the brass keyhole plate on her back, glowing while the key is in
    float sock = length(vec2(q.x, q.y - .70)); float backm = smoothstep(-.04, -.14, q.z);
    float plate = smoothstep(.152, .134, sock) * backm;
    col = mix(col, vec3(.24, .15, .060) * (.82 + .3 * noise(q.xy * 44.)), plate * .92);
    float pring = smoothstep(.152, .143, sock) * (1. - smoothstep(.133, .127, sock)) * backm;
    col = mix(col, vec3(.66, .46, .16), pring);
    float hole = smoothstep(.080, .058, sock) * backm;
    float ring = smoothstep(.022, .008, abs(sock - .106)) * backm;
    col = mix(col, vec3(.010, .008, .012), hole);
    col = mix(col, vec3(.54, .36, .13), ring);
    m.color = col; m.rough = .62; m.wet = .025; m.thin = .20;
    m.n = furBump(n, q, vec3(38., 15., 38.), .035);
    m.emit = WARM * ring * uHeart * (.55 + .95 * uHeart) + WARM * hole * uHeart * .10 + WARM * pring * .025 * uGlow;
  } else if (id == BROW) {
    vec3 q = (p - uHeadPos) * uHead;
    float g = noise(vec2(q.x * 70., q.y * 24.)) * .6 + noise(q * 40.) * .4;
    m.color = mix(vec3(.17, .072, .030), vec3(.39, .19, .085), g); m.rough = .60; m.thin = .30;
    m.n = furBump(n, q, vec3(46., 22., 46.), .04);
  } else if (id == HEAD) {
    vec3 q = (p - uHeadPos) * uHead; float ang = atan(q.x, q.z);
    float strand = noise(vec2(ang * 30., q.y * 9.)) * .48 + noise(vec2(ang * 92., q.y * 18.)) * .32 + noise(vec2(q.x * 84., q.y * 26.)) * .20;
    vec3 fur = mix(vec3(.300, .132, .058), vec3(.545, .285, .132), noise(vec2(ang * 5., q.y * 12.)));
    fur *= .74 + .40 * strand;
    fur += vec3(.42, .25, .11) * smoothstep(.60, .86, noise(vec2(ang * 150., q.y * 20.))) * .20;
    fur *= .82 + .28 * smoothstep(-.18, .24, q.y);
    float earR = smoothstep(.195, .245, abs(q.x)) * smoothstep(.26, .33, q.y);
    fur = mix(fur, fur * vec3(.72, .68, .70), earR * .6);
    float muz = smoothstep(.36, .16, length((q - vec3(0., -.062, .208)) / vec3(.195, .152, .208))) * smoothstep(.05, .16, q.z);
    float cheek = smoothstep(.17, .05, length(q.xy - vec2(sign(q.x) * .172, -.068))) * smoothstep(.06, .16, q.z);
    vec3 pale = mix(vec3(.72, .60, .43), vec3(.96, .88, .72), strand);
    vec3 col = mix(fur, pale, clamp(muz * .95 + cheek * .44, 0., 1.));
    // cheek fluff tips stay pale
    col = mix(col, pale, smoothstep(.15, .22, abs(q.x)) * smoothstep(.06, -.02, abs(q.y + .075)) * smoothstep(.02, .09, q.z) * (1. - smoothstep(.14, .20, q.z)) * .7);
    float blush = smoothstep(.12, .03, length(q.xy - vec2(sign(q.x) * .19, -.045))) * smoothstep(.14, .22, q.z);
    col = mix(col, vec3(.84, .41, .34), blush * (.12 + .46 * clamp(uFace.z, 0., 1.)));
    // dark lash line hugging the eye
    vec3 lq = q - vec3(sign(q.x) * .125, .064, .228);
    float lr = length(lq / vec3(.056, .058, .045));
    float lash = smoothstep(.11, .0, abs(lr - 1.02)) * smoothstep(.20, .26, q.z) * smoothstep(.30, .24, q.z);
    col = mix(col, vec3(.11, .055, .030), lash * .55);
    // mouth: a soft curve that lifts into a smile or turns down when she is sad, opening as it moves
    float hz = clamp(uFace.z, 0., 1.), sd = clamp(uFace.y, 0., 1.), mx = abs(q.x);
    float mw = .112 + .020 * hz - .028 * sd;
    float lipY = -.124 + (.34 * hz - .26 * sd) * mx - .006 * (1. - mx / mw);
    float openH = .007 + .021 * hz + .016 * sd;
    float inX = smoothstep(mw, mw - .022, mx);
    float mfront = smoothstep(.29, .34, q.z);
    float lip = smoothstep(.010, .003, abs(q.y - lipY)) * inX;
    float cav = smoothstep(.0, .010, lipY - q.y) * smoothstep(lipY - openH, lipY - openH + .010, q.y) * inX;
    float chin = smoothstep(.014, .0, abs(q.y - (lipY - openH - .014))) * smoothstep(.36, .42, q.y) * smoothstep(.060, .020, mx);
    col = mix(col, vec3(.12, .045, .040), max(lip * .80, cav * .95) * mfront);
    col = mix(col, vec3(.30, .16, .10), chin * .25);
    // little teeth under the nose
    float teeth = smoothstep(.030, .018, abs(q.x)) * smoothstep(-.122, -.133, q.y) * smoothstep(-.158, -.148, q.y) * smoothstep(.355, .368, q.z);
    col = mix(col, vec3(.93, .90, .80), teeth * .92);
    // whiskers read as pale threads
    float wm = smoothstep(.25, .30, q.z) * smoothstep(.13, .19, abs(q.x)) * smoothstep(.035, .012, abs(q.y + .092));
    col = mix(col, vec3(.90, .86, .78), wm * .9);
    m.color = col; m.rough = .56; m.wet = .025; m.thin = .32;
    m.n = furBump(n, q, vec3(34., 17., 34.), .045 + .035 * muz * (1. - teeth));
  } else if (id == LID) {
    vec3 q = (p - uHeadPos) * uHead; float s = sign(q.x);
    vec3 lq = q - vec3(s * .125, .064, .226);
    float op = clamp(uFace.x, 0., 1.15), shut = 1. - smoothstep(0., .58, op), wide = clamp((op - 1.) * 2.5, 0., 1.);
    float hU = mix(.66 - .06 * uFace.y + .12 * wide + .04 * uFace.z, -.58, shut);
    float k = lq.y / .060;
    float f = noise(vec2(q.x * 86., q.y * 26.)) * .6 + noise(q * 46.) * .4;
    vec3 col = mix(vec3(.20, .088, .038), vec3(.38, .185, .086), f);
    col = mix(col, vec3(.075, .036, .020), smoothstep(hU + .26, hU + .03, k) * .88);
    col += vec3(.42, .26, .12) * smoothstep(hU + .95, hU + .62, k) * .16;
    m.color = col; m.rough = .58; m.thin = .30;
    m.n = furBump(n, q, vec3(46., 22., 46.), .03);
  } else if (id == EARIN) {
    vec3 q = (p - uHeadPos) * uHead;
    float rr = length(vec2(abs(q.x) - .238, q.y - .286) / vec2(.076, .122));
    float rad = noise(vec2(atan(q.x, q.z) * 30., rr * 6.)) * .5 + noise(q * 70.) * .5;
    vec3 col = mix(vec3(.46, .23, .22), vec3(.80, .52, .46), smoothstep(.9, .15, rr)) * (.82 + .26 * rad);
    col = mix(col, vec3(.90, .74, .64), smoothstep(.36, .10, rr) * .25);
    m.color = col; m.rough = .64; m.thin = .50;
    m.n = furBump(n, q, vec3(60., 60., 60.), .03);
  } else if (id == EYE) {
    vec3 q = (p - uHeadPos) * uHead; float s = sign(q.x);
    vec3 ec = vec3(s * .125, .064, .226), er = vec3(.054, max(.011, .058 * clamp(uFace.x, 0., 1.15)), .044);
    vec3 v = normalize((q - ec) / er);
    vec2 g = vec2(sin(uGaze.x), sin(uGaze.y) * .85);
    vec2 d = v.xy - g * .36; float rr = length(d);
    vec3 iris = mix(vec3(.15, .065, .022), vec3(.62, .34, .10), smoothstep(.60, .24, rr));
    iris = mix(iris, vec3(.95, .66, .26), smoothstep(.34, .22, rr) * .60);
    vec3 col = mix(vec3(.93, .90, .84), vec3(.62, .54, .47), smoothstep(.70, 1.0, rr));
    col = mix(col, vec3(.030, .022, .016), smoothstep(.78, .70, rr));
    col = mix(col, iris, smoothstep(.74, .66, rr));
    col = mix(col, vec3(.010, .007, .006), smoothstep(.31, .23, rr));
    col *= mix(.58, 1., smoothstep(.62, .10, v.y));
    float hl = smoothstep(.19, .07, length(d - vec2(-.18, .24))) + .5 * smoothstep(.10, .035, length(d - vec2(.20, -.15)));
    col += vec3(1., .96, .88) * hl * 1.25;
    m.color = col; m.rough = .04; m.wet = .06; m.thin = .10;
    m.emit = iris * .11 * clamp(uFace.w, 0., 1.2) * (1. - smoothstep(.44, .74, rr)) + vec3(1., .95, .85) * hl * (.70 + .5 * clamp(uFace.w, 0., 1.2));
  } else if (id == NOSE) {
    vec3 q = (p - uHeadPos) * uHead;
    vec3 nc = mix(vec3(.21, .070, .066), vec3(.46, .170, .150), smoothstep(-.02, .03, q.z + q.y * .4));
    m.color = nc; m.rough = .10; m.wet = .14; m.emit = vec3(.30, .10, .08) * .05;
  } else if (id == SCARF) {
    vec3 q = (p - uBodyPos) * uBody;
    float rib = .5 + .5 * sin(atan(q.z, q.x) * 44. + q.y * 92.);
    float stripe = smoothstep(.78, .93, abs(fract(q.y * 6.8 - q.x * 2.8 + q.z * 2.1) - .5) * 2.);
    vec3 teal = mix(vec3(.018, .225, .265), vec3(.070, .40, .44), noise(q * 16.));
    vec3 cream = vec3(.86, .74, .47) * (.84 + .20 * rib);
    vec3 col = mix(teal * (.84 + .24 * rib), cream, stripe * .88);
    col *= .86 + .16 * smoothstep(.0, .05, abs(fract(q.y * 6.8 - q.x * 2.8 + q.z * 2.1) - .5) * 2.);
    m.color = col; m.rough = .68; m.thin = .40;
    m.n = furBump(n, q, vec3(52., 34., 52.), .05);
    m.emit = vec3(.02, .10, .12) * .06;
  } else if (id == FOOT) {
    float dl = length(p - uFootL), dr = length(p - uFootR);
    vec3 foot = dl < dr ? uFootL : uFootR; mat3 FT = dl < dr ? uFootLTurn : uFootRTurn;
    vec3 fq = (p - foot) * FT;
    float grain = noise(fq * 26.) * .6 + noise(fq * 80.) * .4;
    vec3 leather = mix(vec3(.095, .045, .024), vec3(.30, .155, .070), grain) * (.82 + .26 * noise(fq * 9.));
    float toe = smoothstep(.075, .125, fq.z); leather *= .80 + .34 * toe;
    leather = mix(leather, vec3(.36, .22, .10), smoothstep(.006, .0, abs(fq.z - .085)) * smoothstep(.030, .045, fq.y) * .35);
    float sole = smoothstep(.028, .010, fq.y);
    leather = mix(leather, vec3(.018, .015, .013), sole);
    leather = mix(leather, vec3(.34, .21, .09), smoothstep(.008, .002, abs(fq.y - .034)) * .6);
    float lc = smoothstep(.010, .002, abs(fract(fq.z * 36.) - .5) * .028) * smoothstep(.052, .026, abs(fq.x)) * smoothstep(.058, .074, fq.y) * smoothstep(.108, .086, fq.y) * smoothstep(.040, .062, fq.z);
    leather = mix(leather, vec3(.62, .48, .26), lc * .85);
    float cuff = smoothstep(1.22, .82, length((fq - vec3(0., .150, -.040)) / vec3(.102, .042, .104)));
    vec3 cfur = mix(vec3(.54, .37, .21), vec3(.86, .70, .48), noise(fq * 42.));
    vec3 col = mix(leather, cfur, cuff * .94);
    m.color = col; m.rough = mix(.34, .64, cuff); m.wet = .07 * (1. - cuff); m.thin = .12;
    m.n = mix(bump(n, fq, .03, .12), furBump(n, fq, vec3(40.), .05), cuff);
  } else if (id == LEG) {
    vec3 q = (p - uBodyPos) * uBody; float ang = atan(q.x, q.z);
    vec3 col = mix(vec3(.150, .072, .036), vec3(.285, .145, .072), noise(vec2(ang * 8., q.y * 14.))) * (.80 + .30 * noise(q * 60.));
    float band = smoothstep(.012, .004, abs(q.y - .180));
    col = mix(col, vec3(.42, .30, .18), band * .45);
    m.color = col; m.rough = .64; m.thin = .16;
    m.n = furBump(n, q, vec3(34., 18., 34.), .045);
  } else if (id == TAIL) {
    vec3 q = (p - uBodyPos) * uBody;
    float curl = atan(q.z + .45, q.x - .15);
    vec3 col = mix(vec3(.36, .185, .10), vec3(.62, .38, .22), noise(vec2(curl * 15., q.y * 24.)));
    col *= .80 + .30 * noise(vec2(curl * 46., q.x * 30.));
    col = mix(col, vec3(.80, .62, .46), smoothstep(.36, .54, q.y + q.x * .25) * .55);
    m.color = col; m.rough = .50; m.thin = .40;
    m.n = furBump(n, q, vec3(40., 40., 30.), .05);
  } else if (id == KEY) {
    vec3 q = (p - uKeyPos) * uKeyRot;
    float gem = smoothstep(.040, .019, length(q));
    float rr = length(q.xy);
    float hamm = noise(q * 28.) * .55 + noise(q * 74.) * .45;
    vec3 gold = mix(vec3(.60, .35, .085), vec3(1., .80, .38), hamm);
    gold *= .88 + .20 * smoothstep(.5, .9, noise(q * vec3(46., 9., 46.)));
    m.color = mix(gold, vec3(.97, .92, .84), gem * .7); m.rough = .19; m.wet = .09;
    float pulse = .84 + .16 * sin(uTime * 5.5);
    vec3 warmE = mix(WARM, WARM2, smoothstep(0., .3, q.z)) * (.62 + .30 * pulse);
    vec3 gemE = mix(vec3(1., .76, .34), vec3(1., .95, .78), .5 + .5 * sin(uTime * 4.6));
    float ringB = smoothstep(.092, .108, rr) * smoothstep(.152, .132, rr);
    float edge = smoothstep(.004, .0, abs(rr - .120) - .020) * .5;
    m.emit = mix(warmE * (.26 + .34 * ringB + .20 * edge), gemE * 1.05, gem) * uGlow;
  } else if (id == CRANK) {
    float grip = smoothstep(.125, .085, length(p - uCrankHandle));
    vec3 brass = mix(vec3(.40, .23, .065), vec3(.90, .64, .22), noise(p * 26.));
    vec3 red = mix(vec3(.40, .050, .024), vec3(.86, .18, .055), .5 + .5 * sin(atan(p.y - uCrankHandle.y, p.x - uCrankHandle.x) * 10. + p.z * 160.));
    red *= .82 + .28 * noise(p * 60.);
    m.color = mix(brass, red, grip); m.rough = .27; m.wet = .08;
    m.emit = WARM * (.05 + .10 * grip) * (.4 + .6 * uGlow);
  } else if (id == BROKEN) {
    vec3 bq = (p - uBrokenPos) * uBrokenRot;
    float grip = smoothstep(.125, .080, length(bq));
    vec3 brass = mix(vec3(.40, .23, .065), vec3(.90, .64, .22), noise(p * 26.));
    vec3 red = mix(vec3(.40, .050, .024), vec3(.86, .18, .055), .5 + .5 * sin(atan(bq.y, bq.x) * 10. + bq.z * 160.));
    m.color = mix(brass, red, grip); m.rough = .27; m.wet = .08;
    m.emit = WARM * (.05 + .11 * grip) * (.4 + .6 * uGlow);
  } else if (id == HUB) {
    vec2 hq = p.xy - uCrankHub.xy; float rr = length(hq), sq = max(abs(hq.x), abs(hq.y));
    float rim = smoothstep(.080, .100, rr) * smoothstep(.140, .131, rr);
    float edge = smoothstep(.038, .050, sq) * smoothstep(.074, .060, sq);
    float front = smoothstep(.10, .045, abs(p.z - uCrankHub.z));
    float riv = smoothstep(.020, .008, length(vec2(abs(hq.x), abs(hq.y)) - vec2(.096, .096)));
    vec3 iron = mix(vec3(.040, .032, .028), vec3(.135, .100, .068), noise(p * 28.));
    vec3 brass = mix(vec3(.38, .22, .060), vec3(.82, .56, .18), noise(p * 23.));
    vec3 col = mix(iron, brass, rim);
    col = mix(col, vec3(.88, .68, .30), riv * .8);
    float socket = smoothstep(.062, .040, sq) * front;
    col = mix(col, vec3(.008, .007, .009), socket);
    m.color = col; m.rough = .27; m.wet = .08;
    m.emit = WARM * uGlow * (.045 + .10 * rim + .07 * edge + .16 * socket) + WARM * uChime * .12 * rim;
  } else if (id == ARM) {
    float hL = length(p - uHandL), hR = length(p - uHandR);
    float hd = min(hL, hR);
    vec3 sleeve = mix(vec3(.18, .085, .040), vec3(.33, .165, .078), noise(p * 14.)) * (.86 + .22 * noise(p * 70.));
    float cuffM = smoothstep(.182, .144, hd) * smoothstep(.082, .114, hd);
    float pawM = smoothstep(.098, .064, hd);
    vec3 cfur = mix(vec3(.56, .40, .23), vec3(.86, .70, .48), noise(p * 40.));
    vec3 paw = mix(vec3(.60, .44, .27), vec3(.88, .76, .58), noise(p * 55.));
    paw = mix(paw, vec3(.48, .31, .17), smoothstep(.055, .020, hd) * .30);
    vec3 col = mix(sleeve, cfur, cuffM * .86);
    col = mix(col, paw, pawM);
    m.color = col; m.rough = .58; m.thin = .22;
    m.n = furBump(n, p, vec3(42., 42., 42.), .045);
  } else if (id == IRON) {
    vec3 iron = mix(vec3(.034, .033, .040), vec3(.115, .098, .080), noise(p * 9.));
    float rust = smoothstep(.50, .78, noise(p * 7. + 4.) * .7 + noise(p * 21.) * .3);
    iron = mix(iron, vec3(.27, .110, .042) * (.62 + .58 * noise(p * 40.)), rust * .74);
    iron = mix(iron, vec3(.21, .24, .29), smoothstep(.58, .82, noise(p * 23.)) * .32);
    float sn = smoothstep(.45, .92, n.y) * smoothstep(.42, .82, noise(p * 12.) + .20 + .30 * uFrost);
    vec3 snowC = mix(vec3(.58, .70, .87), vec3(.93, .96, 1.), noise(p * 20.));
    vec3 col = mix(iron, snowC, sn * .88);
    float fr = smoothstep(.52, .86, noise(p * 8. + 11.)) * uFrost * smoothstep(-.1, .5, n.y + .4 * sn);
    col = mix(col, vec3(.62, .79, .95), fr * .50);
    m.color = col; m.rough = mix(mix(.34, .68, rust), .72, sn); m.wet = .10 * (1. - rust) * (1. - sn); m.thin = .04;
    m.n = bump(n, p, .035, .18 * (1. - sn));
    m.emit = COLD * (fr * .12 + sn * .03);
  } else if (id == WOOD) {
    float vert = step(1.5, abs(p.x)) * step(abs(p.z + 3.02), .36) * step(p.y, 4.78);
    float a = mix(p.x + p.z * .6, p.y, vert);
    float b = mix(p.y + .35 * p.z, p.z + 3.02 + (abs(p.x) - 1.72) * .8, vert);
    float ring = sin(b * 150. + 4.5 * noise(vec2(a * 1.6, b * 9.)) + 6. * noise(vec2(a * 7., b * 40.)));
    float fiber = noise(vec2(a * 4., b * 170.)) * .6 + noise(vec2(a * 13., b * 60.)) * .4;
    float grain = .5 + .5 * ring * .55 + .45 * (fiber - .5);
    vec3 oak = mix(vec3(.052, .030, .018), vec3(.215, .135, .078), grain);
    float check = smoothstep(.60, .74, noise(vec2(a * 2.2, b * 26. + 5.))) * smoothstep(.45, .70, noise(vec2(a * 12., b * 8.)));
    oak *= 1. - .55 * check;
    oak *= .82 + .30 * smoothstep(-.4, .4, b) ;
    float sn = smoothstep(.50, .94, n.y) * smoothstep(.42, .82, noise(p * 11.) + .22 + .30 * uFrost);
    vec3 snowC = mix(vec3(.58, .70, .87), vec3(.93, .96, 1.), noise(p * 20.));
    vec3 col = mix(oak, snowC, sn * .90);
    float fr = smoothstep(.54, .88, noise(p * 7. + 13.)) * uFrost * smoothstep(-.1, .55, n.y + .4 * sn);
    col = mix(col, vec3(.62, .79, .95), fr * .40);
    m.color = col; m.rough = mix(.60, .72, sn); m.wet = .04 * (1. - sn); m.thin = .04;
    m.n = bump(n, p, .035, .24 * (1. - sn) + .10 * sn);
    m.emit = COLD * (fr * .10 + sn * .03);
  } else if (id == STONE) {
    vec2 cr = p.xy - vec2(0., 3.22); float rr = length(cr);
    vec3 st = mix(vec3(.20, .21, .235), vec3(.44, .43, .41), noise(p * 6.) * .6 + noise(p * 20.) * .4);
    st *= .78 + .30 * noise(p * 44.);
    if (p.z < -3.02 && rr > 1.44 && rr < 2.05) {                                   // carved rosette ring
      float aa = atan(cr.y, cr.x) + 6.28318 / 32.;
      float seg = fract(aa / (6.28318 / 16.)) - .5;
      float rib = smoothstep(.34, .48, abs(seg));
      st *= mix(1.10, .58, rib);
      float bossRow = smoothstep(.16, .04, abs(rr - 1.72)) * smoothstep(.26, .40, abs(fract(aa / (6.28318 / 16.)) - .5) * 2.);
      st *= 1. + .22 * bossRow;
    }
    st = mix(st, st * .55, smoothstep(.42, .5, noise(p * 3.1 + 7.)) * smoothstep(.5, .42, noise(p * 8.7 + 2.)) * .8);   // cracks
    float sn = smoothstep(.42, .90, n.y) * smoothstep(.40, .80, noise(p * 8. + 2.) + .26 + .30 * uFrost);
    vec3 snowC = mix(vec3(.58, .70, .87), vec3(.93, .96, 1.), noise(p * 20.));
    vec3 col = mix(st, snowC, sn * .92);
    float fr = smoothstep(.50, .86, noise(p * 6.5 + 11.)) * uFrost * smoothstep(-.15, .5, n.y + .4 * sn);
    col = mix(col, vec3(.62, .79, .95), fr * .50);
    m.color = col; m.rough = mix(.68, .74, sn); m.wet = .04; m.thin = .04;
    m.n = bump(n, p, .05, .22);
    m.emit = COLD * (fr * .12 + sn * .03);
  } else if (id == SNOW) {
    vec3 sc = mix(vec3(.52, .65, .85), vec3(.94, .97, 1.), .5 + .5 * noise(p * 6.));
    sc *= .90 + .14 * noise(p * 22.);
    vec3 cell = floor(p * 240.);
    float sp = step(.986, hash(vec2(cell.x + cell.y * 57., cell.z + cell.y * 13.))) * smoothstep(.25, .8, n.y);
    m.color = sc; m.rough = .72; m.wet = .05; m.thin = .22;
    m.n = bump(n, p, .05, .12);
    m.emit = sc * .055 + vec3(.92, .96, 1.) * sp * (.30 + .55 * uFrost) + COLD * .07;
  } else if (id == ICE) {
    vec3 col = mix(vec3(.55, .73, .92), vec3(.92, .97, 1.), smoothstep(.35, .85, n.y * .5 + .5 + .25 * noise(p * 30.)));
    float gl = smoothstep(.72, .95, noise(p * 60. + 3.));
    m.color = col; m.rough = .05; m.wet = .36; m.thin = .80;
    m.emit = COLD * .22 + DAWN * .20 * uDawn + vec3(.85, .93, 1.) * gl * .18 + WARM * uGlow * .04;
  } else if (id == PROP) {
    // books
    if (p.x < -1.12 && p.z > -1.45 && p.z < -.65 && p.y < .22) {
      mat3 br = turned(.35, 0., 0.);
      vec3 b1 = (p - vec3(-1.42, .045, -1.05)) * br;
      if (p.y > .085) { br = turned(.55, 0., 0.); b1 = (p - vec3(-1.39, .110, -1.02)) * br; }
      float top = p.y > .085 ? 1. : 0.;
      vec3 cover = top > .5 ? vec3(.045, .115, .085) : vec3(.24, .045, .040);
      cover *= .80 + .36 * noise(p * 34.);
      float page = max(smoothstep(.122, .134, abs(b1.x)), smoothstep(.170, .185, abs(b1.z)));
      vec3 pages = vec3(.80, .74, .58) * (.80 + .26 * noise(vec2(b1.x * 9., (b1.y + b1.z) * 130.)));
      m.color = mix(cover, pages, page);
      float gilt = smoothstep(.012, .003, abs(abs(b1.x) - .095) * step(abs(b1.z), .16) + abs(b1.y) * 2.) + smoothstep(.014, .004, abs(abs(b1.z) - .155) * step(abs(b1.x), .11));
      m.color = mix(m.color, vec3(.72, .52, .20), clamp(gilt, 0., 1.) * (1. - page) * .8);
      m.rough = .55; m.wet = .04; m.thin = .06;
    } else if (p.x < -.55 && p.z < -1.3) {
      // spare cog lying flat, half snowed in
      vec3 cq = p - vec3(-.98, .045, -1.62); float r = length(cq.xz), a = atan(cq.z, cq.x);
      float groove = .5 + .5 * sin(r * 190.);
      vec3 brass = mix(vec3(.24, .13, .045), vec3(.70, .46, .16), smoothstep(.15, .88, noise(cq * 8.) * .55 + groove * .15 + noise(vec2(a * 3., r * 30.)) * .3));
      float fr = smoothstep(.42, .80, noise(cq * 9. + 3.) + .18 * uFrost) * uFrost;
      m.color = mix(brass, vec3(.66, .83, .97), fr * .70); m.rough = .30; m.wet = .06; m.thin = .06;
      m.emit = COLD * fr * .40;
    } else {
      // little oil can
      vec3 oq = p - vec3(1.38, .085, -.80);
      vec3 tin = mix(vec3(.30, .25, .17), vec3(.72, .58, .32), noise(p * 26.));
      float label = smoothstep(.03, .015, abs(oq.y + .01)) * smoothstep(.076, .068, length(oq.xz));
      vec3 col = mix(tin, vec3(.55, .12, .06), label * .8);
      col = mix(col, vec3(.20, .10, .04), smoothstep(.55, .85, noise(p * 40. + 2.)) * .5);
      m.color = col; m.rough = .34; m.wet = .08;
    }
  } else if (id == LAMP) {
    bool low = p.y < .55;
    vec3 c = low ? vec3(-1.62, .135, -2.42) : (p.x < 0. ? vec3(-1.28, 3.50, -2.70) : vec3(1.28, 3.50, -2.70));
    float fk = .84 + .10 * sin(uTime * 9.7 + c.x * 2.) + .06 * sin(uTime * 23.1 + 1.7) + .04 * sin(uTime * 41.);
    vec3 fc = c + vec3(.010 * sin(uTime * 12. + c.x), .012 * sin(uTime * 7.3) - .01, 0.);
    float d2 = dot((p - fc) / (low ? vec3(.075, .11, .075) : vec3(.10, .14, .10)), (p - fc) / (low ? vec3(.075, .11, .075) : vec3(.10, .14, .10)));
    float core = exp(-d2 * 2.6);
    vec3 col = mix(vec3(.95, .38, .08), vec3(1., .86, .56), core);
    m.color = vec3(.35, .18, .06); m.rough = .07; m.wet = .12; m.thin = .75;
    m.emit = col * (1.8 + 4.6 * core) * fk;
  }
  return m;
}


// Cold night air over the town, warming a little from its windows, and turning gold at dawn.
vec3 sky(vec3 d) {
  vec3 nite = mix(vec3(.075, .115, .190), vec3(.010, .020, .050), smoothstep(-.35, .85, d.y));
  float moon = max(dot(d, normalize(vec3(-.44, .42, -.79))), 0.);
  nite += vec3(.36, .50, .72) * (pow(moon, 16.) * .28 + pow(moon, 90.) * .9);
  vec3 day = mix(vec3(.86, .50, .28), vec3(.14, .24, .46), smoothstep(-.05, .75, d.y));
  float sun = max(dot(d, normalize(vec3(-.58, .30, .75))), 0.);
  day += DAWN * (pow(sun, 6.) * .45 + pow(sun, 60.) * 1.4);
  return mix(nite, day, uDawn);
}

// Snow in the air of the belfry, soft flakes and a few warm dust motes.
vec3 sparks(vec3 o, vec3 d, float t) {
  vec3 s = vec3(0);
  for (int i = 0; i < 26; i++) {
    float fi = float(i);
    vec3 h = vec3(hash(vec2(fi, 1.7)), hash(vec2(fi, 2.9)), hash(vec2(fi, 4.1)));
    vec3 box0 = vec3(-3.1, -.4, -4.2), boxS = vec3(6.2, 6.6, 8.6);
    vec3 c = box0 + boxS * fract(h * vec3(1.3, 2.1, 1.7) + uTime * vec3(.016, .036 + .022 * h.z, .006));
    c.x += .22 * sin(uTime * (.5 + .5 * h.y) + h.z * 20. + c.y * 1.4);
    c.z += .10 * cos(uTime * .4 + h.x * 15.);
    vec3 v = c - o; float k = dot(v, d), q = length(v - d * k);
    if (k > .15 && k < t) {
      float rad = .0055 + .0090 * h.x;
      float fk = exp(-q * q / (rad * rad * 2.2));
      float kp = 1. / (dot(c - uLight, c - uLight) + .55);
      vec3 lit = vec3(.62, .74, .95) * .34 + WARM * (.9 * uGlow * kp) + DAWN * (.30 * uDawn);
      s += lit * fk * (.30 + .35 * h.y);
    }
  }
  // a few slow golden motes close to the key
  for (int i = 0; i < 7; i++) {
    float fi = float(i);
    vec3 h = vec3(hash(vec2(fi, 11.3)), hash(vec2(fi, 13.7)), hash(vec2(fi, 17.1)));
    vec3 c = vec3(-.6, .3, -.9) + vec3(1.3, 1.5, 1.5) * fract(h + uTime * vec3(.010, .014, .007) + .04 * sin(uTime * .7 + h * 30.));
    vec3 v = c - o; float k = dot(v, d), q = length(v - d * k);
    if (k > .2 && k < t) {
      float kp = 1. / (dot(c - uLight, c - uLight) + .18);
      s += (WARM * (uGlow * kp * 1.15) + DAWN * uDawn * .25) * exp(-q * q / .00022);
    }
  }
  return s;
}
