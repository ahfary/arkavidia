"use strict";

const path = require("path");
const P = require(path.resolve(__dirname, "../../.agents/skills/codixel/core/pixel.js"));

// Convert #rrggbb to [r, g, b]
function hex(s) {
  const h = s.startsWith("#") ? s.slice(1) : s;
  return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
}

// Convert [r, g, b] to uint32 packed color
function col(c) {
  return P.col(typeof c === "string" ? hex(c) : c);
}

// Hue-shifted palette from hex samples [darkest ... lightest]
function rampFrom(hexList, n = 5, opt = {}) {
  const cols = hexList.map(hex);
  const raw = P.hueRampFrom(cols, n, { shift: 26, satDrop: 0.25, ...opt });
  return raw.map(P.unpack);
}

// Shared palettes matching the original game + street tree
const PAL = {
  outline: hex("#18141c"),
  inkDark: hex("#141013"),
  voidBg: hex("#18141c"),

  // Sky: horizon (index 0) -> zenith (last) for P.sky
  sky: [hex("#c9e1f4"), hex("#b6d3ec"), hex("#a4c5e3"), hex("#95b8dc")],
  skyHaze: hex("#c5dcf0"),
  clouds: [hex("#b6cade"), hex("#d8e4f0"), hex("#eef5fb"), hex("#ffffff")],

  // Foliage & bark (darkest -> lightest, matching original bg_street_wide tree)
  treeLeaf: ["#16300c", "#27480d", "#325c0f", "#42750f", "#629313", "#86b112"].map(hex),
  bushLeaf: ["#18330d", "#294e10", "#3a6912", "#518516", "#74a51b"].map(hex),
  coniferLeaf: ["#0e2a1b", "#18412b", "#22583a", "#2f724c", "#428f5e"].map(hex),
  treeBark: ["#281c0d", "#422b19", "#5a3d23", "#7b5536", "#9e6b41"].map(hex),

  // Grass (darkest -> lightest)
  grass: ["#3d6341", "#527d53", "#69966f", "#7fa886", "#96bd9b"].map(hex),
  hillFar: hex("#9ab5b0"),
  hillMid: hex("#7c9e87"),

  // Masonry, plaster, concrete, asphalt (darkest -> lightest)
  plasterCream: rampFrom(["#786c5c", "#9e907e", "#c9beaa", "#dfd7c7"], 5, { shift: 22 }),
  plasterSage: rampFrom(["#4d6454", "#6e8774", "#8ea793", "#afc4b2"], 5, { shift: 24 }),
  plasterSlate: rampFrom(["#566070", "#7c8596", "#a2acbd", "#c4ccd9"], 5, { shift: 20 }),
  plasterOchre: rampFrom(["#7d5b34", "#a87e4d", "#d4a66a", "#ebca93"], 5, { shift: 24 }),
  plasterKosWall: rampFrom(["#6d7b8c", "#8ea0b3", "#a5b2c2", "#c3cedb"], 5, { shift: 18 }),
  plasterBossWall: rampFrom(["#5f5649", "#837868", "#999080", "#b8af9e"], 5, { shift: 20 }),
  plasterWsWall: rampFrom(["#6d778a", "#929db2", "#adb6c4", "#cad2df"], 5, { shift: 16 }),

  roofTerra: rampFrom(["#5c2820", "#8c3d30", "#b85544", "#d47560"], 5, { shift: 26 }),
  roofSlate: rampFrom(["#3a4352", "#566175", "#7a869c", "#9ca7bc"], 5, { shift: 18 }),
  roofBlue: rampFrom(["#2d4a66", "#466e94", "#6893bd", "#8fb8de"], 5, { shift: 18 }),

  woodWarm: ["#3a2214", "#5c3a21", "#7e5130", "#a26b40", "#bf8450"].map(hex),
  woodDark: ["#29170d", "#452917", "#684428", "#7e5536", "#966844"].map(hex),
  woodLight: ["#573a27", "#7d5537", "#a26b40", "#c48a58", "#dcaa78"].map(hex),

  paving: ["#555d6e", "#7c8596", "#aab4c4", "#c4ccd9", "#d8dfe9"].map(hex),
  asphalt: ["#272c36", "#3a404d", "#434854", "#4a505e", "#5a6170"].map(hex),
  wsFloor: ["#424a59", "#5b6270", "#737b8a", "#8891a3", "#9ea9bd"].map(hex),
  roadLine: hex("#cfd5de"),

  glass: ["#52799e", "#6d9ac2", "#95b8dc", "#c5dcf0", "#e6f2fc"].map(hex),
  metalDark: ["#20252e", "#383f4d", "#555d6e", "#768094", "#98a3b8"].map(hex),
  metalLight: ["#5c6473", "#7d8696", "#aab4c4", "#cfd6e3", "#eaeff5"].map(hex),
  gold: ["#6e4c12", "#a8781d", "#d4a42c", "#f5ce54"].map(hex),
  fabricGreen: ["#234029", "#376340", "#4d8559", "#6ba676"].map(hex),
  fabricRed: ["#591b1b", "#8a2929", "#b83d38", "#db6056"].map(hex),
  whiteSoft: ["#9fa8b5", "#c4ccd9", "#e3e8f0", "#f7f9fc"].map(hex),
};

// Blend rgb c into buf at (x, y) with alpha 0..1
function blendPx(buf, x, y, c, a) {
  x = Math.round(x) - buf.ox;
  y = Math.round(y) - buf.oy;
  if (x < 0 || y < 0 || x >= buf.w || y >= buf.h || a <= 0) return;
  const i = y * buf.w + x;
  const dst = buf.px[i];
  const rgb = typeof c === "number" ? P.unpack(c) : c;
  if (!(dst >>> 24) || a >= 0.999) {
    buf.px[i] = P.col(rgb);
    return;
  }
  const d = P.unpack(dst);
  buf.px[i] = P.rgb(
    d[0] + (rgb[0] - d[0]) * a,
    d[1] + (rgb[1] - d[1]) * a,
    d[2] + (rgb[2] - d[2]) * a
  );
}

