/*
 *   SPDX-FileCopyrightText: 2014, 2016 Mikhail Ivchenko <ematirov@gmail.com>
 *   SPDX-FileCopyrightText: 2018 Kai Uwe Broulik <kde@privat.broulik.de>
 *   SPDX-FileCopyrightText: 2020 Sora Steenvoort <sora@dillbox.me>
 *
 *   SPDX-License-Identifier: GPL-2.0-or-later
 */
pragma ComponentBehavior: Bound

import QtQuick
import QtWebEngine
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    readonly property bool inPanel: [PlasmaCore.Types.TopEdge, PlasmaCore.Types.RightEdge, PlasmaCore.Types.BottomEdge, PlasmaCore.Types.LeftEdge].includes(Plasmoid.location)

    // Web Browser in ultrawide panel freezes Plasma hard; even preferrredRepresentation is not enough
    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation
    switchWidth: inPanel ? Number.POSITIVE_INFINITY : Kirigami.Units.gridUnit * 16
    switchHeight: inPanel ? Number.POSITIVE_INFINITY : Kirigami.Units.gridUnit * 23
    Plasmoid.icon: "internet-web-browser-symbolic"
    hideOnWindowDeactivate: !Plasmoid.configuration.pin

    // Only exists because the default CompactRepresentation doesn't expose
    // a way to display arbitrary images; it can only show icons.
    // TODO remove once it gains that feature.
    compactRepresentation: Loader {
        id: favIconLoader
        active: Plasmoid.configuration.useFavIcon
        asynchronous: true
        sourceComponent: Image {
            asynchronous: true
            cache: false
            fillMode: Image.PreserveAspectFit
            source: Plasmoid.configuration.favIcon
        }

        TapHandler {
            property bool wasExpanded: false

            acceptedButtons: Qt.LeftButton

            onPressedChanged: if (pressed) {
                wasExpanded = root.expanded;
            }
            onTapped: root.expanded = !wasExpanded
        }

        Kirigami.Icon {
            anchors.fill: parent
            visible: (favIconLoader.item as Image)?.status !== Image.Ready
            source: Plasmoid.configuration.icon || Plasmoid.icon
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: root.switchWidth
        Layout.minimumHeight: root.switchHeight

        RowLayout{
            visible: Plasmoid.configuration.enableNavigationBar
            Layout.fillWidth: true
            PlasmaComponents3.Button {
                icon.name: LayoutMirroring.enabled ? "go-previous-rtl-symbolic" : "go-previous-symbolic"
                onClicked: webview.goBack()
                enabled: webview.canGoBack
                display: PlasmaComponents3.AbstractButton.IconOnly
                text: i18nc("@action:button", "Go Back")
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents3.ToolTip.text: text
            }
            PlasmaComponents3.Button {
                icon.name: LayoutMirroring.enabled ? "go-next-rtl-symbolic" : "go-next-symbolic"
                onClicked: webview.goForward()
                enabled: webview.canGoForward
                display: PlasmaComponents3.AbstractButton.IconOnly
                text: i18nc("@action:button", "Go Forward")
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents3.ToolTip.text: text
            }
            PlasmaComponents3.Button {
                id: goHomeButton
                icon.name: "go-home-symbolic"
                onClicked: webview.url = Plasmoid.configuration.defaultUrl
                display: PlasmaComponents3.AbstractButton.IconOnly
                visible: Plasmoid.configuration.useDefaultUrl
                text: i18nc("@action:button", "Go Home")
                PlasmaComponents3.ToolTip.visible: hovered || activeFocus
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents3.ToolTip.text: text
                Accessible.name: goHomeButton.text
                Accessible.description: i18nc("@action:button accessible description", "Open Default URL")
            }
            PlasmaComponents3.TextField {
                Layout.fillWidth: true
                onAccepted: {
                    var url = text;
                    if (url.indexOf(":/") < 0) {
                        url = "http://" + url;
                    }
                    webview.url = url;
                }
                onActiveFocusChanged: {
                    if (activeFocus) {
                        selectAll();
                    }
                }

                text: webview.url

                Accessible.description: text.length > 0 ? text : i18nc("@info", "Type a URL")
            }

            // this shows page-related information such as blocked popups
            PlasmaComponents3.ToolButton {
                id: infoButton

                // callback invoked when button is clicked
                property var cb

                // button itself adds sufficient visual padding
                Layout.leftMargin: -parent.spacing
                Layout.rightMargin: -parent.spacing

                onClicked: cb();

                PlasmaComponents3.ToolTip {
                    id: tooltip
                }

                function show(text, icon, tooltipText, cb) {
                    infoButton.text = text;
                    infoButton.icon.name = icon;
                    tooltip.text = tooltipText;
                    infoButton.cb = cb;
                    infoButton.visible = true;
                }

                function dismiss() {
                    infoButton.visible = false;
                }
            }

            PlasmaComponents3.Button {
                display: PlasmaComponents3.AbstractButton.IconOnly
                icon.name: webview.loading ? "process-stop-symbolic" : "view-refresh-symbolic"
                text: webview.loading ? i18nc("@action:button", "Stop Loading This Page") : i18nc("@action:button", "Reload This Page")
                onClicked: webview.loading ? webview.stop() : webview.reload()
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents3.ToolTip.text: text
            }
            PlasmaComponents3.ToolButton {
                checkable: true
                checked: Plasmoid.configuration.pin
                onToggled: Plasmoid.configuration.pin = checked
                icon.name: "window-pin-symbolic"
                visible: root.inPanel

                display: PlasmaComponents3.AbstractButton.IconOnly
                text: i18nc("@action:button keep this widget's pop-up open until explicitly dismissed", "Keep open")

                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                PlasmaComponents3.ToolTip.text: text
            }

        }

        Item {
            id: webviewContainer
            Layout.fillWidth: true
            Layout.fillHeight: true

            // TODO use contentsSize but that crashes, now mostly for some sane initial size
            Layout.preferredWidth: Kirigami.Units.gridUnit * 36
            Layout.preferredHeight: Kirigami.Units.gridUnit * 18

            // Binding it to e.g. width will be super slow on resizing
            Timer {
                id: updateZoomTimer
                interval: 100

                readonly property int minViewWidth: Plasmoid.configuration.minViewWidth
                readonly property bool useMinViewWidth: Plasmoid.configuration.useMinViewWidth
                readonly property int constantZoomFactor: Plasmoid.configuration.constantZoomFactor

                onTriggered: {
                    var newZoom = 1;
                    if (useMinViewWidth) {
                        // Try to fit contents for a smaller screen
                        newZoom = Math.min(1, webview.width / minViewWidth);
                        // make sure value is valid
                        newZoom = Math.max(0.25, newZoom);
                    } else {
                        newZoom = constantZoomFactor / 100.0;
                    }
                    webview.zoomFactor = newZoom;
                    // setting the zoom factor does not always work on the first try; also, numbers get rounded
                    if (Math.round(1000 * webview.zoomFactor) != Math.round(1000 * newZoom)) {
                        updateZoomTimer.restart();
                    }
                }
            }

            // This reimplements WebEngineView context menu for links to add a "open externally" entry
            // since you cannot add custom items there yet
            // there's a FIXME comment about that in QQuickWebEngineViewPrivate::contextMenuRequested
            PlasmaExtras.Menu {
                id: linkContextMenu
                visualParent: webview

                property string link

                PlasmaExtras.MenuItem {
                    text: i18nc("@action:inmenu", "Open Link in Browser")
                    icon:  "internet-web-browser-symbolic"
                    onClicked: Qt.openUrlExternally(linkContextMenu.link)
                }

                PlasmaExtras.MenuItem {
                    text: i18nc("@action:inmenu", "Copy Link Address")
                    icon: "edit-copy-symbolic"
                    onClicked: webview.triggerWebAction(WebEngineView.CopyLinkToClipboard)
                }
            }

            // The widget can't cover the screen, so full screen content moves into this window
            Window {
                id: fullScreenWindow
                title: webview.title
                color: "black"

                // e.g. closed by the window manager
                onClosing: close => {
                    close.accepted = false;
                    webview.triggerWebAction(WebEngineView.ExitFullScreen);
                }

                Shortcut {
                    sequence: "Escape"
                    onActivated: webview.triggerWebAction(WebEngineView.ExitFullScreen)
                }
            }

            WebEngineView {
                id: webview
                anchors.fill: parent
                settings.javascriptCanAccessClipboard: true
                settings.javascriptCanPaste: true
                settings.localContentCanAccessRemoteUrls: true
                onUrlChanged: Plasmoid.configuration.url = url;
                Component.onCompleted: url = Plasmoid.configuration.useDefaultUrl ? Plasmoid.configuration.defaultUrl : Plasmoid.configuration.url;
                settings.fullScreenSupportEnabled: true
                onFullScreenRequested: request => {
                    // A hidden popup can't hand the view over safely, see moveTo()
                    if (request.toggleOn && !webviewContainer.Window.window?.visible) {
                        request.reject();
                    } else {
                        request.accept();
                    }
                }
                onIsFullScreenChanged: {
                    if (isFullScreen) {
                        fullScreenWindow.screen = Application.screens.find(screen => screen.name === webviewContainer.Screen.name) ?? null;
                        moveTo(fullScreenWindow.contentItem);
                        fullScreenWindow.showFullScreen();
                        forceActiveFocus();
                    } else {
                        moveTo(webviewContainer);
                        fullScreenWindow.hide();
                    }
                }

                // QtWebEngine frees the last frame on the old window's render thread; wait for it
                // (releaseResources() does) before the view renders elsewhere, or Qt aborts.
                function moveTo(newParent: Item) {
                    const oldWindow = Window.window;
                    parent = null;
                    oldWindow.releaseResources();
                    parent = newParent;
                }

                profile: WebEngineProfile {
                    storageName: Plasmoid.metaData.pluginId
                    offTheRecord: Plasmoid.configuration.privateBrowsing
                }

                readonly property bool useMinViewWidth : Plasmoid.configuration.useMinViewWidth

                Connections {
                    target: Plasmoid.configuration

                    function onMinViewWidthChanged() {updateZoomTimer.start()}

                    function onUseMinViewWidthChanged() {updateZoomTimer.start()}

                    function onConstantZoomFactorChanged() {updateZoomTimer.start()}

                    function onUseConstantZoomChanged() {updateZoomTimer.start()}
                }

                onLinkHovered: hoveredUrl => {
                    if (hoveredUrl.toString() !== "") {
                        mouseArea.cursorShape = Qt.PointingHandCursor;
                    } else {
                        mouseArea.cursorShape = Qt.ArrowCursor;
                    }
                }

                onWidthChanged: {
                    if (useMinViewWidth) {
                        updateZoomTimer.start()
                    }
                }

                onLoadingChanged: loadingInfo => {
                    if (loadingInfo.status === WebEngineLoadingInfo.LoadStartedStatus) {
                        infoButton.dismiss();
                    } else if (loadingInfo.status === WebEngineLoadingInfo.LoadSucceededStatus) {
                        updateZoomTimer.start();
                    }
                }

                onContextMenuRequested: request => {
                    if (request.mediaType === ContextMenuRequest.MediaTypeNone && request.linkUrl.toString() !== "") {
                        linkContextMenu.link = request.linkUrl;
                        linkContextMenu.open(request.position.x, request.position.y);
                        request.accepted = true;
                    }
                }

                onNewWindowRequested: request => {
                    var url = request.requestedUrl;

                    if (request.userInitiated) {
                        Qt.openUrlExternally(url);
                    } else {
                        infoButton.show(i18nc("@info:status An unwanted popup was blocked", "Popup blocked"), "document-close-symbolic",
                                        i18nc("@info:tooltip, %1 is popup url" , "Click here to open the following blocked popup:\n%1", url), function () {
                            Qt.openUrlExternally(url);
                            infoButton.dismiss();
                        });
                    }
                }

                onIconChanged: {
                    if (loading && icon === "") {
                        return;
                    }
                    Plasmoid.configuration.favIcon = icon.toString().slice(16 /* image://favicon/ */);
                }
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                // Stay above the view when it comes back from full screen
                z: 1
                acceptedButtons: Qt.BackButton | Qt.ForwardButton
                onPressed: mouse => {
                    if (mouse.button === Qt.BackButton) {
                        webview.goBack();
                    } else if (mouse.button === Qt.ForwardButton) {
                        webview.goForward();
                    }
                }
            }
        }
    }
}
