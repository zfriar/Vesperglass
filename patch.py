#!/usr/bin/env python3
"""Apply the Vesperglass Tide-Gothic architecture refinements to a Godot main.gd.

Run from a terminal:
    python3 apply_vesperglass_main_patch.py /path/to/your/project/main.gd

The script creates main.gd.bak before writing. It refuses to run twice.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import sys

MARKER = "# VESPERGLASS_ARCHITECTURE_PATCH_V1"

HELPERS = r'''
# VESPERGLASS_ARCHITECTURE_PATCH_V1
# Non-colliding architectural dressing: wall pilasters, vault ribs, window tracery,
# a doorless-vault heraldic facade, and floating Ward cross-rings.

func _dress_inner_wall_bays(
    parent: Node3D,
    keep_length: float,
    keep_center_x: float,
    stone: Material,
    trim: Material
) -> void:
    var start_x := keep_center_x - keep_length * 0.5 + 1.0
    var end_x := keep_center_x + keep_length * 0.5 - 1.0
    var pilaster_positions: Array[float] = [0.9, 6.6, 12.3, 18.0, 24.0, 31.0, 39.0]
    for x in pilaster_positions:
        if x < start_x or x > end_x:
            continue
        for side in [-1, 1]:
            var pilaster_z := float(side) * 5.43
            # A shallow, faceted pier on the inner wall face, with stepped foot and cap.
            _add_visual_box(parent, Vector3(x, 4.1, pilaster_z),
                Vector3(0.48, 8.1, 0.18), stone)
            _add_visual_box(parent, Vector3(x, 0.48, pilaster_z - float(side) * 0.015),
                Vector3(0.82, 0.42, 0.27), trim)
            _add_visual_box(parent, Vector3(x, 7.88, pilaster_z - float(side) * 0.015),
                Vector3(0.78, 0.32, 0.27), trim)
            _add_visual_box(parent, Vector3(x, 4.35, pilaster_z - float(side) * 0.012),
                Vector3(0.62, 0.10, 0.23), trim)

    # Continuous low dado and high cornice make the walls read as constructed masonry.
    for side in [-1, 1]:
        var band_z := float(side) * 5.405
        _add_visual_box(parent, Vector3(keep_center_x, 0.88, band_z),
            Vector3(keep_length - 0.8, 0.12, 0.12), trim)
        _add_visual_box(parent, Vector3(keep_center_x, 7.82, band_z),
            Vector3(keep_length - 0.8, 0.12, 0.12), trim)
        _add_visual_box(parent, Vector3(keep_center_x, 4.55, band_z),
            Vector3(keep_length - 1.1, 0.055, 0.075), trim)


func _dress_vault_ribs(
    parent: Node3D,
    keep_length: float,
    keep_center_x: float,
    stone: Material,
    trim: Material
) -> void:
    # Longitudinal ribs visually connect the repeated pointed arches overhead.
    for z in [-4.65, -3.1, -1.55, 0.0, 1.55, 3.1, 4.65]:
        _add_visual_box(parent, Vector3(keep_center_x, 9.62, z),
            Vector3(keep_length - 0.8, 0.16, 0.16), stone)
        _add_visual_box(parent, Vector3(keep_center_x, 9.51, z),
            Vector3(keep_length - 1.0, 0.045, 0.19), trim)

    var arch_positions: Array[float] = [1.2, 6.7, 12.2, 17.7, 23.2, 28.7]
    if campaign_stage == "level_one":
        arch_positions.append(34.7)
    for arch_x in arch_positions:
        var boss := CylinderMesh.new()
        boss.top_radius = 0.27
        boss.bottom_radius = 0.27
        boss.height = 0.13
        boss.radial_segments = 8
        _add_mesh_instance(parent, boss, Vector3(arch_x, 9.48, 0.0), trim)
        var boss_core := SphereMesh.new()
        boss_core.radius = 0.105
        boss_core.height = 0.21
        _add_mesh_instance(parent, boss_core, Vector3(arch_x, 9.57, 0.0),
            _make_material(Color("#317b82"), 1.0, true))


func _dress_window_tracery(parent: Node3D, window_positions: Array) -> void:
    var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
    var oxblood := _make_material(Color("#a44d62"), 1.0, true)
    for window_x in window_positions:
        for side in [-1, 1]:
            var z := 5.56 if side > 0 else -5.46
            # Brass frame sits just proud of the stained-glass sprite.
            for x_offset in [-1.98, 1.98]:
                _add_visual_box(parent, Vector3(window_x + x_offset, 4.1, z),
                    Vector3(0.105, 4.78, 0.11), brass)
            for y in [1.76, 6.44]:
                _add_visual_box(parent, Vector3(window_x, y, z),
                    Vector3(4.05, 0.105, 0.11), brass)
            # A restrained central mullion and oxblood crossbar echo the Fourfold Rose.
            _add_visual_box(parent, Vector3(window_x, 4.1, z - float(side) * 0.012),
                Vector3(0.075, 4.45, 0.075), brass)
            _add_visual_box(parent, Vector3(window_x, 4.1, z - float(side) * 0.022),
                Vector3(3.78, 0.07, 0.075), oxblood)


func _dress_doorless_vault(parent: Node3D) -> void:
    var stone := _make_material(Color("#253544"), 1.0, true, saltstone_texture)
    var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
    var oxblood := _make_material(Color("#a44d62"), 1.0, true)

    # The frame is ceremonial, not a doorway: the vault remains physically sealed in its W band.
    for side in [-1, 1]:
        var x := 17.5 + float(side) * 3.25
        _add_visual_box(parent, Vector3(x, 2.25, 3.13),
            Vector3(0.36, 4.85, 0.25), stone)
        _add_visual_box(parent, Vector3(x, 0.43, 3.13),
            Vector3(0.72, 0.32, 0.36), brass)
        _add_visual_box(parent, Vector3(x, 4.55, 3.13),
            Vector3(0.68, 0.28, 0.34), brass)
    _add_visual_box(parent, Vector3(17.5, 4.78, 3.13),
        Vector3(6.9, 0.28, 0.28), brass)
    _add_visual_box(parent, Vector3(17.5, 0.20, 3.13),
        Vector3(6.9, 0.22, 0.28), brass)
    _add_visual_box(parent, Vector3(17.5, 3.95, 3.105),
        Vector3(5.55, 0.075, 0.12), oxblood)

    _add_fourfold_wall_medallion(parent, Vector3(17.5, 3.0, 3.19))


func _add_fourfold_wall_medallion(parent: Node3D, center: Vector3) -> void:
    var brass := _make_material(KEEP_BRASS_COLOR, 1.0, true)
    var teal := _make_material(Color("#317b82"), 0.96, true)
    var oxblood := _make_material(Color("#a44d62"), 0.96, true)
    var lantern := _make_material(Color("#d9c99f"), 0.96, true)
    var deep_teal := _make_material(Color("#24535b"), 0.96, true)

    var outer_ring := TorusMesh.new()
    outer_ring.inner_radius = 0.61
    outer_ring.outer_radius = 0.70
    outer_ring.rings = 28
    outer_ring.ring_segments = 10
    _add_mesh_instance(parent, outer_ring, center, brass, Vector3(PI * 0.5, 0.0, 0.0))

    # Four elongated glass petals deliberately leave the centre empty.
    var petal_mesh := SphereMesh.new()
    petal_mesh.radius = 0.22
    petal_mesh.height = 0.44
    petal_mesh.radial_segments = 10
    petal_mesh.rings = 5
    var petal_offsets: Array[Vector3] = [
        Vector3(0.0, 0.245, 0.055),
        Vector3(0.0, -0.245, 0.055),
        Vector3(-0.245, 0.0, 0.055),
        Vector3(0.245, 0.0, 0.055)
    ]
    var petal_rotations: Array[float] = [0.0, PI, -PI * 0.5, PI * 0.5]
    var petal_materials: Array[Material] = [teal, oxblood, lantern, deep_teal]
    for index in range(petal_offsets.size()):
        var instance := _add_mesh_instance(parent, petal_mesh,
            center + petal_offsets[index], petal_materials[index],
            Vector3(0.0, 0.0, petal_rotations[index]))
        instance.scale = Vector3(0.72, 1.0, 0.24)

    # Four brass studs mark the cardinal points without filling the open centre.
    for offset in [
        Vector3(0.0, 0.68, 0.07), Vector3(0.0, -0.68, 0.07),
        Vector3(-0.68, 0.0, 0.07), Vector3(0.68, 0.0, 0.07)
    ]:
        var stud := SphereMesh.new()
        stud.radius = 0.055
        stud.height = 0.11
        _add_mesh_instance(parent, stud, center + offset, brass)


func _add_ward_cross_rings(parent: Node3D, seam_material: Material, brass_material: Material) -> void:
    var positions: Array[Vector3] = [
        Vector3(10.4, 4.0, -2.2),
        Vector3(22.8, 5.1, 1.9),
        Vector3(33.4, 3.25, -1.65)
    ]
    var radii: Array[float] = [1.25, 1.55, 1.15]
    for index in range(positions.size()):
        var holder := Node3D.new()
        holder.name = "Floating cross-ring / fractured seam"
        holder.position = positions[index]
        holder.add_to_group("ward_cross_ring")
        parent.add_child(holder)
        var radius := radii[index]
        for rotation in [
            Vector3(0.0, 0.0, 0.0),
            Vector3(PI * 0.5, 0.0, 0.0),
            Vector3(0.0, 0.0, PI * 0.5)
        ]:
            var ring := TorusMesh.new()
            ring.inner_radius = radius * 0.91
            ring.outer_radius = radius
            ring.rings = 28
            ring.ring_segments = 8
            _add_mesh_instance(holder, ring, Vector3.ZERO, seam_material, rotation)
        var keystone := BoxMesh.new()
        keystone.size = Vector3(0.34, 0.42, 0.25)
        _add_mesh_instance(holder, keystone, Vector3(0.0, radius * 0.78, 0.0),
            brass_material, Vector3(0.0, 0.0, 0.22))
'''


def gdscript_tabs(block: str) -> str:
    converted = []
    for line in block.strip("\n").splitlines():
        leading = len(line) - len(line.lstrip(" "))
        if leading % 4:
            raise ValueError("Internal GDScript helper has a non-four-space indent.")
        converted.append("\t" * (leading // 4) + line[leading:])
    return "\n".join(converted)


def replace_once(source: str, old: str, new: str, label: str) -> str:
    count = source.count(old)
    if count != 1:
        raise ValueError(f"Expected exactly one match for {label!r}; found {count}.")
    return source.replace(old, new, 1)


def build_updated(source: str) -> str:
    if MARKER in source:
        raise ValueError("This main.gd already contains the Vesperglass architecture patch.")

    # The chat paste contained this possible filename-insertion typo. Correct it only
    # when it is literally present in the user's local script.
    source = source.replace("CAMERA_DISTANCEmain.gdE_MIN", "CAMERA_DISTANCE_MIN")

    replacements = [
        ('const FLOOR_COLOR := Color("#405267")', 'const FLOOR_COLOR := Color("#253544")', "floor palette"),
        ('const PLATFORM_COLOR := Color("#55708c")', 'const PLATFORM_COLOR := Color("#344958")', "platform palette"),
        ('const PHASE_COLOR := Color("#4bb5c7")', 'const PHASE_COLOR := Color("#317b82")', "phase palette"),
        ('const VAULT_COLOR := Color("#bf596b")', 'const VAULT_COLOR := Color("#a44d62")', "vault palette"),
        ('const RELIC_COLOR := Color("#ffd15c")', 'const RELIC_COLOR := Color("#d9c99f")', "relic palette"),
        ('const KEEP_STONE_COLOR := Color("#b0c0c5")', 'const KEEP_STONE_COLOR := Color("#253544")', "saltstone palette"),
        ('const KEEP_BRASS_COLOR := Color("#bd9b68")', 'const KEEP_BRASS_COLOR := Color("#bd9b68")', "brass palette"),
        ('sky_material.sky_top_color = Color("#101b2b")', 'sky_material.sky_top_color = Color("#111c29")', "sky top"),
        ('sky_material.sky_horizon_color = Color("#596a72")', 'sky_material.sky_horizon_color = Color("#344958")', "sky horizon"),
        ('sky_material.ground_bottom_color = Color("#111921")', 'sky_material.ground_bottom_color = Color("#111c29")', "sky ground"),
        ('sky_material.ground_horizon_color = Color("#384a50")', 'sky_material.ground_horizon_color = Color("#253544")', "ground horizon"),
        ('environment.ambient_light_color = Color("#9cb8dc")', 'environment.ambient_light_color = Color("#8da5ad")', "ambient light"),
        ('environment.ambient_light_energy = 0.62', 'environment.ambient_light_energy = 0.52', "ambient energy"),
        ('environment.fog_light_color = Color("#344b55")', 'environment.fog_light_color = Color("#253544")', "fog color"),
        ('environment.fog_density = 0.0025', 'environment.fog_density = 0.0022', "fog density"),
        ('sunlight.light_color = Color("#d5e5ff")', 'sunlight.light_color = Color("#d9c99f")', "sunlight tint"),
        ('sunlight.light_energy = 1.25', 'sunlight.light_energy = 1.08', "sunlight energy"),
        ('fill_light.light_color = Color("#56bed0")', 'fill_light.light_color = Color("#317b82")', "fill light tint"),
        ('fill_light.light_energy = 2.0', 'fill_light.light_energy = 1.25', "fill light energy"),
        ('water_material.albedo_color = Color("#18303a")', 'water_material.albedo_color = Color("#111c29")', "exterior water"),
        ('var trim := _make_material(Color("#71818a"), 1.0, true)', 'var trim := _make_material(KEEP_BRASS_COLOR, 1.0, true)', "exterior brass trim"),
    ]
    for old, new, label in replacements:
        source = replace_once(source, old, new, label)

    # Better material response: matte mineral stone, worn metallic brass, restrained glass.
    source = replace_once(
        source,
        '\tmaterial.roughness = 0.58\n',
        '\tif color.is_equal_approx(KEEP_BRASS_COLOR) or color.is_equal_approx(Color("#c8a46c")):\n'
        '\t\tmaterial.metallic = 0.62\n'
        '\t\tmaterial.roughness = 0.34\n'
        '\telif surface_texture != null:\n'
        '\t\tmaterial.metallic = 0.04\n'
        '\t\tmaterial.roughness = 0.88\n'
        '\telif alpha < 1.0:\n'
        '\t\tmaterial.metallic = 0.12\n'
        '\t\tmaterial.roughness = 0.24\n'
        '\telse:\n'
        '\t\tmaterial.roughness = 0.62\n',
        "material surface response"
    )

    source = replace_once(
        source,
        '\tfor relic in relics:\n\t\tif relic["taken"]:\n',
        '\tfor ring_node in get_tree().get_nodes_in_group("ward_cross_ring"):\n'
        '\t\tvar cross_ring := ring_node as Node3D\n'
        '\t\tif cross_ring != null:\n'
        '\t\t\tcross_ring.rotate_y(delta * 0.12)\n'
        '\t\t\tcross_ring.rotate_z(delta * 0.035)\n'
        '\tfor relic in relics:\n\t\tif relic["taken"]:\n',
        "floating ring animation insertion"
    )

    source = replace_once(
        source,
        '\tvar arch_positions := [1.2, 6.7, 12.2, 17.7, 23.2, 28.7]\n',
        '\t_dress_inner_wall_bays(architecture, keep_length, keep_center_x, stone_material, trim_material)\n'
        '\t_dress_vault_ribs(architecture, keep_length, keep_center_x, stone_material, trim_material)\n'
        '\tvar arch_positions := [1.2, 6.7, 12.2, 17.7, 23.2, 28.7]\n',
        "wall bays and vault ribs call sites"
    )

    source = replace_once(
        source,
        '\tfor banner_x in [6.8, 23.0]:\n',
        '\t_dress_window_tracery(architecture, window_positions)\n\n'
        '\tfor banner_x in [6.8, 23.0]:\n',
        "window tracery call site"
    )

    source = replace_once(
        source,
        '\tvar centerline_x := 19.0 if campaign_stage == "level_one" else 15.5\n',
        '\tif campaign_stage != "level_one":\n'
        '\t\t_dress_doorless_vault(architecture)\n\n'
        '\tvar centerline_x := 19.0 if campaign_stage == "level_one" else 15.5\n',
        "vault facade call site"
    )

    source = replace_once(
        source,
        '\tvar seam_material := _make_material(Color("#65c5c0"), 0.48, true)\n',
        '\tvar seam_material := _make_material(Color("#317b82"), 0.48, true)\n'
        '\t_add_ward_cross_rings(parent, seam_material, brass_material)\n',
        "Ward cross-ring call site"
    )

    source = replace_once(
        source,
        '\tif campaign_stage == "level_one":\n\t\tfor x in [35.0, 39.0]:\n',
        '\t# A few keystones have slipped out of alignment, as if the masonry were\n'
        '\t# only one cross-section of a larger structure.\n'
        '\tfor x in [6.7, 17.7, 28.7]:\n'
        '\t\t_add_visual_box(parent, Vector3(x + 0.42, 7.45, 0.0),\n'
        '\t\t\tVector3(0.72, 0.34, 0.78), brass_material, Vector3(0.0, 0.0, 0.18))\n'
        '\tif campaign_stage == "level_one":\n\t\tfor x in [35.0, 39.0]:\n',
        "Ward fractured keystones"
    )

    # Place all new helpers before the existing candelabrum helpers.
    source = replace_once(
        source,
        '\n\nfunc _add_candelabrum(parent: Node3D, position_3d: Vector3) -> void:\n',
        '\n\n' + gdscript_tabs(HELPERS) + '\n\nfunc _add_candelabrum(parent: Node3D, position_3d: Vector3) -> void:\n',
        "helper function insertion"
    )

    return source


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("main_gd", type=Path, help="Path to the Godot main.gd to update")
    parser.add_argument("--dry-run", action="store_true", help="Check the patch without writing files")
    args = parser.parse_args()

    target = args.main_gd.expanduser().resolve()
    if not target.is_file():
        print(f"ERROR: file not found: {target}", file=sys.stderr)
        return 2

    original = target.read_text(encoding="utf-8")
    try:
        updated = build_updated(original)
    except ValueError as exc:
        print(f"ERROR: {exc}\nNo changes were written.", file=sys.stderr)
        return 3

    if args.dry_run:
        print(f"Patch checks passed for {target}; no files were changed.")
        return 0

    backup = target.with_suffix(target.suffix + ".bak")
    if backup.exists():
        print(f"ERROR: backup already exists: {backup}\nMove it aside before applying another patch.", file=sys.stderr)
        return 4
    backup.write_text(original, encoding="utf-8")
    target.write_text(updated, encoding="utf-8")
    print(f"Updated: {target}")
    print(f"Backup:  {backup}")
    print("Remember to run the scene in Godot and check for parser/runtime warnings.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())