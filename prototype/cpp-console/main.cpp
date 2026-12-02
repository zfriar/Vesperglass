#include "game.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cctype>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

namespace {

struct RenderCell {
    char glyph = ' ';
    Material material = Material::DeepSlate;
    bool hasMaterial = false;
    bool ghost = false;
    int priority = -1;
};

static const char* materialColor(Material material) {
    // Vesperglass Tide-Gothic Cartography palette, in 24-bit terminal color.
    switch (material) {
        case Material::DeepSlate:       return "\033[38;2;17;28;41m";   // #111c29
        case Material::Saltstone:       return "\033[38;2;37;53;68m";   // #253544
        case Material::WeatheredBrass: return "\033[38;2;189;155;104m"; // #bd9b68
        case Material::TidalGlass:      return "\033[38;2;49;123;130m"; // #317b82
        case Material::OxbloodEnamel:  return "\033[38;2;164;77;98m";  // #a44d62
        case Material::BoneLantern:    return "\033[38;2;217;201;159m"; // #d9c99f
    }
    return "\033[37m";
}

static void setCell(std::vector<std::vector<RenderCell>>& grid,
                    int row, int col, char glyph, int priority,
                    Material material = Material::DeepSlate,
                    bool hasMaterial = false, bool ghost = false) {
    if (row < 0 || row >= static_cast<int>(grid.size())) return;
    if (col < 0 || col >= static_cast<int>(grid[row].size())) return;
    RenderCell& cell = grid[row][col];
    if (priority < cell.priority) return;
    cell.glyph = glyph;
    cell.priority = priority;
    cell.material = material;
    cell.hasMaterial = hasMaterial;
    cell.ghost = ghost;
}

static bool overlaps2D(const Box4& bounds, float x0, float x1,
                       float y0, float y1) {
    return bounds.min.x < x1 && bounds.max.x > x0 &&
           bounds.min.y < y1 && bounds.max.y > y0;
}

static char decorationGlyph(const Decoration& decoration,
                            float x, float y, int row, int col) {
    const Box4& b = decoration.bounds;
    const float width = b.max.x - b.min.x;
    const float height = b.max.y - b.min.y;
    const float nx = width > 0.0001f ? (x - b.min.x) / width : 0.5f;
    const float ny = height > 0.0001f ? (y - b.min.y) / height : 0.5f;

    switch (decoration.kind) {
        case ArchitectureKind::MasonryPanel:
            return '#';

        case ArchitectureKind::Column:
            if (ny < 0.12f || ny > 0.88f) return '=';
            return '|';

        case ArchitectureKind::Buttress: {
            const float diagonal = (decoration.variant % 2 == 0)
                ? 0.18f + 0.64f * ny
                : 0.82f - 0.64f * ny;
            return std::fabs(nx - diagonal) < 0.24f ? '/' : '#';
        }

        case ArchitectureKind::PointedArch: {
            // Draw the two rising sides and pointed crown of a gothic arch.
            if (ny > 0.88f && std::fabs(nx - 0.5f) < 0.20f) return '^';
            const float inset = 0.46f * (1.0f - ny);
            const float left = 0.5f - inset;
            const float right = 0.5f + inset;
            if (std::fabs(nx - left) < 0.12f) return '/';
            if (std::fabs(nx - right) < 0.12f) return '\\';
            return ' ';
        }

        case ArchitectureKind::StainedGlassWindow:
            if (std::fabs(nx - 0.5f) < 0.09f ||
                std::fabs(ny - 0.5f) < 0.07f) return '+';
            return ':';

        case ArchitectureKind::RoseMedallion: {
            const float dx = std::fabs(nx - 0.5f);
            const float dy = std::fabs(ny - 0.5f);
            if (dx < 0.16f && dy < 0.16f) return '*';
            if ((dx < 0.09f && dy < 0.42f) ||
                (dy < 0.09f && dx < 0.42f)) return '+';
            return ' ';
        }

        case ArchitectureKind::Banner:
            if (nx < 0.12f || nx > 0.88f) return '|';
            if (ny > 0.88f) return 'v';
            return '!';

        case ArchitectureKind::WallSconce:
            return ny > 0.55f ? '*' : ';';

        case ArchitectureKind::Candelabrum:
            return ny > 0.72f ? 'Y' : '|';

        case ArchitectureKind::FloorMosaic:
            return ((row + col + decoration.variant) % 2 == 0) ? '.' : '+';

        case ArchitectureKind::BrassInlay:
        case ArchitectureKind::CrownMolding:
            return '=';

        case ArchitectureKind::Keystone:
            return '^';

        case ArchitectureKind::WallNiche:
            return (nx < 0.2f || nx > 0.8f) ? '|' : '[';

        case ArchitectureKind::ReliquaryPlinth:
            return (ny > 0.78f) ? '_' : '=';

        case ArchitectureKind::GlassDisplayCase:
            if (nx < 0.12f || nx > 0.88f || ny < 0.08f || ny > 0.92f)
                return '|';
            return ':';

        case ArchitectureKind::RibVault:
            return (nx < 0.16f || nx > 0.84f) ? '/' : '^';

        case ArchitectureKind::Balustrade:
            return (col % 3 == 0) ? '|' : '-';

        case ArchitectureKind::ResonanceRing: {
            const float dx = (nx - 0.5f) * 2.0f;
            const float dy = (ny - 0.5f) * 2.0f;
            const float radius2 = dx * dx + dy * dy;
            return std::fabs(radius2 - 0.72f) < 0.55f ? 'O' : ' ';
        }

        case ArchitectureKind::BellHousing:
            if (ny > 0.82f) return '_';
            if (nx < 0.18f || nx > 0.82f) return '|';
            return 'B';

        case ArchitectureKind::LanternPier:
            return ny > 0.82f ? '*' : '|';

        case ArchitectureKind::SeamMarker:
            return '+';
    }
    return '?';
}

static char ghostGlyph(char glyph) {
    if (glyph >= 'A' && glyph <= 'Z')
        return static_cast<char>(std::tolower(static_cast<unsigned char>(glyph)));
    if (glyph == '#') return '.';
    if (glyph == '=') return '-';
    return glyph;
}

static void drawCell(const RenderCell& cell, bool useColor) {
    if (cell.glyph == ' ') {
        std::putchar(' ');
        return;
    }
    if (!useColor || !cell.hasMaterial) {
        std::putchar(cell.glyph);
        return;
    }
    if (cell.ghost) std::fputs("\033[2m", stdout);
    std::fputs(materialColor(cell.material), stdout);
    std::putchar(cell.glyph);
    std::fputs("\033[0m", stdout);
}

// ---------------------------------------------------------------------------------------
// RENDERER: an x-y orthographic view of the player's current 3D slice.
// The terminal view collapses z for readability; the graphical Godot renderer
// should use the same Decoration data to build actual 3D meshes and materials.
//   P player   # solid   . off-slice solid   * relic   o off-slice relic
//   | columns  ^ pointed arches  : stained glass  O resonance rings  ! banners
// ---------------------------------------------------------------------------------------
static void render(const World& world, bool useColor) {
    const float xMin = -1.0f;
    const float xMax = 30.0f;
    const float yTop = 6.0f;
    const float yBottom = -1.0f;
    const float cellSize = 0.5f;
    const int columns = static_cast<int>((xMax - xMin) / cellSize);
    const int rows = static_cast<int>((yTop - yBottom) / cellSize);

    const Player& player = world.player;
    const Vec4 playerCenter = player.center();
    std::vector<std::vector<RenderCell>> grid(
        rows, std::vector<RenderCell>(columns));

    // Collision objects are slice-aware in z and w. Decorative architecture is
    // projected across z in this side view, but still phases with its W interval.
    const auto inSlice = [&](const Box4& bounds) {
        return bounds.overlapsAxis(player.box, Z) &&
               bounds.overlapsAxis(player.box, W);
    };
    const auto otherW = [&](const Box4& bounds) {
        return bounds.overlapsAxis(player.box, Z) &&
               !bounds.overlapsAxis(player.box, W);
    };

    // 1. Architecture first: it forms the backdrop and never masks gameplay.
    for (const Decoration& decoration : world.decorations) {
        const bool active = decoration.bounds.overlapsAxis(player.box, W);
        const bool ghost = !active;
        const int priority = active ? 10 : 4;

        for (int row = 0; row < rows; ++row) {
            const float y1 = yTop - static_cast<float>(row) * cellSize;
            const float y0 = y1 - cellSize;
            const float ym = (y0 + y1) * 0.5f;
            for (int col = 0; col < columns; ++col) {
                const float x0 = xMin + static_cast<float>(col) * cellSize;
                const float x1 = x0 + cellSize;
                const float xm = (x0 + x1) * 0.5f;
                if (!overlaps2D(decoration.bounds, x0, x1, y0, y1)) continue;

                char glyph = decorationGlyph(decoration, xm, ym, row, col);
                if (glyph == ' ') continue;
                if (ghost) glyph = ghostGlyph(glyph);
                setCell(grid, row, col, glyph, priority,
                        decoration.material, true, ghost);
            }
        }
    }

    // 2. Ghost cross-sections, then active collision geometry.
    for (const Dome& dome : world.domes) {
        for (int row = 0; row < rows; ++row) {
            const float y1 = yTop - static_cast<float>(row) * cellSize;
            const float y0 = y1 - cellSize;
            for (int col = 0; col < columns; ++col) {
                const float x0 = xMin + static_cast<float>(col) * cellSize;
                const float x1 = x0 + cellSize;
                const float xm = (x0 + x1) * 0.5f;
                const float ghostTop = dome.topAt(xm, dome.cz, dome.cw);
                if (ghostTop != Dome::kNone && y0 < ghostTop)
                    setCell(grid, row, col, '.', 20, Material::TidalGlass, true, true);

                const float activeTop = dome.topAt(xm, playerCenter.z, playerCenter.w);
                if (activeTop != Dome::kNone && y0 < activeTop)
                    setCell(grid, row, col, '#', 45, Material::Saltstone, true, false);
            }
        }
    }

    for (int row = 0; row < rows; ++row) {
        const float y1 = yTop - static_cast<float>(row) * cellSize;
        const float y0 = y1 - cellSize;
        for (int col = 0; col < columns; ++col) {
            const float x0 = xMin + static_cast<float>(col) * cellSize;
            const float x1 = x0 + cellSize;
            const auto hit = [&](const Box4& bounds) {
                return overlaps2D(bounds, x0, x1, y0, y1);
            };

            for (const Box4& solid : world.solids) {
                if (otherW(solid) && hit(solid))
                    setCell(grid, row, col, '.', 30, Material::TidalGlass, true, true);
            }
            for (const Box4& solid : world.solids) {
                if (inSlice(solid) && hit(solid))
                    setCell(grid, row, col, '#', 50, Material::Saltstone, true, false);
            }
            for (const Gem& gem : world.gems) {
                if (!gem.taken && otherW(gem.box) && hit(gem.box))
                    setCell(grid, row, col, 'o', 65, Material::OxbloodEnamel, true, true);
            }
            for (const Gem& gem : world.gems) {
                if (!gem.taken && inSlice(gem.box) && hit(gem.box))
                    setCell(grid, row, col, '*', 75, Material::BoneLantern, true, false);
            }
            if (hit(player.box))
                setCell(grid, row, col, 'P', 100, Material::BoneLantern, true, false);
        }
    }

    std::printf("\nVESPERGLASS KEEP  //  TIDE-GOTHIC CARTOGRAPHY\n");
    std::printf("Current W-slice: %.2f   |   Architecture: %zu visual elements\n\n",
                playerCenter.w, world.decorations.size());

    for (const auto& row : grid) {
        for (const RenderCell& cell : row) drawCell(cell, useColor);
        std::putchar('\n');
    }

    std::string ruler(static_cast<std::size_t>(columns + 6), ' ');
    for (int x = 0; x <= 30; x += 5) {
        const std::string label = std::to_string(x);
        const int position = static_cast<int>((x - xMin) / cellSize);
        for (std::size_t i = 0; i < label.size() &&
             position + static_cast<int>(i) < static_cast<int>(ruler.size()); ++i) {
            ruler[static_cast<std::size_t>(position) + i] = label[i];
        }
    }
    std::printf("%s\n", ruler.c_str());
    std::printf("Relics %d/%d | x=%.1f y=%.1f z=%.1f  w=%.1f (your slice)\n",
                world.collected, static_cast<int>(world.gems.size()),
                playerCenter.x, player.box.min.y, playerCenter.z, playerCenter.w);
    std::printf("Legend: P Sera  # saltstone  . off-slice  * relic  | column  ^ arch  : glass  O ring  ! banner\n\n");
}

static void flushEvents(World& world) {
    for (const auto& event : world.events)
        std::printf("%s\n", event.c_str());
    world.events.clear();
}

// One token = keys pressed together for 10 ticks (1/6 s), e.g. "dj" = right + jump.
static Input parseToken(const std::string& token) {
    Input input;
    for (char key : token) {
        if (key == 'a') input.x -= 1.0f;
        if (key == 'd') input.x += 1.0f;
        if (key == 's') input.z -= 1.0f;
        if (key == 'w') input.z += 1.0f;
        if (key == 'q') input.w -= 1.0f;
        if (key == 'e') input.w += 1.0f;
        if (key == 'j') input.jump = true;
    }
    return input;
}

static void runTokens(World& world, const std::string& tokens) {
    std::istringstream stream(tokens);
    std::string token;
    while (stream >> token) {
        const Input input = parseToken(token);
        for (int tick = 0; tick < 10; ++tick)
            world.step(input, 1.0f / 60.0f);
    }
}

// ---------------------------------------------------------------------------------------
// MATH LAB: the 4D facts, computed rather than asserted.
// ---------------------------------------------------------------------------------------
static void lab() {
    std::printf("=== 4D MATH LAB ===\n\n");
    std::printf("1) Rotate a tesseract (4D cube, corners at +-1) in the X-W plane.\n");
    std::printf("   Look at its 3D slice through the middle. How long is it along your 'right' axis?\n\n");
    std::printf("   angle   slice length   (a unit hypersphere's slice length, for comparison)\n");
    for (int degrees = 0; degrees <= 90; degrees += 15) {
        const float theta = static_cast<float>(degrees) * 3.14159265f / 180.0f;
        float t = 0.0f;
        for (; t < 3.0f; t += 0.0005f) {
            const Vec4 point = rotateInPlane({t, 0, 0, 0}, X, W, theta);
            if (std::fabs(point.x) > 1.0f || std::fabs(point.w) > 1.0f) break;
        }
        std::printf("   %3d     %.3f          2.000\n", degrees, 2.0f * t);
    }
    std::printf("\n   The cube's slice changes length as the plane rotates.\n");
    std::printf("   Nothing stretched: the 4D rotation changed which part of the cube the slice intersects.\n\n");

    std::printf("2) Slice a unit hypersphere at different w. Radius of the 3D ball you see:\n\n");
    for (float w : {0.0f, 0.5f, 0.8f, 0.95f, 1.0f}) {
        const float radiusSquared = 1.0f - w * w;
        std::printf("   w = %.2f   radius = %.3f\n",
                    w, radiusSquared > 0.0f ? std::sqrt(radiusSquared) : 0.0f);
    }
    std::printf("\n   A ball appears, swells, and shrinks as the slice moves.\n");
}

static const char* kHelp =
    "Each line you type is a list of moves. Each move is keys pressed together for 1/6 s.\n"
    "  a d  : left / right (x)        w s : in / out (z)\n"
    "  q e  : move in the 4th dimension, w - / w +       j : jump\n"
    "  Combine keys in one move: 'dj' = right+jump. Example: d d dj d d d\n"
    "  Commands: help, reset, quit\n"
    "  Set NO_COLOR=1 or pass --no-color for plain-text output.\n";

} // namespace

