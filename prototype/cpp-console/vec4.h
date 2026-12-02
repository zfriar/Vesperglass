#pragma once
// Vec4: a point or direction in 4D space. Axes: x, y (up), z (depth), w (the fourth dimension).
#include <algorithm>
#include <cmath>

enum Axis { X = 0, Y = 1, Z = 2, W = 3 };

struct Vec4 {
    float x = 0, y = 0, z = 0, w = 0;

    // Index by axis so we can write loops like: for (int axis : {X, Z, W}) ...
    float& operator[](int i)       { return i == 0 ? x : i == 1 ? y : i == 2 ? z : w; }
    float  operator[](int i) const { return i == 0 ? x : i == 1 ? y : i == 2 ? z : w; }
};

inline Vec4  operator+(Vec4 a, Vec4 b) { return {a.x + b.x, a.y + b.y, a.z + b.z, a.w + b.w}; }
inline Vec4  operator-(Vec4 a, Vec4 b) { return {a.x - b.x, a.y - b.y, a.z - b.z, a.w - b.w}; }
inline Vec4  operator*(Vec4 a, float s) { return {a.x * s, a.y * s, a.z * s, a.w * s}; }
inline float dot(Vec4 a, Vec4 b)       { return a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; }
inline float length(Vec4 a)            { return std::sqrt(dot(a, a)); }

// THE 4D ROTATION IDEA
// In 3D you rotate *around an axis*. That only works because 3D happens to have exactly one
// axis left over once you pick a plane. In 4D there are two left over, so "around an axis"
// stops making sense. The honest description is: rotate *within a plane*. Pick two axes (a, b)
// and spin them into each other; everything else is untouched. 4D has C(4,2) = 6 such planes:
// XY XZ XW YZ YW ZW. The three that involve W are the ones with no 3D counterpart:
// they turn "sideways" into "ana/kata" (4D's extra pair of directions).
inline Vec4 rotateInPlane(Vec4 v, int a, int b, float angle) {
    float c = std::cos(angle), s = std::sin(angle);
    float va = v[a], vb = v[b];
    v[a] = c * va - s * vb;
    v[b] = s * va + c * vb;
    return v;
}
