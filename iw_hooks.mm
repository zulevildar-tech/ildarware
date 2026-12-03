// iw_hooks.mm
#include "iw_core.h"
#include "iw_offsets.h"
#include "iw_hookglue.h"
#include <pthread.h>
#include <unistd.h>
#include <random>
#include <sys/time.h>

namespace iw {

typedef bool (*FireTraceFn)(uint64_t weapon, Vec3* from, Vec3* to, uint64_t params);
static FireTraceFn o_fire = nullptr;
static std::mt19937 g_rng{ std::random_device{}() };

static bool h_fire(uint64_t weapon, Vec3* from, Vec3* to, uint64_t params) {
    bool orig = o_fire(weapon, from, to, params);
    if (!g.rage.enabled || !g.rage.silentAim) return orig;

    std::uniform_real_distribution<float> roll(0.f, 100.f);
    if (roll(g_rng) > g.rage.hitchance) return orig;

    const PlayerInfo* t = pick_target(140.f);
    if (!t) return orig;

    int b = bone_for_hitbox(g.rage.hitbox);
    if (!t->boneOk[b]) return orig;
    *to = t->bones[b];
    return true;
}

// Server fights client velocity: back off. Clean ticks: creep back up.
// Flat multipliers get flagged; adaptive ones ride under the correction threshold.
struct SpeedCtl {
    float eff = 1.f;
    float base = 0.f;
    uint64_t pawn = 0;
    void tick(float dt) {
        if (!g.misc.speedHack) { eff = 1.f; base = 0.f; return; }
        uint64_t p = g_localPawn;
        if (!p) return;
        if (p != pawn) { pawn = p; base = 0.f; }
        uintptr_t mov = (uintptr_t)p + off::kMovement;
        if (!base) {
            base = mem::rd<float>(mov + off::kMaxWalkSpeed);
            if (base < 50.f || base > 5000.f) base = 520.f;
        }
        Vec3 rep = mem::rd<Vec3>((uintptr_t)p + off::kReplicatedLoc);
        Vec3 loc = mem::rd<Vec3>((uintptr_t)p + off::kRootComponent + off::kCompToWorld + 0x10);
        float drift = rep.dist(loc);
        if (drift > 1.5f) eff = fmaxf(1.f, eff - 2.0f * dt);
        else              eff = fminf(g.misc.speedMult, eff + 0.25f * dt);
        float jitter = 1.f + 0.03f * sinf((float)(clock() % 1000) * 0.006f);
        mem::wr<float>(mov + off::kMaxWalkSpeed, base * eff * jitter);
    }
};
static SpeedCtl g_speed;

static void legit_tick(float dt) {
    if (!g.legit.enabled) return;
    uint64_t ctrl = local_controller();
    if (!ctrl) return;

    const PlayerInfo* t = nullptr;
    float bestAng = g.legit.fov;
    FRot cur = mem::rd<FRot>(ctrl + off::kControlRotation);
    for (auto& p : g_cache) {
        if (p.team == g_localTeam) continue;
        if (g.legit.visibleOnly && !p.visible) continue;
        int b = bone_for_hitbox(g.legit.hitbox);
        if (!p.boneOk[b]) continue;
        Vec3 d = p.bones[b] - g_camLoc;
        float horiz = sqrtf(d.x*d.x + d.y*d.y);
        float yaw   = atan2f(d.y, d.x) * 180.f / (float)M_PI;
        float pitch = atan2f(d.z, horiz) * 180.f / (float)M_PI;
        float dy = yaw - cur.yaw;
        while (dy >  180.f) dy -= 360.f;
        while (dy < -180.f) dy += 360.f;
        float dp = pitch - cur.pitch;
        float ang = sqrtf(dy*dy + dp*dp);
        if (ang < bestAng) { bestAng = ang; t = &p;
            (void)dt;
            static FRot want; want.yaw = yaw; want.pitch = pitch;
            FRot delta{ dp / g.legit.smooth, dy / g.legit.smooth, 0 };
            std::uniform_real_distribution<float> n(-0.15f, 0.15f);
            cur.pitch += delta.pitch + n(g_rng);
            cur.yaw   += delta.yaw   + n(g_rng);
            mem::wr<FRot>(ctrl + off::kControlRotation, cur);
            (void)want;
        }
    }
    (void)t;
}

typedef void (*PickupFn)(uint64_t pawn, uint32_t itemId, uint64_t item);
static PickupFn g_pickup = nullptr;

static void pickup_tick() {
    if (!g.misc.autoPickup || !g_pickup || !g_localPawn) return;
    uint64_t world = mem::rd<uintptr_t>(base() + off::kUWorld);
    if (!world) return;
    uint64_t gs = mem::rd<uintptr_t>(world + off::kGameState);
    if (!gs) return;
    uintptr_t arr = mem::rd<uintptr_t>(gs + off::kItemArray);
    int32_t   cnt = mem::rd<int32_t>(gs + off::kItemCount);
    if (!arr || cnt <= 0 || cnt > 512) return;

    Vec3 me = mem::rd<Vec3>((uintptr_t)g_localPawn + off::kRootComponent + off::kCompToWorld + 0x10);
    for (int i = 0; i < cnt; i++) {
        uint64_t it = mem::rd<uintptr_t>(arr + i * 8);
        if (!it) continue;
        if (mem::rd<uintptr_t>(it + 0x40) != 0) continue;
        uint32_t id = mem::rd<uint32_t>(it);
        if (id != off::kItemButterfly && id != off::kItemMachete && id != off::kItemKarambit)
            continue;
        Vec3 lp = mem::rd<Vec3>(it + 0x30);
        if (lp.dist(me) > 3.f) continue;
        g_pickup(g_localPawn, id, it);
    }
}

static void* tick_loop(void*) {
    uint64_t last = mach_absolute_time();
    mach_timebase_info_data_t tb; mach_timebase_info(&tb);
    for (;;) {
        uint64_t now = mach_absolute_time();
        float dt = (float)((now - last) * tb.numer / tb.denom) / 1e9f;
        last = now;
        if (dt > 0.25f) dt = 0.25f;

        refresh_camera();
        scan_players();
        g_speed.tick(dt);
        legit_tick(dt);
        pickup_tick();
        usleep(8000);
    }
    return nullptr;
}

void install_hooks() {
    resolve_trace();

    // Weapon trace calc, 3.2.0 sig. Rescan per patch.
    uintptr_t fire = find_pattern("F8 5F 01 A9 F6 57 02 A9 F4 4F 03 A9 FD 7B 04 A9");
    if (fire) MSHookFunction((void*)fire, (void*)h_fire, (void**)&o_fire);

    // Pickup RPC server-side entry, 3.2.0 sig.
    g_pickup = (PickupFn)find_pattern("FF 83 01 D1 FC 67 04 A9 FA 67 05 A9 F8 67 06 A9");

    pthread_t th;
    pthread_create(&th, nullptr, tick_loop, nullptr);
}

} // namespace iw
