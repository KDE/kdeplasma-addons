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

    required property int currentPointIndex
    required property real currentPointDateX
    required property var currentPointValueY

    required property var forecastDefinition

    required property var formatter

    readonly property real timestampLabelHeight: timestampLabel.height

    Item {
        id: lineItem

        anchors.top: parent.top
        anchors.topMargin: root.graphMarginTop

        height: parent.height - timestampLabel.height - root.graphMarginTop

        x: {
            const plotWidth = parent.width - root.graphMarginLeft - root.graphMarginRight;

            if (plotWidth <= 0) {
                return root.graphMarginLeft;
            }

            if (root.graphVisualMaxX <= root.graphVisualMinX) {
                return root.graphMarginLeft;
            }

            const ratio = (root.currentPointDateX - root.graphVisualMinX) / (root.graphVisualMaxX - root.graphVisualMinX);

            let linePositionX = root.graphMarginLeft + ratio * plotWidth - cursorLine.width / 2;

            return linePositionX;
        }

        visible: root.graphHovered

        Rectangle {
            id: cursorLine
            width: 2
            height: parent.height
            color: Kirigami.Theme.highlightColor
        }
    }

    Item {
        id: dataLabel
        anchors.top: parent.top
        height: parent.height - timestampLabel.height
        implicitWidth: badge.implicitWidth

        visible: lineItem.visible

        state: lineItem.x > root.width / 2 ? "leftLabels" : "rightLabels"

        Kirigami.Badge {
            id: badge

            customColor: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(root.forecastDefinition.color, 0.15))
            customTextColor: root.forecastDefinition.color
            padding: 1

            visible: root.forecastDefinition.visible && !!root.forecastDefinition.labelTextFunc && text !== ""

            text: root.forecastDefinition.labelTextFunc ? root.forecastDefinition.labelTextFunc(root.currentPointIndex) : ""

            y: {
                const graphPlaneHeight = dataLabel.height - root.graphMarginTop - root.graphMarginBottom;

                const coefficient = 1.0 - root.currentPointValueY / 100;

                return coefficient * graphPlaneHeight + root.graphMarginTop - height / 2;
            }
        }

        states: [
            State {
                name: "rightLabels"
                AnchorChanges {
                    target: dataLabel
                    anchors.left: mirrored ? undefined : lineItem.right
                    anchors.right: mirrored ? lineItem.left : undefined
                }

                PropertyChanges {
                    dataLabel.anchors.leftMargin: mirrored ? 0 : Kirigami.Units.largeSpacing
                    dataLabel.anchors.rightMargin: mirrored ? Kirigami.Units.largeSpacing : 0
                }
            },
            State {
                name: "leftLabels"
                AnchorChanges {
                    target: dataLabel
                    anchors.right: mirrored ? undefined : lineItem.left
                    anchors.left: mirrored ? lineItem.right : undefined
                }
                PropertyChanges {
                    dataLabel.anchors.rightMargin: mirrored ? 0 : Kirigami.Units.largeSpacing
                    dataLabel.anchors.leftMargin: mirrored ? Kirigami.Units.largeSpacing : 0
                }
            }
        ]
    }

    PlasmaComponents.Label {
        id: timestampLabel
        anchors.bottom: parent.bottom
        visible: lineItem.visible
        text: {
            const timestamp = new Date(root.currentPointDateX);
            return root.formatter(timestamp);
        }

        // Center on the cursor line, then clamp within [0, root.width - width]
        // so the label shifts inward instead of overflowing the graph edges.
        x: {
            const lineCenterX = lineItem.x + cursorLine.width / 2;
            const centeredX = lineCenterX - width / 2;
            return Math.max(0, Math.min(root.width - width, centeredX));
        }
    }
}
