/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

// The line and labels need to be positioned at arbitrary coordinates,
// so use Item here instead of Layout objects.
Item {
    id: root

    required property real graphMarginLeft
    required property real graphMarginRight
    required property real graphMarginBottom
    required property real graphMarginTop

    required property real graphVisualMinX
    required property real graphVisualMaxX

    required property int invalidUnit
    required property int displayTemperatureUnit

    required property real graphHovered

    required property int maxPointIndex
    required property real maxPointDateX
    required property real maxPointValueY

    required property int minPointIndex
    required property real minPointDateX
    required property real minPointValueY

    required property var forecastDefinition

    readonly property real labelMaxHeight: Math.max(minLabel.height, maxLabel.height)

    function pointX(timestamp, labelWidth) {
        const plotWidth = width - graphMarginLeft - graphMarginRight;

        if (plotWidth <= 0 || graphVisualMaxX <= graphVisualMinX) {
            return 0;
        }

        const ratio = (timestamp - graphVisualMinX) / (graphVisualMaxX - graphVisualMinX);
        const pointX = graphMarginLeft + ratio * plotWidth;

        return Math.max(0, Math.min(pointX - labelWidth / 2, width - labelWidth));
    }

    function pointY(value, labelHeight) {
        const plotHeight = height - graphMarginTop - graphMarginBottom;
        const pointY = graphMarginTop + (1 - value / 100) * plotHeight;

        return pointY - labelHeight - Kirigami.Units.smallSpacing;
    }

    PlasmaComponents.Label {
        id: minLabel

        x: root.pointX(root.minPointDateX, width)
        y: root.pointY(root.minPointValueY, height)

        font: Kirigami.Theme.smallFont

        visible: !root.graphHovered && root.minPointIndex >= 0 && root.minPointDateX >= root.graphVisualMinX && root.minPointDateX <= root.graphVisualMaxX

        text: !!root.forecastDefinition.labelTextFunc ? root.forecastDefinition.minMaxTextFunc(root.minPointIndex) : ""
    }

    PlasmaComponents.Label {
        id: maxLabel

        x: root.pointX(root.maxPointDateX, width)
        y: root.pointY(root.maxPointValueY, height)

        font: Kirigami.Theme.smallFont

        visible: !root.graphHovered && root.maxPointIndex >= 0 && root.maxPointDateX >= root.graphVisualMinX && root.maxPointDateX <= root.graphVisualMaxX

        text: !!root.forecastDefinition.labelTextFunc ? root.forecastDefinition.minMaxTextFunc(root.maxPointIndex) : ""
    }
}
