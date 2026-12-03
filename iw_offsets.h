// iw_offsets.h
#pragma once
#include <cstdint>

// PUBG Mobile iOS, UE4 guest dump tag 3.2.0.
// Offsets drift every patch. Rescan with find_pattern() before trusting.
namespace iw::off {
    constexpr uintptr_t kUWorld          = 0x0B4C1D80;
    constexpr uintptr_t kGameInstance    = 0x01B8;
    constexpr uintptr_t kLocalPlayers    = 0x0038;
    constexpr uintptr_t kPlayerController= 0x0030;
    constexpr uintptr_t kControlRotation = 0x0068;
    constexpr uintptr_t kCameraManager   = 0x0320;
    constexpr uintptr_t kViewMatrix      = 0x00F4;
    constexpr uintptr_t kGameState       = 0x0140;
    constexpr uintptr_t kPlayerArray     = 0x0248;
    constexpr uintptr_t kPawnPrivate     = 0x0300;
    constexpr uintptr_t kRootComponent   = 0x0130;
    constexpr uintptr_t kCompToWorld     = 0x011C;
    constexpr uintptr_t kMesh            = 0x0280;
    constexpr uintptr_t kBoneSpace       = 0x0570;
    constexpr uintptr_t kMovement        = 0x0318;
    constexpr uintptr_t kMaxWalkSpeed    = 0x017C;
    constexpr uintptr_t kReplicatedLoc   = 0x0220;
    constexpr uintptr_t kPlayerState     = 0x0290;
    constexpr uintptr_t kPlayerName      = 0x0350;
    constexpr uintptr_t kTeamId          = 0x0F18;
    constexpr uintptr_t kHealth          = 0x0754;
    constexpr uintptr_t kItemArray       = 0x02A0;
    constexpr uintptr_t kItemCount       = 0x02A8;

    // Metro Royale melee whitelist, 3.2 item table. Rescan per patch.
    constexpr uint32_t kItemButterfly = 0x0BB8;
    constexpr uint32_t kItemMachete   = 0x0BB9;
    constexpr uint32_t kItemKarambit  = 0x0BBA;

    // Bone table, skeletal mesh 3.2.
    constexpr int kBoneIds[B_COUNT] = {
        66, 65, 64, 0,
        11, 12, 13, 31, 32, 33,
        41, 42, 43, 51, 52, 53
    };
}
