/*
 * SPDX-FileCopyrightText: 2015 Kai Uwe Broulik <kde@privat.broulik.de>
 * SPDX-FileCopyrightText: 2026 Dead Indian <gollabharath2007@gmail.com>
 *
 * SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs as QtDialogs

import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg

KCM.SimpleKCM {
    id: kcm
    property string cfg_color
    property color cfg_customColor
    property bool cfg_useCustomTextColor
    property alias cfg_customTextColor: customTextColorButton.color
    property alias cfg_fontSize: fontSizeSpinBox.value

    QQC2.ButtonGroup {
        id: textColorGroup
    }

    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge,PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge].includes(Plasmoid.location)
    // "translucent-light" is not offered in a panel, where it looks the same as "translucent"
    readonly property string shownColor: inPanel && cfg_color === "translucent-light" ? "translucent" : cfg_color
    // same text colors as on the note itself, see main.qml
    readonly property color contrastTextColor: Kirigami.ColorUtils.brightnessForColor(cfg_customColor) === Kirigami.ColorUtils.Dark ? "#dfdfdf" : "#202020"

    function colorDescription(color: string): string {
        switch (color) {
        case "white": return i18nc("@item text on sticky note color option", "A white sticky note")
        case "black": return i18nc("@item text on sticky note color option", "A black sticky note")
        case "red": return i18nc("@item text on sticky note color option", "A red sticky note")
        case "orange": return i18nc("@item text on sticky note color option", "An orange sticky note")
        case "yellow": return i18nc("@item text on sticky note color option", "A yellow sticky note")
        case "green": return i18nc("@item text on sticky note color option", "A green sticky note")
        case "blue": return i18nc("@item text on sticky note color option", "A blue sticky note")
        case "pink": return i18nc("@item text on sticky note color option", "A pink sticky note")
        // In a panel it really is transparent, on the desktop the note is only translucent.
        case "translucent": return inPanel ? i18nc("@item text on sticky note color option", "A transparent sticky note")
                                           : i18nc("@item text on sticky note color option", "A translucent sticky note")
        case "translucent-light": return i18nc("@item text on sticky note color option", "A translucent sticky note with light text")
        case "custom": return i18nc("@item text on sticky note color option", "A sticky note with a custom color")
        }
        return ""
    }

    component ColorButton: QQC2.Button {
        required property string colorName

        implicitWidth: Kirigami.Units.iconSizes.medium
        implicitHeight: Kirigami.Units.iconSizes.medium
        padding: Kirigami.Units.smallSpacing

        // Not "text": the desktop style draws a button's text behind its contentItem
        Accessible.name: kcm.colorDescription(colorName)
        checkable: true
        autoExclusive: true
        checked: kcm.shownColor === colorName

        QQC2.ToolTip.text: Accessible.name
        QQC2.ToolTip.visible: hovered || visualFocus
        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

        onClicked: kcm.cfg_color = colorName
    }

    QtDialogs.ColorDialog {
        id: customColorDialog
        title: i18nc("@title:window", "Choose Note Color")
        onAccepted: kcm.cfg_customColor = selectedColor
    }

    Kirigami.Form {
        Kirigami.FormGroup {
            Kirigami.FormEntry {
                title: i18nc("@label", "Note color:")
                contentItem: Flow {
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: {
                            let model = ["white", "black", "red", "orange", "yellow", "green", "blue", "pink", "translucent"];
                            if (!kcm.inPanel) {
                                model.push("translucent-light");
                            }
                            return model;
                        }

                        delegate: ColorButton {
                            id: presetButton

                            required property string modelData

                            colorName: modelData
                            contentItem: KSvg.SvgItem {
                                imagePath: "widgets/notes"
                                elementId: presetButton.modelData + "-notes"

                                // The transparent presets have nothing to draw, so outline them
                                Rectangle {
                                    anchors.fill: parent
                                    visible: presetButton.modelData.startsWith("translucent")
                                    color: "transparent"
                                    border.color: Kirigami.Theme.disabledTextColor

                                    // "A" marks the variant with light text
                                    QQC2.Label {
                                        anchors.centerIn: parent
                                        visible: presetButton.modelData === "translucent-light"
                                        text: i18nc("@label one letter standing for text, shown on the button of the translucent sticky note with light text", "A")
                                    }
                                }
                            }
                        }
                    }

                    ColorButton {
                        colorName: "custom"
                        contentItem: Item {
                            TintedNote {
                                anchors.fill: parent
                                tintColor: kcm.cfg_customColor
                            }

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: Kirigami.Units.iconSizes.small
                                height: width
                                source: "color-picker"
                                isMask: true
                                color: kcm.contrastTextColor
                            }
                        }

                        onClicked: {
                            customColorDialog.selectedColor = kcm.cfg_customColor
                            customColorDialog.open()
                        }
                    }
                }
            }
        }

        Kirigami.FormGroup {
            Kirigami.FormEntry {
                title: i18nc("@label:spinbox", "Text font size:")
                contentItem: QQC2.SpinBox {
                    id: fontSizeSpinBox

                    from: 4
                    to: 128
                    textFromValue: function (value) {
                        return i18nc("@item:valuesuffix %1 is font size in points", "%1pt", value)
                    }
                    valueFromText: function (text) {
                        return parseInt(text)
                    }
                }
            }

            Kirigami.FormEntry {
                title: i18nc("@label:group radio button group", "Text color:")
                contentItem: QQC2.RadioButton {
                    id: automaticTextColorRadioButton
                    QQC2.ButtonGroup.group: textColorGroup
                    checked: !kcm.cfg_useCustomTextColor
                    text: i18nc("@option:radio", "Automatically chosen")
                    onToggled: kcm.cfg_useCustomTextColor = !checked
                }
            }

            Kirigami.FormEntry {
                contentItem: RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.RadioButton {
                        id: customTextColorRadioButton
                        QQC2.ButtonGroup.group: textColorGroup
                        checked: kcm.cfg_useCustomTextColor
                        text: i18nc("@option:radio opens the text color picker", "Custom:")
                        onToggled: kcm.cfg_useCustomTextColor = checked
                    }

                    KQuickControls.ColorButton {
                        id: customTextColorButton

                        showAlphaChannel: false
                        dialogTitle: i18nc("@title:window", "Choose Text Color")
                        enabled: customTextColorRadioButton.checked
                    }
                }
            }
        }

        Kirigami.FormGroup {
            Kirigami.FormEntry {
                title: i18nc("@label", "Preview:")
                contentItem: KSvg.SvgItem {
                    id: preview

                    implicitWidth: Kirigami.Units.gridUnit * 8
                    implicitHeight: implicitWidth
                    imagePath: "widgets/notes"
                    elementId: kcm.cfg_color + "-notes"

                    TintedNote {
                        anchors.fill: parent
                        visible: kcm.cfg_color === "custom"
                        tintColor: kcm.cfg_customColor
                    }

                    QQC2.Label {
                        anchors.centerIn: parent
                        // this isn't a frameSVG, the default SVG margins take up around 7% of the frame size, so we use that
                        width: Math.round(parent.width - preview.width * 0.07) - 2 * Kirigami.Units.smallSpacing
                        height: Math.round(parent.height - preview.height * 0.07)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter

                        text: kcm.colorDescription(kcm.shownColor)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        wrapMode: Text.WordWrap

                        //this is deliberately _NOT_ the theme color as we are over a known bright background
                        //an unknown colour over a known colour is a bad move as you end up with white on yellow
                        color: {
                            if (kcm.cfg_useCustomTextColor) {
                                return kcm.cfg_customTextColor;
                            } else if (kcm.inPanel && kcm.shownColor === "translucent") {
                                return Kirigami.Theme.textColor;
                            } else if (kcm.cfg_color === "custom") {
                                return kcm.contrastTextColor;
                            } else if (kcm.cfg_color === "black" || kcm.cfg_color === "translucent-light") {
                                return "#dfdfdf"
                            } else {
                                return "#202020"
                            }
                        }
                    }
                }
            }
        }
    }
}