// Fill transparent pixels with opaque color
function fillOpaqueBg(buf, bgCol) {
  const c = col(bgCol);
  for (let i = 0; i < buf.px.length; i++) {
    if ((buf.px[i] >>> 24) < 255) {
      buf.px[i] = c;
    } else {
      buf.px[i] = (buf.px[i] | 0xff000000) >>> 0;
    }
  }
}

// Draw 1px horizontal/vertical dark-outlined beveled rectangle
function box(buf, x0, y0, x1, y1, ramp, opt = {}) {
  x0 = Math.round(x0);
  y0 = Math.round(y0);
  x1 = Math.round(x1);
  y1 = Math.round(y1);
  if (x1 <= x0 || y1 <= y0) return;
  const rArr = typeof ramp[0] === "number" ? [ramp, ramp, ramp] : ramp;
  const out = opt.outline ?? PAL.outline;
  const baseIdx = Math.min(rArr.length - 1, opt.base ?? Math.max(0, rArr.length - 2));
  const shadeIdx = Math.max(0, Math.min(rArr.length - 1, opt.shade ?? Math.max(0, baseIdx - 1)));
  const litIdx = Math.min(rArr.length - 1, opt.lit ?? baseIdx + 1);
  buf.rect(x0, y0, x1, y1, rArr[baseIdx]);
  if (opt.bevel !== false && x1 - x0 > 3 && y1 - y0 > 3) {
    // Top and left highlight from top-left light
    buf.rect(x0 + 1, y0 + 1, x1 - 1, y0 + 2, rArr[litIdx]);
    buf.rect(x0 + 1, y0 + 1, x0 + 2, y1 - 1, rArr[litIdx]);
    // Bottom and right inner shade
    buf.rect(x0 + 1, y1 - 2, x1 - 1, y1 - 1, rArr[shadeIdx]);
    buf.rect(x1 - 2, y0 + 1, x1 - 1, y1 - 1, rArr[shadeIdx]);
  }
  if (out !== false) {
    buf.rect(x0, y0, x1, y0 + 1, out);
    buf.rect(x0, y1 - 1, x1, y1, out);
    buf.rect(x0, y0, x0 + 1, y1, out);
    buf.rect(x1 - 1, y0, x1, y1, out);
  }
}

// Horizontal line helper (1px)
function hline(buf, x0, x1, y, c) {
  buf.rect(x0, y, x1, y + 1, col(c));
}

// Vertical line helper (1px)
function vline(buf, x, y0, y1, c) {
  buf.rect(x, y0, x + 1, y1, col(c));
}

// Soft drop/cast shadow rectangle (darkens underlying colors cleanly)
function shadowBand(buf, x0, y0, x1, y1, alpha = 0.25) {
  const a0 = Math.max(0, Math.round(x0));
  const a1 = Math.min(buf.w, Math.round(x1));
  const b0 = Math.max(0, Math.round(y0));
  const b1 = Math.min(buf.h, Math.round(y1));
  for (let y = b0; y < b1; y++) {
    for (let x = a0; x < a1; x++) {
      const p = buf.px[y * buf.w + x];
      if (!(p >>> 24)) continue;
      const [r, g, b] = P.unpack(p);
      buf.px[y * buf.w + x] = P.rgb(
        Math.round(r * (1 - alpha)),
        Math.round(g * (1 - alpha) * 0.98),
        Math.round(b * (1 - alpha * 0.85))
      );
    }
  }
}

// Draw distant hazy city skyline silhouette behind street or office windows
function drawCitySkyline(buf, x0, x1, horizonY, topY, opt = {}) {
  const r = P.rng(opt.seed ?? 42);
  const colFar = opt.colFar ?? hex("#a8bfd4");
  const colNear = opt.colNear ?? hex("#8ea8c2");
  const winCol = opt.winCol ?? hex("#bfd6ea");
  let x = x0;
  while (x < x1) {
    const bw = Math.round(18 + r() * 28);
    const bh = Math.round(28 + r() * (horizonY - topY - 12));
    const near = r() > 0.5;
    const bx1 = Math.min(x1, x + bw);
    const by0 = horizonY - bh;
    buf.rect(x, by0, bx1, horizonY, near ? colNear : colFar);
    // Subtle rooftop mechanical unit
    if (bw > 24 && r() > 0.45) {
      buf.rect(x + 4, by0 - 4, x + 12, by0, near ? colNear : colFar);
    }
    // Faint hazy windows on nearer distant towers
    if (near && opt.windows !== false && bh > 36) {
      for (let wy = by0 + 6; wy < horizonY - 8; wy += 9) {
        for (let wx = x + 4; wx < bx1 - 5; wx += 7) {
          if (P.hash(wx, wy, 17) > 0.38) {
            buf.rect(wx, wy, wx + 3, wy + 5, winCol);
          }
        }
      }
    }
    x += Math.round(bw * (0.72 + r() * 0.32));
  }
}

// Draw procedural wood plank area using P.surface height field
function drawWoodPlanks(buf, x0, y0, x1, y1, cols, opt = {}) {
  const ph = opt.plankH ?? 6;
  const seed = opt.seed ?? 11;
  const vert = !!opt.vertical;
  const noJoints = !!opt.noJoints;
  P.surface(buf, {
    x0,
    y0,
    x1,
    y1,
    cols,
    relief: opt.relief ?? 2.2,
    ambient: opt.ambient ?? 0.36,
    gain: opt.gain ?? 1.02,
    dither: 0.14,
    shade: opt.shade,
    height: (x, y) => {
      const a = vert ? x : y;
      const b = vert ? y : x;
      const row = Math.floor(a / ph);
      const localA = ((a % ph) + ph) % ph;
      const groove = localA < 0.9 ? -0.30 : localA < 1.6 ? 0.07 : 0.11;
      const jointOffset = ((row * 37 + 13) % 48);
      const joint = (!noJoints && (((b + jointOffset) % 48 + 48) % 48) < 1.1) ? -0.24 : 0;
      const tone = (P.hash(row, noJoints ? 0 : Math.floor((b + jointOffset) / 48), seed) - 0.5) * 0.14;
      const grain = (P.fbm(b * 0.04, a * 0.35, 2, seed + row) - 0.5) * 0.12;
      return groove + joint + tone + grain;
    },
  });
}

