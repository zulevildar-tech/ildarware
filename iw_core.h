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
#include <mach-o/dyld.h>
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
    bool boxes=true, skeletons=true, tracers=true;
    bool hp=true, names=true, chinaHat=true, showFov=false;
    bool radar=true, distance=true, crosshair=true, fpsMeter=true;
};

struct MiscConfig {
    bool  speedHack  = true;
    float speedMult  = 1.35f;
    bool  autoPickup = true;
    bool  antiBan    = true;   // forced, no UI, always on
    bool  antiLag    = true;
    bool  autoSave   = true;
};

struct State {
    RageConfig   rage;
    LegitConfig  legit;
    VisualConfig visual;
    MiscConfig   misc;
    bool         menuOpen = false;
};

extern State g;

extern std::vector<PlayerInfo> g_cache;
extern FMatrix  g_view;
extern Vec3     g_camLoc;
extern int      g_localTeam;
extern uint64_t g_localPawn;
extern float    g_screenW, g_screenH;
extern float    g_localYaw;
extern int      g_fps;
extern bool     g_armed;


inline int bone_for_hitbox(Hitbox h) {
    switch (h) {
        case Hitbox::Head: return B_HEAD;
        case Hitbox::Neck: return B_NECK;
        default:           return B_CHEST;
    }
}

namespace mem {
    template<typename T> T rd(uintptr_t a) {
        T v{}; vm_size_t n = 0;
        vm_read_overwrite(mach_task_self(), (vm_address_t)a, sizeof(T),
                          (vm_address_t)&v, &n);
        return v;
    }
    template<typename T> void wr(uintptr_t a, T v) {
        vm_write(mach_task_self(), (vm_address_t)a, (vm_address_t)&v, sizeof(T));
    }
    inline std::string fstring(uintptr_t a) {
        uintptr_t p = rd<uintptr_t>(a);
        int32_t   n = rd<int32_t>(a + 8);
        if (!p || n <= 0 || n > 64) return "";
        std::string s; s.resize(n);
        for (int i = 0; i < n; i++) {
            uint16_t c = rd<uint16_t>(p + i * 2);
            s[i] = (char)(c < 128 ? c : '?');
        }
        return s;
    }
}

inline uintptr_t base() {
    return (uintptr_t)_dyld_get_image_header(0) + _dyld_get_image_vmaddr_slide(0);
}

inline void text_range(uintptr_t& s, size_t& len) {
    const mach_header_64* h = (const mach_header_64*)_dyld_get_image_header(0);
    uintptr_t p = (uintptr_t)h + sizeof(mach_header_64);
    for (uint32_t i = 0; i < h->ncmds; i++) {
        const segment_command_64* seg = (const segment_command_64*)p;
        if (seg->cmd == LC_SEGMENT_64 && strcmp(seg->segname, "__TEXT") == 0) {
            s = (uintptr_t)h + seg->vmaddr;
            len = (size_t)seg->vmsize;
            return;
        }
        p += seg->cmdsize;
    }
}

inline uintptr_t find_pattern(const char* sig) {
    uintptr_t s; size_t len; text_range(s, len);
    uint8_t pat[64]; bool wild[64]; int n = 0;
    const char* c = sig;
    while (*c && n < 64) {
        if (*c == '?') { pat[n]=0; wild[n]=true; c++; if (*c=='?') c++; }
        else {
            unsigned v; sscanf(c, "%2x", &v);
            pat[n]=(uint8_t)v; wild[n]=false; c+=2;
        }
        n++; while (*c==' ') c++;
    }
    const uint8_t* m = (const uint8_t*)s;
    for (size_t i = 0; i + n < len; i++) {
        bool ok = true;
        for (int j = 0; j < n; j++)
            if (!wild[j] && m[i+j] != pat[j]) { ok = false; break; }
        if (ok) return s + i;
    }
    return 0;
}

inline bool w2s(const FMatrix& v, const Vec3& w, Vec2& out) {
    float wx = v.m[0][0]*w.x + v.m[1][0]*w.y + v.m[2][0]*w.z + v.m[3][0];
    float wy = v.m[0][1]*w.x + v.m[1][1]*w.y + v.m[2][1]*w.z + v.m[3][1];
    float ww = v.m[0][3]*w.x + v.m[1][3]*w.y + v.m[2][3]*w.z + v.m[3][3];
    if (ww < 0.01f) return false;
    out.x = (g_screenW * 0.5f) + (wx / ww) * (g_screenW * 0.5f);
    out.y = (g_screenH * 0.5f) - (wy / ww) * (g_screenH * 0.5f);
    return true;
}

typedef bool (*LineTraceFn)(uint64_t world, Vec3* from, Vec3* to, uint64_t params);
static LineTraceFn g_trace = nullptr;

inline void resolve_trace() {
    uintptr_t a = find_pattern("FF 43 02 D1 FC 67 05 A9 FA 67 06 A9 F8 67 07 A9");
    g_trace = (LineTraceFn)a;
}

