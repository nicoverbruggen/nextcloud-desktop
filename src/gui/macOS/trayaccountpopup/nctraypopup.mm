/*
 * Modified by the Syncer project on 2026-12-30.
 * SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#import "nctraypopup.h"

#import "ncaccountactionspopup.h"
#import "ncactionrow.h"
#import "ncalertboxrow.h"
#import "ncspacerview.h"
#import "trayaccountpopupimageutils.h"
#import "trayaccountpopupmetrics.h"
#import "trayaccountpopupviewutils.h"

#include "config.h"
#include "guiutility.h"
#include "systray.h"
#include "tray/trayactivationpolicy.h"
#include "tray/usermodel.h"

#include <QCoreApplication>
#include <QCursor>
#include <QVariantMap>

static_assert(__has_feature(objc_arc), "nctraypopup requires ARC.");

using namespace OCC::Mac::TrayPopupImageUtils;
using namespace OCC::Mac::TrayPopupViewUtils;

@implementation NCTrayPopup {
    NSStackView *_stack;
    NCAccountActionsPopup *_accountActionsPopup;
    NCAccountRow *_activeAccountRow;
    id _mouseDownMonitor;
    OCC::TrayActivationPolicy _activationPolicy;
}

- (instancetype)init
{
    self = [super initWithContentRect:NSMakeRect(0, 0, kPopupWidth, 120)
                            styleMask:NSWindowStyleMaskBorderless
                              backing:NSBackingStoreBuffered
                                defer:NO];
    if (!self) return nil;

    // AppKit can deactivate the app before Qt reports a status-item click. Keep
    // the panel visible so resignKeyWindow can leave that click for Qt to close.
    self.hidesOnDeactivate = NO;
    _stack = configurePopupPanel(self);
    __unsafe_unretained NCTrayPopup *popup = self;
    // Capture visibility before AppKit changes the key window for this press.
    _mouseDownMonitor =
        [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown
                                              handler:^NSEvent *(NSEvent *event) {
                                                  popup->_activationPolicy.recordMouseDown(static_cast<quint64>(event.eventNumber), popup.visible);
                                                  return event;
                                              }];
    return self;
}

- (BOOL)canBecomeKeyWindow { return YES; }

- (void)dealloc
{
    [NSEvent removeMonitor:_mouseDownMonitor];
}

- (BOOL)wasVisibleAtMouseDownForEvent:(NSEvent *)event
{
    return event && _activationPolicy.popupWasVisibleAtMouseDown(static_cast<quint64>(event.eventNumber));
}

- (void)resignKeyWindow
{
    const auto wasVisible = self.visible;
    [super resignKeyWindow];
    [_accountActionsPopup orderOut:nil];
    [self clearActiveAccountRow];
    // Let the tray activation close the popup when focus moves to the icon.
    if (OCC::TrayActivationPolicy::keepPopupOpenOnFocusLoss(wasVisible, OCC::Systray::instance()->geometry(), QCursor::pos())) {
        return;
    }
    [self orderOut:nil];
    OCC::Systray::instance()->setIsOpen(false);
}

- (void)closeAllPopups
{
    [_accountActionsPopup orderOut:nil];
    [self clearActiveAccountRow];
    [self orderOut:nil];
    OCC::Systray::instance()->setIsOpen(false);
}

- (void)closeAccountActionsPopup
{
    [_accountActionsPopup orderOut:nil];
    [self clearActiveAccountRow];
}

- (void)clearActiveAccountRow
{
    [_activeAccountRow setPersistentHighlight:NO];
    _activeAccountRow = nil;
}

/** @brief Adds a root action that pauses or resumes every classic synchronization folder. */
- (void)addSyncControlRowPausing:(BOOL)pausesSync
{
    __unsafe_unretained NCTrayPopup *weakSelf = self;
#ifdef SYNCER
    const auto syncControlTitle = pausesSync ? OCC::Systray::tr("Pause Sync") : OCC::Systray::tr("Resume Sync");
#else
    const auto syncControlTitle = pausesSync
        ? OCC::Systray::tr("Pause sync for all")
        : OCC::Systray::tr("Resume sync for all");
#endif
    addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:syncControlTitle.toNSString()
                                                                  width:kPopupWidth
                                                                enabled:YES
                                                                 action:^{
        [weakSelf closeAllPopups];
        OCC::Systray::instance()->setSyncIsPaused(pausesSync);
    } hoverAction:^(NSView *) {
        [weakSelf closeAccountActionsPopup];
    }]);
}

