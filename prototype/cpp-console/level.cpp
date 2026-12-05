#include "game.h"

// Vesperglass Keep: the collision layout remains intentionally legible. The
// architectural set dressing lives in World::decorations, so ornate masonry,
// glass, banners, and brasswork never interfere with slice traversal.

namespace {

constexpr Range kAllSlices{0.0f, 8.0f};

static Gem makeGem(float cx, float y, float cz, float cw) {
    return {box({cx - 0.2f, cx + 0.2f},
                {y, y + 0.4f},
                {cz - 0.2f, cz + 0.2f},
                {cw - 0.2f, cw + 0.2f})};
}

static void addDetail(World& world,
                      ArchitectureKind kind,
                      Material material,
                      Range x, Range y, Range z,
                      Range w = kAllSlices,
                      int variant = 0,
                      float glow = 0.0f) {
    world.decorations.push_back({box(x, y, z, w), kind, material, variant, glow});
}

static void addColumn(World& world, float x, float z, float height,
                      Range w = kAllSlices, int variant = 0) {
    addDetail(world, ArchitectureKind::Column, Material::Saltstone,
              {x - 0.24f, x + 0.24f}, {0.0f, height},
              {z - 0.24f, z + 0.24f}, w, variant);
    addDetail(world, ArchitectureKind::Column, Material::WeatheredBrass,
              {x - 0.31f, x + 0.31f}, {0.18f, 0.34f},
              {z - 0.31f, z + 0.31f}, w, variant);
    addDetail(world, ArchitectureKind::Column, Material::WeatheredBrass,
              {x - 0.31f, x + 0.31f}, {height - 0.34f, height - 0.18f},
              {z - 0.31f, z + 0.31f}, w, variant);
}

static void addGallerySconce(World& world, float x, float z, int side) {
    const Range sideFace = side < 0 ? Range{z - 0.12f, z + 0.04f}
                                    : Range{z - 0.04f, z + 0.12f};
    addDetail(world, ArchitectureKind::WallSconce, Material::WeatheredBrass,
              {x - 0.12f, x + 0.12f}, {1.85f, 2.25f}, sideFace,
              kAllSlices, side, 0.0f);
    addDetail(world, ArchitectureKind::WallSconce, Material::BoneLantern,
              {x - 0.075f, x + 0.075f}, {2.18f, 2.48f}, sideFace,
              kAllSlices, side, 0.72f);
}

static void buildGalleryArchitecture(World& world) {
    // The gallery is framed as a long fortified nave, not an empty platform.
    addDetail(world, ArchitectureKind::MasonryPanel, Material::DeepSlate,
              {-0.8f, 14.8f}, {0.0f, 5.7f}, {-0.34f, -0.12f});
    addDetail(world, ArchitectureKind::MasonryPanel, Material::DeepSlate,
              {-0.8f, 14.8f}, {0.0f, 5.7f}, {4.12f, 4.34f});

    // Repeated piers establish the Keep's vertical rhythm.
    for (float x : {0.25f, 3.4f, 6.7f, 10.0f, 13.3f, 14.45f}) {
        addColumn(world, x, -0.05f, 5.55f, kAllSlices, 0);
        addColumn(world, x, 4.05f, 5.55f, kAllSlices, 1);
    }

    // Heavy external buttresses and the pointed arch bays between them.
    for (float x : {1.8f, 5.0f, 8.3f, 11.6f}) {
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {x - 0.42f, x + 0.42f}, {0.0f, 4.85f}, {-0.48f, -0.10f},
                  kAllSlices, 0);
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {x - 0.42f, x + 0.42f}, {0.0f, 4.85f}, {4.10f, 4.48f},
                  kAllSlices, 1);
    }

    for (float x : {1.82f, 5.12f, 8.42f, 11.72f}) {
        addDetail(world, ArchitectureKind::PointedArch, Material::WeatheredBrass,
                  {x - 1.35f, x + 1.35f}, {0.55f, 5.05f}, {-0.16f, -0.02f},
                  kAllSlices, 0);
        addDetail(world, ArchitectureKind::PointedArch, Material::WeatheredBrass,
                  {x - 1.35f, x + 1.35f}, {0.55f, 5.05f}, {4.02f, 4.16f},
                  kAllSlices, 1);
    }

    // Stained glass windows: teal fields, oxblood accents, and warm lantern centers.
    for (float x : {2.0f, 6.9f, 11.8f}) {
        addDetail(world, ArchitectureKind::StainedGlassWindow, Material::TidalGlass,
                  {x - 0.55f, x + 0.55f}, {1.35f, 4.2f}, {-0.105f, -0.045f},
                  kAllSlices, 0, 0.18f);
        addDetail(world, ArchitectureKind::StainedGlassWindow, Material::OxbloodEnamel,
                  {x - 0.16f, x + 0.16f}, {2.25f, 3.25f}, {-0.11f, -0.04f},
                  kAllSlices, 1, 0.12f);
        addDetail(world, ArchitectureKind::StainedGlassWindow, Material::TidalGlass,
                  {x - 0.55f, x + 0.55f}, {1.35f, 4.2f}, {4.045f, 4.105f},
                  kAllSlices, 2, 0.18f);
    }

    // A processional floor treatment leads toward the vault.
    addDetail(world, ArchitectureKind::FloorMosaic, Material::DeepSlate,
              {0.2f, 14.4f}, {0.012f, 0.045f}, {1.15f, 2.85f});
    addDetail(world, ArchitectureKind::BrassInlay, Material::WeatheredBrass,
              {0.2f, 14.4f}, {0.046f, 0.062f}, {0.98f, 1.04f});
    addDetail(world, ArchitectureKind::BrassInlay, Material::WeatheredBrass,
              {0.2f, 14.4f}, {0.046f, 0.062f}, {2.96f, 3.02f});

    // A heraldic focal point and hanging seam banners make the gallery identifiable.
    addDetail(world, ArchitectureKind::RoseMedallion, Material::WeatheredBrass,
              {7.95f, 9.05f}, {3.55f, 4.65f}, {-0.18f, -0.08f},
              kAllSlices, 0, 0.16f);
    for (float x : {4.35f, 12.55f}) {
        addDetail(world, ArchitectureKind::Banner, Material::OxbloodEnamel,
                  {x - 0.38f, x + 0.38f}, {2.3f, 4.6f}, {-0.16f, -0.08f},
                  kAllSlices, 0);
    }

    for (float x : {1.25f, 4.85f, 8.55f, 12.15f}) {
        addGallerySconce(world, x, -0.08f, -1);
        addGallerySconce(world, x, 4.08f, 1);
    }

    // The shifting stair has visible brass nosings without adding more collision.
    for (int i = 0; i < 4; ++i) {
        const float x = 4.05f + static_cast<float>(i) * 0.68f;
        const float y = 1.02f + static_cast<float>(i) * 0.12f;
        addDetail(world, ArchitectureKind::BrassInlay, Material::WeatheredBrass,
                  {x, x + 0.56f}, {y, y + 0.035f}, {0.08f, 3.92f},
                  {0.0f, 2.5f});
    }

    // Ghost ribs are deliberately restricted to a different W band.
    addDetail(world, ArchitectureKind::PointedArch, Material::TidalGlass,
              {8.7f, 12.1f}, {0.35f, 4.7f}, {1.55f, 2.45f},
              {5.5f, 8.0f}, 2, 0.26f);
    addDetail(world, ArchitectureKind::SeamMarker, Material::WeatheredBrass,
              {9.0f, 11.8f}, {4.8f, 5.0f}, {1.75f, 2.25f},
              {5.5f, 8.0f}, 0, 0.12f);
}