inline bool line_visible(const Vec3& a, const Vec3& b) {
    if (!g_trace) return true;
    uint64_t world = mem::rd<uintptr_t>(base() + off::kUWorld);
    return !g_trace(world, (Vec3*)&a, (Vec3*)&b, 0);
}

inline uint64_t local_controller() {
    uint64_t world = mem::rd<uintptr_t>(base() + off::kUWorld);
    if (!world) return 0;
    uint64_t gi  = mem::rd<uintptr_t>(world + off::kGameInstance);
    if (!gi) return 0;
    uint64_t lps = mem::rd<uintptr_t>(gi + off::kLocalPlayers);
    if (!lps) return 0;
    uint64_t lp  = mem::rd<uintptr_t>(lps);
    if (!lp) return 0;
    return mem::rd<uintptr_t>(lp + off::kPlayerController);
}

inline void refresh_camera() {
    uint64_t ctrl = local_controller();
    if (!ctrl) return;
    uint64_t cam = mem::rd<uintptr_t>(ctrl + off::kCameraManager);
    if (!cam) return;
    g_view   = mem::rd<FMatrix>(cam + off::kViewMatrix);
    g_camLoc = { g_view.m[3][0], g_view.m[3][1], g_view.m[3][2] };
    FRot r = mem::rd<FRot>(ctrl + off::kControlRotation);
    g_localYaw = r.yaw;
}

inline void scan_players() {
    std::vector<PlayerInfo> out;
    uint64_t world = mem::rd<uintptr_t>(base() + off::kUWorld);
    if (!world) { g_cache.swap(out); return; }
    uint64_t gs = mem::rd<uintptr_t>(world + off::kGameState);
    if (!gs)    { g_cache.swap(out); return; }

    uint64_t ctrl = local_controller();
    uint64_t localPawn = ctrl ? mem::rd<uintptr_t>(ctrl + 0x02B0) : 0;
    g_localPawn = localPawn;

    uintptr_t arr = mem::rd<uintptr_t>(gs + off::kPlayerArray);
    int32_t   cnt = mem::rd<int32_t>(gs + off::kPlayerArray + 8);
    if (!arr || cnt <= 0 || cnt > 100) { g_cache.swap(out); return; }

    for (int i = 0; i < cnt; i++) {
        uint64_t ps = mem::rd<uintptr_t>(arr + i * 8);
        if (!ps) continue;
        uint64_t pawn = mem::rd<uintptr_t>(ps + off::kPawnPrivate);
        if (!pawn || pawn == localPawn) continue;

        PlayerInfo pi;
        pi.pawn = pawn;
        pi.team = mem::rd<int32_t>(ps + off::kTeamId);
        pi.name = mem::fstring(ps + off::kPlayerName);
        pi.hp   = mem::rd<float>(pawn + off::kHealth);
        pi.alive = pi.hp > 0.f;
        if (!pi.alive) continue;

        uint64_t root = mem::rd<uintptr_t>(pawn + off::kRootComponent);
        if (!root) continue;
        pi.pos = mem::rd<Vec3>(root + off::kCompToWorld + 0x10);

        uint64_t mesh = mem::rd<uintptr_t>(pawn + off::kMesh);
        if (mesh) {
            uintptr_t cache = mesh + off::kBoneSpace;
            for (int b = 0; b < B_COUNT; b++) {
                uintptr_t tr = cache + (uintptr_t)off::kBoneIds[b] * 0x30;
                Vec3 w = mem::rd<Vec3>(tr + 0x10);
                if (w.len() > 1.f) { pi.bones[b] = w; pi.boneOk[b] = true; }
            }
        }

        Vec3 eye = pi.boneOk[B_HEAD] ? pi.bones[B_HEAD] : pi.pos + Vec3{0,0,170};
        pi.visible = line_visible(g_camLoc, eye);
        out.push_back(pi);
    }

    if (out.size() && localPawn) {
        uint64_t lps = mem::rd<uintptr_t>(localPawn + off::kPlayerState);
        if (lps) g_localTeam = mem::rd<int32_t>(lps + off::kTeamId);
    }
    g_cache.swap(out);
}

inline const PlayerInfo* pick_target(float fovPx) {
    const PlayerInfo* best = nullptr;
    float bestD = 1e9f;
    Vec2 center{ g_screenW * 0.5f, g_screenH * 0.5f };
    for (auto& p : g_cache) {
        if (p.team == g_localTeam) continue;
        if (p.pos.dist(g_camLoc) > g.rage.maxDistance) continue;
        if (g.rage.visibleCheck && !p.visible) continue;
        Vec2 s; if (!w2s(g_view, p.bones[bone_for_hitbox(g.rage.hitbox)], s)) continue;
        float d = sqrtf((s.x-center.x)*(s.x-center.x) + (s.y-center.y)*(s.y-center.y));
        if (d < fovPx && d < bestD) { bestD = d; best = &p; }
    }
    return best;
}

void config_save();
void config_load();
void guard_install();
bool guard_begin();
void guard_end();

} // namespace iw