int main(int argc, char** argv) {
    bool useColor = std::getenv("NO_COLOR") == nullptr;
    bool runLab = false;
    bool runDemo = false;
    for (int index = 1; index < argc; ++index) {
        const std::string argument = argv[index];
        if (argument == "lab") runLab = true;
        if (argument == "demo") runDemo = true;
        if (argument == "--no-color") useColor = false;
    }

    if (runLab) {
        lab();
        return 0;
    }

    World world = buildLevel();

    if (runDemo) {
        // Scripted route retained from the original console prototype.
        struct DemoStep {
            const char* label;
            const char* moves;
        };
        const std::vector<DemoStep> steps = {
            {"Start", ""},
            {"Climb stair A (low W slice)", "d d dj d d"},
            {"Leap and slide through W mid-air to reach ledge B", "dj e e e d d d"},
            {"Hop down and return to the floor", "d d d d"},
            {"Drop W below 3 so the vault walls leave your slice", "q q q q q"},
            {"Walk through the vault's missing cross-section", "d d d d d d d"},
            {"Shift up in W while inside the vault", "e e e e e"},
            {"Shift back out and continue", "q q q q q d d d d d d d d"},
            {"Move toward the hypersphere's center", "e e e e e"},
            {"Climb toward the apex", "d d d d"}
        };

        for (const DemoStep& step : steps) {
            std::printf("--- %s ---\n", step.label);
            runTokens(world, step.moves);
            render(world, useColor);
            flushEvents(world);
        }
        return 0;
    }

    std::printf("VESPERGLASS KEEP // 4D JEWEL THIEF\n%s\n", kHelp);
    render(world, useColor);

    std::string line;
    while (std::printf("> "), std::getline(std::cin, line)) {
        if (line == "quit") break;
        if (line == "help") {
            std::printf("%s", kHelp);
            continue;
        }
        if (line == "reset") {
            world = buildLevel();
            render(world, useColor);
            continue;
        }
        runTokens(world, line);
        render(world, useColor);
        flushEvents(world);
    }
    return 0;
}#include "game.h"
#include <cstdio>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

