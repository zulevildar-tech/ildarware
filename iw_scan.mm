// iw_scan.mm
#include "iw_core.h"

namespace iw {
State g;
std::vector<PlayerInfo> g_cache;
FMatrix  g_view;
Vec3     g_camLoc;
int      g_localTeam = 0;
uint64_t g_localPawn = 0;
float    g_screenW = 0, g_screenH = 0;
float    g_localYaw = 0;
int      g_fps = 0;
bool     g_armed = false;
}
