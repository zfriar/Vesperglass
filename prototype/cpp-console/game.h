#pragma once

#include "vec4.h"

#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

struct Range {
    float lo, hi;
};

// An axis-aligned 4D box (hyperrectangle): minimum and maximum corners.
struct Box4 {
    Vec4 min, max;

    bool overlapsAxis(const Box4& other, int axis) const {
        return min[axis] < other.max[axis] && max[axis] > other.min[axis];
    }

    bool overlaps(const Box4& other) const {
        for (int axis = 0; axis < 4; ++axis) {
            if (!overlapsAxis(other, axis)) return false;
        }
        return true;
    }
};

// Build a box from (x, y, z, w) ranges. Y is vertical; W is the fourth axis.
inline Box4 box(Range x, Range y, Range z, Range w) {
    return {{x.lo, y.lo, z.lo, w.lo}, {x.hi, y.hi, z.hi, w.hi}};
}

// The renderer can map these semantic materials to the Vesperglass palette.
enum class Material : std::uint8_t {
    DeepSlate,
    Saltstone,
    WeatheredBrass,
    TidalGlass,
    OxbloodEnamel,
    BoneLantern
};

// Decorative elements are deliberately separate from World::solids.
// Their bounds describe their visual footprint and W visibility, not collision.
enum class ArchitectureKind : std::uint8_t {
    MasonryPanel,
    Column,
    Buttress,
    PointedArch,
    StainedGlassWindow,
    RoseMedallion,
    Banner,
    WallSconce,
    Candelabrum,
    FloorMosaic,
    BrassInlay,
    Keystone,
    WallNiche,
    ReliquaryPlinth,
    GlassDisplayCase,
    CrownMolding,
    RibVault,
    Balustrade,
    ResonanceRing,
    BellHousing,
    LanternPier,
    SeamMarker
};

struct Decoration {
    Box4 bounds;
    ArchitectureKind kind = ArchitectureKind::MasonryPanel;
    Material material = Material::Saltstone;
    int variant = 0;          // Orientation or mesh variation interpreted by the renderer.
    float glow = 0.0f;         // 0 = unlit; 1 = strong relic/lantern emission.
};

// A 4D hypersphere-shaped hill. Its footprint is a 3-ball in (x, z, w)
// space; a fixed-W slice is a 3D dome whose footprint grows and shrinks.
struct Dome {
    float cx, cz, cw;
    float baseY;
    float height;
    float radius;

    static constexpr float kNone = -1e9f;

    float topAt(float x, float z, float w) const {
        const float dx = x - cx;
        const float dz = z - cz;
        const float dw = w - cw;
        const float rho2 = dx * dx + dz * dz + dw * dw;
        if (rho2 >= radius * radius) return kNone;
        return baseY + height * std::sqrt(1.0f - rho2 / (radius * radius));
    }
};

struct Gem {
    Box4 box;
    bool taken = false;
};

struct Zone {
    Box4 box;
    std::string message;
    bool shown = false;
};

struct Input {
    float x = 0.0f;
    float z = 0.0f;
    float w = 0.0f;
    bool jump = false;
};

struct Player {
    Box4 box;
    Vec4 vel;
    bool grounded = false;

    Vec4 center() const { return (box.min + box.max) * 0.5f; }

    void move(int axis, float distance) {
        box.min[axis] += distance;
        box.max[axis] += distance;
    }
};

struct World {
    // Only these objects participate in collision and traversal physics.
    std::vector<Box4> solids;
    std::vector<Dome> domes;

    // Visual-only architecture: rendered by the front end, never collidable.
    std::vector<Decoration> decorations;

    std::vector<Gem> gems;
    std::vector<Zone> zones;
    Player player;
    Vec4 spawn;
    int collected = 0;
    std::vector<std::string> events;

    void step(const Input& input, float dt);
    void respawn();
};

World buildLevel();