static void buildVaultArchitecture(World& world) {
    // The vault retains its original W-bounded collision shell. These details
    // make it read as a museum reliquary rather than a plain rectangular box.
    const Range vaultW{3.0f, 6.0f};

    addDetail(world, ArchitectureKind::CrownMolding, Material::WeatheredBrass,
              {14.85f, 20.15f}, {3.35f, 3.52f}, {-0.12f, 4.12f}, vaultW);
    addDetail(world, ArchitectureKind::CrownMolding, Material::Saltstone,
              {14.78f, 15.05f}, {0.0f, 3.5f}, {-0.12f, 4.12f}, vaultW);
    addDetail(world, ArchitectureKind::CrownMolding, Material::Saltstone,
              {19.95f, 20.22f}, {0.0f, 3.5f}, {-0.12f, 4.12f}, vaultW);

    for (float z : {0.25f, 3.75f}) {
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {14.55f, 15.25f}, {0.0f, 3.7f}, {z - 0.35f, z + 0.35f},
                  vaultW, 0);
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {19.75f, 20.45f}, {0.0f, 3.7f}, {z - 0.35f, z + 0.35f},
                  vaultW, 1);
    }

    // Interior ribs and a dark enamel field give the room ceremonial scale.
    for (float x : {15.55f, 17.45f, 19.35f}) {
        addDetail(world, ArchitectureKind::RibVault, Material::WeatheredBrass,
                  {x - 0.09f, x + 0.09f}, {0.15f, 3.42f}, {0.18f, 3.82f},
                  vaultW, 0);
    }
    addDetail(world, ArchitectureKind::MasonryPanel, Material::DeepSlate,
              {15.7f, 19.3f}, {0.35f, 3.0f}, {0.08f, 0.16f}, vaultW);
    addDetail(world, ArchitectureKind::RoseMedallion, Material::WeatheredBrass,
              {16.7f, 18.3f}, {2.35f, 3.15f}, {0.02f, 0.11f}, vaultW,
              1, 0.22f);

    // The Folded Heart is presented as a museum object. Its collision/pickup
    // box remains the existing Gem; the renderer supplies the display-case mesh.
    addDetail(world, ArchitectureKind::ReliquaryPlinth, Material::WeatheredBrass,
              {16.75f, 18.25f}, {0.0f, 0.48f}, {1.15f, 2.85f}, vaultW);
    addDetail(world, ArchitectureKind::GlassDisplayCase, Material::TidalGlass,
              {16.95f, 18.05f}, {0.48f, 1.65f}, {1.35f, 2.65f},
              vaultW, 0, 0.14f);
    addDetail(world, ArchitectureKind::WallSconce, Material::BoneLantern,
              {15.15f, 15.32f}, {1.65f, 2.35f}, {1.75f, 2.25f},
              vaultW, 0, 0.8f);
    addDetail(world, ArchitectureKind::WallSconce, Material::BoneLantern,
              {19.68f, 19.85f}, {1.65f, 2.35f}, {1.75f, 2.25f},
              vaultW, 1, 0.8f);

    // Slice-only brass seams make the vault's 4D boundary visible in the HUD.
    addDetail(world, ArchitectureKind::SeamMarker, Material::TidalGlass,
              {14.9f, 20.1f}, {0.02f, 3.55f}, {-0.18f, -0.08f},
              {3.0f, 3.12f}, 0, 0.3f);
    addDetail(world, ArchitectureKind::SeamMarker, Material::OxbloodEnamel,
              {14.9f, 20.1f}, {0.02f, 3.55f}, {4.08f, 4.18f},
              {5.88f, 6.0f}, 1, 0.16f);
}