// Draw plaster wall with very gentle FBM plaster variation (clean bands, no grain noise)
function drawPlasterWall(buf, x0, y0, x1, y1, cols, opt = {}) {
  const seed = opt.seed ?? 7;
  P.surface(buf, {
    x0,
    y0,
    x1,
    y1,
    cols,
    relief: opt.relief ?? 0.65,
    ambient: opt.ambient ?? 0.45,
    gain: opt.gain ?? 1.05,
    dither: 0.18,
    shade: opt.shade,
    height: (x, y) => P.fbm(x * 0.025, y * 0.025, 2, seed) * 0.25,
  });
}

// Draw concrete sidewalk paving with slab joints and curb bevel
function drawPaving(buf, x0, y0, x1, y1, cols, opt = {}) {
  const slabW = opt.slabW ?? 28;
  const seed = opt.seed ?? 31;
  const span = Math.max(1, y1 - y0);
  P.surface(buf, {
    x0,
    y0,
    x1,
    y1,
    cols,
    relief: 2.0,
    ambient: 0.42,
    gain: 1.06,
    dither: 0.12,
    shade: (x, y) => {
      const t = (y - y0) / span;
      if (t < 0.12) return 0.84; // wall base shadow
      if (t > 0.86) return 0.90; // curb edge bevel down
      return 1.0;
    },
    height: (x, y) => {
      const t = (y - y0) / span;
      const skew = Math.round(t * 10);
      const sx = Math.floor((x + skew) / slabW);
      const lx = ((x + skew) % slabW + slabW) % slabW;
      const crack = lx < 1.1 ? -0.25 : 0;
      const midRow = Math.abs(t - 0.52) < 0.05 ? -0.18 : 0;
      const stone = (P.fbm(x * 0.06, y * 0.08, 2, seed) - 0.5) * 0.12 + (P.hash(sx, 1, seed) - 0.5) * 0.06;
      return crack + midRow + stone;
    },
  });
  // Curb edge line at bottom
  hline(buf, x0, x1, y0, cols[1]);
  hline(buf, x0, x1, y1 - 1, cols[0]);
}

// Draw asphalt road with subtle aggregate height field and dashed center line
function drawAsphalt(buf, x0, y0, x1, y1, cols, opt = {}) {
  const seed = opt.seed ?? 55;
  P.surface(buf, {
    x0,
    y0,
    x1,
    y1,
    cols,
    relief: 1.0,
    ambient: 0.44,
    gain: 1.0,
    dither: 0.18,
    shade: (x, y) => (y - y0 < 3 ? 0.72 : 1.0), // curb shadow / selokan
    height: (x, y) => (P.fbm(x * 0.08, y * 0.14, 2, seed) - 0.5) * 0.25,
  });
  if (opt.dashes !== false) {
    const midY = Math.round((y0 + y1) / 2);
    for (let x = x0 + 8; x < x1 - 12; x += 36) {
      buf.rect(x, midY - 1, Math.min(x1, x + 18), midY + 1, opt.lineCol ?? PAL.roadLine);
    }
  }
}

// Draw terracotta or slate roof with tile courses and dark trim
function drawRoof(buf, x0, y0, x1, y1, cols, opt = {}) {
  const seed = opt.seed ?? 19;
  const tileW = opt.tileW ?? 8;
  const tileH = opt.tileH ?? 6;
  P.surface(buf, {
    x0,
    y0,
    x1,
    y1,
    cols,
    relief: 2.3,
    ambient: 0.34,
    gain: 1.06,
    dither: 0.14,
    height: (x, y) => {
      const ly = y - y0;
      const row = Math.floor(ly / tileH);
      const ry = ly - row * tileH;
      const shift = (row % 2) * Math.floor(tileW / 2);
      const lx = ((x + shift) % tileW + tileW) % tileW;
      const arch = Math.sin((lx / tileW) * Math.PI) * 0.18;
      const step = ry > tileH - 1.5 ? -0.28 : 0.1 * (1 - ry / tileH);
      const varTile = (P.hash(Math.floor((x + shift) / tileW), row, seed) - 0.5) * 0.1;
      return arch + step + varTile;
    },
  });
  // Dark outline top/sides + overhang trim
  hline(buf, x0, x1, y0, PAL.outline);
  hline(buf, x0, x1, y0 + 1, cols[cols.length - 1]);
  hline(buf, x0, x1, y1 - 2, cols[0]);
  hline(buf, x0, x1, y1 - 1, PAL.outline);
  vline(buf, x0, y0, y1, PAL.outline);
  vline(buf, x1 - 1, y0, y1, PAL.outline);
  // Under-eave cast shadow on wall below
  shadowBand(buf, x0 + 2, y1, x1 - 2, y1 + 4, 0.28);
}

