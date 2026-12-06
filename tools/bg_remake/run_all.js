"use strict";

const fs = require("fs");
const path = require("path");
const { P } = require("./lib");

const OUT_DIR = path.resolve(__dirname, "../../assets/backgrounds");
fs.mkdirSync(OUT_DIR, { recursive: true });

const JOBS = [
  ["bg_street_wide.png", require("./gen_street")],
  ["bg_kamar_kos.png", require("./gen_kamar_kos")],
  ["bg_park_bench.png", require("./gen_park")],
  ["bg_office_boss.png", require("./gen_office_boss")],
  ["bg_office_workspace_morning.png", require("./gen_office_workspace")],
];

for (const [filename, mod] of JOBS) {
  const t0 = Date.now();
  const buf = mod.generate();
  const outPath = path.join(OUT_DIR, filename);
  P.save(buf, outPath);
  console.log(`Generated ${filename} (${buf.w}x${buf.h}) in ${Date.now() - t0} ms`);
}