static void buildBellThroatArchitecture(World& world) {
    // A processional platform draws the eye toward the changing hypersphere.
    addDetail(world, ArchitectureKind::FloorMosaic, Material::DeepSlate,
              {20.55f, 29.25f}, {0.012f, 0.045f}, {0.55f, 3.45f});
    addDetail(world, ArchitectureKind::BrassInlay, Material::WeatheredBrass,
              {20.55f, 29.25f}, {0.046f, 0.06f}, {0.48f, 0.55f});
    addDetail(world, ArchitectureKind::BrassInlay, Material::WeatheredBrass,
              {20.55f, 29.25f}, {0.046f, 0.06f}, {3.45f, 3.52f});

    // Tall piers and buttresses frame the open Bell chamber.
    for (float x : {21.0f, 27.8f}) {
        addColumn(world, x, -0.05f, 5.2f, kAllSlices, 2);
        addColumn(world, x, 4.05f, 5.2f, kAllSlices, 3);
    }
    for (float x : {22.0f, 26.8f}) {
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {x - 0.48f, x + 0.48f}, {0.0f, 4.75f}, {-0.42f, -0.08f});
        addDetail(world, ArchitectureKind::Buttress, Material::Saltstone,
                  {x - 0.48f, x + 0.48f}, {0.0f, 4.75f}, {4.08f, 4.42f});
    }

    // Concentric frames suggest the four-dimensional bell without pretending
    // that a single 3D view can show its whole structure.
    addDetail(world, ArchitectureKind::ResonanceRing, Material::WeatheredBrass,
              {22.1f, 25.9f}, {0.45f, 4.35f}, {0.25f, 3.75f},
              {3.85f, 4.15f}, 0, 0.16f);
    addDetail(world, ArchitectureKind::ResonanceRing, Material::TidalGlass,
              {22.55f, 25.45f}, {0.8f, 4.0f}, {0.55f, 3.45f},
              {2.65f, 5.35f}, 1, 0.24f);
    addDetail(world, ArchitectureKind::ResonanceRing, Material::OxbloodEnamel,
              {23.0f, 25.0f}, {1.15f, 3.65f}, {0.85f, 3.15f},
              {1.25f, 6.75f}, 2, 0.14f);

    addDetail(world, ArchitectureKind::BellHousing, Material::WeatheredBrass,
              {23.2f, 24.8f}, {4.25f, 5.1f}, {1.2f, 2.8f},
              {3.4f, 4.6f}, 0, 0.28f);
    addDetail(world, ArchitectureKind::RoseMedallion, Material::TidalGlass,
              {23.55f, 24.45f}, {3.7f, 4.35f}, {1.55f, 2.45f},
              {3.4f, 4.6f}, 2, 0.35f);

    // Four lantern piers give the chamber a readable perimeter.
    for (float x : {21.65f, 26.95f}) {
        for (float z : {0.45f, 3.55f}) {
            addDetail(world, ArchitectureKind::LanternPier, Material::Saltstone,
                      {x - 0.22f, x + 0.22f}, {0.0f, 2.9f},
                      {z - 0.22f, z + 0.22f}, kAllSlices, 0);
            addDetail(world, ArchitectureKind::LanternPier, Material::BoneLantern,
                      {x - 0.12f, x + 0.12f}, {2.55f, 2.82f},
                      {z - 0.12f, z + 0.12f}, kAllSlices, 1, 0.85f);
        }
    }

    // The extraction fold is a destination landmark, not a solid door.
    addDetail(world, ArchitectureKind::ResonanceRing, Material::WeatheredBrass,
              {27.8f, 29.4f}, {0.0f, 3.8f}, {0.85f, 3.15f},
              kAllSlices, 3, 0.3f);
    addDetail(world, ArchitectureKind::SeamMarker, Material::TidalGlass,
              {28.0f, 29.2f}, {0.3f, 3.5f}, {1.0f, 3.0f},
              {6.0f, 8.0f}, 0, 0.48f);
}

} // namespace