// Draw architectural window with sill, frame bevel, reflection bands, and shadow
function drawWindow(buf, x, y, w, h, frameCols, glassCols = PAL.glass, opt = {}) {
  const x1 = x + w;
  const y1 = y + h;
  const fw = opt.frameW ?? 3;
  box(buf, x, y, x1, y1, frameCols, { base: 2, shade: 0, lit: frameCols.length - 1 });
  const gx0 = x + fw;
  const gy0 = y + fw;
  const gx1 = x1 - fw;
  const gy1 = y1 - fw;
  // Interior glass gradient + diagonal light reflections
  for (let py = gy0; py < gy1; py++) {
    for (let px = gx0; px < gx1; px++) {
      const d = (px - gx0) + (py - gy0);
      const u = (py - gy0) / Math.max(1, gy1 - gy0);
      let idx = u < 0.35 ? 2 : u < 0.72 ? 1 : 0;
      if (d % 26 >= 6 && d % 26 <= 10) idx = Math.min(glassCols.length - 1, idx + 2);
      else if (d % 26 === 13) idx = Math.min(glassCols.length - 1, idx + 1);
      buf.pset(px, py, glassCols[idx]);
    }
  }
  // Inner glass outline against frame
  hline(buf, gx0, gx1, gy0, PAL.outline);
  vline(buf, gx0, gy0, gy1, PAL.outline);
  // Mullions (vertical/horizontal)
  const colsM = opt.cols ?? 1;
  const rowsM = opt.rows ?? 1;
  for (let i = 1; i < colsM; i++) {
    const mx = Math.round(gx0 + ((gx1 - gx0) * i) / colsM);
    box(buf, mx - 1, gy0, mx + 2, gy1, frameCols, { outline: PAL.outline, bevel: false, base: 1 });
  }
  for (let j = 1; j < rowsM; j++) {
    const my = Math.round(gy0 + ((gy1 - gy0) * j) / rowsM);
    box(buf, gx0, my - 1, gx1, my + 2, frameCols, { outline: PAL.outline, bevel: false, base: 1 });
  }
  // Window sill protruding at bottom
  if (opt.sill !== false) {
    box(buf, x - 2, y1 - 2, x1 + 2, y1 + 4, frameCols, { base: 3, shade: 1, lit: frameCols.length - 1 });
    shadowBand(buf, x - 1, y1 + 4, x1 + 1, y1 + 7, 0.24);
  }
}

// Draw proportioned door with panels or glass leaves, frame, handle, threshold step
function drawDoor(buf, x, y, w, h, frameCols, panelCols, opt = {}) {
  const x1 = x + w;
  const y1 = y + h;
  const fw = opt.frameW ?? 4;
  // Outer door frame
  box(buf, x, y, x1, y1, frameCols, { base: 2, shade: 0, lit: frameCols.length - 1 });
  const dx0 = x + fw;
  const dy0 = y + fw;
  const dx1 = x1 - fw;
  const dy1 = y1;
  if (opt.doubleGlass) {
    const mid = Math.round((dx0 + dx1) / 2);
    for (const [lx0, lx1] of [[dx0, mid], [mid, dx1]]) {
      box(buf, lx0, dy0, lx1, dy1, frameCols, { base: 2, shade: 1, lit: 3 });
      drawWindow(buf, lx0 + 3, dy0 + 4, (lx1 - lx0) - 6, h - 18, frameCols, PAL.glass, { sill: false, frameW: 2 });
    }
    // Pull handles
    box(buf, mid - 5, y + Math.round(h * 0.45), mid - 2, y + Math.round(h * 0.62), PAL.metalLight, { bevel: false });
    box(buf, mid + 2, y + Math.round(h * 0.45), mid + 5, y + Math.round(h * 0.62), PAL.metalLight, { bevel: false });
  } else {
    drawWoodPlanks(buf, dx0, dy0, dx1, dy1, panelCols, { plankH: 7, vertical: true, seed: 41 });
    hline(buf, dx0, dx1, dy0, PAL.outline);
    vline(buf, dx0, dy0, dy1, PAL.outline);
    vline(buf, dx1 - 1, dy0, dy1, PAL.outline);
    const pw = dx1 - dx0 - 10;
    if (pw >= 16 && h >= 70) {
      const topH = Math.round((dy1 - dy0) * 0.36);
      const botH = Math.round((dy1 - dy0) * 0.36);
      box(buf, dx0 + 5, dy0 + 7, dx1 - 5, dy0 + 7 + topH, panelCols, { base: 2, shade: 1, lit: 4, outline: panelCols[0] });
      box(buf, dx0 + 5, dy1 - 7 - botH, dx1 - 5, dy1 - 7, panelCols, { base: 2, shade: 1, lit: 4, outline: panelCols[0] });
    }
    // Knob (left or right side)
    const kx = opt.knobLeft ? dx0 + 5 : dx1 - 8;
    const ky = y + Math.round(h * 0.53);
    box(buf, kx, ky, kx + 4, ky + 4, opt.knobCols ?? PAL.gold, { bevel: false, base: 3 });
  }
  // Threshold sill
  if (opt.threshold !== false) {
    box(buf, x - 2, y1 - 3, x1 + 2, y1 + 1, PAL.paving, { base: 2, shade: 0, lit: 3 });
  }
}

// Draw signboard with pixel uppercase text
function drawSign(buf, cx, y, w, h, label, bgCols, borderCols, textCol, textScale = 2) {
  const x0 = Math.round(cx - w / 2);
  box(buf, x0, y, x0 + w, y + h, borderCols, { base: 1, shade: 0, lit: borderCols.length - 1 });
  buf.rect(x0 + 2, y + 2, x0 + w - 2, y + h - 2, bgCols[bgCols.length - 2] ?? bgCols[0]);
  hline(buf, x0 + 2, x0 + w - 2, y + 2, bgCols[bgCols.length - 1]);
  const tw = P.textWidth(label, textScale);
  const tx = Math.round(cx - tw / 2);
  const ty = Math.round(y + (h - 5 * textScale) / 2);
  P.text(buf, tx + 1, ty + 1, label, PAL.outline, textScale);
  P.text(buf, tx, ty, label, textCol, textScale);
  shadowBand(buf, x0 + 1, y + h, x0 + w - 1, y + h + 3, 0.25);
}

