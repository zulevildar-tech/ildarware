// iw_core.h
#pragma once
#include <cmath>
#include <cstdint>
#include <cstring>
#include <cstdio>
#include <string>
#include <vector>
#include <mach/mach.h>
#include <mach-o/loader.h>
#include <dlfcn.h>
#include <UIKit/UIKit.h>

namespace iw {

struct Vec3 {
    float x=0, y=0, z=0;
    Vec3 operator-(const Vec3&o) const { return {x-o.x, y-o.y, z-o.z}; }
    Vec3 operator+(const Vec3&o) const { return {x+o.x, y+o.y, z+o.z}; }
    Vec3 operator*(float s)      const { return {x*s, y*s, z*s}; }
    float len() const { return sqrtf(x*x + y*y + z*z); }
    float dist(const Vec3&o) const { return (*this - o).len(); }
};

struct Vec2 { float x=0, y=0; };
struct FMatrix { float m[4][4]; };
struct FRot { float pitch=0, yaw=0, roll=0; };

enum class Hitbox : int { Head=0, Neck=1, Body=2 };

enum Bone : int {
    B_HEAD=0, B_NECK, B_CHEST, B_PELVIS,
    B_LSHO, B_LELB, B_LHAND, B_RSHO, B_RELB, B_RHAND,
    B_LTHIGH, B_LKNEE, B_LFOOT, B_RTHIGH, B_RKNEE, B_RFOOT, B_COUNT
};

} // namespace iw

#include "iw_offsets.h"

namespace iw {

struct PlayerInfo {
    uint64_t pawn = 0;
    Vec3     pos;
    Vec3     bones[B_COUNT];
    bool     boneOk[B_COUNT] = {false};
    float    hp = 0;
    std::string name;
    int      team = 0;
    bool     alive = false;
    bool     visible = false;
};

struct RageConfig {
    bool  enabled      = true;
    bool  silentAim    = true;
    bool  visibleCheck = true;
    float hitchance    = 85.f;
    Hitbox hitbox      = Hitbox::Head;
    float maxDistance  = 300.f;
};

struct LegitConfig {
    bool   enabled     = false;
    Hitbox hitbox      = Hitbox::Head;
    float  fov         = 6.f;
    float  smooth      = 4.5f;
    bool   visibleOnly = true;
};

struct VisualConfig {
    bool boxes=true, skeletons=true, tr
