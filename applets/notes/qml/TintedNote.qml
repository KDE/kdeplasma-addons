/*
    SPDX-FileCopyrightText: 2026 Dead Indian <gollabharath2007@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

import org.kde.ksvg as KSvg

// The Plasma theme's white note, tinted with a freely chosen color.
KSvg.SvgItem {
    id: note

    required property color tintColor

    imagePath: "widgets/notes"
    elementId: "white-notes"

    layer.enabled: visible
    layer.effect: MultiEffect {
        colorization: 1
        colorizationColor: note.tintColor
    }
}
