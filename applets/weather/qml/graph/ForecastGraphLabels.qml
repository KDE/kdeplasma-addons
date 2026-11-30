/*
 * SPDX-FileCopyrightText: 2026 Bohdan Onofriichuk <bogdan.onofriuchuk@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

Item {
    id: root

    required property real min
    required property real max
    required property var formatter

    property bool bottomAlign: false
    property real spacing: 0
    property int maxLabels: 5

    TextMetrics {
        id: sampleMetrics
        font: Kirigami.Theme.smallFont
        // 23:00 produces a near-maximum width string across locales:
        // two full-width digits in 24-hour format ("23:00") and maximum
        // character count with AM/PM suffix in 12-hour format ("11:00 PM").
        text: root.formatter(new Date(2026, 0, 1, 23, 0, 0).getTime())
    }

    readonly property real labelWidth: Math.max(1, sampleMetrics.advanceWidth)

    // Calculates whole-hour timestamps within [min, max] so each label sits
    // directly over its corresponding data point on the graph without clipping
    // outside [0, width] or overlapping adjacent labels.
    readonly property var ticks: {
        const span = max - min;
        if (span <= 0 || width <= 0 || maxLabels <= 0) {
            return [];
        }

        const hourMs = 3600000;
        const totalHours = Math.max(1, Math.floor(span / hourMs));
        // Smallest whole-hour interval that keeps the label count within maxLabels
        const minStepHours = Math.max(1, Math.ceil(span / (maxLabels * hourMs)));

        // Snap to the first whole-hour boundary >= min in local time
        // (using local Date methods handles non-integer UTC offsets and DST)
        const baseDate = new Date(min);
        baseDate.setMinutes(0, 0, 0);
        if (baseDate.getTime() < min) {
            baseDate.setHours(baseDate.getHours() + 1);
        }
        const firstHourMs = baseDate.getTime();

        // Ranks two valid tick grids according to layout priorities:
        // 1. Show at least 2 labels whenever space allows (a lone centered label
        //    always has zero left/right imbalance and would otherwise win).
        // 2. Balance left and right outer margins so the grid looks centered.
        // 3. Keep outer margins <= inner spacing between labels.
        // 4. Maximize the number of displayed labels up to maxLabels.
        function isBetterCandidate(candidate, currentBest) {
            if (!currentBest) {
                return true;
            }

            const candidateIsMulti = candidate.ticks.length >= 2;
            const bestIsMulti = currentBest.ticks.length >= 2;
            if (candidateIsMulti !== bestIsMulti) {
                return candidateIsMulti;
            }

            // Use a 1 px tolerance so sub-pixel rounding does not override tie-breakers
            const imbalanceDiff = candidate.imbalance - currentBest.imbalance;
            if (Math.abs(imbalanceDiff) > 1.0) {
                return imbalanceDiff < 0;
            }

            if (candidate.outerFitsInsideGap !== currentBest.outerFitsInsideGap) {
                return candidate.outerFitsInsideGap;
            }

            return candidate.ticks.length > currentBest.ticks.length;
        }

        let best = null;

        // Increase stepHours until labels no longer overlap horizontally
        for (let stepHours = minStepHours; stepHours <= totalHours; ++stepHours) {
            const stepMs = stepHours * hourMs;
            const stepPx = (stepMs / span) * width;
            const innerGap = stepPx - labelWidth;

            if (innerGap < 0 && maxLabels > 1) {
                continue;
            }

            // Test every whole-hour phase shift (0 .. stepHours - 1) to find the
            // starting hour that centers the tick grid inside [min, max]
            for (let offsetHours = 0; offsetHours < stepHours; ++offsetHours) {
                const list = [];
                for (let t = firstHourMs + offsetHours * hourMs; t <= max; t += stepMs) {
                    const centerX = ((t - min) / span) * width;
                    // Discard ticks whose centered text would overflow the plot edges
                    if (centerX - labelWidth / 2 >= 0 && centerX + labelWidth / 2 <= width) {
                        list.push(t);
                    }
                }

                if (list.length === 0 || list.length > maxLabels) {
                    continue;
                }

                const firstCenter = ((list[0] - min) / span) * width;
                const lastCenter = ((list[list.length - 1] - min) / span) * width;
                const leftMargin = firstCenter - labelWidth / 2;
                const rightMargin = width - (lastCenter + labelWidth / 2);

                const candidate = {
                    ticks: list,
                    imbalance: Math.abs(leftMargin - rightMargin),
                    outerFitsInsideGap: Math.max(leftMargin, rightMargin) <= innerGap
                };

                if (isBetterCandidate(candidate, best)) {
                    best = candidate;
                }
            }

            // Stop at the densest step that produces at least two non-overlapping labels
            if (best && best.ticks.length >= 2) {
                return best.ticks;
            }
        }

        return best ? best.ticks : [];
    }

    implicitWidth: 0
    implicitHeight: 0

    onVisibleChanged: updateHeight()

    Repeater {
        id: repeater
        model: root.ticks

        onItemAdded: root.updateHeight()
        onItemRemoved: root.updateHeight()

        PlasmaComponents.Label {
            id: delegate
            required property var modelData

            readonly property real ratio: root.max > root.min ? (modelData - root.min) / (root.max - root.min) : 0.5

            readonly property real centerX: ratio * root.width

            text: root.formatter(modelData)
            font: Kirigami.Theme.smallFont
            opacity: 0.75

            x: centerX - implicitWidth / 2

            anchors.top: root.bottomAlign ? undefined : root.top
            anchors.bottom: root.bottomAlign ? root.bottom : undefined

            onImplicitHeightChanged: root.updateHeight()
        }
    }

    function updateHeight() {
        if (!root.visible || repeater.count === 0) {
            root.implicitHeight = 0;
            return;
        }

        let maxHeight = 0;
        for (let i = 0; i < repeater.count; ++i) {
            const item = repeater.itemAt(i);
            if (item && item.implicitHeight > maxHeight) {
                maxHeight = item.implicitHeight;
            }
        }
        root.implicitHeight = maxHeight + root.spacing;
    }
}
