// SPDX-FileCopyrightText: 2026 Syncer contributors
// SPDX-License-Identifier: GPL-2.0-or-later
#import "gui/macOS/trayaccountpopup/nctraypopup.h"
#import "gui/macOS/trayaccountpopup/ncactionrow.h"
#import "gui/macOS/trayaccountpopup/trayaccountpopupmetrics.h"
#include <QStringList>

static void collectTitles(NSView *view, QStringList &titles, const QString &click)
{
    if ([view isKindOfClass:NSBox.class] && ((NSBox *)view).boxType == NSBoxSeparator) {
        const auto frame = [view alignmentRectForFrame:view.frame];
        const auto bounds = view.superview.bounds;
        const bool evenlySpaced = NSMinY(frame) == kAccountHoverVerticalMargin
            && NSHeight(bounds) - NSMaxY(frame) == kAccountHoverVerticalMargin;
        titles.append(evenlySpaced ? QStringLiteral("|") : QStringLiteral("divider margins %1 and %2").arg(NSMinY(frame)).arg(NSHeight(bounds) - NSMaxY(frame)));
        return;
    }
    if ([view isKindOfClass:NCActionRow.class]) {
        for (NSView *child in view.subviews) {
            if ([child isKindOfClass:NSTextField.class]) {
                titles.append(QString::fromNSString(((NSTextField *)child).stringValue));
                if (!click.isEmpty() && titles.last() == click) {
                    [view mouseUp:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:NSZeroPoint
                                              modifierFlags:0 timestamp:0 windowNumber:0 context:nil
                                              eventNumber:0 clickCount:1 pressure:0]];
                }
            }
        }
        return;
    }
    for (NSView *child in view.subviews) {
        collectTitles(child, titles, click);
    }
}

QStringList syncerMenuTitles(const QString &click)
{
    NCTrayPopup *popup = [[NCTrayPopup alloc] init];
    [popup populate];
    [popup.contentView layoutSubtreeIfNeeded];
    QStringList titles;
    collectTitles(popup.contentView, titles, click);
    return titles;
}