// ---------------------------------------------------------------------------------------
// RENDERER: draws the x-y side view of the 3D slice the player is in.
//   P player   # solid in your slice   . solid at a different w   * gem   o gem at different w
// This function is the only thing that touches "graphics". Replace it with raylib/SDL later.
// ---------------------------------------------------------------------------------------
static void render(const World& g) {
    const float xMin = -1, xMax = 30, yTop = 5, yBot = -1, cell = 0.5f;
    const int cols = (int)((xMax - xMin) / cell), rows = (int)((yTop - yBot) / cell);
    const Player& p = g.player;
    Vec4 pc = p.center();

    // "In my slice" = overlaps the player's body in z AND w. "Other w" = overlaps in z only.
    auto inSlice = [&](const Box4& b) { return b.overlapsAxis(p.box, Z) && b.overlapsAxis(p.box, W); };
    auto otherW  = [&](const Box4& b) { return b.overlapsAxis(p.box, Z) && !b.overlapsAxis(p.box, W); };

    for (int r = 0; r < rows; r++) {
        float y1 = yTop - r * cell, y0 = y1 - cell;
        std::string line;
        for (int c = 0; c < cols; c++) {
            float x0 = xMin + c * cell, x1 = x0 + cell, xm = (x0 + x1) / 2;
            auto hit = [&](const Box4& b) { return b.min.x < x1 && b.max.x > x0 && b.min.y < y1 && b.max.y > y0; };
            char ch = ' ';
            // ghosts first (lowest priority), then real things on top
            for (const Dome& d : g.domes) {
                float eq = d.topAt(xm, d.cz, d.cw);
                if (eq != Dome::kNone && y0 < eq) ch = '.';
            }
            for (const Box4& s : g.solids) if (otherW(s) && hit(s)) ch = '.';
            for (const Gem& m : g.gems) if (!m.taken && otherW(m.box) && hit(m.box)) ch = 'o';
            for (const Dome& d : g.domes) {
                float t = d.topAt(xm, pc.z, pc.w);
                if (t != Dome::kNone && y0 < t) ch = '#';
            }
            for (const Box4& s : g.solids) if (inSlice(s) && hit(s)) ch = '#';
            for (const Gem& m : g.gems) if (!m.taken && inSlice(m.box) && hit(m.box)) ch = '*';
            if (hit(p.box)) ch = 'P';
            line += ch;
        }
        std::printf("%s\n", line.c_str());
    }
    std::string ruler(cols + 6, ' ');
    for (int x = 0; x <= 30; x += 5) {
        std::string s = std::to_string(x);
        int pos = (int)((x - xMin) / cell);
        for (size_t i = 0; i < s.size(); i++) ruler[pos + i] = s[i];
    }
    std::printf("%s\n", ruler.c_str());
    std::printf("gems %d/%d | x=%.1f y=%.1f z=%.1f  w=%.1f (your slice)\n\n",
                g.collected, (int)g.gems.size(), pc.x, p.box.min.y, pc.z, pc.w);
}

