"use strict";

const L = require("./lib");
const { P, PAL, hex, box, hline, vline, shadowBand } = L;

function generate() {
  const W = 640;
  const H = 360;
  const buf = new P.Buf(W, H);
  buf.clear(PAL.voidBg);

  const wallL = 96;
  const wallR = 560;
  const sideL = 70;     // Left perspective side-wall outer X
  const juncY = 288;    // Back wall / floor junction (anchor unchanged)
  const ceilY = 136;    // Lowered ceiling (152px above floor junction)
  const floorBot = 326; // Visible floor bottom inside cutaway

  // 1. Back plaster wall & cutaway frame
  L.drawPlasterWall(buf, wallL, ceilY, wallR, juncY, PAL.plasterKosWall, { seed: 13 });

  // Cutaway framing bars top/sides
  buf.rect(sideL - 4, ceilY - 16, sideL, juncY + 24, PAL.metalDark[1]);
  hline(buf, sideL - 4, wallR + 6, ceilY - 16, PAL.outline);
  buf.rect(wallL, ceilY - 5, wallR + 6, ceilY, PAL.metalDark[1]);
  hline(buf, wallL, wallR + 6, ceilY - 5, PAL.outline);
  hline(buf, wallL, wallR, ceilY, PAL.outline);

  // Baseboard along back wall
  box(buf, wallL, juncY - 7, wallR, juncY, PAL.woodDark, { base: 2, shade: 0, lit: 3, outline: false });
  hline(buf, wallL, wallR, juncY - 7, PAL.woodDark[0]);
  hline(buf, wallL, wallR, juncY - 1, PAL.outline);

  // 2. Hardwood plank floor (perspective trapezoid at sides: y = juncY..floorBot)
  const tmpFloor = new P.Buf(W, floorBot - juncY);
  L.drawWoodPlanks(tmpFloor, 0, 0, W, floorBot - juncY, PAL.woodWarm, {
    plankH: 7,
    seed: 17,
    relief: 2.0,
    shade: (x, y) => (y < 4 ? 0.78 : 1.0),
  });
  for (let y = juncY; y < floorBot; y++) {
    const t = (y - juncY) / (floorBot - juncY);
    const xStart = Math.round(wallL - t * (wallL - sideL));
    const xEnd = Math.round(wallR - t * 18);
    for (let x = xStart; x < xEnd; x++) {
      buf.pset(x, y, tmpFloor.px[(y - juncY) * W + x]);
    }
  }
  // Thick cutaway subfloor edge & right outer wall cap
  box(buf, sideL, floorBot, wallR - 18, floorBot + 10, PAL.woodDark, { base: 1, shade: 0, lit: 2 });
  box(buf, wallR, ceilY - 5, wallR + 6, juncY + 1, PAL.metalDark, { base: 1, shade: 0, lit: 2 });

  // Perspective left return wall (x: sideL..wallL), cleanly overlapping floor edge
  for (let x = sideL; x < wallL; x++) {
    const t = (x - sideL) / (wallL - sideL);
    const ty = Math.round((ceilY - 12) + t * 12);
    const by = Math.round((juncY + 18) - t * 18);
    for (let y = ty; y < by; y++) {
      const n = P.fbm(x * 0.025, y * 0.025, 2, 19);
      const shade = 0.72 + t * 0.28 + (n - 0.5) * 0.1;
      buf.pset(x, y, y >= by - 7 ? PAL.woodDark[1] : shade > 0.9 ? PAL.plasterKosWall[2] : PAL.plasterKosWall[1]);
    }
    buf.pset(x, by, PAL.outline);
  }
  buf.line(sideL, ceilY - 12, wallL, ceilY, PAL.outline, 1);

  // 3. Left wall perspective window (x: 75..92, lowered head matching door top)
  {
    const winPts = [
      [75, 174],
      [91, 182],
      [91, 240],
      [75, 246],
    ];
    buf.poly(winPts, PAL.woodDark[1]);
    buf.poly([
      [77, 178],
      [89, 185],
      [89, 237],
      [77, 242],
    ], PAL.glass[2]);
    buf.line(78, 197, 88, 190, PAL.glass[4], 2);
    buf.line(75, 211, 91, 212, PAL.woodDark[1], 2);
    buf.line(74, 245, 92, 239, PAL.woodWarm[2], 3);
  }

  // 4. Wall Decor
  // Calendar centered at x ~ 196, y ~ 196
  {
    const cx = 186, cy = 194;
    box(buf, cx, cy, cx + 24, cy + 28, PAL.whiteSoft, { base: 3, shade: 1, lit: 3 });
    box(buf, cx, cy, cx + 24, cy + 7, PAL.fabricRed, { base: 2, shade: 0, lit: 3 });
    for (let gy = cy + 10; gy < cy + 25; gy += 4) {
      for (let gx = cx + 4; gx < cx + 21; gx += 4) {
        buf.rect(gx, gy, gx + 2, gy + 2, (gx === cx + 12 && gy === cy + 14) ? PAL.fabricRed[2] : PAL.paving[1]);
      }
    }
    shadowBand(buf, cx + 1, cy + 28, cx + 24, cy + 30, 0.22);
  }

  // Floating wall shelf (x: 242..302, y: 192..197) + mini pot plant & books
  {
    L.drawPottedPlant(buf, 256, 192, 14, 10, 14, 51);
    box(buf, 276, 178, 281, 192, PAL.roofBlue, { base: 2, shade: 0, lit: 3 });
    box(buf, 281, 181, 286, 192, PAL.fabricRed, { base: 2, shade: 0, lit: 3 });
    box(buf, 286, 180, 291, 192, PAL.plasterOchre, { base: 2, shade: 0, lit: 3 });
    box(buf, 240, 192, 304, 197, PAL.woodWarm, { base: 3, shade: 1, lit: 4 });
    shadowBand(buf, 242, 197, 302, 201, 0.25);
  }

  // Hanging red star T-shirt (wider ~44px span, ~24px torso height, flush wooden hanger peg)
  {
    const sx = 342, sy = 204;
    const tmpShirt = new P.Buf(48, 34);
    const shirtCols = PAL.fabricRed;
    // Wide natural shirt proportions: sleeves from x=2..45, torso x=11..37, collar dipped onto peg at top
    tmpShirt.poly(
      [
        [13, 4], [19, 6], [29, 6], [35, 4],
        [46, 12], [42, 20], [36, 17], [36, 30],
        [12, 30], [12, 17], [6, 20], [2, 12],
      ],
      shirtCols[2]
    );
    // Light & fold shading across wide torso
    tmpShirt.rect(14, 9, 30, 28, shirtCols[3]);
    tmpShirt.rect(31, 10, 35, 29, shirtCols[1]);
    tmpShirt.rect(18, 6, 30, 9, shirtCols[0]); // Collar inside rim
    // Small wooden peg/hanger knob sitting cleanly in collar notch
    tmpShirt.rect(22, 2, 26, 6, PAL.woodWarm[2]);
    // Centered yellow star emblem (5x5)
    tmpShirt.rect(22, 15, 26, 20, PAL.gold[3]);
    tmpShirt.pset(24, 14, PAL.gold[3]);
    tmpShirt.pset(21, 17, PAL.gold[3]);
    tmpShirt.pset(26, 17, PAL.gold[3]);
    const outShirt = P.outline(tmpShirt, PAL.outline);
    shadowBand(buf, sx - 13, sy + 28, sx + 13, sy + 32, 0.2);
    buf.sprite(outShirt, sx - 24, sy);
  }

  // 5. Wardrobe centered at x = 404 (62px wide: 373..435, lowered 96px tall -> y = 196..292)
  {
    const wx0 = 373, wx1 = 435;
    const wTop = 196, wBot = 292;
    shadowBand(buf, wx0 + 2, wBot, wx1 + 2, wBot + 4, 0.28);
    // Cardboard boxes on top (166..196)
    box(buf, 382, 176, 412, 196, PAL.plasterOchre, { base: 2, shade: 0, lit: 3 });
    hline(buf, 383, 411, 184, PAL.plasterOchre[0]);
    box(buf, 392, 162, 418, 177, PAL.plasterOchre, { base: 3, shade: 1, lit: 3 });
    // Main wardrobe body
    box(buf, wx0, wTop, wx1, wBot, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
    box(buf, wx0 - 2, wTop - 4, wx1 + 2, wTop + 3, PAL.woodWarm, { base: 3, shade: 1, lit: 4 });
    const mid = Math.round((wx0 + wx1) / 2);
    box(buf, wx0 + 4, wTop + 6, mid, wBot - 7, PAL.woodWarm, { bevel: false, outline: PAL.outline });
    box(buf, mid, wTop + 6, wx1 - 4, wBot - 7, PAL.woodWarm, { bevel: false, outline: PAL.outline });
    L.drawWoodPlanks(buf, wx0 + 5, wTop + 7, mid - 1, wBot - 8, PAL.woodWarm, { plankH: 7, vertical: true, noJoints: true, seed: 31 });
    L.drawWoodPlanks(buf, mid + 1, wTop + 7, wx1 - 5, wBot - 8, PAL.woodWarm, { plankH: 7, vertical: true, noJoints: true, seed: 33 });
    box(buf, mid - 5, wTop + 40, mid - 3, wTop + 54, PAL.gold, { bevel: false, base: 3 });
    box(buf, mid + 3, wTop + 40, mid + 5, wTop + 54, PAL.gold, { bevel: false, base: 3 });
    box(buf, wx0 + 2, wBot - 7, wx1 - 2, wBot, PAL.woodDark, { base: 1, shade: 0, lit: 2 });
  }

  // Cardboard box on floor between wardrobe and door (x: 441..464, y: 271..291)
  {
    shadowBand(buf, 442, 290, 464, 293, 0.25);
    box(buf, 441, 271, 464, 291, PAL.plasterOchre, { base: 2, shade: 0, lit: 3 });
    hline(buf, 442, 463, 279, PAL.plasterOchre[0]);
  }

  // 6. Door centered at x = 496 (lowered 52x104 -> 470..522, y: 184..288) + light switch (y: 224)
  L.drawDoor(buf, 470, juncY - 104, 52, 104, PAL.woodDark, PAL.woodWarm, { knobLeft: true });
  box(buf, 532, 222, 540, 232, PAL.whiteSoft, { base: 3, shade: 1, lit: 3 });
  box(buf, 535, 225, 537, 229, PAL.paving, { bevel: false, base: 2 });

  // 7. Single Bed centered at x = 264 (114px long: x = 207..321, subtle 3/4 oblique top depth +8,-7)
  // Floor kept clear at bg (268, 306) for KunciKost
  {
    const bx0 = 207, bx1 = 321;
    const bBot = 296;
    const mattTop = bBot - 26;
    const headTop = bBot - 46;
    shadowBand(buf, bx0 + 2, bBot, bx1 + 1, bBot + 5, 0.30);
    // Slight 3/4 top edge of mattress/blanket receding up-right by (+6, -5)
    buf.poly([[bx0 + 9, mattTop], [bx0 + 15, mattTop - 5], [bx0 + 44, mattTop - 5], [bx0 + 40, mattTop]], PAL.whiteSoft[3]);
    buf.poly([[bx0 + 39, mattTop], [bx0 + 43, mattTop - 5], [bx1, mattTop - 5], [bx1 - 6, mattTop]], PAL.fabricGreen[3]);
    hline(buf, bx0 + 14, bx1, mattTop - 5, PAL.outline);
    buf.line(bx1 - 6, mattTop, bx1, mattTop - 5, PAL.outline, 1);

    // Headboard on left & footboard
    box(buf, bx0, headTop, bx0 + 10, bBot, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
    box(buf, bx0 + 2, headTop + 3, bx0 + 8, mattTop, PAL.woodWarm, { base: 3, shade: 1, lit: 4, outline: PAL.woodDark[0] });
    box(buf, bx1 - 7, mattTop - 4, bx1, bBot, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
    box(buf, bx0 + 8, bBot - 11, bx1 - 6, bBot - 2, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
    box(buf, bx0 + 1, bBot - 3, bx0 + 7, bBot + 1, PAL.woodDark, { bevel: false });
    box(buf, bx1 - 7, bBot - 3, bx1 - 1, bBot + 1, PAL.woodDark, { bevel: false });
    // Mattress & pillow
    box(buf, bx0 + 9, mattTop, bx1 - 7, bBot - 10, PAL.whiteSoft, { base: 2, shade: 0, lit: 3 });
    box(buf, bx0 + 11, mattTop - 6, bx0 + 36, mattTop + 2, PAL.whiteSoft, { base: 3, shade: 1, lit: 3 });
    box(buf, bx0 + 39, mattTop - 1, bx1 - 6, bBot - 11, PAL.fabricGreen, { base: 2, shade: 0, lit: 3 });
    hline(buf, bx0 + 40, bx1 - 7, mattTop + 3, PAL.fabricGreen[3]);
    hline(buf, bx0 + 40, bx1 - 7, mattTop + 4, PAL.fabricGreen[1]);
  }

  // 8. 3D Oblique Study Desk STUCK FLUSH TO LEFT WALL!
  // Left floor corner meets (86, 303) and recedes cleanly along left wall to (96, 289) -> depthX=10, depthY=-14!
  // Tabletop (y=248..262, x=86..160) keeps x=122..156 completely clear for BerkasLamaran at bg (138, 260)
  {
    box(buf, 114, 297, 198, 314, PAL.plasterCream, { base: 1, shade: 0, lit: 2, outline: PAL.woodDark[1] });
    L.drawObliqueDesk(buf, {
      x0: 86,
      x1: 150,
      topY: 262,
      botY: 303,
      depthX: 10,
      depthY: -14,
      topCols: PAL.woodLight,
      bodyCols: PAL.woodWarm,
      sideCols: PAL.woodDark,
      drawers: "front",
    });
    // Small mug pushed neatly to far back-left corner (98, 250) away from BerkasLamaran (138, 260)
    box(buf, 97, 245, 103, 251, PAL.roofBlue, { base: 2, shade: 0, lit: 3 });

    // Simple 3/4 oblique wooden chair with clear 14px gap beside desk (x: 164..190)
    L.drawObliqueChair(buf, {
      x0: 164,
      x1: 188,
      seatY: 277,
      botY: 303,
      backH: 26,
      depthX: 6,
      depthY: -5,
      face: "left",
      style: "wood",
      cols: PAL.woodWarm,
      legCols: PAL.woodDark,
    });
  }

  return buf;
}

module.exports = { generate };