World buildLevel() {
    World world;

    // -------------------------------------------------------------------------
    // COLLISION GEOMETRY
    // Keep the route and its original 4D teaching beats intact. Decorative
    // architecture is deliberately not inserted into this list.
    // -------------------------------------------------------------------------

    // Continuous museum floor, present throughout the full W range.
    world.solids.push_back(box({-1.0f, 30.0f}, {-1.0f, 0.0f},
                               {0.0f, 4.0f}, {0.0f, 8.0f}));

    // Section 1: slice-dependent stair and landing.
    world.solids.push_back(box({4.0f, 7.0f}, {1.0f, 1.5f},
                               {0.0f, 4.0f}, {0.0f, 2.5f}));
    world.solids.push_back(box({9.0f, 12.0f}, {2.5f, 3.0f},
                               {0.0f, 4.0f}, {3.5f, 5.5f}));
    world.gems.push_back(makeGem(10.5f, 3.0f, 2.0f, 4.5f));

    // Section 2: the doorless vault. Its shell exists only within W = 3..6.
    const Range vaultW{3.0f, 6.0f};
    world.solids.push_back(box({15.0f, 15.5f}, {0.0f, 3.5f},
                               {0.0f, 4.0f}, vaultW));
    world.solids.push_back(box({19.5f, 20.0f}, {0.0f, 3.5f},
                               {0.0f, 4.0f}, vaultW));
    world.solids.push_back(box({15.0f, 20.0f}, {0.0f, 3.5f},
                               {0.0f, 0.5f}, vaultW));
    world.solids.push_back(box({15.0f, 20.0f}, {0.0f, 3.5f},
                               {3.5f, 4.0f}, vaultW));
    world.solids.push_back(box({15.0f, 20.0f}, {3.0f, 3.5f},
                               {0.0f, 4.0f}, vaultW));
    world.gems.push_back(makeGem(17.5f, 0.0f, 2.0f, 4.5f));

    // Section 3: the hypersphere. Its cross-section changes with W.
    world.domes.push_back({24.0f, 2.0f, 4.0f, 0.0f, 3.0f, 3.0f});
    world.gems.push_back(makeGem(24.0f, 3.0f, 2.0f, 4.0f));

    // -------------------------------------------------------------------------
    // VISUAL ARCHITECTURE
    // The front end should render these by ArchitectureKind and Material.
    // Each element has a W interval, so decorative elements can also phase in
    // and out as Alis moves sideways.
    // -------------------------------------------------------------------------
    buildGalleryArchitecture(world);
    buildVaultArchitecture(world);
    buildBellThroatArchitecture(world);

    // -------------------------------------------------------------------------
    // ONE-SHOT LESSON TRIGGERS
    // -------------------------------------------------------------------------
    world.zones.push_back({
        box({0.0f, 3.5f}, {0.0f, 2.0f}, {0.0f, 4.0f}, {0.0f, 8.0f}),
        "LESSON 1 - SLICES: You are a 3D being moving through a 4D world. "
        "Solid geometry intersects your current W-slice; ghost geometry belongs to another slice.\n"
        "Move sideways with Q/E. The Seamfinder shows nearby geometry, but never the whole structure."
    });
    world.zones.push_back({
        box({13.0f, 15.0f}, {0.0f, 2.0f}, {0.0f, 4.0f}, {0.0f, 8.0f}),
        "LESSON 2 - THE DOORLESS VAULT: Its walls are real, but only across W = 3..6.\n"
        "Find a slice outside that band, pass through the missing cross-section, then shift back inside."
    });
    world.zones.push_back({
        box({15.5f, 19.5f}, {0.0f, 3.0f}, {0.5f, 3.5f}, {3.0f, 6.0f}),
        "A room can be closed in three dimensions and still have an opening in four.\n"
        "The vault was never unlocked. You changed the slice through which it exists."
    });
    world.zones.push_back({
        box({20.0f, 28.0f}, {0.0f, 5.0f}, {0.0f, 4.0f}, {0.0f, 8.0f}),
        "LESSON 3 - THE HYPERSPHERE: This dome is a cross-section of a 4D sphere.\n"
        "At W = 4 its footprint is broad. Move away from the center and the visible section contracts."
    });

    world.spawn = {1.0f, 0.0f, 1.2f, 0.5f};
    world.player.box = {world.spawn,
                        world.spawn + Vec4{0.8f, 1.6f, 0.8f, 0.8f}};

    return world;
}
