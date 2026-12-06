"use strict";

const L = require("./lib");
const { P, PAL, hex, box, hline, vline, shadowBand } = L;

function generate() {
  const W = 640;
  const H = 360;
  const buf = new P.Buf(W, H);

  const horizonY = 232;
  const pathTop = 286;
  const pathBot = 326;

  // 1. Sky & clouds to top (keep clear around Butterfly anchor bg (540, 94))
  P.sky(buf, { cols: PAL.sky, y0: 0, y1: horizonY + 4, dither: 0.14 });
  P.clouds(buf, {
    base: 76,
    h: 40,
    cols: PAL.clouds,
    seed: 57,
    amount: 0.72,
    haze: 0.25,
    hazeCol: PAL.skyHaze,
    t: 0,
    T: 1,
    drift: 0,
  });

  // 2. Far hazy rolling hills & mid hills (212..258)
  for (let y = 208; y < pathTop; y++) {
    for (let x = 0; x < W; x++) {
      const hFar = 226 + Math.sin(x * 0.011 + 0.4) * 12 + Math.sin(x * 0.025) * 5;
      const hMid = 246 + Math.cos(x * 0.014 - 1.1) * 10 + Math.sin(x * 0.031) * 4;
      if (y >= hMid) {
        buf.pset(x, y, y < 268 ? PAL.grass[1] : PAL.grass[0]);
      } else if (y >= hFar) {
        buf.pset(x, y, PAL.hillFar);
      }
    }
  }
  // Distant winding park footpath entering lawn from behind middle bench
  for (let y = 252; y < pathTop; y++) {
    const t = (y - 252) / (pathTop - 252);
    const cx = 365 - Math.sin(t * 2.2) * 38;
    const hw = 4 + t * 14;
    buf.rect(Math.round(cx - hw), y, Math.round(cx + hw), y + 1, PAL.paving[2]);
  }

  // Soft grass lawn relief across midground (256..286)
  P.surface(buf, {
    x0: 0,
    y0: 256,
    x1: W,
    y1: pathTop,
    cols: PAL.grass,
    relief: 0.8,
    ambient: 0.46,
    gain: 1.04,
    dither: 0.16,
    height: (x, y) => {
      const slope = (y - 256) / 30;
      return slope * 0.15 + P.fbm(x * 0.05, y * 0.08, 2, 19) * 0.22;
    },
  });

  // 3. Distant hazy tree clusters + lowered foreground park trees (keep x=0..40 open & sky clear around (540,94))
  L.drawTree(buf, 248, 268, { type: "conifer", h: 102, rx: 22, seed: 31, haze: 0.48, hazeCol: PAL.skyHaze });
  L.drawTree(buf, 410, 266, { type: "branch", trunk: 26, width: 4.5, depth: 3, clumpR: [7, 11], seed: 35, haze: 0.52, hazeCol: PAL.skyHaze });

  L.drawTree(buf, 146, pathTop - 2, { type: "conifer", h: 138, rx: 38, width: 3.8, bare: 16, seed: 71 });
  L.drawTree(buf, 474, pathTop - 2, { type: "branch", trunk: 30, width: 7.5, depth: 4, clumpR: [11, 17], midLeaves: 2, seed: 79 });
  L.drawTree(buf, 608, pathTop - 2, { type: "conifer", h: 132, rx: 34, width: 3.6, bare: 15, seed: 83 });

  // Bushes & grass tufts along lawn edge
  L.drawBush(buf, 54, pathTop, 20, 14, PAL.bushLeaf, 11);
  L.drawBush(buf, 214, pathTop, 18, 13, PAL.bushLeaf, 17);
  L.drawBush(buf, 396, pathTop, 24, 15, PAL.bushLeaf, 23);
  L.drawBush(buf, 616, pathTop, 22, 14, PAL.bushLeaf, 29);
  P.grass(buf, {
    x0: 36,
    x1: W - 2,
    count: 240,
    ground: () => pathTop,
    hmin: 3,
    hmax: 8,
    cols: PAL.grass,
    seed: 44,
  });

  // 4. Paved park walkway (y = 286..326) + soil/earth shoulder below
  L.drawPaving(buf, 0, pathTop, W, pathBot, PAL.paving, { slabW: 32, seed: 51 });
  hline(buf, 0, W, pathBot, PAL.outline);
  L.drawWoodPlanks(buf, 0, pathBot + 1, W, H, PAL.woodDark, { plankH: 10, seed: 7, relief: 0.9 });

  // 5. Lowered Lamp posts (h = 192 -> y = 101..293)
  L.drawLampPost(buf, 187, 293, 192);
  L.drawLampPost(buf, 431, 293, 192);

  // Lowered park trash bin (~22x38) cleanly beside Lamp 1 at x = 238, baseY = 292
  {
    const tx = 238, ty = 292;
    shadowBand(buf, tx - 11, ty - 1, tx + 12, ty + 3, 0.25);
    box(buf, tx - 10, ty - 33, tx + 10, ty, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    box(buf, tx - 7, ty - 29, tx + 7, ty - 21, PAL.inkDark, { bevel: false });
    box(buf, tx - 11, ty - 38, tx + 11, ty - 32, PAL.roofBlue, { base: 2, shade: 0, lit: 3 });
  }

  // 6. Benches are placed as individual Y-sorted objects in park_scene.tscn (avoid double-drawn background benches).
  // L.drawBench(buf, 100, 297, 94, PAL.woodWarm, PAL.metalDark);
  // L.drawBench(buf, 330, 297, 94, PAL.woodWarm, PAL.metalDark);
  // L.drawBench(buf, 540, 297, 94, PAL.woodWarm, PAL.metalDark);

  L.fillOpaqueBg(buf, PAL.sky[0]);
  return buf;
}

module.exports = { generate };
