// SPDX-FileCopyrightText: 2026 Syncer contributors
// SPDX-License-Identifier: GPL-2.0-or-later

#include <QCoreApplication>
#include <QImage>
#include <QPainter>
#include <QSvgRenderer>

// GenerateIconsUtils invokes the converter as -w WIDTH -h HEIGHT INPUT -o OUTPUT.
int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const auto args = app.arguments();
    if (args.size() != 8 || args[1] != "-w" || args[3] != "-h" || args[6] != "-o") {
        return 1;
    }

    QSvgRenderer svg(args[5]);
    QImage png(args[2].toInt(), args[4].toInt(), QImage::Format_ARGB32_Premultiplied);
    if (!svg.isValid() || png.isNull()) {
        return 1;
    }

    png.fill(Qt::transparent);
    QPainter painter(&png);
    svg.render(&painter);
    painter.end();
    return png.save(args[7], "PNG") ? 0 : 1;
}
