/*
 * Modified by the Syncer project on 2026-12-30.
 * SPDX-FileCopyrightText: 2026 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: CC0-1.0
 *
 * This software is in the public domain, furnished "as is", without technical
 * support, and with no warranty, express or implied, as to its usefulness for
 * any purpose.
 */

#include <QtTest>

#include "config.h"
#include "systray.h"
#ifdef SYNCER
#include <QDesktopServices>
QStringList syncerMenuTitles(const QString &click = {});
#endif

#include "systraysynccontroltesthelper.h"

using namespace OCC;

class TestSystraySyncControlMacOS : public QObject
{
    Q_OBJECT

    SystraySyncControlTestHelper _helper;

#ifdef SYNCER
    QUrl _openedUrl;

    static QStringList expectedMenu(QStringList controls)
    {
        const auto divider = QStringLiteral("|");
        return QStringList{divider} + controls
            + QStringList{divider, QStringLiteral("Reveal in Finder"), Systray::tr("Open in Browser"), divider, Systray::tr("Settings"), Systray::tr("Quit")};
    }

public Q_SLOTS:
    void recordUrl(const QUrl &url)
    {
        _openedUrl = url;
    }
#endif

private Q_SLOTS:
    void initTestCase()
    {
        QVERIFY(_helper.initialize());
    }

    void cleanupTestCase()
    {
        _helper.cleanup();
    }

#ifdef SYNCER
    void openFilesInBrowserUsesTheServerUrl()
    {
        const auto account = AccountManager::instance()->accounts().first();
        const auto title = Systray::tr("Open in Browser");
        QDesktopServices::setUrlHandler("https", this, "recordUrl");
        const auto cleanup = qScopeGuard([] {
            QDesktopServices::unsetUrlHandler("https");
        });
        const auto filesUrl = QStringLiteral("https://one.example.com/cloud/index.php/apps/files/");
        const auto photos = QJsonObject{{"id", "photos"}, {"name", "Files"}};
        const auto files = QJsonObject{{"id", "files"}, {"name", "Bestanden"}, {"href", filesUrl}};
        const auto response = QJsonDocument(QJsonObject{{"ocs", QJsonObject{{"data", QJsonArray{photos, files}}}}});
        QVERIFY(QMetaObject::invokeMethod(account.data(), "slotNavigationAppsFetched", Q_ARG(QJsonDocument, response), Q_ARG(int, 200)));
        QVERIFY(syncerMenuTitles(title).contains(title));
        QCOMPARE(_openedUrl, QUrl(filesUrl));
        QVERIFY(account->findApp(QStringLiteral("photos")));
        const auto noFiles = QJsonDocument(QJsonObject{{"ocs", QJsonObject{{"data", QJsonArray{photos}}}}});
        QVERIFY(QMetaObject::invokeMethod(account.data(), "slotNavigationAppsFetched", Q_ARG(QJsonDocument, noFiles), Q_ARG(int, 200)));
        _openedUrl.clear();
        QVERIFY(syncerMenuTitles(title).contains(title));
        QVERIFY(_openedUrl.isEmpty());
    }
#endif

    void globalControlIsUnavailableWithoutClassicFoldersAndPausesAndResumesAllFolders()
    {
        const auto systray = Systray::instance();

        // An account without classic folders is also the state used by a File Provider-only client.
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Unavailable);

        QVERIFY(_helper.addClassicFolders());
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Pause);
#ifdef SYNCER
        QCOMPARE(syncerMenuTitles(), expectedMenu({Systray::tr("Pause Sync")}));
#endif

        systray->setSyncIsPaused(true);

        QVERIFY(_helper.firstFolder()->syncPaused());
        QVERIFY(_helper.secondFolder()->syncPaused());
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Resume);
#ifdef SYNCER
        QCOMPARE(syncerMenuTitles(), expectedMenu({Systray::tr("Resume Sync")}));
#endif

        systray->setSyncIsPaused(false);

        QVERIFY(!_helper.firstFolder()->syncPaused());
        QVERIFY(!_helper.secondFolder()->syncPaused());
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Pause);
    }

    void partiallyPausedFoldersCanPauseAndResumeAll()
    {
        const auto systray = Systray::instance();

        _helper.firstFolder()->setSyncPaused(true);
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::PauseAndResume);
#ifdef SYNCER
        QCOMPARE(syncerMenuTitles(), expectedMenu({Systray::tr("Pause Sync"), Systray::tr("Resume Sync")}));
#endif

        systray->setSyncIsPaused(false);
        QVERIFY(!_helper.firstFolder()->syncPaused());
        QVERIFY(!_helper.secondFolder()->syncPaused());
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Pause);

        _helper.firstFolder()->setSyncPaused(true);
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::PauseAndResume);

        systray->setSyncIsPaused(true);
        QVERIFY(_helper.firstFolder()->syncPaused());
        QVERIFY(_helper.secondFolder()->syncPaused());
        QVERIFY(systray->syncControlState() == Systray::SyncControlState::Resume);
    }
};

QTEST_MAIN(TestSystraySyncControlMacOS)
#include "testsystraysynccontrolmacos.moc"
