/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtGraphs as Graphs
import org.kde.kirigami as Kirigami

Graphs.AreaSeries {
    id: root

    required property color seriesColor
    required property int xSection
    required property int ySection
    required property var model

    color: Qt.alpha(seriesColor, 0.25)
    borderWidth: 0

    upperSeries: Graphs.SplineSeries {
        id: areaSpline

        Graphs.XYModelMapper {
            orientation: Qt.Horizontal
            xSection: root.xSection
            ySection: root.ySection
            model: root.model
            series: areaSpline
        }
    }
}
