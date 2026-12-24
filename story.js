// story.js: WHAT MOVES, WHEN AND HOW MUCH in "Tilly's Last Turn".
// start() plans the film once. It returns pose(t): every number of the picture at second t.
// Each name in pose() arrives in world.glsl with a "u" in front (glow -> uGlow). cam, look and feet go to motion.json.
//
// The film: Tilly the clockwork mouse winds the town clock every night. Tonight frost locks the gears at
// one minute to midnight. The one warm thing left is the tiny key in her back; she gives it up to start time again.

export const fps = 24, length = 53.4;

export function start(ground, words) {
  // pick a word near a known approximate time (some words repeat: "one", "key", "then", "her")
  const w = (name, near) => {
    if (!words || !words.length) return near;
    let best = null;
    for (const x of words) if (x.w.toLowerCase().replace(/[^\p{L}\p{N}']/gu, "") == name && (!best || Math.abs(x.s - near) < Math.abs(best.s - near))) best = x;
    return best ? best.s : near;
  };
  const T = {
    dark: w("dark", 1.56), climbs: w("climbs", 2.44), tower: w("tower", 3.60),
    job: w("job", 4.56), wind: w("wind", 5.34), morning: w("morning", 6.34), time: w("time", 7.10),
    tonight: w("tonight", 8.18), frost: w("frost", 9.36), locks: w("locks", 9.38), gears: w("gears", 10.02),
    hands: w("hands", 11.24), stop: w("stop", 11.46), midnight: w("midnight", 12.72),
    below: w("below", 13.80), windows: w("windows", 14.88), go: w("go", 14.88), one1: w("one", 15.80), by: w("by", 16.12), one2: w("one", 16.32),
    turns: w("turns", 17.48), crank: w("crank", 17.98), snaps: w("snaps", 18.90),
    she: w("she", 19.90), tries: w("tries", 20.04), again: w("again", 20.26), nothing: w("nothing", 21.22),
    warm: w("warm", 22.60), key: w("key", 24.22), back: w("back", 24.78),
    looks: w("looks", 27.58), town: w("town", 28.06), then: w("then", 28.92), key2: w("key", 29.34),
    bravest: w("bravest", 30.88), knows: w("knows", 31.74), takes: w("takes", 32.78), out: w("out", 33.22),
    one: w("one", 33.88), turn: w("turn", 34.12), gearsWake: w("gears", 35.00), wake: w("wake", 35.26),
    two: w("two", 36.10), turns2: w("turns", 36.32), climb: w("climb", 37.52), twelve: w("twelve", 38.20),
    three: w("three", 39.02), turns3: w("turns", 39.38), clock: w("clock", 40.34), chimes: w("chimes", 40.60),
    goes: w("goes", 42.02), still: w("still", 42.28),
    thenTown: w("then", 43.30), window: w("window", 44.70), opens: w("opens", 44.92),
    another: w("another", 45.84), all: w("all", 46.80), them: w("them", 47.32),
    as: w("as", 47.84), first: w("first", 48.22), sunbeam: w("sunbeam", 48.46), finds: w("finds", 48.92),
    her: w("her", 49.28), heart: w("heart", 50.26), ticks: w("takes", 50.58)
  };

  const HUB = [.68, 1.16, -.28], CRANK_R = .285, CRANK_A0 = 2.40, CRANK_A1 = .58;
  const KEY_IN_HUB = [HUB[0], HUB[1], HUB[2] + .405];
  const TURNS = [[T.one + .14, T.gearsWake - .02], [T.two, T.turns2 + .74], [T.three, T.chimes - .40]];
  const PULL1 = [T.takes + .04, T.takes + .47];        // key comes out of her back
  const PULL2 = [T.takes + .47, T.out + .40];           // swings round to her hands
  const INSERT = [T.out + .40, TURNS[0][0]];            // goes into the winding hub

  // 1. FEET: she climbs the last steps onto the platform while the first line is spoken. Every step is different.
  const walked = walk({ from: [-.78, .34], to: [.02, .26], width: .20, ground, steps: [
    [T.climbs - .04, T.climbs + .22, .07], [T.climbs + .21, T.climbs + .52, .25],
    [T.climbs + .51, T.climbs + .82, .44], [T.climbs + .81, T.climbs + 1.10, .63],
    [T.climbs + 1.09, T.climbs + 1.36, .82] ] });

  // 2. WHERE SHE FACES: walk in facing the hub, turn to us, to the crank for her nightly wind, to us, away (key on her back), back to us.
  const yawTarget = t => mix(t, [
    [0, walked.turn + .05], [3.85, walked.turn + .02], [4.65, .32], [5.15, .38], [5.58, 1.02], [6.9, 1.05],
    [7.45, .40], [8.2, .32],
    [16.95, .28], [17.35, 1.08], [19.35, 1.08], [19.95, 1.18], [20.9, 1.05], [21.5, 1.12],
    [22.55, 2.86], [27.0, 2.82], [28.05, 2.35], [29.25, 2.95], [30.25, 2.80],
    [31.05, .40], [32.45, .20], [32.9, .30], [33.95, 1.02], [40.75, 1.02],
    [41.65, .25], [length, .18]
  ]);
  const yaw = t => walked.turn + near(yawTarget(t) - walked.turn);
  const lean = t => mix(t, [
    [0, .07], [2.4, .09], [3.85, .07], [4.8, .02], [5.3, .04], [5.68, .10], [6.85, .10], [7.35, .03], [8.5, .04], [11.2, .02],
    [17.0, .04], [17.6, .14], [18.5, .16], [18.9, .08], [19.4, .02], [20.1, .11], [20.9, .11], [21.5, .05],
    [22.5, .03], [27.0, .06], [27.6, .15], [28.9, .16], [29.4, .20], [30.0, .15], [30.35, .05],
    [30.9, -.03], [32.2, -.02], [32.7, .10], [33.4, .08], [34.9, .12], [37.0, .14], [39.0, .16],
    [40.2, .14], [41.6, .08], [42.3, .18], [43.0, .24], [49.85, .24], [50.5, .12], [51.2, .02], [length, .0]
  ]);
  const roll = t => -.07 * walked.sway(t) + mix(t, [
    [0, 0], [3.9, 0], [5.3, 0], [5.7, -.03], [6.85, -.03], [7.35, 0], [21.2, 0], [22.2, -.08], [24.2, .05], [26.8, -.03], [30.3, .02], [32.8, 0],
    [39.1, 0], [41.8, 0], [42.5, -.12], [49.75, -.12], [50.55, 0], [length, 0]
  ]);
  const alive = t => 1 - ease(t, 41.95, 42.6) + ease(t, 50.3, 51.1);
  const bodyPos = t => {
    const m = walked.middle(t), drop = .07 * ease(t, 41.9, 42.8) - .03 * ease(t, 49.9, 50.8);
    const proud = -.02 * ease(t, 30.3, 30.8) + .02 * ease(t, 31.6, 32.3);
    const bob = .006 * alive(t) * Math.sin(t * 2.3) + .005 * ease(t, T.ticks, T.ticks + .25) * Math.exp(-Math.max(t - T.ticks, 0) * 1.5) * Math.sin((t - T.ticks) * 8.);
    return [m[0], m[1] + drop + proud + bob, m[2]];
  };
  const bodyMat = t => turned(yaw(t), lean(t), roll(t));
  const bodyPt = (t, v) => plus(bodyPos(t), times(bodyMat(t), v));

  // 3. HEAD: looks up at the frozen gears / hands, down at the town, over her shoulder to her key, up at the chime.
  const hOff = t => mix(t, [
    [0, .02], [3.9, .0], [4.7, .06], [5.3, .03], [5.75, .08], [6.85, .08], [7.3, .04], [8.4, .05], [8.9, .10], [10.2, .12], [11.0, .10], [12.9, .10],
    [13.3, .05], [14.3, -.32], [16.6, -.34], [17.0, -.10], [17.45, .10], [18.5, .12], [18.95, .05],
    [19.9, .08], [21.1, .0], [21.8, .0], [22.5, -.06], [24.2, -.32], [24.9, -.22], [26.7, -.25],
    [27.2, -.36], [28.6, -.40], [29.15, .62], [29.8, .62], [30.25, .15], [30.95, .08], [32.1, .10],
    [32.7, .06], [33.3, .45], [34.0, .02], [34.9, .06], [36.2, .03], [37.4, -.10], [38.2, -.22],
    [39.0, .0], [39.3, .08], [40.1, -.22], [40.8, -.24], [41.5, .0], [41.9, .08], [42.8, .30], [43.2, .36],
    [49.85, .36], [50.35, .22], [51.2, .05], [length, .03]
  ]);
  const hPitch = t => mix(t, [
    [0, .06], [2.4, .08], [3.85, .05], [4.8, 0], [5.35, .04], [5.75, .10], [6.85, .10], [7.35, .02], [8.4, .0], [8.9, -.28], [10.3, -.30],
    [11.0, -.34], [12.9, -.36], [13.3, -.10], [14.3, .30], [16.6, .33], [17.0, .05],
    [17.45, .12], [18.5, .14], [18.95, .0], [19.9, .10], [21.1, .12], [21.8, .32],
    [22.5, .12], [24.2, .30], [24.9, .16], [26.7, .22], [27.2, .34], [28.6, .36],
    [29.15, .52], [29.8, .52], [30.25, .14], [30.95, -.04], [31.8, -.06], [32.4, .10],
    [32.7, .22], [33.3, .30], [34.0, .04], [34.9, .06], [36.2, .03], [37.4, -.14], [38.2, -.30],
    [39.0, .02], [39.3, .08], [40.1, -.28], [40.8, -.30], [41.5, .05], [41.9, .16], [42.8, .40], [43.2, .42],
    [49.85, .42], [50.35, .28], [51.2, .08], [length, .03]
  ]);
  const hRoll = t => .04 * walked.sway(t - .08) + mix(t, [
    [0, 0], [3.9, 0], [21.8, 0], [22.5, .06], [27.2, -.08], [30.25, 0], [42.8, .12], [49.9, .12], [50.5, 0], [length, 0]
  ]);
  const headPos = t => plus(bodyPos(t), times(bodyMat(t), [0, 1.01, .035]));
  const headMat = t => turned(yaw(t) + hOff(t), hPitch(t), hRoll(t));

  // 4. FACE: open, sad, happy, bright, plus a slow blink
  const face = t => {
    const open = mix(t, [
      [0, .95], [2.4, 1.0], [3.9, 1.0], [4.8, 1.05], [5.3, 1.02], [5.8, 1.08], [6.9, 1.1], [7.4, 1.04], [8.5, 1.05], [9.1, 1.12], [10.4, .95], [11.0, 1.12],
      [13.2, 1.0], [14.4, .95], [16.6, .92], [17.0, .95], [17.6, 1.02], [18.5, 1.0], [18.95, 1.18],
      [19.5, 1.05], [20.1, .95], [20.8, .9], [21.4, .72], [21.9, .55],
      [22.5, .85], [24.0, 1.0], [24.9, 1.02], [26.7, .98], [27.2, .9], [28.6, .92],
      [29.35, 1.1], [29.9, 1.08], [30.3, 1.08], [31.0, 1.12], [32.3, 1.0], [32.7, .95],
      [33.3, 1.04], [34.0, 1.02], [35.0, 1.08], [36.1, 1.02], [37.3, 1.08], [39.0, 1.04],
      [40.2, 1.1], [40.8, 1.08], [41.5, .98], [42.1, .65], [42.7, .08], [49.85, .08],
      [50.35, .78], [50.62, 1.04], [51.2, 1.0], [length, 1.0]
    ]);
    const sad = mix(t, [
      [0, .18], [8.5, .25], [9.2, .35], [10.5, .5], [11.2, .58], [13.2, .7], [14.5, .78], [16.6, .82],
      [17.0, .68], [17.6, .4], [18.5, .36], [18.95, .75], [19.6, .82], [20.5, .86], [21.3, 1.0], [22.0, .88],
      [22.6, .5], [24.2, .35], [26.8, .42], [27.2, .68], [28.6, .72], [29.3, .28], [30.0, .22], [30.9, .26],
      [32.2, .2], [32.7, .38], [33.6, .3], [34.9, .18], [36.2, .12], [37.3, .15], [39.0, .12], [40.2, .05],
      [40.9, .05], [41.5, .25], [42.7, .48], [49.85, .48], [50.4, .12], [51.2, .02], [length, .02]
    ]);
    const happy = mix(t, [
      [0, .08], [5.25, .02], [5.75, .22], [6.9, .30], [7.4, .12], [9, 0], [10.5, 0], [13.0, 0], [14.5, 0], [16.8, 0], [17.5, 0], [18.5, 0], [18.95, 0],
      [21.5, 0], [22.6, 0], [24.2, .08], [26.8, .1], [29.3, .22], [30.3, .1], [30.9, .24], [32.0, .3],
      [32.7, .12], [33.6, .1], [34.9, .25], [35.5, .5], [37.4, .6], [39.0, .35], [40.2, .2], [40.8, .78],
      [41.4, .5], [42.3, .22], [43.2, .18], [49.85, .18], [50.6, .62], [51.3, .75], [length, .75]
    ]);
    const bright = mix(t, [
      [0, .55], [4.8, .7], [5.8, .86], [6.9, .86], [7.5, .72], [9.2, .45], [11, .22], [13.2, .2], [14.5, .12], [16.6, .1], [17.6, .5], [18.5, .35],
      [18.95, .95], [19.6, .55], [20.5, .3], [21.3, .08], [22.6, .45], [24.2, .65], [26.8, .55], [27.2, .25],
      [28.6, .2], [29.35, .85], [30.3, .82], [31.0, .95], [32.3, .78], [32.7, .55], [33.6, .72], [34.9, .9],
      [35.6, 1.0], [37.4, .95], [39.0, .85], [40.2, .95], [41.4, .6], [42.3, .32], [43.2, .22], [49.85, .2],
      [50.6, .95], [51.3, 1.0], [length, 1.0]
    ]);
    const blink = [4.5, 13.05, 20.65, 27.0, 31.9, 36.7, 46.1].reduce((o, b) => o * (1 - .92 * bump((t - b) / .055)), 1);
    return [open * blink, sad, happy, bright];
  };

  // 5. THE CRANK: she turns it; at "snaps" the handle breaks off and tumbles onto the stage. She tries the bare hub.
  const crankAngle = t => CRANK_A0 + 6.2832 * ease(t, T.wind + .22, T.wind + 1.70) + (CRANK_A1 - CRANK_A0) * ease(t, T.turns - .06, T.snaps - .07);
  const crankHandle = t => plus(HUB, [Math.cos(crankAngle(t)) * CRANK_R, Math.sin(crankAngle(t)) * CRANK_R, 0]);
  const SNAP_T = T.snaps - .01, BP0 = plus(HUB, [Math.cos(CRANK_A1) * CRANK_R, Math.sin(CRANK_A1) * CRANK_R, 0]);
  const BV = [-.62, 1.48, .98], BLAND = .675;
  const brokenPos = t => {
    if (t < SNAP_T) return BP0;
    const s = t - SNAP_T;
    if (s < BLAND) return [BP0[0] + BV[0] * s, BP0[1] + BV[1] * s - 4.9 * s * s, BP0[2] + BV[2] * s];
    const d = s - BLAND, lx = BP0[0] + BV[0] * BLAND, lz = BP0[2] + BV[2] * BLAND;
    return [lx + .035 * (1 - Math.exp(-d * 6)), .085 + .032 * Math.abs(Math.sin(d * 17)) * Math.exp(-d * 7), lz + .045 * (1 - Math.exp(-d * 6))];
  };
  const brokenRot = t => {
    if (t < SNAP_T) return turned(0, 0, 0);
    const k = clamp((t - SNAP_T) / BLAND, 0, 1);
    return turned(2.2 * k + 5.0 * k * (1 - k), 1.57 * k + 2.4 * Math.sin(Math.PI * k) * (1 - k), 4.0 * k * (1 - k));
  };
  const snapFlag = t => ease(t, SNAP_T - .01, SNAP_T + .03);

  // 6. THE KEY: in her back -> pulled out and held in front -> into the hub -> one, two, three turns.
  const keyBackPos = t => bodyPt(t, [0, .70, -.312]);
  const keyBackEuler = t => [yaw(t), lean(t), roll(t)];
  const keyPulledPos = t => plus(bodyPt(t, [0, .70, -.312]), times(bodyMat(t), [-.34, .05, -.18]));
  const keyPulledEuler = t => [yaw(t) + .55, -.15, .85];
  const keyHeldPos = t => bodyPt(t, [0, 1.07 + .012 * Math.sin(t * 3.), .50]);
  const keyHeldEuler = t => [yaw(t) * .55 + .18, -.50, .45];
  const turnT = t => ease(t, TURNS[0][0], TURNS[0][1]) + ease(t, TURNS[1][0], TURNS[1][1]) + ease(t, TURNS[2][0], TURNS[2][1]);
  const spinKey = t => 6.2832 * turnT(t);
  const lerp3 = (a, b, k) => a.map((x, i) => x + (b[i] - x) * k);
  const keyPose = t => {
    if (t < PULL1[0]) { const e = keyBackEuler(t); return { pos: keyBackPos(t), rot: turned(e[0], e[1], e[2]) }; }
    if (t < PULL1[1]) { const k = ease(t, PULL1[0], PULL1[1]), e = lerp3(keyBackEuler(t), keyPulledEuler(t), k); return { pos: lerp3(keyBackPos(t), keyPulledPos(t), k), rot: turned(e[0], e[1], e[2]) }; }
    if (t < PULL2[1]) { const k = ease(t, PULL2[0], PULL2[1]), e = lerp3(keyPulledEuler(t), keyHeldEuler(t), k), p = lerp3(keyPulledPos(t), keyHeldPos(t), k); return { pos: [p[0], p[1] + .10 * Math.sin(Math.PI * k), p[2]], rot: turned(e[0], e[1], e[2]) }; }
    if (t < INSERT[1]) { const k = ease(t, INSERT[0], INSERT[1]), e = lerp3(keyHeldEuler(t), [Math.PI, 0, spinKey(t)], k), p = lerp3(keyHeldPos(t), KEY_IN_HUB, k); return { pos: [p[0], p[1] + .06 * Math.sin(Math.PI * k), p[2]], rot: turned(e[0], e[1], e[2]) }; }
    return { pos: KEY_IN_HUB, rot: turned(Math.PI, 0, spinKey(t)) };
  };
  const keyGrip = (t, s) => { const kp = keyPose(t); return plus(kp.pos, back(kp.rot, [s * .132, s > 0 ? -.012 : .02, .015])); };
  const keyInBack = t => 1 - ease(t, PULL1[0] + .02, PULL1[1] - .05);
  const heart = t => clamp(.95 * bump((t - T.ticks - .02) / .16) + .55 * bump((t - T.ticks - .40) / .22) + .22 * ease(t, T.ticks - .2, T.ticks + .7), 0, 1.5);

  // 7. ARMS: idle, to the crank, back in fright, down, clutch her chest, take the key and turn it, hang when still.
  const idleL = t => bodyPt(t, [.37 + .03 * walked.sway(t), .61 + .015 * Math.sin(t * 2.1) * alive(t), .17 + .06 * walked.sway(t)]);
  const idleR = t => bodyPt(t, [-.37 - .03 * walked.sway(t), .61 + .015 * Math.sin(t * 2.1 + 1) * alive(t), .17 - .06 * walked.sway(t)]);
  const dropL = t => bodyPt(t, [.35, .43, .17]), dropR = t => bodyPt(t, [-.35, .43, .17]);
  const chestL = t => bodyPt(t, [-.20, .86, .33]), chestR = t => bodyPt(t, [.20, .86, .33]);
  const braveL = t => bodyPt(t, [-.20, .84, .31]), braveR = t => bodyPt(t, [.20, .84, .31]);
  const handL = t => mix(t, [
    [0, idleL(t)], [4.70, idleL(t)], [5.36, plus(crankHandle(t), [-.055, .05, .075])], [7.06, plus(crankHandle(t), [-.055, .05, .075])], [7.48, idleL(t)],
    [T.turns - .22, idleL(t)], [T.turns + .02, plus(crankHandle(t), [-.055, .05, .075])],
    [T.snaps - .03, plus(crankHandle(t), [-.055, .05, .075])], [T.snaps + .22, chestL(t)],
    [T.tries - .28, chestL(t)], [T.tries + .06, plus(HUB, [-.11, .02, .10])], [T.nothing + .10, plus(HUB, [-.09, -.04, .12])],
    [T.nothing + .75, dropL(t)], [22.4, idleL(t)], [24.0, bodyPt(t, [-.36, .60, .12])], [26.8, idleL(t)],
    [29.25, bodyPt(t, [-.30, .78, .26])], [29.75, bodyPt(t, [-.30, .78, .26])], [30.25, idleL(t)],
    [T.bravest - .08, idleL(t)], [T.bravest + .10, braveL(t)], [T.knows + .35, braveL(t)],
    [T.takes - .25, idleL(t)], [T.takes - .02, keyGrip(t, -1)], [41.15, keyGrip(t, -1)],
    [41.70, idleL(t)], [42.25, idleL(t)], [42.85, dropL(t)], [T.ticks - .25, dropL(t)],
    [T.ticks + .10, bodyPt(t, [-.215, .78, .35])], [T.ticks + .80, bodyPt(t, [-.195, .80, .352])], [length, bodyPt(t, [-.185, .81, .352])]
  ]);
  const twist = t => [.035 + .022 * Math.sin((t - T.tries) * 9), .05 + .02 * Math.sin((t - T.tries) * 9 + 1), .12];
  const handR = t => mix(t, [
    [0, idleR(t)], [4.70, idleR(t)], [5.36, plus(crankHandle(t), [.055, -.055, .085])], [7.06, plus(crankHandle(t), [.055, -.055, .085])], [7.48, idleR(t)],
    [T.turns - .22, idleR(t)], [T.turns + .03, plus(crankHandle(t), [.055, -.055, .085])],
    [T.snaps - .03, plus(crankHandle(t), [.055, -.055, .085])], [T.snaps + .20, chestR(t)],
    [T.tries - .28, chestR(t)], [T.tries + .06, plus(HUB, twist(t))], [T.nothing + .10, plus(HUB, [.03, -.03, .13])],
    [T.nothing + .80, dropR(t)], [22.4, idleR(t)], [26.8, idleR(t)],
    [29.25, bodyPt(t, [.34, .62, .18])], [29.8, bodyPt(t, [.34, .62, .18])], [30.25, idleR(t)],
    [T.bravest - .08, idleR(t)], [T.bravest + .10, braveR(t)], [T.knows + .35, braveR(t)],
    [T.takes - .25, idleR(t)], [T.takes - .02, keyGrip(t, 1)], [41.15, keyGrip(t, 1)],
    [41.70, idleR(t)], [42.25, idleR(t)], [42.85, dropR(t)], [length, dropR(t)]
  ]);

  // 8. EYES LOOK AT WHAT MATTERS NOW
  const lookCam = [0, 1.25, 2.8];
  const interest = t => mix(t, [
    [0, [-.6, 1.4, 1.8]], [2.2, [-.3, 1.2, 2.2]], [3.9, [.1, 1.1, 2.6]], [4.7, lookCam], [5.3, lookCam],
    [5.62, crankHandle(t)], [7.02, crankHandle(t)], [7.42, lookCam], [8.5, lookCam], [9.0, [-.5, 1.9, -1.5]], [10.3, [0, 3.2, -3.0]], [11.1, [0, 3.55, -3.0]], [12.9, [0, 3.5, -3.0]],
    [13.4, [0, 3.4, -3.0]], [14.3, [-1.3, .5, -4.6]], [16.6, [-1.2, .4, -4.6]],
    [17.1, [.3, 1.2, .3]], [17.45, crankHandle(t)], [18.6, crankHandle(t)], [18.95, brokenPos(t)],
    [19.9, HUB], [21.1, HUB], [21.9, [0, .4, 1.2]], [22.5, [-1.2, .5, -4.6]], [24.2, [-1.1, .4, -4.6]],
    [24.9, keyBackPos(t)], [26.7, keyBackPos(t)], [27.1, [-1.3, .45, -4.6]], [28.6, [-1.3, .45, -4.6]],
    [29.2, keyBackPos(t)], [29.9, keyBackPos(t)], [30.25, lookCam], [30.95, lookCam], [32.4, lookCam],
    [32.72, keyPose(t).pos], [33.62, keyPose(t).pos], [34.0, KEY_IN_HUB], [34.9, [.35, 1.2, -.2]], [36.1, keyPose(t).pos],
    [37.2, [0, 3.5, -3.0]], [38.3, [0, 3.5, -3.0]], [39.0, keyPose(t).pos], [39.4, keyPose(t).pos],
    [40.1, [0, 3.6, -3.0]], [40.9, [0, 3.5, -3.0]], [41.6, keyPose(t).pos], [42.2, [0, .5, 1.0]], [43.0, [0, .2, .6]],
    [49.85, [0, .2, .6]], [50.4, lookCam], [51.2, lookCam], [length, lookCam]
  ]);

  // 9. LIGHT AND TIME
  const keyBase = t => mix(t, [
    [0, .62], [4.4, .58], [7.6, .64], [8.8, .78], [9.5, .92], [10.8, .74], [12.9, .82], [13.8, .62], [16.6, .46],
    [17.2, .55], [18.5, .66], [18.95, .95], [19.3, .60], [20.1, .52], [21.5, .42], [22.1, .60], [T.warm, 1.02],
    [T.key, 1.18], [26.7, 1.15], [27.0, .95], [29.0, .98], [T.key2, 1.20], [30.3, 1.05], [32.4, 1.0],
    [T.takes, 1.32], [T.out, 1.55], [33.85, 1.45], [TURNS[0][0] + .08, 1.55], [TURNS[0][0] + .53, 2.0], [TURNS[0][1], 1.45],
    [TURNS[1][0], 1.5], [TURNS[1][0] + .48, 2.05], [TURNS[1][1], 1.45], [TURNS[2][0], 1.5], [TURNS[2][0] + .53, 2.15], [TURNS[2][1], 1.62],
    [T.clock, 1.95], [T.chimes + .25, 1.85], [41.3, 1.35], [T.goes, 1.08], [T.still, 1.02], [42.9, .50], [43.6, .28],
    [47.8, .24], [49.8, .25], [T.heart, .32], [T.ticks, .40], [T.ticks + .25, .72], [51.3, .48], [length, .5]
  ]);
  const glow = t => keyBase(t) + .05 * Math.sin(t * 2.7) + .025 * Math.sin(t * 6.1);
  const frost = t => { const up = ease(t, 8.55, 10.2); return up * (1 - .72 * ease(t, 33.9, 40.4) - .26 * ease(t, 40.4, 48.0)); };
  const townDark = t => ease(t, T.windows - .25, T.one2 + .40);
  const relight = t => mix(t, [[0, 0], [T.thenTown + .25, 0], [44.25, .025], [T.window - .08, .045], [T.opens + .06, .085],
    [45.55, .16], [T.another + .05, .23], [T.all - .10, .32], [46.72, .52], [47.05, .80], [47.45, 1.0], [length, 1.0]]);
  const townAmb = t => mix(t, [[0, .55], [4, .62], [8, .6], [14.6, .56], [16.8, .18], [21.5, .10], [24, .08], [30, .1],
    [41.8, .1], [43.5, .14], [44.9, .24], [46.8, .55], [48.0, .75], [50.5, .9], [length, .92]]);
  const dawn = t => mix(t, [[0, 0], [47.75, 0], [48.35, .22], [49.0, .55], [49.8, .85], [51.0, 1.0], [length, 1.0]]);
  const chime = t => {
    if (t < T.clock - .12) return 0;
    const a = Math.exp(-Math.pow((t - (T.chimes + .05)) / .22, 2)), b = .72 * Math.exp(-Math.pow((t - (T.chimes + .65)) / .28, 2)),
          c = .38 * Math.exp(-Math.pow((t - (T.chimes + 1.2)) / .30, 2));
    return clamp(a + b + c + .22 * ease(t, T.clock - .1, T.chimes), 0, 1.2);
  };
  const clockGlow = t => .35 * turnT(t) + .85 * chime(t);
  const coast = t => ease(t, TURNS[2][1], 44.3);
  const gearA = t => 6.2832 * (.58 * turnT(t) + .20 * coast(t));
  const gearB = t => -6.2832 * (.90 * turnT(t) + .32 * coast(t));
  const hourAng = t => -.00873 * (1 - ease(t, TURNS[0][0], TURNS[2][1])) + 6.2832 / 12 * .27 * ease(t, TURNS[2][1], length);
  const minAng = t => -.10472 * (1 - ease(t, TURNS[0][0], TURNS[2][1])) + 6.2832 / 60 * 3.2 * ease(t, TURNS[2][1], length);
  const crankOn = t => 1 - ease(t, INSERT[0] + .20, INSERT[1] - .02);
  const expose = t => mix(t, [[0, 1.0], [8.5, 1.0], [10.5, 1.05], [14.5, 1.05], [17, 1.0], [22, 1.02], [32.8, 1.0],
    [34.2, 1.0], [40.3, 1.02], [42.5, .98], [48, 1.0], [50.5, 1.0], [length, 1.0]]);
  const tail = t => alive(t) * (.55 * Math.sin(t * 1.8) + .22 * Math.sin(t * 3.1));
  const scarf = t => alive(t) * (.65 * Math.sin(t * 2.2) + .28 * Math.sin(t * 4.1 + 1.));

  // 10. CAMERA: one unbroken move. It follows Tilly, the frosted gears, the darkening windows, the key, the clock, the dawn.
  const camTable = path([
    [0.0,  .15, 1.72, 6.20,  0.00, 1.60, -1.00, 1.95],
    [2.2,  .05, 1.68, 5.85,  0.00, 1.54, -0.86, 1.97],
    [4.6,  .10, 1.56, 5.20,  0.00, 1.42, -0.68, 2.02],
    [6.8, -.05, 1.55, 4.85,  0.00, 1.44, -0.65, 2.04],
    [8.6, -.20, 1.62, 4.70, -0.02, 1.66, -0.80, 2.02],
    [10.6, -.25, 1.76, 4.80, -0.05, 2.05, -1.05, 1.98],
    [12.2, -.25, 1.84, 4.82, -0.05, 2.30, -1.25, 1.96],
    [13.4, -.32, 1.78, 4.75, -0.08, 2.10, -1.20, 1.96],
    [14.8, -.55, 1.55, 4.55, -0.15, 1.30, -1.30, 1.98],
    [16.2, -.68, 1.34, 4.35, -0.22, 0.90, -1.35, 2.00],
    [17.0, -.60, 1.30, 3.85, -0.10, 0.98, -1.02, 2.04],
    [17.9,  .12, 1.32, 2.95,  0.26, 1.20, -0.32, 2.08],
    [18.7,  .24, 1.33, 2.72,  0.36, 1.22, -0.24, 2.10],
    [19.4,  .30, 1.31, 2.58,  0.34, 1.20, -0.12, 2.13],
    [20.5,  .28, 1.24, 2.38,  0.38, 1.06, -0.02, 2.15],
    [21.6,  .10, 1.22, 2.35,  0.12, 1.06,  0.02, 2.13],
    [22.6, -.25, 1.36, 2.35,  0.04, 1.12,  0.04, 2.12],
    [24.2, -.65, 1.46, 2.10,  0.02, 1.15,  0.05, 2.16],
    [25.2, -.63, 1.47, 2.20,  0.02, 1.17,  0.01, 2.16],
    [26.2, -.52, 1.53, 2.62,  0.00, 1.21, -0.20, 2.13],
    [27.2, -.37, 1.58, 3.14, -0.03, 1.25, -0.52, 2.08],
    [28.0, -.24, 1.62, 3.57, -0.04, 1.28, -0.75, 2.05],
    [28.8, -.18, 1.64, 3.70, -0.04, 1.30, -0.88, 2.02],
    [29.5, -.25, 1.55, 3.18, -0.02, 1.24, -0.50, 2.06],
    [30.2, -.34, 1.38, 2.44,  0.00, 1.16,  0.02, 2.12],
    [30.9, -.20, 1.30, 2.20,  0.02, 1.16,  0.08, 2.14],
    [32.3,  .08, 1.29, 2.16,  0.03, 1.15,  0.11, 2.18],
    [33.3,  .12, 1.30, 2.16,  0.04, 1.15,  0.12, 2.18],
    [34.4,  .46, 1.28, 2.22,  0.30, 1.15,  0.00, 2.15],
    [35.2,  .56, 1.31, 2.34,  0.38, 1.18, -0.07, 2.10],
    [36.6,  .80, 1.42, 2.80,  0.42, 1.38, -0.30, 2.00],
    [38.2,  .72, 1.54, 3.25,  0.28, 1.78, -0.62, 1.90],
    [40.3,  .52, 1.64, 3.75,  0.10, 2.10, -0.88, 1.82],
    [41.3,  .40, 1.58, 3.40,  0.08, 1.76, -0.55, 1.93],
    [42.6,  .22, 1.32, 2.50,  0.04, 1.14,  0.07, 2.13],
    [44.2,  .08, 1.43, 3.42,  0.00, 1.30, -0.52, 2.03],
    [45.2,  .03, 1.53, 3.95, -0.02, 1.42, -0.76, 1.99],
    [46.6,  .00, 1.59, 4.45, -0.02, 1.55, -0.88, 1.96],
    [48.1,  .00, 1.64, 4.85,  0.00, 1.62, -0.95, 1.94],
    [49.4, -.02, 1.50, 3.75,  0.00, 1.48, -0.55, 2.00],
    [50.6, -.07, 1.32, 2.65,  0.00, 1.17,  0.04, 2.12],
    [52.0, -.12, 1.28, 2.35,  0.00, 1.15,  0.08, 2.18],
    [53.4, -.14, 1.27, 2.24,  0.00, 1.15,  0.08, 2.20]
  ]);
  const hand = (t, k) => .004 * (noise(t * .55 + k) - .5);
  const camera = t => {
    const r = camTable(t), s = camTable(t + .14);
    return { cam: [r[0] + hand(t, 1), r[1] + hand(t, 20), r[2]], look: [s[3] + hand(t, 40), s[4] + hand(t, 60), s[5]], lens: s[6] };
  };

  return function pose(t) {
    t = clamp(t, 0, length);
    const bp = bodyPos(t), bM = bodyMat(t), hp = headPos(t), hM = headMat(t), kp = keyPose(t), c = camera(t), f = face(t);
    const shL = plus(bp, times(bM, [.30, .94, .04])), shR = plus(bp, times(bM, [-.30, .94, .04]));
    const hL = handL(t), hR = handR(t), ch = crankHandle(t);
    // eyes follow the point of interest; limited so they never roll inside the head
    const eye = plus(hp, times(hM, [0, .060, .285])), at = interest(t);
    const see = back(hM, [at[0] - eye[0], at[1] - eye[1], at[2] - eye[2]]);
    const fT = keyPose(t), lookT = interest(t);
    const step = [walked.foot(0, t), walked.foot(1, t)], fYaw = yaw(t - .10);
    const focus = Math.hypot(eye[0] - c.cam[0], eye[1] - c.cam[1], eye[2] - c.cam[2]) - .05;
    return {
      ...c, blur: .012, focus, time: t, glow: glow(t), expose: expose(t),
      frost: frost(t), snap: snapFlag(t), townDark: townDark(t), relight: relight(t), townAmb: townAmb(t), dawn: dawn(t), chime: chime(t),
      keyInBack: keyInBack(t), heart: heart(t), clockGlow: clockGlow(t), scarf: scarf(t), tail: tail(t),
      hourAng: hourAng(t), minAng: minAng(t), gearA: gearA(t), gearB: gearB(t), crankOn: crankOn(t),
      light: fT.pos, keyPos: fT.pos, keyRot: fT.rot,
      bodyPos: bp, body: bM, headPos: hp, head: hM,
      shoulderL: shL, shoulderR: shR, handL: hL, handR: hR, footL: step[0].p, footR: step[1].p,
      footLTurn: turned(fYaw, step[0].roll, 0), footRTurn: turned(fYaw, step[1].roll, 0),
      brokenPos: brokenPos(t), brokenRot: brokenRot(t), crankHub: HUB, crankHandle: ch,
      face: f, gaze: [clamp(Math.atan2(see[0], see[2]), -.55, .55), clamp(Math.atan2(see[1], Math.hypot(see[0], see[2])), -.38, .38)],
      feet: step.map(({ down, p }) => ({ down, p }))
    };
  };
}

// ---------- tools you can keep ----------
const clamp = (x, a = 0, b = 1) => Math.min(Math.max(x, a), b);
const near = a => Math.atan2(Math.sin(a), Math.cos(a));                            // an angle as the short way around
const bump = x => Math.exp(-x * x);
const noise = x => { const i = Math.floor(x), h = k => { const s = Math.sin(k * 127.1) * 43758.5453; return s - Math.floor(s); }, f = x - i; return h(i) + (h(i + 1) - h(i)) * f * f * (3 - 2 * f); };
const plus = (a, b) => a.map((x, i) => x + b[i]);

// 0 before a, 1 after b, soft at both ends. With b before a it goes from 1 to 0.
function ease(t, a, b) { const x = clamp((t - a) / (b - a)); return x * x * x * (x * (6 * x - 15) + 10); }

// A value from a list of [time, value]. It rests on every value. The value can be a number or a list of numbers.
function mix(t, list) {
  const one = get => list.slice(1).reduce((v, k, i) => v + (get(k[1]) - get(list[i][1])) * ease(t, list[i][0], k[0]), get(list[0][1]));
  return Array.isArray(list[0][1]) ? list[0][1].map((_, i) => one(v => v[i])) : one(v => v);
}

// Follow-through: the same movement, some time later, and softer.
function late(move, delay, soft) {
  return t => {
    const all = [-.75, -.45, -.15, .15, .45, .75].map(k => [move(t - delay + k * soft), 1 - Math.abs(k)]), sum = all.reduce((s, a) => s + a[1], 0);
    return Array.isArray(all[0][0]) ? all[0][0].map((_, i) => all.reduce((s, [v, w]) => s + v[i] * w, 0) / sum) : all.reduce((s, [v, w]) => s + v * w, 0) / sum;
  };
}

// Something that hangs: it follows with its own weight, goes too far, and comes back.
function swing(move, speed, brake, seconds) {
  const step = 1 / 240, w = speed * 2 * Math.PI, saved = []; let x = move(0), v = 0;
  for (let i = 0; i <= (seconds + 1) / step; i++) { saved.push(x); v += (w * w * (move(i * step) - x) - 2 * brake * w * v) * step; x += v * step; }
  return t => { const i = clamp(t / step, 0, saved.length - 2), k = Math.floor(i); return saved[k] + (saved[k + 1] - saved[k]) * (i - k); };
}

// One smooth line through every row of a table [time, a, b, c...]. It starts and stops slowly.
function path(rows) {
  const speed = (i, c) => i == 0 || i == rows.length - 1 ? 0 : (rows[i + 1][c] - rows[i - 1][c]) / (rows[i + 1][0] - rows[i - 1][0]);
  return t => {
    t = clamp(t, rows[0][0], rows.at(-1)[0]); const i = Math.max(rows.findIndex(r => r[0] >= t), 1) - 1, a = rows[i], b = rows[i + 1], d = b[0] - a[0], k = (t - a[0]) / d;
    return a.slice(1).map((_, c) => { c++; return a[c] * (1 + 2 * k) * (1 - k) ** 2 + speed(i, c) * d * k * (1 - k) ** 2 + b[c] * k * k * (3 - 2 * k) - speed(i + 1, c) * d * k * k * (1 - k); });
  };
}

// Footsteps on a straight line. The planted foot is locked: its ball never moves, only the heel lifts.
function walk({ from, to, width, ground, steps }) {
  const dx = to[0] - from[0], dz = to[1] - from[1], L = Math.hypot(dx, dz), turn = Math.atan2(dx, dz), all = [[], []];
  const spot = (along, k) => { const s = k ? -.5 : .5, x = from[0] + dx / L * along + dz / L * width * s, z = from[1] + dz / L * along - dx / L * width * s; return [x, ground(x, z) + .012, z]; };
  steps.forEach(([lift, land, along], i) => all[i % 2].push({ lift, land, p: spot(along, i % 2) }));
  const foot = (k, t) => {
    let p = spot(0, k), roll = 0;
    for (const s of all[k]) {
      if (t >= s.land) { p = s.p; continue; }
      roll = .75 * ease(t, s.lift - .12, s.lift);
      if (t <= s.lift) break;
      const x = (t - s.lift) / (s.land - s.lift), k = ease(x, 0, 1), up = Math.sin(Math.PI * x) * (.05 + .16 * Math.hypot(s.p[0] - p[0], s.p[2] - p[2]));
      return { down: false, roll: .75 * (1 - ease(x, 0, .6)) - .35 * ease(x, .4, .75) * (1 - ease(x, .85, 1)), p: [p[0] + (s.p[0] - p[0]) * k, p[1] + (s.p[1] - p[1]) * k + up, p[2] + (s.p[2] - p[2]) * k] };
    }
    return { down: true, roll, p };
  };
  const beat = (t, at) => steps.reduce((s, [lift, land], i) => s + at(lift, land, i), 0);
  const drop = t => beat(t, (lift, land) => bump((t - land - .1) / .09));
  const sway = t => beat(t, (lift, land, i) => (i % 2 ? 1 : -1) * bump((t - (lift + land) / 2) / .15));
  const both = late(t => { const a = foot(0, t), b = foot(1, t); return [0, 1, 2].map(i => i == 1 ? Math.min(a.p[1], b.p[1]) : (a.p[i] + b.p[i]) / 2); }, 0, .3);
  return { foot, turn, sway, drop, middle: t => { const m = both(t), s = .03 * sway(t); return [m[0] + dz / L * s, m[1] - .028 * drop(t), m[2] - dx / L * s]; } };
}

// Turn, lean forward, roll to the side -> three directions (her left, up, front). times: from world to her space. back: from her space to the world.
function turned(turn, lean, roll) {
  const [a, b, c, d, e, f] = [Math.sin(turn), Math.cos(turn), Math.sin(lean), Math.cos(lean), Math.sin(roll), Math.cos(roll)];
  return [b * f + a * c * e, d * e, -a * f + b * c * e, -b * e + a * c * f, d * f, a * e + b * c * f, a * d, -c, b * d];
}
const times = (M, v) => [0, 1, 2].map(i => M[i] * v[0] + M[i + 3] * v[1] + M[i + 6] * v[2]);
const back = (M, v) => [0, 3, 6].map(i => M[i] * v[0] + M[i + 1] * v[1] + M[i + 2] * v[2]);
