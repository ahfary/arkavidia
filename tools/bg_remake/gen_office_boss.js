"use strict";

const L = require("./lib");
const { P, PAL, hex, box, hline, vline, shadowBand } = L;

function generate() {
  const W = 640;
  const H = 360;
  const buf = new P.Buf(W, H);

  const wallL = 26;
  const juncY = 285;
  const ceilY = 126; // Lowered office ceiling (159px above floor junction)
  const wainscotY = 222;
  const floorBot = 332;

  // 1. Perspective acoustic ceiling above y=126
  for (let y = 0; y < ceilY; y++) {
    const t = y / ceilY;
    const c = t < 0.35 ? PAL.plasterCream[3] : t < 0.72 ? PAL.plasterCream[2] : PAL.plasterCream[1];
    buf.rect(0, y, W, y + 1, c);
  }
  const vpX = 320, vpY = 190;
  for (const bx of [80, 200, 320, 440, 560]) {
    const k = (0 - vpY) / (ceilY - vpY);
    const tx = Math.round(vpX + (bx - vpX) * k);
    buf.line(tx, 0, bx, ceilY, PAL.plasterCream[0], 1);
  }
  hline(buf, 0, W, 42, PAL.plasterCream[1]);
  hline(buf, 0, W, 86, PAL.plasterCream[1]);
  for (const lx of [148, 320, 492]) {
    const dxTop = Math.round((lx - vpX) * 0.08);
    box(buf, lx - 36 + dxTop, 48, lx + 36 + dxTop, 62, PAL.whiteSoft, { base: 3, shade: 1, lit: 3, outline: PAL.plasterCream[0] });
    shadowBand(buf, lx - 34 + dxTop, 62, lx + 34 + dxTop, 65, 0.14);
  }
  box(buf, wallL, ceilY - 6, W, ceilY, PAL.woodDark, { base: 2, shade: 0, lit: 3 });

  // 2. Back office wall & smooth vertical wood wainscot
  L.drawPlasterWall(buf, wallL, ceilY, W, wainscotY, PAL.plasterBossWall, { seed: 41 });
  L.drawWoodPlanks(buf, wallL, wainscotY + 5, W, juncY, PAL.woodDark, { plankH: 10, vertical: true, noJoints: true, seed: 27 });
  box(buf, wallL, wainscotY, W, wainscotY + 6, PAL.woodDark, { base: 3, shade: 1, lit: 4 });
  box(buf, wallL, juncY - 7, W, juncY, PAL.woodDark, { base: 2, shade: 0, lit: 3 });

  // 3. Hardwood plank floor (y = juncY..floorBot) + left perspective corner
  L.drawWoodPlanks(buf, 0, juncY, W, floorBot, PAL.woodDark, {
    plankH: 7,
    seed: 19,
    relief: 2.1,
    shade: (x, y) => (y - juncY < 5 ? 0.78 : 1.0),
  });
  for (let x = 0; x < wallL; x++) {
    const t = x / wallL;
    const ty = Math.round((1 - t) * 86 + t * ceilY);
    const by = Math.round(juncY + 14 - t * 14);
    for (let y = ty; y < by; y++) {
      buf.pset(x, y, y >= by - 7 ? PAL.woodDark[0] : y >= wainscotY + Math.round((1 - t) * 4) ? PAL.woodDark[1] : PAL.plasterBossWall[1]);
    }
    buf.pset(x, by, PAL.outline);
  }
  buf.line(0, 86, wallL, ceilY, PAL.outline, 1);
  vline(buf, wallL, ceilY, juncY, PAL.outline);
  box(buf, 0, floorBot, W, floorBot + 5, PAL.woodDark, { base: 0, bevel: false });
  buf.rect(0, floorBot + 5, W, H, PAL.voidBg);

  // Woven executive carpet spanning cleanly under Visitor Chair (216), Executive Desk (292..416), and Boss Chair (454..498)
  {
    const rx0 = 202, rx1 = 514, ry0 = 288, ry1 = 313;
    box(buf, rx0, ry0, rx1, ry1, PAL.plasterCream, { base: 1, shade: 0, lit: 2, outline: PAL.woodDark[0] });
    box(buf, rx0 + 6, ry0 + 3, rx1 - 6, ry1 - 3, PAL.plasterBossWall, { base: 2, shade: 1, lit: 3, outline: PAL.plasterBossWall[0] });
  }

  // 4. Office Door lowered to 52x106 (x = 52..104, y = 179..285; MC spawns at bg (64, 288))
  L.drawDoor(buf, 52, juncY - 106, 52, 106, PAL.woodDark, PAL.woodWarm, { knobLeft: false });

  // 5. Wall Decor (certificate, clock, window, AC, bookshelf, potted plant)
  {
    box(buf, 136, 148, 178, 180, PAL.woodDark, { base: 2, shade: 0, lit: 3 });
    box(buf, 140, 152, 174, 176, PAL.whiteSoft, { base: 3, shade: 2, lit: 3 });
    hline(buf, 148, 166, 158, PAL.gold[1]);
    hline(buf, 145, 169, 164, PAL.paving[1]);
    hline(buf, 145, 169, 168, PAL.paving[1]);
    box(buf, 162, 169, 167, 174, PAL.gold, { bevel: false, base: 2 });
    shadowBand(buf, 137, 180, 178, 183, 0.22);
  }
  {
    const cx = 207, cy = 172;
    buf.blob(cx, cy, 11, PAL.outline, 1);
    buf.blob(cx, cy, 10, PAL.woodDark[2], 1);
    buf.blob(cx, cy, 8, PAL.whiteSoft[3], 1);
    buf.line(cx, cy, cx, cy - 5, PAL.inkDark, 1);
    buf.line(cx, cy, cx + 4, cy + 2, PAL.inkDark, 1);
  }

  // Window (x: 240..460, y: 132..214)
  {
    const wx = 240, wy = 132, ww = 220, wh = 82;
    L.drawWindow(buf, wx, wy, ww, wh, PAL.woodDark, PAL.glass, { cols: 3, rows: 1 });
    for (const [bx, bw, bh] of [[252, 26, 42], [284, 32, 54], [326, 28, 46], [362, 34, 58], [404, 30, 48]]) {
      const gy1 = wy + wh - 4;
      const gy0 = Math.max(wy + 4, gy1 - bh);
      buf.rect(bx, gy0, bx + bw, gy1, hex("#7d9ec0"));
    }
    for (const mx of [wx + Math.round(ww / 3), wx + Math.round((ww * 2) / 3)]) {
      box(buf, mx - 2, wy + 3, mx + 2, wy + wh - 3, PAL.woodDark, { base: 1, bevel: false });
    }
    box(buf, wx + 2, wy + 3, wx + ww - 2, wy + 11, PAL.plasterCream, { base: 2, shade: 1, lit: 3 });
  }

  // Wall AC unit (x: 486..562, y: 136..158)
  {
    box(buf, 486, 136, 562, 158, PAL.whiteSoft, { base: 2, shade: 1, lit: 3 });
    hline(buf, 490, 558, 151, PAL.paving[1]);
    hline(buf, 490, 558, 153, PAL.metalDark[1]);
    box(buf, 548, 141, 554, 144, PAL.fabricGreen, { bevel: false, base: 3 });
    shadowBand(buf, 487, 158, 562, 162, 0.24);
  }

  // Bookshelf at right edge (x: 590..634, y: 178..286)
  {
    const bx0 = 590, bx1 = 634, bTop = 178, bBot = 286;
    shadowBand(buf, bx0 - 2, bBot, bx1, bBot + 4, 0.25);
    box(buf, bx0, bTop, bx1, bBot, PAL.woodDark, { base: 2, shade: 0, lit: 3 });
    for (const sy of [204, 232]) {
      box(buf, bx0 + 4, sy - 20, bx1 - 4, sy, PAL.inkDark, { bevel: false });
      box(buf, bx0 + 4, sy, bx1 - 4, sy + 4, PAL.woodWarm, { base: 2, bevel: false });
      for (let fx = bx0 + 6; fx < bx1 - 9; fx += 6) {
        const bcols = (fx % 12 === 0) ? PAL.roofBlue : (fx % 18 === 0) ? PAL.fabricRed : PAL.plasterOchre;
        box(buf, fx, sy - 16, fx + 5, sy, bcols, { base: 2, bevel: false });
      }
    }
    box(buf, bx0 + 4, 240, bx1 - 4, bBot - 4, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
  }

  // Potted office plant (x: 556, baseY = 289)
  L.drawPottedPlant(buf, 556, 289, 24, 20, 24, 88);

  // 6. Visitor Chair (left, facing right toward desk) aligned with MC_sit at bg (242, 253) -> thighs 223..263, butt y=274
  L.drawObliqueChair(buf, {
    x0: 216,
    x1: 258,
    seatY: 273,
    botY: 299,
    backH: 38,
    depthX: 7,
    depthY: -6,
    face: "right",
    style: "wood",
    cols: PAL.metalDark,
    legCols: PAL.woodDark,
  });

  // 7. 3D Oblique Executive Desk facing BOTH left & right chairs (NO front drawers facing player!)
  // x0=292..x1=416 (34px clear gap from MC chair, 38px clear gap to Boss chair)
  // Tabletop spans y=242..256 (supports DeskCV at bg (342, 242))
  L.drawObliqueDesk(buf, {
    x0: 292,
    x1: 416,
    topY: 256,
    botY: 298,
    depthX: 14,
    depthY: -14,
    topCols: PAL.woodLight,
    bodyCols: PAL.woodWarm,
    sideCols: PAL.woodDark,
    drawers: "none",
    sideOpen: true,
  });
  // Green banker's lamp placed cleanly on back-right corner (x=402..414, y=244), clear of DeskCV (342, 242)
  box(buf, 404, 242, 412, 246, PAL.gold, { bevel: false, base: 2 });
  box(buf, 407, 234, 409, 242, PAL.gold, { bevel: false, base: 3 });
  box(buf, 402, 228, 414, 234, PAL.fabricGreen, { base: 3, shade: 1, lit: 3 });

  // 8. Boss Executive Chair (right, facing left toward desk) aligned with Boss_sit at bg (476, 253) -> thighs 450..490, butt y=274
  L.drawObliqueChair(buf, {
    x0: 454,
    x1: 498,
    seatY: 273,
    botY: 299,
    backH: 48,
    depthX: 7,
    depthY: -6,
    face: "left",
    style: "office",
    cols: PAL.metalDark,
  });

  return buf;
}

module.exports = { generate };