// Render tree onto transparent offscreen buffer, lightly outline canopy/trunk edge, and composite at (x, baseY)
function drawTree(buf, x, baseY, opt = {}) {
  const tw = opt.bufW ?? 140;
  const th = opt.bufH ?? 240;
  const ox = Math.round(tw / 2);
  const oy = th - 12;
  const tmp = new P.Buf(tw, th);
  const type = opt.type ?? "branch";
  if (type === "conifer") {
    P.conifer(tmp, {
      x: ox,
      base: oy,
      h: opt.h ?? 155,
      rx: opt.rx ?? 38,
      width: opt.width ?? 3.8,
      bare: opt.bare ?? 15,
      cell: opt.cell ?? 2.0,
      edge: 0.72,
      cols: opt.cols ?? PAL.coniferLeaf,
      bark: opt.bark ?? PAL.treeBark,
      seed: opt.seed ?? 11,
      haze: opt.haze ?? 0,
      hazeCol: opt.hazeCol ?? PAL.skyHaze,
      gain: 1.08,
    });
  } else {
    P.branchTree(tmp, {
      x: ox,
      base: oy,
      trunk: opt.trunk ?? 36,
      width: opt.width ?? 7.8,
      depth: opt.depth ?? 4,
      spread: opt.spread ?? 0.52,
      decay: opt.decay ?? 0.74,
      up: opt.up ?? 0.28,
      midLeaves: opt.midLeaves ?? 2,
      three: 0.52,
      clumpR: opt.clumpR ?? [12, 19],
      tipClumps: opt.tipClumps ?? 5,
      cell: opt.cell ?? 2.4,
      edge: 0.74,
      cols: opt.cols ?? PAL.treeLeaf,
      bark: opt.bark ?? PAL.treeBark,
      seed: opt.seed ?? 7,
      haze: opt.haze ?? 0,
      hazeCol: opt.hazeCol ?? PAL.skyHaze,
      gain: 1.08,
    });
    // Subtle root flare at base matching original reference tree
    const barkCols = (opt.bark ?? PAL.treeBark).map((c) => P.col(opt.haze ? P.mix(c, opt.hazeCol ?? PAL.skyHaze, opt.haze) : c));
    for (let dy = -6; dy <= 0; dy++) {
      const flare = Math.round((dy + 6) * 0.9);
      tmp.pset(ox - Math.round((opt.width ?? 7.8) * 0.7) - flare, oy + dy, barkCols[1]);
      tmp.pset(ox + Math.round((opt.width ?? 7.8) * 0.7) + flare, oy + dy, barkCols[0]);
    }
  }
  // Subtle dark outer outline matching original tree style (unless distant hazy)
  let out = tmp;
  if (!opt.haze || opt.haze < 0.15) {
    out = P.outline(tmp, opt.outlineCol ?? hex("#1b2112"));
    // Draw contact shadow under roots
    shadowBand(buf, x - 14, baseY - 2, x + 15, baseY + 3, 0.28);
    buf.sprite(out, Math.round(x - ox - 1), Math.round(baseY - oy - 1));
  } else {
    buf.sprite(out, Math.round(x - ox), Math.round(baseY - oy));
  }
}

// Draw foliage shrub / bush cluster
function drawBush(buf, cx, baseY, rx, ry, cols = PAL.bushLeaf, seed = 21) {
  const tmp = new P.Buf(rx * 2 + 16, ry * 2 + 16);
  const r = P.rng(seed);
  const bx = rx + 8;
  const by = ry + 8;
  const cl = [];
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 1.2 - Math.PI * 0.1;
    const rad = 0.45 + r() * 0.45;
    cl.push({
      x: bx + Math.cos(a) * rx * 0.65 * (i % 2 === 0 ? 1 : -0.7),
      y: by - Math.abs(Math.sin(a)) * ry * 0.55 - 2,
      r: Math.max(5, Math.min(rx, ry) * rad),
      z: 3 + r() * 6,
    });
  }
  cl.push({ x: bx, y: by - ry * 0.35, r: Math.max(6, ry * 0.65), z: 8 });
  P.foliage(tmp, cl, { cols, cell: 2.2, edge: 0.7, seed, gain: 1.06 });
  // Flatten bottom to baseY line
  for (let py = by + 2; py < tmp.h; py++) {
    for (let px = 0; px < tmp.w; px++) tmp.px[py * tmp.w + px] = 0;
  }
  const out = P.outline(tmp, hex("#16280d"));
  shadowBand(buf, cx - rx, baseY - 1, cx + rx, baseY + 3, 0.25);
  buf.sprite(out, Math.round(cx - bx - 1), Math.round(baseY - by - 2));
}

// Draw potted plant (ceramic/terracotta pot + leafy foliage crown)
function drawPottedPlant(buf, cx, baseY, potW, potH, crownH, seed = 31) {
  const tmp = new P.Buf(Math.max(potW + 24, 52), potH + crownH + 16);
  const ox = Math.round(tmp.w / 2);
  const oy = tmp.h - 4;
  // Soil and foliage clusters first
  const r = P.rng(seed);
  const cl = [];
  const topPot = oy - potH;
  for (let i = 0; i < 7; i++) {
    const t = i / 6;
    cl.push({
      x: ox + (t - 0.5) * potW * 1.15 + (r() - 0.5) * 4,
      y: topPot - crownH * (0.28 + Math.sin(t * Math.PI) * 0.52),
      r: 4.5 + r() * 3.5,
      z: 3 + r() * 5,
    });
  }
  P.foliage(tmp, cl, { cols: PAL.bushLeaf, cell: 1.9, edge: 0.68, seed, gain: 1.08 });
  // Pot body (tapered trapezoid) + rim
  const hwTop = Math.round(potW / 2);
  const hwBot = Math.max(4, Math.round(potW * 0.34));
  const terra = [hex("#5c2818"), hex("#8c4428"), hex("#b5603c"), hex("#d47e56")];
  tmp.poly([
    [ox - hwTop + 1, topPot + 3],
    [ox + hwTop - 1, topPot + 3],
    [ox + hwBot, oy],
    [ox - hwBot, oy],
  ], terra[1]);
  tmp.poly([
    [ox - hwTop + 2, topPot + 3],
    [ox + 2, topPot + 3],
    [ox + 1, oy],
    [ox - hwBot + 1, oy],
  ], terra[2]);
  // Rim
  box(tmp, ox - hwTop - 1, topPot, ox + hwTop + 1, topPot + 5, terra, { base: 2, shade: 0, lit: 3, outline: false });
  const out = P.outline(tmp, PAL.outline);
  shadowBand(buf, cx - hwBot - 2, baseY - 1, cx + hwBot + 3, baseY + 2, 0.25);
  buf.sprite(out, Math.round(cx - ox - 1), Math.round(baseY - oy - 1));
}