- (NCAccountRow *)makeRowForIndex:(int)index
                             name:(NSString *)name
                           server:(NSString *)server
                           avatar:(NSImage *)avatar
                  syncStatusImage:(NSImage *)syncStatusImage
{
    NSImageView *avatarView = [[NSImageView alloc] init];
    avatarView.image = avatar != nil ? avatar : [NSImage imageWithSystemSymbolName:@"person.circle.fill"
                                                            accessibilityDescription:nil];
    avatarView.wantsLayer = YES;
    avatarView.layer.cornerRadius = kAvatarSize / 2.0;
    avatarView.layer.masksToBounds = YES;
    avatarView.imageScaling = NSImageScaleProportionallyUpOrDown;
    avatarView.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *nameLabel = [NSTextField labelWithString:name];
    nameLabel.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    nameLabel.textColor = NSColor.labelColor;
    nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    nameLabel.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *serverLabel = [NSTextField labelWithString:server];
    serverLabel.font = [NSFont systemFontOfSize:11];
    serverLabel.textColor = NSColor.secondaryLabelColor;
    serverLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    serverLabel.translatesAutoresizingMaskIntoConstraints = NO;

    NCAccountRow *row = [[NCAccountRow alloc] init];
    row.userIndex = index;
    row.popupDelegate = self;

    NSImageView *statusView = [[NSImageView alloc] init];
    statusView.image = syncStatusImage;
    statusView.translatesAutoresizingMaskIntoConstraints = NO;

    NSImageView *chevron = [[NSImageView alloc] init];
    chevron.image = [[NSImage imageWithSystemSymbolName:@"chevron.right" accessibilityDescription:nil]
        imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:11 weight:NSFontWeightMedium]];
    chevron.contentTintColor = NSColor.tertiaryLabelColor;
    chevron.translatesAutoresizingMaskIntoConstraints = NO;

    [row addSubview:avatarView];
    [row addSubview:nameLabel];
    [row addSubview:serverLabel];
    [row addSubview:statusView];
    [row addSubview:chevron];

    [NSLayoutConstraint activateConstraints:@[
        [avatarView.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:kHPad],
        [avatarView.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [avatarView.widthAnchor constraintEqualToConstant:kAvatarSize],
        [avatarView.heightAnchor constraintEqualToConstant:kAvatarSize],

        [nameLabel.leadingAnchor constraintEqualToAnchor:avatarView.trailingAnchor constant:10],
        [nameLabel.topAnchor constraintEqualToAnchor:row.topAnchor constant:9],
        [nameLabel.trailingAnchor constraintLessThanOrEqualToAnchor:statusView.leadingAnchor constant:-8],

        [serverLabel.leadingAnchor constraintEqualToAnchor:nameLabel.leadingAnchor],
        [serverLabel.topAnchor constraintEqualToAnchor:nameLabel.bottomAnchor constant:2],
        [serverLabel.trailingAnchor constraintLessThanOrEqualToAnchor:statusView.leadingAnchor constant:-8],

        [chevron.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-kHPad],
        [chevron.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [chevron.widthAnchor constraintEqualToConstant:8],
        [chevron.heightAnchor constraintEqualToConstant:13],

        [statusView.trailingAnchor constraintEqualToAnchor:chevron.leadingAnchor constant:-8],
        [statusView.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [statusView.widthAnchor constraintEqualToConstant:18],
        [statusView.heightAnchor constraintEqualToConstant:18],

        [row.heightAnchor constraintEqualToConstant:kRowHeight],
        [row.widthAnchor constraintEqualToConstant:kPopupWidth],
    ]];

    const auto labelAvailableWidth = kPopupWidth - kHPad - kAvatarSize - 10.0 - 8.0 - 18.0 - 8.0 - 8.0 - kHPad;
    if (labelLikelyClipsText(nameLabel, name, labelAvailableWidth) || labelLikelyClipsText(serverLabel, server, labelAvailableWidth)) {
        setSharedToolTip(menuRowToolTipText(name, server, nil), @[row, nameLabel, serverLabel]);
    }

    return row;
}

- (void)addActionSeparator
{
#ifdef SYNCER
    [_stack addArrangedSubview:popupSeparator(kPopupWidth, kAccountHoverVerticalMargin)];
#else
    NSBox *sep = [[NSBox alloc] init];
    sep.boxType = NSBoxSeparator;
    sep.translatesAutoresizingMaskIntoConstraints = NO;
    [_stack addArrangedSubview:sep];
    [sep.widthAnchor constraintEqualToConstant:kPopupWidth].active = YES;
#endif
}

#ifdef SYNCER
- (void)addFileActionsForUserIndex:(int)index
{
    const auto user = OCC::UserModel::instance()->user(index);
    if (!user) {
        return;
    }
    const auto account = user->accountState();
    const auto files = account ? account->findApp(QStringLiteral("files")) : nullptr;
    const auto url = files ? files->url() : QUrl();
    const auto canOpen = url.isValid() && !url.host().isEmpty() && (url.scheme() == "https" || url.scheme() == "http");
    __unsafe_unretained NCTrayPopup *weakSelf = self;
    const auto closeSubmenu = ^(NSView *) { [weakSelf closeAccountActionsPopup]; };
    addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:QCoreApplication::translate("TrayFoldersMenuButton", "Reveal in Finder").toNSString()
                                                                 width:kPopupWidth
                                                               enabled:user->hasLocalFolder()
                                                                action:^{
        [weakSelf openLocalFolderForIndex:index];
    } hoverAction:closeSubmenu]);
    addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:OCC::Systray::tr("Open in Browser").toNSString()
                                                                 width:kPopupWidth
                                                               enabled:canOpen
                                                                action:^{
        [weakSelf closeAllPopups];
        OCC::Utility::openBrowser(url);
    } hoverAction:closeSubmenu]);
}
#endif

