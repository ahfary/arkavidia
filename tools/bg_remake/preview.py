import glob
import os
from PIL import Image, ImageDraw

ORIG_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../assets/backgrounds_backup"))
NEW_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../assets/backgrounds"))
OUT_DIR = r"C:\Users\nxhec\.gemini\antigravity\brain\e3930390-8d4f-4afb-bdeb-e01401fa907a\bg_previews"
CHARS_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../assets/sprites/characters"))

os.makedirs(OUT_DIR, exist_ok=True)

# Clean up temporary _check_*.png files from previous inspection
for p in glob.glob(os.path.join(OUT_DIR, "_check_*.png")):
    os.remove(p)

def load_frame(filename, col, row):
    im = Image.open(os.path.join(CHARS_DIR, filename)).convert("RGBA").crop((col * 64, row * 64, (col + 1) * 64, (row + 1) * 64))
    return im.resize((round(64 * 2.1), round(64 * 2.1)), Image.Resampling.NEAREST)

mc_stand = load_frame("protagonist_casual_spritesheet.png", 0, 0)
mc_sit = load_frame("protagonist_interview_extra.png", 0, 0)
boss_sit = load_frame("npc_boss_revised.png", 0, 1)
cw_male = load_frame("npc_office_coworkers_revised.png", 0, 0)
cw_female = load_frame("npc_office_coworkers_revised.png", 0, 1)

# Reference street tree from original bg_street_wide.png
orig_street = Image.open(os.path.join(ORIG_DIR, "bg_street_wide.png")).convert("RGBA")
ref_tree = orig_street.crop((880, 160, 960, 295))

# Standing anchor feet positions (cx, feet_y -> sprite centered at (cx, feet_y - 45))
ANCHORS = {
    "bg_kamar_kos.png": [(220, 314), (468, 310)],
    "bg_street_wide.png": [(85, 294), (684, 294), (1744, 296)],
    "bg_park_bench.png": [(76, 302), (540, 302)],
    "bg_office_boss.png": [(64, 288)],
    "bg_office_workspace_morning.png": [],
}

# Seated sprite overlays (sprite_img, bg_center_x, bg_center_y)
SEATED = {
    "bg_office_boss.png": [(mc_sit, 242, 253), (boss_sit, 476, 253)],
    "bg_office_workspace_morning.png": [(cw_male, 84, 253), (mc_sit, 262, 253), (cw_female, 464, 253)],
}

def paste_actors(img, name, x_offset=0):
    out = img.copy()
    draw = ImageDraw.Draw(out)
    for ax, feet_y in ANCHORS.get(name, []):
        lx = ax - x_offset
        if lx < -80 or lx > out.width + 80:
            continue
        cx = lx
        cy = (feet_y - 20) - 45
        px = round(cx - mc_stand.width / 2)
        py = round(cy - mc_stand.height / 2)
        out.alpha_composite(mc_stand, (px, py))
        fy = feet_y - 20
        draw.line([(cx - 4, fy), (cx + 4, fy)], fill=(0, 255, 255, 255), width=1)
        draw.line([(cx, fy - 4), (cx, fy + 4)], fill=(0, 255, 255, 255), width=1)
    for spr, sx, sy in SEATED.get(name, []):
        lx = sx - x_offset
        if lx < -80 or lx > out.width + 80:
            continue
        px = round(lx - spr.width / 2)
        py = round((sy - 20) - spr.height / 2)
        out.alpha_composite(spr, (px, py))
    return out

def make_compare(name, orig_crop, new_crop, x_offset=0, out_name=None):
    orig_m = paste_actors(orig_crop, name, x_offset)
    new_m = paste_actors(new_crop, name, x_offset)
    w = orig_m.width
    h = orig_m.height
    gap = 12
    sheet = Image.new("RGBA", (w, h * 2 + gap), (20, 20, 24, 255))
    sheet.paste(orig_m, (0, 0))
    sheet.paste(new_m, (0, h + gap))
    ref_x = w - ref_tree.width - 4
    ref_y = 4
    draw = ImageDraw.Draw(sheet)
    draw.rectangle([ref_x - 2, ref_y - 2, ref_x + ref_tree.width + 1, ref_y + ref_tree.height + 1], outline=(255, 220, 80, 255))
    sheet.alpha_composite(ref_tree, (ref_x, ref_y))
    draw.text((6, 4), f"ORIG: {out_name or name}", fill=(255, 230, 120, 255))
    draw.text((6, h + gap + 4), f"NEW: {out_name or name}", fill=(120, 255, 160, 255))
    draw.text((ref_x + 2, ref_y + 2), "REF TREE", fill=(255, 230, 120, 255))
    dest = os.path.join(OUT_DIR, (out_name or name).replace(".png", "_compare.png"))
    sheet.save(dest)
    print("Saved preview:", dest)

for name in ANCHORS.keys():
    orig = Image.open(os.path.join(ORIG_DIR, name)).convert("RGBA").crop((0, 20, 1920 if "street" in name else 640, 340))
    new = Image.open(os.path.join(NEW_DIR, name)).convert("RGBA").crop((0, 20, 1920 if "street" in name else 640, 340))
    if "street" in name:
        for idx in range(3):
            x0, x1 = idx * 640, (idx + 1) * 640
            make_compare(
                name,
                orig.crop((x0, 0, x1, 320)),
                new.crop((x0, 0, x1, 320)),
                x_offset=x0,
                out_name=f"bg_street_wide_seg{idx + 1}.png",
            )
    else:
        make_compare(name, orig, new, 0)