// Draw wooden bench (exact proportions: seat height ~26, back ~48, length ~92)
function drawBench(buf, cx, baseY, len = 94, woodCols = PAL.woodWarm, metalCols = PAL.metalDark) {
  const x0 = Math.round(cx - len / 2);
  const x1 = x0 + len;
  const seatTop = baseY - 26;
  const backTop = baseY - 46;
  shadowBand(buf, x0 + 2, baseY - 2, x1 - 2, baseY + 4, 0.26);
  // Metal leg frames (left & right recessed)
  const legL = x0 + 9;
  const legR = x1 - 14;
  box(buf, legL, seatTop - 2, legL + 5, baseY, metalCols, { base: 2, shade: 0, lit: 3 });
  box(buf, legR, seatTop - 2, legR + 5, baseY, metalCols, { base: 2, shade: 0, lit: 3 });
  // Backrest posts (slight 3/4 depth offset +3 right)
  box(buf, legL + 2, backTop + 1, legL + 5, seatTop, metalCols, { base: 1, shade: 0, lit: 2 });
  box(buf, legR + 2, backTop + 1, legR + 5, seatTop, metalCols, { base: 1, shade: 0, lit: 2 });
  // Back slats (3 horizontal slats, offset +2 right for subtle 3D depth behind seat)
  for (let i = 0; i < 3; i++) {
    const sy = backTop + i * 6;
    box(buf, x0 + 2, sy, x1 + 2, sy + 5, woodCols, { base: 3, shade: 1, lit: 4 });
  }
  // 3/4 Oblique Seat surface + front rim
  box(buf, x0 - 1, seatTop - 2, x1 + 1, seatTop + 5, woodCols, { base: 3, shade: 1, lit: 4 });
  hline(buf, x0, x1, seatTop + 1, woodCols[4]);
  hline(buf, x0, x1, seatTop + 2, woodCols[1]);
}

// Draw 3/4 oblique (2.5D) desk with clear top surface, shaded right side face, and optional front/open knees
function drawObliqueDesk(buf, opt) {
  const x0 = Math.round(opt.x0);
  const x1 = Math.round(opt.x1);
  const topY = Math.round(opt.topY);
  const botY = Math.round(opt.botY);
  const dx = Math.round(opt.depthX ?? 12);
  const dy = Math.round(opt.depthY ?? -12);
  const topCols = opt.topCols ?? PAL.woodLight;
  const bodyCols = opt.bodyCols ?? PAL.woodWarm;
  const sideCols = opt.sideCols ?? PAL.woodDark;
  const drawerCols = opt.drawerCols ?? bodyCols;
  const drawers = opt.drawers ?? "front"; // "front" | "none"
  const sideOpen = !!opt.sideOpen;

  // Ground contact shadow
  shadowBand(buf, x0 + 2, botY - 1, x1 + dx + 2, botY + 3, 0.28);

  // Back-left & back-right rear legs inside kneehole if open
  if (sideOpen) {
    box(buf, x0 + dx + 2, topY + dy + 4, x0 + dx + 7, botY + dy, sideCols, { base: 0, bevel: false });
    box(buf, x1 + dx - 7, topY + dy + 4, x1 + dx - 2, botY + dy, sideCols, { base: 0, bevel: false });
  }

  // Right 3D receding side panel
  buf.poly(
    [
      [x1 - 1, topY + 4],
      [x1 + dx, topY + dy + 4],
      [x1 + dx, botY + dy],
      [x1 - 1, botY],
    ],
    sideCols[1]
  );
  // Subtle right panel inner frame & outline
  buf.line(x1 - 1, botY, x1 + dx, botY + dy, PAL.outline, 1);
  buf.line(x1 + dx, topY + dy + 4, x1 + dx, botY + dy, PAL.outline, 1);
  buf.line(x1 - 1, topY + 4, x1 + dx, topY + dy + 4, PAL.outline, 1);

  // Front carcass (x0..x1, topY+4..botY)
  if (sideOpen) {
    // Boss executive desk facing both left & right: open kneehole sides + clean solid front modesty apron
    box(buf, x0 + 2, topY + 4, x0 + 7, botY, bodyCols, { base: 2, shade: 0, lit: 3 });
    box(buf, x1 - 7, topY + 4, x1 - 2, botY, bodyCols, { base: 2, shade: 0, lit: 3 });
    buf.rect(x0 + 7, topY + 4, x0 + 18, botY - 4, sideCols[0]);
    buf.rect(x1 - 18, topY + 4, x1 - 7, botY - 4, sideCols[0]);
    box(buf, x0 + 18, topY + 4, x1 - 18, botY - 1, bodyCols, { base: 2, shade: 0, lit: 3 });
    box(buf, x0 + 24, topY + 9, x1 - 24, botY - 6, bodyCols, { base: 1, shade: 0, lit: 2, outline: sideCols[0] });
  } else if (drawers === "front") {
    // Workspace / study desk: open left kneehole + right drawer pedestal
    const pedW = Math.min(26, Math.round((x1 - x0) * 0.42));
    const pedX0 = x1 - pedW - 2;
    box(buf, x0 + 2, topY + 4, x0 + 7, botY, sideCols, { base: 1, shade: 0, lit: 2 });
    buf.rect(x0 + 7, topY + 4, pedX0, botY - 8, sideCols[0]);
    box(buf, pedX0, topY + 4, x1 - 2, botY, sideCols, { base: 1, shade: 0, lit: 2 });
    const dh = Math.floor((botY - (topY + 10)) / 2) - 1;
    box(buf, pedX0 + 3, topY + 7, x1 - 5, topY + 7 + dh, drawerCols, { base: 2, shade: 0, lit: 3 });
    box(buf, pedX0 + 3, topY + 9 + dh, x1 - 5, topY + 9 + dh * 2, drawerCols, { base: 2, shade: 0, lit: 3 });
    const midP = Math.round((pedX0 + x1 - 2) / 2);
    box(buf, midP - 3, topY + 7 + Math.floor(dh / 2), midP + 3, topY + 9 + Math.floor(dh / 2), PAL.metalLight, { bevel: false, base: 1 });
    box(buf, midP - 3, topY + 9 + dh + Math.floor(dh / 2), midP + 3, topY + 11 + dh + Math.floor(dh / 2), PAL.metalLight, { bevel: false, base: 1 });
  } else {
    box(buf, x0 + 2, topY + 4, x1 - 2, botY, bodyCols, { base: 2, shade: 0, lit: 3 });
  }

  // 3/4 Oblique Parallelogram Tabletop (drawn cleanly over carcass top)
  buf.poly(
    [
      [x0, topY],
      [x0 + dx, topY + dy],
      [x1 + dx, topY + dy],
      [x1, topY],
    ],
    topCols[3]
  );
  // Subtle top highlight edge on left + back
  buf.line(x0 + 1, topY - 1, x0 + dx + 1, topY + dy + 1, topCols[4] ?? topCols[3], 1);
  hline(buf, x0 + dx + 1, x1 + dx - 1, topY + dy + 1, topCols[4] ?? topCols[3]);
  // Dark outline around top surface
  buf.line(x0, topY, x0 + dx, topY + dy, PAL.outline, 1);
  hline(buf, x0 + dx, x1 + dx + 1, topY + dy, PAL.outline);
  buf.line(x1, topY, x1 + dx, topY + dy, PAL.outline, 1);

  // Front tabletop lip thickness
  box(buf, x0, topY, x1, topY + 5, topCols, { base: 2, shade: 1, lit: 3 });
  // Right receding tabletop thickness rim
  buf.poly(
    [
      [x1 - 1, topY],
      [x1 + dx, topY + dy],
      [x1 + dx, topY + dy + 4],
      [x1 - 1, topY + 4],
    ],
    topCols[1]
  );
  buf.line(x1 - 1, topY, x1 + dx, topY + dy, PAL.outline, 1);
  buf.line(x1 - 1, topY + 4, x1 + dx, topY + dy + 4, PAL.outline, 1);
  vline(buf, x1 + dx, topY + dy, topY + dy + 5, PAL.outline);
}

