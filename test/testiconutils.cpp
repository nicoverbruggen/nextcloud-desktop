/*
 * Modified by the Syncer project on 2026-12-28, 2026-12-30.
 * SPDX-FileCopyrightText: 2021 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include <QTest>

#include "config.h"
#include "iconutils.h"
#include "logger.h"
#include "theme.h"

#include <QStandardPaths>

class TestIconUtils : public QObject
{
    Q_OBJECT

public:
    TestIconUtils()
    {
        Q_INIT_RESOURCE(resources);
        Q_INIT_RESOURCE(theme);
    }

private Q_SLOTS:
    void initTestCase()
    {
        OCC::Logger::instance()->setLogFlush(true);
        OCC::Logger::instance()->setLogDebug(true);

        QStandardPaths::setTestModeEnabled(true);
    }

#ifdef SYNCER
    void testBundledFolderStatusIcons()
    {
        using OCC::SyncResult;
        const auto *theme = OCC::Theme::instance();
        const auto check = [theme](SyncResult::Status status, const QString &name) {
            const QIcon expected(QStringLiteral(":/client/theme/colored/%1.svg").arg(name));
            const auto actual = theme->folderStateIcon(status);
            QVERIFY(!actual.isMask());
            for (const auto scale : {1.0, 2.0}) {
                const auto image = expected.pixmap(QSize(24, 24), scale).toImage();
                QVERIFY(!image.isNull());
                QCOMPARE(actual.pixmap(QSize(24, 24), scale).toImage(), image);
            }
        };
        check(SyncResult::Paused, QStringLiteral("pause"));
        check(SyncResult::Success, QStringLiteral("ok"));
        check(SyncResult::SyncRunning, QStringLiteral("sync"));
        check(SyncResult::Problem, QStringLiteral("warning"));
        check(SyncResult::SetupError, QStringLiteral("offline"));
        check(SyncResult::Error, QStringLiteral("error"));
    }
#endif

#ifdef Q_OS_MACOS
    void testMenuBarStatusIcons()
    {
        const auto *theme = OCC::Theme::instance();
        const auto icons = QList<QIcon>{
            theme->syncStateIcon(OCC::SyncResult::Success, true),
            theme->syncStateIcon(OCC::SyncResult::SyncRunning, true),
            theme->syncStateIcon(OCC::SyncResult::Paused, true),
            theme->syncStateIcon(OCC::SyncResult::Problem, true),
            theme->syncStateIcon(OCC::SyncResult::Error, true),
            theme->folderOfflineIcon(true),
        };
        for (const auto side : {16, 32}) {
            auto images = QList<QImage>{};
            for (const auto &icon : icons) {
                QVERIFY(icon.isMask());
                const auto image = icon.pixmap(QSize(side, side), 1.0).toImage();
                QVERIFY(!image.isNull());
                QVERIFY(image.hasAlphaChannel());
                QVERIFY(!images.contains(image));
                images.append(image);
            }
        }
        QVERIFY(!theme->syncStateIcon(OCC::SyncResult::Success, false).isMask());
    }
#endif

    void testDrawSvgWithCustomFillColor()
    {
        const QString blackSvgDirPath{QString{OCC::Theme::themePrefix} + QStringLiteral("black")};
        const QDir blackSvgDir(blackSvgDirPath);
        const QStringList blackImages = blackSvgDir.entryList(QStringList("*.svg"));

        Q_ASSERT(!blackImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::drawSvgWithCustomFillColor(blackSvgDirPath + QStringLiteral("/") + blackImages.at(0), QColorConstants::Svg::red).isNull());

        QVERIFY(!OCC::Ui::IconUtils::drawSvgWithCustomFillColor(blackSvgDirPath + QStringLiteral("/") + blackImages.at(0), QColorConstants::Svg::green).isNull());

        const auto imageFromZeroWidthRequest = OCC::Ui::IconUtils::drawSvgWithCustomFillColor(
            blackSvgDirPath + QStringLiteral("/") + blackImages.at(0),
            QColorConstants::Svg::green,
            nullptr,
            QSize(0, 24));
        QVERIFY(!imageFromZeroWidthRequest.isNull());

        const QString whiteSvgDirPath{QString{OCC::Theme::themePrefix} + QStringLiteral("white")};
        const QDir whiteSvgDir(whiteSvgDirPath);
        const QStringList whiteImages = whiteSvgDir.entryList(QStringList("*.svg"));

        Q_ASSERT(!whiteImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::drawSvgWithCustomFillColor(whiteSvgDirPath + QStringLiteral("/") + whiteImages.at(0), QColorConstants::Svg::blue).isNull());
    }

    void testCreateSvgPixmapWithCustomColor()
    {
        const QDir blackSvgDir(QString(QString{OCC::Theme::themePrefix}) + QStringLiteral("black"));
        const QStringList blackImages = blackSvgDir.entryList(QStringList("*.svg"));

        QVERIFY(!blackImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(blackImages.at(0), QColorConstants::Svg::red).isNull());

        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(blackImages.at(0), QColorConstants::Svg::green).isNull());

        const QDir whiteSvgDir(QString(QString{OCC::Theme::themePrefix}) + QStringLiteral("white"));
        const QStringList whiteImages = whiteSvgDir.entryList(QStringList("*.svg"));
        
        QVERIFY(!whiteImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(whiteImages.at(0), QColorConstants::Svg::blue).isNull());
    }

    void testCreateSvgPixmapWithWizardSyncOptionIcons()
    {
        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(QStringLiteral("folder.svg"), QColor(QStringLiteral("#111111"))).isNull());
        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(QStringLiteral("sync.svg"), QColor(QStringLiteral("#111111"))).isNull());
        QVERIFY(!OCC::Ui::IconUtils::createSvgImageWithCustomColor(QStringLiteral("wizard-files.svg"), QColor(QStringLiteral("#111111"))).isNull());
    }

    void testPixmapForBackground()
    {
        const QDir blackSvgDir(QString(QString{OCC::Theme::themePrefix}) + QStringLiteral("black"));
        const QStringList blackImages = blackSvgDir.entryList(QStringList("*.svg"));

        const QDir whiteSvgDir(QString(QString{OCC::Theme::themePrefix}) + QStringLiteral("white"));
        const QStringList whiteImages = whiteSvgDir.entryList(QStringList("*.svg"));

        QVERIFY(!blackImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::pixmapForBackground(whiteImages.at(0), QColor("blue")).isNull());

        QVERIFY(!whiteImages.isEmpty());

        QVERIFY(!OCC::Ui::IconUtils::pixmapForBackground(blackImages.at(0), QColor("yellow")).isNull());
    }
};

QTEST_MAIN(TestIconUtils)
#include "testiconutils.moc"
