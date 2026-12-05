// iw_entry.mm
#include "iw_core.h"

namespace iw {
    void install_hooks();
    void install_antiban();
}
void iw_esp_start();
void iw_menu_start();

__attribute__((constructor))
static void iw_boot() {
    dispatch_async(dispatch_get_main_queue(), ^{
        iw::guard_install();
        iw::config_load();
        iw::install_antiban();
        iw::install_hooks();
        iw_esp_start();
        iw_menu_start();
    });
}
