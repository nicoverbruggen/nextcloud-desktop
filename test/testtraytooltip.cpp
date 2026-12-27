/*
 * SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "../src/gui/tray/traytooltip.h"

#include <initializer_list>
#include <string_view>

struct RecordingTray
{
    std::string_view last;
    int writes = 0;

    auto toolTip() const { return last; }
    void setToolTip(std::string_view text)
    {
        last = text;
        ++writes;
    }
};

int main()
{
#ifdef __APPLE__
    unsetenv("NEXTCLOUD_DISABLE_TRAY_TOOLTIP");
#endif
    auto tray = RecordingTray{};
    for (const auto text : {"Signing in", "Syncing 1%", "Syncing 2%", "Syncing 2%", "Paused", "Disconnected", "Done"}) {
        OCC::setTrayStatusToolTip(tray, std::string_view(text));
    }
#ifdef __APPLE__
    if (tray.writes != 0 || !tray.last.empty()) {
        return 1;
    }
    setenv("NEXTCLOUD_DISABLE_TRAY_TOOLTIP", "1", 1);
    OCC::setTrayStatusToolTip(tray, "Syncing");
    setenv("NEXTCLOUD_DISABLE_TRAY_TOOLTIP", "0", 1);
    OCC::setTrayStatusToolTip(tray, "Done");
    OCC::setTrayStatusToolTip(tray, "Done");
    OCC::setTrayStatusToolTip(tray, "Paused");
    return tray.writes == 2 && tray.last == "Paused" ? 0 : 2;
#else
    return tray.writes == 7 && tray.last == "Done" ? 0 : 3;
#endif
}