static void flushEvents(World& g) {
    for (const auto& e : g.events) std::printf("%s\n", e.c_str());
    g.events.clear();
}

// One token = keys pressed together for 10 ticks (1/6 s).  e.g. "dj" = right + jump.
static Input parseToken(const std::string& tok) {
    Input in;
    for (char ch : tok) {
        if (ch == 'a') in.x -= 1;
        if (ch == 'd') in.x += 1;
        if (ch == 's') in.z -= 1;
        if (ch == 'w') in.z += 1;
        if (ch == 'q') in.w -= 1;
        if (ch == 'e') in.w += 1;
        if (ch == 'j') in.jump = true;
    }
    return in;
}

static void runTokens(World& g, const std::string& tokens) {
    std::istringstream ss(tokens);
    std::string tok;
    while (ss >> tok) {
        Input in = parseToken(tok);
        for (int i = 0; i < 10; i++) g.step(in, 1.f / 60.f);
    }
}

// ---------------------------------------------------------------------------------------
// MATH LAB: the 4D facts, computed rather than asserted.
// ---------------------------------------------------------------------------------------
static void lab() {
    std::printf("=== 4D MATH LAB ===\n\n");
    std::printf("1) Rotate a tesseract (4D cube, corners at +-1) in the X-W plane.\n");
    std::printf("   Look at its 3D slice through the middle. How long is it along your 'right' axis?\n\n");
    std::printf("   angle   slice length   (a unit hypersphere's slice length, for comparison)\n");
    for (int deg = 0; deg <= 90; deg += 15) {
        float theta = deg * 3.14159265f / 180.f;
        // March along the rotated 'right' axis until we leave the tesseract.
        float t = 0;
        for (; t < 3; t += 0.0005f) {
            Vec4 p = rotateInPlane({t, 0, 0, 0}, X, W, theta);
            if (std::fabs(p.x) > 1 || std::fabs(p.w) > 1) break;
        }
        std::printf("   %3d     %.3f          2.000\n", deg, 2 * t);
    }
    std::printf("\n   The cube's slice swells to sqrt(2) times its length at 45 degrees, then comes back.\n");
    std::printf("   Nothing stretched. A 4D rotation just changed which part of the cube your 3D slice cuts\n");
    std::printf("   through (its long diagonal). The sphere never changes because it is round in every plane.\n\n");

    std::printf("2) Slice a unit hypersphere at different w. Radius of the 3D ball you see:\n\n");
    for (float w : {0.0f, 0.5f, 0.8f, 0.95f, 1.0f}) {
        float r2 = 1 - w * w;
        std::printf("   w = %.2f   radius = %.3f\n", w, r2 > 0 ? std::sqrt(r2) : 0.f);
    }
    std::printf("\n   A ball appears out of nothing, swells, and shrinks back to a point. That is the hill in Lesson 3.\n");
}

