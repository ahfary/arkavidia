"use strict";

const L = require("./lib");
const { P, PAL, hex, box, hline, vline, shadowBand } = L;

function generate() {
  const W = 1920;
  const H = 360;
  const buf = new P.Buf(W, H);

  const groundY = 285;     // Building base / back edge of sidewalk (anchor unchanged)
  const curbY = 298;       // Curb edge between sidewalk and gutter
  const roadTop = 301;     // Asphalt start
  const roadBot = 336;     // Asphalt bottom

  // 1. Sky + clouds + far hazy city skyline
  P.sky(buf, { cols: PAL.sky, y0: 0, y1: groundY + 2, dither: 0.14 });
  P.clouds(buf, {
    base: 84,
    h: 46,
    cols: PAL.clouds,
    seed: 103,
    amount: 0.88,
    haze: 0.22,
    hazeCol: PAL.skyHaze,
    t: 0,
    T: 1,
    drift: 0,
  });
  L.drawCitySkyline(buf, 0, W, groundY, 94, {
    seed: 42,
    colFar: hex("#b3cce2"),
    colNear: hex("#99b7d4"),
    winCol: hex("#c9e0f2"),
  });

  // Helper for 1st-floor cornice/awning
  function awning(x0, x1, y0, y1, cols, stripeCols = null) {
    box(buf, x0, y0, x1, y1, cols, { base: 2, shade: 0, lit: cols.length - 1 });
    if (stripeCols) {
      for (let x = x0 + 2; x < x1 - 2; x += 10) {
        buf.rect(x, y0 + 2, Math.min(x + 5, x1 - 2), y1 - 2, stripeCols[1]);
      }
    }
    hline(buf, x0, x1, y1 - 1, PAL.outline);
    shadowBand(buf, x0 + 2, y1, x1 - 2, y1 + 4, 0.28);
  }

  // Helper for boundary wall (pagar, ~72px tall: y = 213..285)
  function pagar(x0, x1, cols = PAL.plasterCream, seed = 7) {
    const topY = groundY - 72;
    L.drawPlasterWall(buf, x0, topY + 6, x1, groundY, cols, { seed });
    box(buf, x0, topY, x1, topY + 6, PAL.paving, { base: 3, shade: 1, lit: 4 });
    for (let px = x0; px < x1 - 8; px += 58) {
      box(buf, px, topY - 4, px + 10, groundY, cols, { base: 3, shade: 1, lit: 4 });
      box(buf, px - 1, topY - 6, px + 11, topY - 1, PAL.paving, { base: 3, shade: 1, lit: 4 });
    }
    hline(buf, x0, x1, groundY - 1, PAL.outline);
    box(buf, x0, groundY - 11, x1, groundY, PAL.paving, { base: 1, shade: 0, lit: 2, outline: false });
    hline(buf, x0, x1, groundY - 11, cols[0]);
  }

  // 2. KOS-KOSAN (x: 4..196), 2-storey with lowered roof parapet at y=28, door centered at x = 85 (56x104 -> y=181..285)
  {
    const x0 = 4, x1 = 196, roofY = 30;
    L.drawPlasterWall(buf, x0 + 1, roofY + 8, x1 - 1, groundY - 1, PAL.plasterCream, { seed: 21 });
    vline(buf, x0, roofY + 8, groundY, PAL.outline);
    vline(buf, x1 - 1, roofY + 8, groundY, PAL.outline);
    L.drawRoof(buf, x0 - 4, roofY, x1 + 4, roofY + 12, PAL.roofTerra, { seed: 2 });
    box(buf, x0, groundY - 14, x1, groundY, PAL.paving, { base: 1, shade: 0, lit: 2 });
    // 2nd floor windows (lowered to y=50..102)
    L.drawWindow(buf, 28, 50, 44, 52, PAL.woodDark, PAL.glass, { cols: 2, rows: 2 });
    L.drawWindow(buf, 118, 50, 44, 52, PAL.woodDark, PAL.glass, { cols: 2, rows: 2 });
    // 2nd floor eave divider (y=118..132)
    L.drawRoof(buf, x0 - 4, 118, x1 + 4, 132, PAL.roofTerra, { seed: 5 });
    // Kos door centered at x = 85 (56x104 -> y=181..285)
    L.drawDoor(buf, 57, groundY - 104, 56, 104, PAL.woodDark, PAL.woodWarm, { knobLeft: false });
    awning(46, 125, 162, 171, PAL.roofTerra);
    L.drawSign(buf, 85, 138, 52, 20, "KOS", PAL.woodDark, PAL.gold, PAL.whiteSoft[3], 2);
    // Ground floor room window right of door (top aligned near door top: y=185..240)
    L.drawWindow(buf, 134, 185, 44, 55, PAL.woodDark, PAL.glass, { cols: 2, rows: 2 });
    L.drawPottedPlant(buf, 30, groundY, 20, 16, 20, 14);
  }

  // 3. PAGAR & TREE 1 (x: 196..328)
  pagar(196, 328, PAL.plasterCream, 33);
  L.drawTree(buf, 264, groundY + 1, { seed: 101, trunk: 28, width: 7.5, depth: 4, clumpR: [10, 16], midLeaves: 2 });

  // 4. HOUSE 2 (x: 328..568) - 1-storey residential house with lowered eaves (y=114)
  {
    const x0 = 328, x1 = 568;
    const eaveY = 114;
    L.drawRoof(buf, x0 - 6, 72, x1 + 6, eaveY + 6, PAL.roofTerra, { seed: 14 });
    L.drawPlasterWall(buf, x0, eaveY + 6, x1, groundY, PAL.plasterSage, { seed: 25 });
    vline(buf, x0, eaveY + 6, groundY, PAL.outline);
    vline(buf, x1 - 1, eaveY + 6, groundY, PAL.outline);
    box(buf, x0, groundY - 13, x1, groundY, PAL.paving, { base: 1, shade: 0, lit: 2 });
    shadowBand(buf, x0 + 1, eaveY + 6, x1 - 1, eaveY + 11, 0.26);

    // Door (56x104 -> y=181..285)
    L.drawDoor(buf, 362, groundY - 104, 56, 104, PAL.woodDark, PAL.woodLight, { knobLeft: false });
    awning(352, 428, 160, 169, PAL.roofSlate);
    L.drawWindow(buf, 446, 185, 44, 55, PAL.whiteSoft, PAL.glass, { cols: 2, rows: 2 });
    L.drawWindow(buf, 502, 185, 44, 55, PAL.whiteSoft, PAL.glass, { cols: 2, rows: 2 });
    L.drawPottedPlant(buf, 434, groundY, 18, 14, 18, 44);
  }

  // 5. PAGAR (x: 568..620)
  pagar(568, 620, PAL.plasterCream, 41);

  // 6. MINIMARKET (x: 620..880), door centered at x = 684 (58x104 -> y=181..285), lowered roof y=104
  {
    const x0 = 620, x1 = 880;
    const roofY = 104;
    L.drawPlasterWall(buf, x0 + 1, roofY + 1, x1 - 1, groundY - 1, PAL.whiteSoft, { seed: 61, relief: 0.4 });
    vline(buf, x0, roofY, groundY, PAL.outline);
    vline(buf, x1 - 1, roofY, groundY, PAL.outline);
    // Storefront fascia + red/blue corporate band (104..156)
    box(buf, x0 - 2, roofY, x1 + 2, 156, PAL.roofSlate, { base: 2, shade: 0, lit: 3 });
    box(buf, x0, 140, x1, 147, PAL.fabricRed, { bevel: false, outline: false, base: 2 });
    box(buf, x0, 147, x1, 153, PAL.roofBlue, { bevel: false, outline: false, base: 2 });
    hline(buf, x0, x1, 156, PAL.outline);

    L.drawSign(buf, 750, 112, 178, 22, "MINIMARKET", PAL.whiteSoft, PAL.roofBlue, hex("#1c2d4a"), 2);

    // Glass sliding entrance centered at x = 684 (58x104 -> y=181..285)
    L.drawDoor(buf, 655, groundY - 104, 58, 104, PAL.metalDark, PAL.glass, { doubleGlass: true });
    // Shopfront display window (724..864, y=180..244)
    L.drawWindow(buf, 724, 180, 140, 64, PAL.metalDark, PAL.glass, { cols: 2, rows: 1 });
    awning(x0 - 2, x1 + 2, 158, 170, PAL.roofBlue, PAL.whiteSoft);
    box(buf, 722, 248, 866, groundY, PAL.paving, { base: 2, shade: 0, lit: 3 });
    box(buf, 628, 220, 648, groundY, PAL.metalLight, { base: 2, shade: 0, lit: 3 });
  }

  // 7. PAGAR & TREE 2 (x: 880..990)
  pagar(880, 990, PAL.plasterCream, 53);
  L.drawTree(buf, 932, groundY + 1, { seed: 202, trunk: 30, width: 7.8, depth: 4, clumpR: [11, 17], midLeaves: 2 });

  // 8. RUKO & WARUNG (x: 990..1330)
  // 8a. 2-storey Ruko (x: 990..1156), lowered roofline y=32, 2nd floor divider y=122
  {
    const x0 = 990, x1 = 1156, roofY = 32;
    L.drawPlasterWall(buf, x0 + 1, roofY + 8, x1 - 1, groundY - 1, PAL.plasterOchre, { seed: 71 });
    vline(buf, x0, roofY + 8, groundY, PAL.outline);
    vline(buf, x1 - 1, roofY + 8, groundY, PAL.outline);
    L.drawRoof(buf, x0 - 2, roofY, x1 + 2, roofY + 10, PAL.roofSlate, { seed: 11 });
    L.drawWindow(buf, 1018, 52, 46, 52, PAL.woodDark, PAL.glass, { cols: 2, rows: 2 });
    L.drawWindow(buf, 1084, 52, 46, 52, PAL.woodDark, PAL.glass, { cols: 2, rows: 2 });
    L.drawRoof(buf, x0 - 2, 118, x1 + 2, 132, PAL.roofSlate, { seed: 22 });
    // Rolling shutter bay (1006..1084, y=181..285)
    box(buf, 1006, groundY - 104, 1084, groundY, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    for (let sy = groundY - 98; sy < groundY - 4; sy += 7) {
      hline(buf, 1009, 1081, sy, PAL.metalDark[0]);
      hline(buf, 1009, 1081, sy + 1, PAL.metalDark[3]);
    }
    L.drawDoor(buf, 1094, groundY - 104, 52, 104, PAL.woodDark, PAL.woodWarm, { knobLeft: true });
    awning(x0 + 2, x1 - 2, 160, 170, PAL.roofTerra);
  }

  // 8b. Warung Makan (x: 1156..1330), lowered roof y=80..120
  {
    const x0 = 1156, x1 = 1330;
    const eaveY = 116;
    L.drawRoof(buf, x0 - 4, 78, x1 + 4, eaveY + 6, PAL.roofTerra, { seed: 31 });
    L.drawPlasterWall(buf, x0, eaveY + 6, x1, groundY, PAL.plasterCream, { seed: 77 });
    vline(buf, x0, eaveY + 6, groundY, PAL.outline);
    vline(buf, x1 - 1, eaveY + 6, groundY, PAL.outline);
    shadowBand(buf, x0 + 1, eaveY + 6, x1 - 1, eaveY + 11, 0.25);

    L.drawSign(buf, 1244, 132, 92, 20, "WARUNG", PAL.fabricGreen, PAL.woodWarm, PAL.whiteSoft[3], 2);
    // Serving counter & shaded stall bay (lowered to align with door top y=181)
    box(buf, 1172, 184, 1256, 232, [hex("#261c1a"), hex("#382924"), hex("#4a362e")], { base: 1, bevel: false });
    box(buf, 1176, 200, 1252, 204, PAL.woodWarm, { bevel: false, base: 1 });
    box(buf, 1212, 185, 1218, 192, PAL.gold, { bevel: false, base: 3 });
    L.drawWindow(buf, 1178, 204, 52, 28, PAL.woodWarm, PAL.glass, { cols: 2, rows: 1, sill: false });
    box(buf, 1170, 232, 1258, groundY, PAL.woodWarm, { base: 2, shade: 0, lit: 3 });
    L.drawWoodPlanks(buf, 1172, 238, 1256, groundY - 2, PAL.woodWarm, { plankH: 7, seed: 8 });
    // Door (54x104 -> y=181..285)
    L.drawDoor(buf, 1266, groundY - 104, 54, 104, PAL.woodDark, PAL.woodLight, { knobLeft: false });
    awning(1162, 1324, 160, 170, PAL.roofBlue, PAL.whiteSoft);
  }

  // 9. PAGAR + TREE 3 + HALTE (x: 1330..1580)
  pagar(1330, 1466, PAL.plasterSage, 83);
  L.drawTree(buf, 1398, groundY + 1, { seed: 303, trunk: 30, width: 7.5, depth: 4, clumpR: [10, 17], midLeaves: 2 });

  // Shelter / Halte (x: 1472..1574, lowered roof y=168..178)
  {
    const hx0 = 1472, hx1 = 1574;
    box(buf, hx0 + 6, 178, hx1 - 6, groundY, PAL.paving, { base: 2, shade: 0, lit: 3 });
    box(buf, hx0 + 12, 184, hx1 - 12, groundY - 4, PAL.plasterSlate, { base: 1, shade: 0, lit: 2 });
    box(buf, hx0 + 13, 204, hx1 - 13, 209, PAL.roofBlue, { bevel: false, base: 2 });
    box(buf, hx0 + 22, 190, hx0 + 58, 224, PAL.whiteSoft, { base: 3, shade: 1, lit: 3 });
    hline(buf, hx0 + 26, hx0 + 54, 198, PAL.roofBlue[2]);
    hline(buf, hx0 + 26, hx0 + 50, 205, PAL.paving[1]);
    hline(buf, hx0 + 26, hx0 + 54, 213, PAL.fabricRed[2]);
    box(buf, hx0 + 66, 192, hx1 - 20, 222, PAL.glass, { base: 2, shade: 0, lit: 4 });
    box(buf, hx0 + 6, 176, hx0 + 11, groundY, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    box(buf, hx1 - 11, 176, hx1 - 6, groundY, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    box(buf, hx0, 168, hx1, 178, PAL.roofBlue, { base: 2, shade: 0, lit: 3 });
    shadowBand(buf, hx0 + 6, 178, hx1 - 6, 183, 0.26);
    L.drawBench(buf, Math.round((hx0 + hx1) / 2), groundY, 68, PAL.woodWarm, PAL.metalDark);
  }

  // Green buffer pagar + tree left of Office (x: 1580..1648)
  pagar(1580, 1648, PAL.plasterSlate, 91);
  L.drawTree(buf, 1612, groundY + 1, { seed: 404, trunk: 28, width: 7, depth: 4, clumpR: [10, 16], midLeaves: 2 });

  // 10. KANTOR / OFFICE BUILDING (x: 1648..1852), lowered roof y=26, double glass door centered at x = 1744 (100x108 -> y=177..285)
  {
    const x0 = 1648, x1 = 1852, roofY = 26;
    L.drawPlasterWall(buf, x0 + 1, roofY + 8, x1 - 1, groundY - 1, PAL.plasterSlate, { seed: 99, relief: 0.45 });
    vline(buf, x0, roofY + 8, groundY, PAL.outline);
    vline(buf, x1 - 1, roofY + 8, groundY, PAL.outline);
    box(buf, x0 - 2, roofY, x1 + 2, roofY + 10, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    box(buf, x0, groundY - 15, x1, groundY, PAL.metalDark, { base: 1, shade: 0, lit: 2 });
    box(buf, x0 - 2, 118, x1 + 2, 128, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
    // 2nd floor corporate windows (y=48..104)
    for (const wx of [1666, 1724, 1782]) {
      L.drawWindow(buf, wx, 48, 48, 56, PAL.metalDark, PAL.glass, { cols: 2, rows: 2 });
    }
    // Sign "KANTOR" centered at x = 1744
    L.drawSign(buf, 1744, 134, 92, 20, "KANTOR", PAL.metalDark, PAL.metalLight, PAL.whiteSoft[3], 2);
    awning(1684, 1804, 160, 170, PAL.metalDark);
    // Double glass door centered at x = 1744 (100x108 -> 1694..1794, y=177..285)
    L.drawDoor(buf, 1694, groundY - 108, 100, 108, PAL.metalDark, PAL.glass, { doubleGlass: true });
    L.drawWindow(buf, 1660, 184, 24, 58, PAL.metalDark, PAL.glass, { cols: 1, rows: 2 });
    L.drawWindow(buf, 1804, 184, 34, 58, PAL.metalDark, PAL.glass, { cols: 1, rows: 2 });
    L.drawPottedPlant(buf, 1672, groundY, 18, 16, 18, 72);
    L.drawPottedPlant(buf, 1824, groundY, 18, 16, 18, 75);
  }

  // 11. PARK ENTRANCE (x: 1852..1920)
  {
    const px0 = 1852;
    for (let y = 218; y < groundY; y++) {
      for (let x = px0; x < W; x++) {
        const hy = 228 + Math.sin(x * 0.03) * 7;
        if (y >= hy) {
          buf.pset(x, y, y < 248 ? PAL.hillMid : PAL.grass[1]);
        }
      }
    }
    L.drawTree(buf, 1906, groundY - 8, { type: "conifer", h: 138, rx: 32, seed: 505 });
    L.drawBush(buf, 1894, groundY, 22, 15, PAL.bushLeaf, 66);
    P.grass(buf, { x0: 1866, x1: W - 1, count: 60, ground: () => groundY, hmin: 3, hmax: 7, cols: PAL.grass, seed: 12 });
    box(buf, 1854, groundY - 72, 1868, groundY, PAL.paving, { base: 2, shade: 0, lit: 3 });
    box(buf, 1852, groundY - 77, 1870, groundY - 71, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
  }

  // 12. Sidewalk, curb/gutter, asphalt road, and below-road soil fill
  L.drawPaving(buf, 0, groundY, W, curbY, PAL.paving, { slabW: 32, seed: 31 });
  hline(buf, 0, W, curbY, PAL.outline);
  hline(buf, 0, W, curbY + 1, PAL.paving[0]);
  hline(buf, 0, W, curbY + 2, PAL.inkDark);
  L.drawAsphalt(buf, 0, roadTop, W, roadBot, PAL.asphalt, { dashes: true });
  hline(buf, 0, W, roadBot, PAL.inkDark);
  L.drawWoodPlanks(buf, 0, roadBot + 1, W, H, PAL.woodDark, { plankH: 10, seed: 9, relief: 0.9 });

  // 13. Street lamps (lowered h=194) & utility poles (lowered crossarm y=84) + cables
  const poleXs = [194, 598, 1154, 1644];
  const lampXs = [318, 978, 1344, 1844];
  for (const lx of lampXs) {
    L.drawLampPost(buf, lx, groundY + 3, 194);
  }
  for (const px of poleXs) {
    L.drawUtilityPole(buf, px, groundY + 3, 84);
  }
  const wirePoints = [0, ...poleXs, W - 1];
  for (let i = 0; i < wirePoints.length - 1; i++) {
    const xA = wirePoints[i];
    const xB = wirePoints[i + 1];
    L.drawCable(buf, xA, 84, xB, 84, 14, PAL.inkDark);
    L.drawCable(buf, xA, 90, xB, 90, 18, PAL.metalDark[0]);
  }

  L.fillOpaqueBg(buf, PAL.sky[0]);
  return buf;
}

module.exports = { generate };
