/*
 * SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include <cstdlib>
#include <string_view>

namespace OCC
{
/** Update the sync status without creating stuck macOS tooltips (nextcloud/desktop#11263). */
inline void setTrayStatusToolTip(auto &tray, const auto &text)
{
#ifdef __APPLE__
    const auto *disabled = std::getenv("NEXTCLOUD_DISABLE_TRAY_TOOLTIP");
    if (!disabled || std::string_view(disabled) != "0" || tray.toolTip() == text) {
        return;
    }
#endif
    tray.setToolTip(text);
}
}