static const char* kHelp =
    "Each line you type is a list of moves. Each move is keys pressed together for 1/6 s.\n"
    "  a d  : left / right (x)        w s : in / out (z)\n"
    "  q e  : move in the 4th dimension, w - / w +       j : jump\n"
    "  Combine keys in one move:  'dj' = right+jump.   Example line:  d d dj d d d\n"
    "  Commands: help, reset, quit\n";

int main(int argc, char** argv) {
    World g = buildLevel();

    if (argc > 1 && std::string(argv[1]) == "lab") { lab(); return 0; }

    if (argc > 1 && std::string(argv[1]) == "demo") {
        // A scripted solution so you can watch every mechanic work.
        struct Step { const char* label; const char* moves; };
        std::vector<Step> steps = {
            {"Start", ""},
            {"Climb stair A (it exists at low w)", "d d dj d d"},
            {"Leap and slide through w mid-air to reach ledge B", "dj e e e d d d"},
            {"Hop down and back to floor", "d d d d"},
            {"Drop w below 3 so the vault walls leave your slice", "q q q q q"},
            {"Walk into the vault walls (they're not in your slice)", "d d d d d d d"},
            {"Slide up in w: now you're inside the sealed room", "e e e e e"},
            {"Slide back out in w and head on", "q q q q q d d d d d d d d"},
            {"Slide w toward the hypersphere's center; the hill grows", "e e e e e"},
            {"Climb to the apex", "d d d d"},
        };
        for (const Step& s : steps) {
            std::printf("--- %s ---\n", s.label);
            runTokens(g, s.moves);
            render(g);
            flushEvents(g);
        }
        return 0;
    }

    std::printf("JEWEL THIEF 4D\n%s\n", kHelp);
    render(g);
    std::string line;
    while (std::printf("> "), std::getline(std::cin, line)) {
        if (line == "quit") break;
        if (line == "help") { std::printf("%s", kHelp); continue; }
        if (line == "reset") { g = buildLevel(); render(g); continue; }
        runTokens(g, line);
        render(g);
        flushEvents(g);
    }
    return 0;
}