- (void)populate
{
    [_accountActionsPopup orderOut:nil];
    [self clearActiveAccountRow];

    clearStack(_stack);

    __unsafe_unretained NCTrayPopup *weakSelf = self;
    OCC::UserModel *model = OCC::UserModel::instance();
    addOwnedArrangedSubview(_stack, [[NCSpacerView alloc] initWithHeight:kTopPadding]);
    for (int i = 0; i < model->rowCount(); ++i) {
        const QModelIndex idx = model->index(i);
        NSString *name   = model->data(idx, OCC::UserModel::NameRole).toString().toNSString();
        NSString *server = model->data(idx, OCC::UserModel::ServerRole).toString().toNSString();
        NSImage *avatar = nsImageFromQImage(model->avatarForRow(i));
        NSImage *syncStatus = nsImageFromQImage(model->syncStatusIconForRow(i));
        const auto accountAlert = model->data(idx, OCC::UserModel::AccountAlertRole).toMap();
        [_stack addArrangedSubview:[self makeRowForIndex:i
                                                    name:name
                                                  server:server
                                                  avatar:avatar
                                         syncStatusImage:syncStatus]];
        const auto accountAlertTitle = accountAlert.value(QStringLiteral("title")).toString();
        if (!accountAlertTitle.isEmpty()) {
            addOwnedArrangedSubview(_stack, [[NCAlertBoxRow alloc] initWithTitle:accountAlertTitle.toNSString()
                                                                          action:^{
                [self openActivitiesForIndex:i];
            } hoverAction:^(NSView *) {
                [self closeAccountActionsPopup];
            }]);
        }
    }

    if (model->rowCount() > 0) {
        [self addActionSeparator];
    }
#ifdef SYNCER
    if (model->rowCount() == 0) {
        addOwnedArrangedSubview(_stack, [[NCSpacerView alloc] initWithHeight:kActionVerticalPadding]);
    }
#else
    addOwnedArrangedSubview(_stack, [[NCSpacerView alloc] initWithHeight:kActionVerticalPadding]);

    if (OCC::Systray::instance()->enableAddAccount()) {
        addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:OCC::Systray::tr("Add account").toNSString()
                                                                      width:kPopupWidth
                                                                    enabled:YES
                                                                     action:^{
            [weakSelf orderOut:nil];
            OCC::Systray::instance()->setIsOpen(false);
            OCC::Systray::instance()->openAccountWizard();
        } hoverAction:^(NSView *) {
            [weakSelf closeAccountActionsPopup];
        }]);
    }
