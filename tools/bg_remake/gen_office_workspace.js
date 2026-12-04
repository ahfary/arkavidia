"use strict";

const L = require("./lib");
const { P, PAL, hex, box, hline, vline, shadowBand } = L;

function generate() {
  const W = 640;
  const H = 360;
  const buf = new P.Buf(W, H);

  const wallL = 26;
  const juncY = 285;
  const ceilY = 126; // Lowered office ceiling
  const floorBot = 334;

  // 1. Perspective acoustic office ceiling (y = 0..ceilY)
  for (let y = 0; y < ceilY; y++) {
    const t = y / ceilY;
    const c = t < 0.35 ? PAL.whiteSoft[3] : t < 0.72 ? PAL.whiteSoft[2] : PAL.whiteSoft[1];
    buf.rect(0, y, W, y + 1, c);
  }
  const vpX = 320, vpY = 190;
  for (const bx of [80, 200, 320, 440, 560]) {
    const k = (0 - vpY) / (ceilY - vpY);
    const tx = Math.round(vpX + (bx - vpX) * k);
    buf.line(tx, 0, bx, ceilY, PAL.paving[1], 1);
  }
  hline(buf, 0, W, 42, PAL.paving[2]);
  hline(buf, 0, W, 86, PAL.paving[2]);
  for (const lx of [150, 340, 520]) {
    const dxTop = Math.round((lx - vpX) * 0.08);
    box(buf, lx - 40 + dxTop, 48, lx + 40 + dxTop, 62, PAL.whiteSoft, { base: 3, shade: 1, lit: 3, outline: PAL.paving[1] });
    shadowBand(buf, lx - 38 + dxTop, 62, lx + 38 + dxTop, 65, 0.12);
  }
  box(buf, wallL, ceilY - 5, W, ceilY, PAL.metalDark, { base: 2, shade: 0, lit: 3 });

  // 2. Back wall + baseboard (cool blue-grey corporate wall)
  L.drawPlasterWall(buf, wallL, ceilY, W, juncY, PAL.plasterWsWall, { seed: 53 });
  box(buf, wallL, juncY - 8, W, juncY, PAL.metalDark, { base: 1, shade: 0, lit: 2 });

  // 3. Carpeted / slate plank office floor (y = juncY..floorBot) + left perspective wall
  L.drawWoodPlanks(buf, 0, juncY, W, floorBot, PAL.wsFloor, {
    plankH: 7,
    seed: 23,
    relief: 1.5,
    shade: (x, y) => (y - juncY < 5 ? 0.80 : 1.0),
  });
  for (let x = 0; x < wallL; x++) {
    const t = x / wallL;
    const ty = Math.round((1 - t) * 86 + t * ceilY);
    const by = Math.round(juncY + 14 - t * 14);
    for (let y = ty; y < by; y++) {
      buf.pset(x, y, y >= by - 7 ? PAL.metalDark[1] : PAL.plasterWsWall[1]);
    }
    buf.pset(x, by, PAL.outline);
  }
  buf.line(0, 86, wallL, ceilY, PAL.outline, 1);
  vline(buf, wallL, ceilY, juncY, PAL.outline);
  box(buf, 0, floorBot, W, floorBot + 4, PAL.metalDark, { base: 0, bevel: false });
  buf.rect(0, floorBot + 4, W, H, PAL.voidBg);

  // 4. Long panoramic office window (x: 88..612, y: 130..212)
  {
    const wx = 88, wy = 130, ww = 524, wh = 82;
    L.drawWindow(buf, wx, wy, ww, wh, PAL.metalDark, PAL.glass, { cols: 3, rows: 1 });
    const gy1 = wy + wh - 4;
    const towers = [
      [110, 42, 46], [160, 52, 60], [220, 38, 38], [280, 56, 62],
      [348, 44, 48], [406, 58, 66], [480, 46, 44], [538, 52, 54],
    ];
    for (const [bx, bw, bh] of towers) {
      const gy0 = Math.max(wy + 5, gy1 - bh);
      buf.rect(bx, gy0, bx + bw, gy1, hex("#94b1ce"));
      for (let ty = gy0 + 6; ty < gy1 - 6; ty += 9) {
        for (let tx = bx + 5; tx < bx + bw - 5; tx += 8) {
          buf.rect(tx, ty, tx + 3, ty + 5, hex("#b3cce4"));
        }
      }
    }
    for (const mx of [262, 438]) {
      box(buf, mx - 2, wy + 3, mx + 2, wy + wh - 3, PAL.metalDark, { base: 1, bevel: false });
    }
  }

  // 5. Left wall noticeboard + right-side water dispenser + potted plant
  box(buf, 34, 138, 76, 188, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
  box(buf, 38, 142, 72, 184, PAL.plasterCream, { base: 3, shade: 2, lit: 3, outline: PAL.woodDark[0] });
  box(buf, 42, 148, 54, 160, PAL.whiteSoft, { bevel: false, base: 3 });
  box(buf, 57, 150, 68, 162, PAL.roofBlue, { bevel: false, base: 3 });
  box(buf, 45, 165, 62, 178, PAL.plasterOchre, { bevel: false, base: 3 });

  // Water dispenser placed cleanly in right alcove (x: 572..594) well clear of Coworker1
  {
    const dx = 572, bot = 289;
    shadowBand(buf, dx, bot, dx + 23, bot + 3, 0.25);
    box(buf, dx, bot - 40, dx + 22, bot, PAL.whiteSoft, { base: 2, shade: 1, lit: 3 });
    box(buf, dx + 3, bot - 60, dx + 19, bot - 40, PAL.glass, { base: 2, shade: 0, lit: 4 });
    box(buf, dx + 7, bot - 32, dx + 11, bot - 28, PAL.roofBlue, { bevel: false, base: 2 });
    box(buf, dx + 12, bot - 32, dx + 16, bot - 28, PAL.fabricRed, { bevel: false, base: 2 });
  }
  L.drawPottedPlant(buf, 616, 290, 22, 18, 22, 95);

  // 6. Three clean 3/4 oblique Chair + Desk sets aligned to seated characters (84, 253), (262, 253), (464, 253)
  // Clear 14px gap between chair front and desk front!
  const sets = [
    { chairX: 58, deskX: 112 },
    { chairX: 236, deskX: 290 },
    { chairX: 438, deskX: 492 },
  ];
  for (const s of sets) {
    // Simple 3/4 oblique office chair (no foreground armrests blocking legs)
    L.drawObliqueChair(buf, {
      x0: s.chairX,
      x1: s.chairX + 40,
      seatY: 273,
      botY: 299,
      backH: 42,
      depthX: 7,
      depthY: -6,
      face: "right",
      style: "office",
      cols: PAL.metalDark,
    });

    // 3/4 oblique workstation desk (66px front width, top surface y=246..258 right under worker's hands)
    const dx0 = s.deskX;
    const dx1 = s.deskX + 66;
    const topY = 258;
    const botY = 299;
    L.drawObliqueDesk(buf, {
      x0: dx0,
      x1: dx1,
      topY,
      botY,
      depthX: 12,
      depthY: -12,
      topCols: PAL.woodLight,
      bodyCols: PAL.paving,
      sideCols: PAL.metalDark,
      drawerCols: PAL.paving,
      drawers: "front",
    });

    // Monitor (3/4 thin bevel facing left toward seated worker) + keyboard + coffee mug on tabletop
    const mx = dx1 - 12;
    const my = topY - 4;
    box(buf, mx - 6, my - 3, mx + 6, my + 1, PAL.metalDark, { base: 2, bevel: false }); // base
    box(buf, mx - 2, my - 8, mx + 2, my - 2, PAL.metalDark, { base: 1, bevel: false }); // stand
    box(buf, mx - 7, my - 24, mx + 6, my - 7, PAL.metalDark, { base: 2, shade: 0, lit: 3 }); // panel housing
    box(buf, mx - 7, my - 22, mx - 2, my - 9, PAL.glass, { base: 3, bevel: false }); // screen face left
    // Keyboard & mug cleanly separated on tabletop
    box(buf, dx0 + 16, topY - 6, dx0 + 30, topY - 3, PAL.metalLight, { bevel: false, base: 2 });
    box(buf, dx0 + 34, topY - 11, dx0 + 40, topY - 6, PAL.whiteSoft, { bevel: false, base: 3 });
  }

  return buf;
}

module.exports = { generate };
