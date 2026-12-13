"""Write Godot .import files for the generated art.

Godot re-imports on first open (the `.godot/` cache is git-ignored), but it uses
the params in these files, which is how we turn mipmaps on for tiling textures.
"""
import hashlib
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALPHABET = "abcdefghijklmnopqrstuvwxy012345678"

TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="res://.godot/imported/{name}-{digest}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://{rel}"
dest_files=["res://.godot/imported/{name}-{digest}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate={mips}
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border={fix_alpha}
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""

TILING = [
    "assets/textures/saltstone_albedo.png", "assets/textures/saltstone_normal.png",
    "assets/textures/saltstone_rough.png", "assets/textures/saltstone_macro.png",
    "assets/textures/saltstone_face.png",
    "assets/textures/flagstone_albedo.png", "assets/textures/flagstone_normal.png",
    "assets/textures/flagstone_rough.png",
    "assets/textures/keep_mosaic_albedo.png",
    "assets/textures/keep_mosaic_normal.png", "assets/textures/keep_mosaic_rough.png",
    "assets/textures/keep_compass_albedo.png",
    "assets/textures/keep_compass_normal.png", "assets/textures/keep_compass_rough.png",
    "assets/textures/vault_enamel_albedo.png", "assets/textures/vault_enamel_normal.png",
    "assets/textures/vault_enamel_rough.png", "assets/textures/vault_enamel_metal.png",
    "assets/textures/brass_albedo.png", "assets/textures/brass_normal.png",
    "assets/textures/brass_rough.png", "assets/textures/tide_normal.png",
    "assets/textures/cobweb.png",
    "assets/textures/leather_albedo.png", "assets/textures/leather_normal.png",
    "assets/textures/leather_rough.png",
    "assets/sprites/stained_window.png", "assets/sprites/seam_banner.png",
    "assets/sprites/stained_window_314.png", "assets/sprites/stained_window_459.png",
    "assets/sprites/stained_window_676.png", "assets/sprites/stained_window_918.png",
]
# No mipmaps: the sky and title are shown at one size, and the stone's block ID
# map must never be averaged (a blend of two block centres is a third block).
FLAT = ["assets/sky/vesperglass_sky.png", "assets/sprites/vesperglass_title.png",
        "assets/textures/saltstone_ids.png", "assets/textures/flagstone_ids.png",
        "assets/textures/keep_mosaic_ids.png"]


def make_uid(rel: str) -> str:
    rng = random.Random(rel)                       # stable across runs
    digits = rng.choice("abcd") + "".join(rng.choice(ALPHABET) for _ in range(12))
    # 'a' is the zero digit; Godot rewrites UIDs with leading zeros, so strip them.
    return "uid://" + (digits.lstrip("a") or "a")


# Maps whose alpha is data, not coverage: fixing the alpha border would
# overwrite their colour (normals) wherever alpha is 0.
ALPHA_IS_DATA = {"assets/textures/saltstone_face.png", "assets/textures/saltstone_macro.png"}


def write(rel: str, mips: bool) -> None:
    digest = hashlib.md5(f"res://{rel}".encode()).hexdigest()
    text = TEMPLATE.format(uid=make_uid(rel), name=Path(rel).name, digest=digest, rel=rel,
                           mips="true" if mips else "false",
                           fix_alpha="false" if rel in ALPHA_IS_DATA else "true")
    (ROOT / (rel + ".import")).write_text(text)


if __name__ == "__main__":
    for rel in TILING:
        write(rel, True)
    for rel in FLAT:
        write(rel, False)
    print("wrote", len(TILING) + len(FLAT), "import files")