#endif

    const auto syncControlState = OCC::Systray::instance()->syncControlState();
    switch (syncControlState) {
    case OCC::Systray::SyncControlState::Pause:
        [self addSyncControlRowPausing:YES];
        break;
    case OCC::Systray::SyncControlState::Resume:
        [self addSyncControlRowPausing:NO];
        break;
    case OCC::Systray::SyncControlState::PauseAndResume:
        [self addSyncControlRowPausing:YES];
        [self addSyncControlRowPausing:NO];
        break;
    case OCC::Systray::SyncControlState::Unavailable:
        break;
    }

#ifdef SYNCER
    if (syncControlState != OCC::Systray::SyncControlState::Unavailable) {
        [self addActionSeparator];
    }
    const auto index = model->rowCount() == 1 ? 0 : model->currentUserId();
    if (model->user(index)) {
        [self addFileActionsForUserIndex:index];
        [self addActionSeparator];
    }
#endif

    addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:OCC::Systray::tr("Settings").toNSString()
                                                                 width:kPopupWidth
                                                               enabled:YES
                                                                action:^{
        [weakSelf orderOut:nil];
        OCC::Systray::instance()->setIsOpen(false);
        OCC::Systray::instance()->openSettings();
    } hoverAction:^(NSView *) {
        [weakSelf closeAccountActionsPopup];
    }]);
    addOwnedArrangedSubview(_stack, [[NCActionRow alloc] initWithTitle:OCC::Systray::tr("Quit").toNSString()
                                                                 width:kPopupWidth
                                                               enabled:YES
                                                                action:^{
        OCC::Systray::instance()->shutdown();
    } hoverAction:^(NSView *) {
        [weakSelf closeAccountActionsPopup];
    }]);
    addOwnedArrangedSubview(_stack, [[NCSpacerView alloc] initWithHeight:kActionVerticalPadding]);

    [self.contentView layoutSubtreeIfNeeded];
    NSRect frame = self.frame;
    frame.size.height = _stack.fittingSize.height;
    [self setFrame:frame display:NO];
    [self invalidateShadow];
}

- (void)onAccountRowClicked:(int)index
{
    [self openActivitiesForIndex:index];
}

- (void)onAccountRowHovered:(NCAccountRow *)row
{
    if (!_accountActionsPopup) {
        _accountActionsPopup = [[NCAccountActionsPopup alloc] init];
    }

    if (_activeAccountRow != row) {
        [self clearActiveAccountRow];
        _activeAccountRow = row;
        [_activeAccountRow setPersistentHighlight:YES];
    }

    [_accountActionsPopup populateForUserIndex:row.userIndex owner:self];

    positionPopupFromRow(_accountActionsPopup, row);
    [_accountActionsPopup orderFront:nil];
}

- (void)openActivitiesForIndex:(int)index
{
    [_accountActionsPopup orderOut:nil];
    [self orderOut:nil];
    OCC::Systray::instance()->setIsOpen(false);
    OCC::Systray::instance()->showActivitiesWindow(index);
}

- (void)openLocalFolderForIndex:(int)index
{
    [_accountActionsPopup orderOut:nil];
    [self orderOut:nil];
    OCC::Systray::instance()->setIsOpen(false);

    auto userModel = OCC::UserModel::instance();
    userModel->setCurrentUserId(index);
    auto user = userModel->currentUser();
    if (!user) {
        return;
    }

    if (user->hasLocalFolder()) {
        userModel->openCurrentAccountLocalFolder();
    }
#ifdef BUILD_FILE_PROVIDER_MODULE
    else if (user->hasFileProvider()) {
        userModel->openCurrentAccountFileProviderDomain();
    }
#endif
}

- (void)reconnectForIndex:(int)index
{
    [self closeAllPopups];

    if (auto userModel = OCC::UserModel::instance()) {
        userModel->login(index);
    }
}

- (void)openAssistantForIndex:(int)index
{
    [_accountActionsPopup orderOut:nil];
    [self orderOut:nil];
    OCC::Systray::instance()->showAssistantWindow(index);
}

- (void)openSearchForIndex:(int)index
{
    [_accountActionsPopup orderOut:nil];
    [self orderOut:nil];
    OCC::Systray::instance()->showSearchWindow(index);
}

- (void)openOnlineStatusForIndex:(int)index
{
    [_accountActionsPopup orderOut:nil];
    [self orderOut:nil];
    OCC::Systray::instance()->setIsOpen(false);
    OCC::Systray::instance()->showUserStatusWindow(index);
}

@end