// Draw simple, clean 3/4 oblique (2.5D) chair aligned for seated sprites (no foreground clutter)
function drawObliqueChair(buf, opt) {
  const x0 = Math.round(opt.x0);
  const x1 = Math.round(opt.x1);
  const seatY = Math.round(opt.seatY ?? 273);
  const botY = Math.round(opt.botY ?? 299);
  const backH = Math.round(opt.backH ?? 42);
  const dx = Math.round(opt.depthX ?? 7);
  const dy = Math.round(opt.depthY ?? -6);
  const face = opt.face ?? "right"; // "right" -> backrest on left, "left" -> backrest on right
  const style = opt.style ?? "office";
  const cols = opt.cols ?? PAL.metalDark;
  const legCols = opt.legCols ?? PAL.woodDark;

  shadowBand(buf, x0 + 2, botY - 1, x1 + dx, botY + 3, 0.24);

  // Base / Legs
  if (style === "wood") {
    // 2 rear oblique legs
    box(buf, x0 + dx, seatY + dy, x0 + dx + 4, botY + dy, legCols, { base: 0, bevel: false });
    box(buf, x1 + dx - 4, seatY + dy, x1 + dx, botY + dy, legCols, { base: 0, bevel: false });
    // 2 front legs
    box(buf, x0 + 2, seatY + 2, x0 + 6, botY, legCols, { base: 1, shade: 0, lit: 2 });
    box(buf, x1 - 6, seatY + 2, x1 - 2, botY, legCols, { base: 1, shade: 0, lit: 2 });
  } else {
    // Clean office swivel stem + 3/4 flat base (kept clear of legs)
    const mid = Math.round((x0 + x1) / 2 + dx * 0.3);
    box(buf, mid - 2, seatY + 1, mid + 3, botY - 4, PAL.metalLight, { base: 2, bevel: false });
    box(buf, mid - 12, botY - 5, mid + 13, botY, cols, { base: 2, shade: 0, lit: 3 });
  }

  // Oblique seat cushion
  buf.poly(
    [
      [x0, seatY - 1],
      [x0 + dx, seatY + dy - 1],
      [x1 + dx, seatY + dy - 1],
      [x1, seatY - 1],
    ],
    cols[3] ?? cols[2]
  );
  buf.line(x0, seatY - 1, x0 + dx, seatY + dy - 1, PAL.outline, 1);
  hline(buf, x0 + dx, x1 + dx + 1, seatY + dy - 1, PAL.outline);
  buf.line(x1, seatY - 1, x1 + dx, seatY + dy - 1, PAL.outline, 1);
  // Front and right cushion edge
  box(buf, x0, seatY - 1, x1, seatY + 4, cols, { base: 2, shade: 0, lit: 3 });
  buf.poly(
    [
      [x1 - 1, seatY - 1],
      [x1 + dx, seatY + dy - 1],
      [x1 + dx, seatY + dy + 3],
      [x1 - 1, seatY + 3],
    ],
    cols[1]
  );
  buf.line(x1 - 1, seatY + 3, x1 + dx, seatY + dy + 3, PAL.outline, 1);
  vline(buf, x1 + dx, seatY + dy - 1, seatY + dy + 4, PAL.outline);

  // Backrest slab (3/4 oblique)
  const bx0 = face === "right" ? x0 : x1 - 6;
  const bx1 = face === "right" ? x0 + 6 : x1;
  const bTop = seatY - backH;
  // Oblique inner/side face of backrest
  if (face === "right") {
    buf.poly(
      [
        [bx1 - 1, bTop],
        [bx1 + dx, bTop + dy],
        [bx1 + dx, seatY + dy - 1],
        [bx1 - 1, seatY - 1],
      ],
      cols[2]
    );
    buf.poly(
      [
        [bx0, bTop],
        [bx0 + dx, bTop + dy],
        [bx1 + dx, bTop + dy],
        [bx1, bTop],
      ],
      cols[3] ?? cols[2]
    );
    buf.line(bx0, bTop, bx0 + dx, bTop + dy, PAL.outline, 1);
    hline(buf, bx0 + dx, bx1 + dx + 1, bTop + dy, PAL.outline);
    vline(buf, bx1 + dx, bTop + dy, seatY + dy, PAL.outline);
    buf.line(bx1 - 1, bTop, bx1 + dx, bTop + dy, PAL.outline, 1);
  } else {
    buf.poly(
      [
        [bx1 - 1, bTop],
        [bx1 + dx, bTop + dy],
        [bx1 + dx, seatY + dy - 1],
        [bx1 - 1, seatY - 1],
      ],
      cols[1]
    );
    buf.poly(
      [
        [bx0, bTop],
        [bx0 + dx, bTop + dy],
        [bx1 + dx, bTop + dy],
        [bx1, bTop],
      ],
      cols[3] ?? cols[2]
    );
    buf.line(bx0, bTop, bx0 + dx, bTop + dy, PAL.outline, 1);
    hline(buf, bx0 + dx, bx1 + dx + 1, bTop + dy, PAL.outline);
    vline(buf, bx1 + dx, bTop + dy, seatY + dy, PAL.outline);
    buf.line(bx1 - 1, bTop, bx1 + dx, bTop + dy, PAL.outline, 1);
  }
  box(buf, bx0, bTop, bx1, seatY + 1, cols, { base: 2, shade: 0, lit: 3 });
}

