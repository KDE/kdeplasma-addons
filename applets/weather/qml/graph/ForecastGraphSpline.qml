/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtGraphs as Graphs
import org.kde.kirigami as Kirigami

Graphs.SplineSeries {
    id: root

    required property color seriesColor
    required property int xSection
    required property int ySection
    required property var model

    required property int selectedIndex
    required property bool graphHovered
    required property int highestIndex
    required property int lowestIndex

    signal pointSelected(real x, real y)
    signal pointHighest(real x, real y)
    signal pointLowest(real x, real y)

    width: 3
    color: seriesColor

    function emitHighestPoint() {
        if (root.highestIndex < 0 || root.highestIndex >= root.count) {
            return;
        }

        const point = root.at(root.highestIndex);
        root.pointHighest(point.x, point.y);
    }

    function emitLowestPoint() {
        if (root.lowestIndex < 0 || root.lowestIndex >= root.count) {
            return;
        }

        const point = root.at(root.lowestIndex);
        root.pointLowest(point.x, point.y);
    }

    onHighestIndexChanged: emitHighestPoint()
    onLowestIndexChanged: emitLowestPoint()

    pointDelegate: Item {
        id: delegate

        property real pointValueX
        property real pointValueY
        property int pointIndex

        property bool pointSelected: root.selectedIndex === delegate.pointIndex && root.graphHovered

        onPointSelectedChanged: {
            if (pointSelected) {
                root.pointSelected(pointValueX, pointValueY);
            }
        }
    }

    Graphs.XYModelMapper {
        orientation: Qt.Horizontal
        xSection: root.xSection
        ySection: root.ySection
        model: root.model
        series: root
    }

    Component.onCompleted: {
        emitHighestPoint();
        emitLowestPoint();
    }
}
