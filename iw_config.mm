// iw_config.mm
#include "iw_core.h"
#include <Foundation/Foundation.h>

namespace iw {

static std::string cfg_path() {
    NSArray* dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectoryDomainMask, NSUserDomainMask, YES);
    std::string p = [[dirs firstObject] UTF8String];
    return p + "/ildarware.cfg";
}

void config_save() {
    FILE* f = fopen(cfg_path().c_str(), "w");
    if (!f) return;
    fprintf(f, "rage.silent %d\n",   (int)g.rage.silentAim);
    fprintf(f, "rage.hitchance %f\n", g.rage.hitchance);
    fprintf(f, "rage.hitbox %d\n",   (int)g.rage.hitbox);
    fprintf(f, "rage.visible %d\n",  (int)g.rage.visibleCheck);
    fprintf(f, "rage.maxdist %f\n",  g.rage.maxDistance);
    fprintf(f, "legit.enabled %d\n", (int)g.legit.enabled);
    fprintf(f, "legit.hitbox %d\n",  (int)g.legit.hitbox);
    fprintf(f, "legit.fov %f\n",     g.legit.fov);
    fprintf(f, "legit.smooth %f\n",  g.legit.smooth);
    fprintf(f, "legit.visible %d\n", (int)g.legit.visibleOnly);
    fprintf(f, "vis.boxes %d\n",     (int)g.visual.boxes);
    fprintf(f, "vis.skeletons %d\n", (int)g.visual.skeletons);
    fprintf(f, "vis.tracers %d\n",   (int)g.visual.tracers);
    fprintf(f, "vis.hp %d\n",        (int)g.visual.hp);
    fprintf(f, "vis.names %d\n",     (int)g.visual.names);
    fprintf(f, "vis.hat %d\n",       (int)g.visual.chinaHat);
    fprintf(f, "vis.fov %d\n",       (int)g.visual.showFov);
    fprintf(f, "vis.radar %d\n",     (int)g.visual.radar);
    fprintf(f, "vis.distance %d\n",  (int)g.visual.distance);
    fprintf(f, "vis.cross %d\n",     (int)g.visual.crosshair);
    fprintf(f, "vis.fps %d\n",       (int)g.visual.fpsMeter);
    fprintf(f, "misc.speed %d\n",    (int)g.misc.speedHack);
    fprintf(f, "misc.mult %f\n",     g.misc.speedMult);
    fprintf(f, "misc.pickup %d\n",   (int)g.misc.autoPickup);
    fprintf(f, "misc.antilag %d\n",  (int)g.misc.antiLag);
    fprintf(f, "misc.autosave %d\n", (int)g.misc.autoSave);
    fclose(f);
}

void config_load() {
    FILE* f = fopen(cfg_path().c_str(), "r");
    if (!f) return;
    char key[64]; float v;
    while (fscanf(f, "%63s %f\n", key, &v) == 2) {
        std::string k = key;
        if      (k=="rage.silent")   g.rage.silentAim = v!=0;
        else if (k=="rage.hitchance") g.rage.hitchance = v;
        else if (k=="rage.hitbox")   g.rage.hitbox = (Hitbox)(int)v;
        else if (k=="rage.visible")  g.rage.visibleCheck = v!=0;
        else if (k=="rage.maxdist")  g.rage.maxDistance = v;
        else if (k=="legit.enabled") g.legit.enabled = v!=0;
        else if (k=="legit.hitbox")  g.legit.hitbox = (Hitbox)(int)v;
        else if (k=="legit.fov")     g.legit.fov = v;
        else if (k=="legit.smooth")  g.legit.smooth = v;
        else if (k=="legit.visible") g.legit.visibleOnly = v!=0;
        else if (k=="vis.boxes")     g.visual.boxes = v!=0;
        else if (k=="vis.skeletons") g.visual.skeletons = v!=0;
        else if (k=="vis.tracers")   g.visual.tracers = v!=0;
        else if (k=="vis.hp")        g.visual.hp = v!=0;
        else if (k=="vis.names")     g.visual.names = v!=0;
        else if (k=="vis.hat")       g.visual.chinaHat = v!=0;
        else if (k=="vis.fov")       g.visual.showFov = v!=0;
        else if (k=="vis.radar")     g.visual.radar = v!=0;
        else if (k=="vis.distance")  g.visual.distance = v!=0;
        else if (k=="vis.cross")     g.visual.crosshair = v!=0;
        else if (k=="vis.fps")       g.visual.fpsMeter = v!=0;
        else if (k=="misc.speed")    g.misc.speedHack = v!=0;
        else if (k=="misc.mult")     g.misc.speedMult = v;
        else if (k=="misc.pickup")   g.misc.autoPickup = v!=0;
        else if (k=="misc.antilag")  g.misc.antiLag = v!=0;
        else if (k=="misc.autosave") g.misc.autoSave = v!=0;
    }
    fclose(f);
    g.misc.antiBan = true;
}

} // namespace iw