// Draw tall park/street lamp post (height 230..255)
function drawLampPost(buf, cx, baseY, h = 236, opt = {}) {
  const poleCols = opt.poleCols ?? PAL.metalDark;
  const topY = baseY - h;
  shadowBand(buf, cx - 8, baseY - 1, cx + 9, baseY + 3, 0.25);
  // Base pedestal
  box(buf, cx - 6, baseY - 22, cx + 6, baseY, poleCols, { base: 2, shade: 0, lit: 3 });
  box(buf, cx - 4, baseY - 30, cx + 4, baseY - 21, poleCols, { base: 2, shade: 0, lit: 3 });
  // Column
  box(buf, cx - 2, topY + 18, cx + 3, baseY - 29, poleCols, { base: 2, shade: 0, lit: 3, bevel: false });
  vline(buf, cx - 1, topY + 18, baseY - 30, poleCols[3]);
  // Lantern head
  const lx0 = cx - 9;
  const lx1 = cx + 9;
  box(buf, lx0 + 2, topY + 2, lx1 - 2, topY + 18, [hex("#8c6b1c"), hex("#d4a42c"), hex("#f7dc6f"), hex("#fff5b8")], { base: 2, shade: 0, lit: 3 });
  box(buf, lx0, topY, lx1, topY + 5, poleCols, { base: 2, shade: 0, lit: 3 });
  box(buf, lx0 + 1, topY + 16, lx1 - 1, topY + 20, poleCols, { base: 2, shade: 0, lit: 3 });
}

// Draw electric utility pole running to top of frame + crossarm
function drawUtilityPole(buf, cx, baseY, crossY = 58, poleCols = PAL.metalLight) {
  shadowBand(buf, cx - 5, baseY - 1, cx + 6, baseY + 3, 0.24);
  // Pole shaft all the way from y=0 to baseY
  buf.rect(cx - 3, 0, cx + 4, baseY, PAL.outline);
  buf.rect(cx - 2, 0, cx + 3, baseY - 1, poleCols[1]);
  vline(buf, cx - 1, 0, baseY - 1, poleCols[3]);
  vline(buf, cx, 0, baseY - 1, poleCols[2]);
  // Crossarm & insulators
  box(buf, cx - 15, crossY, cx + 16, crossY + 4, PAL.metalDark, { base: 2, shade: 0, lit: 3 });
  box(buf, cx - 12, crossY - 3, cx - 9, crossY + 1, PAL.whiteSoft, { bevel: false });
  box(buf, cx + 10, crossY - 3, cx + 13, crossY + 1, PAL.whiteSoft, { bevel: false });
}

// Draw sagging utility wire between two points
function drawCable(buf, x0, y0, x1, y1, sag = 14, c = PAL.inkDark) {
  const steps = Math.max(12, Math.abs(x1 - x0));
  let px = x0;
  let py = y0;
  for (let i = 1; i <= steps; i += 2) {
    const t = i / steps;
    const nx = x0 + (x1 - x0) * t;
    const ny = y0 + (y1 - y0) * t + Math.sin(t * Math.PI) * sag;
    buf.line(px, py, nx, ny, c, 1);
    px = nx;
    py = ny;
  }
}

module.exports = {
  P,
  PAL,
  hex,
  col,
  rampFrom,
  blendPx,
  fillOpaqueBg,
  box,
  hline,
  vline,
  shadowBand,
  drawCitySkyline,
  drawWoodPlanks,
  drawPlasterWall,
  drawPaving,
  drawAsphalt,
  drawRoof,
  drawWindow,
  drawDoor,
  drawSign,
  drawTree,
  drawBush,
  drawPottedPlant,
  drawBench,
  drawObliqueDesk,
  drawObliqueChair,
  drawLampPost,
  drawUtilityPole,
  drawCable,
};
