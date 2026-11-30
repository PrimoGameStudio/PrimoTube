import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
import QtQuick.Layouts

Page {
    id: page
    objectName: "settingsPage"
    property var pageTheme: null
    readonly property var effectiveTheme: pageTheme
    signal backRequested()

    property string dirError: ""
    property string qualityNotice: ""
    property string exportNotice: ""
    property string importError: ""
    property int pendingImport: -1 // 0 history, 1 favorites, 2 subscriptions
    property string pendingImportPath: ""
    // Stable model: calling qualityCapOptions() inline rebuilds the array
    // identity per eval and resets the ComboBox popup.
    property var qualityModel: []

    background: Rectangle { color: effectiveTheme.backgroundColor }

    function folderUrlToPath(url) {
        return settingsManager.urlToLocalFile(url)
    }

    function applyDir(path) {
        var p = path.trim()
        if (p.length === 0) {
            dirError = qsTr("Enter a folder path.")
            return
        }
        if (settingsManager.trySetDownloadDirectory(p)) {
            dirError = ""
            dirField.text = settingsManager.downloadDirectory
        } else {
            dirError = qsTr("Could not use that folder (it must be creatable and writable).")
        }
    }

    function importName(idx) {
        if (idx === 0) return qsTr("watch history")
        if (idx === 1) return qsTr("favorites")
        return qsTr("subscriptions")
    }

    function startImport(idx) {
        pendingImport = idx
        importError = "" // don't leave a previous failure message visible
        importDialog.open()
    }

    function performImport() {
        if (pendingImport < 0)
            return
        var name = page.importName(pendingImport)
        var json = settingsManager.readBackupFile(pendingImportPath)
        var ok = false
        if (json.length > 0) {
            if (pendingImport === 0) ok = historyModel.importJson(json)
            else if (pendingImport === 1) ok = favoritesModel.importJson(json)
            else ok = subscriptionsModel.importJson(json)
        }
        if (ok) {
            importError = ""
            exportNotice = qsTr("%1 imported from backup.").arg(name)
            exportTimer.restart()
        } else {
            importError = qsTr("Could not import %1 from that file (unreadable or invalid JSON).").arg(name)
        }
        pendingImport = -1
        pendingImportPath = ""
    }

    Component.onCompleted: {
        dirField.text = settingsManager.downloadDirectory
        page.qualityModel = settingsManager.qualityCapOptions()
        qualityBox.currentIndex = Math.max(0, page.qualityModel.indexOf(settingsManager.qualityCap))
    }

    Connections {
        target: settingsManager
        function onDownloadDirectoryChanged() {
            if (!dirField.activeFocus && dirField.text !== settingsManager.downloadDirectory)
                dirField.text = settingsManager.downloadDirectory
        }
        function onQualityCapChanged() {
            if (qualityBox && !qualityBox.popup.visible)
                qualityBox.currentIndex = Math.max(0, page.qualityModel.indexOf(settingsManager.qualityCap))
        }
    }

    header: ToolBar {
        background: Rectangle { color: effectiveTheme.surfaceColor }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            ToolButton {
                text: qsTr("‹ Back")
                onClicked: {
                    if (StackView.view)
                        StackView.view.pop()
                    else
                        page.backRequested()
                }
            }
            Label {
                Layout.fillWidth: true
                text: qsTr("Settings")
                color: effectiveTheme.textColor
                font.bold: true
                elide: Text.ElideRight
            }
        }
    }

    ScrollView {
        id: scroll
        anchors.fill: parent
        anchors.margins: 8
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: scroll.availableWidth
            spacing: 12

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Downloads")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Videos are saved to this folder (applies to the next download).")
                        color: effectiveTheme.textColor
                        opacity: 0.7
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField {
                            id: dirField
                            Layout.fillWidth: true
                            placeholderText: qsTr("Download folder…")
                            palette.text: effectiveTheme.textColor
                            onAccepted: page.applyDir(text)
                        }
                        Button {
                            text: qsTr("Browse…")
                            onClicked: folderDialog.open()
                        }
                        Button {
                            text: qsTr("Apply")
                            onClicked: page.applyDir(dirField.text)
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: qsTr("Reset to system default")
                            onClicked: {
                                var d = StandardPaths.writableLocation(StandardPaths.DownloadLocation)
                                if (d.length > 0)
                                    page.applyDir(d)
                                else
                                    page.dirError = qsTr("Could not locate the system download folder.")
                            }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: page.dirError.length > 0
                        text: page.dirError
                        color: "#d32f2f"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Playback")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            text: qsTr("Max quality:")
                            color: effectiveTheme.textColor
                        }
                        ComboBox {
                            id: qualityBox
                            Layout.preferredWidth: 120
                            model: page.qualityModel
                            currentIndex: 0
                            palette.text: effectiveTheme.textColor
                            palette.buttonText: effectiveTheme.textColor
                            palette.button: effectiveTheme.qccButton
                            palette.highlight: effectiveTheme.qccHighlight
                            palette.highlightedText: effectiveTheme.qccHighlightedText
                            // The quality cap only applies to libmpv; the
                            // built-in player always serves progressive
                            // streams.
                            enabled: !settingsManager.forceFallbackPlayer
                            onActivated: function(idx) {
                                var cap = page.qualityModel[idx]
                                settingsManager.qualityCap = cap
                                mpvController.setQualityCap(cap)
                                page.qualityNotice = qsTr("Quality %1 applies to the next video.").arg(cap)
                                qualityTimer.restart()
                            }
                            ToolTip.text: qsTr("Max quality (next video)")
                            ToolTip.visible: hovered
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: page.qualityNotice.length > 0
                        text: page.qualityNotice
                        color: "#2e7d32"
                        font.pixelSize: 12
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Always use the built-in player")
                            color: effectiveTheme.textColor
                        }
                        Switch {
                            checked: settingsManager.forceFallbackPlayer
                            onToggled: settingsManager.forceFallbackPlayer = checked
                            palette.highlight: effectiveTheme.qccHighlight
                            palette.mid: effectiveTheme.qccMid
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Play with the lightweight built-in player instead of libmpv. "
                                + "Lower CPU/GPU usage on old hardware or slow connections, "
                                + "but playback is limited to progressive streams (usually SD) "
                                + "and subtitle and audio-track selection are unavailable.")
                        color: effectiveTheme.textColor
                        opacity: 0.7
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            text: qsTr("Volume:")
                            color: effectiveTheme.textColor
                        }
                        Slider {
                            id: volumeSlider
                            Layout.fillWidth: true
                            from: 0
                            to: 1
                            Material.accent: effectiveTheme.readableAccent
                            // Single-writer rule: this slider writes
                            // settingsManager.volume; PlayerPage syncs from it.
                            Binding {
                                target: volumeSlider
                                property: "value"
                                value: settingsManager.volume
                                when: !volumeSlider.pressed
                            }
                            onMoved: settingsManager.volume = value
                        }
                        Label {
                            text: qsTr("%1%").arg(Math.round(settingsManager.volume * 100))
                            color: effectiveTheme.textColor
                            font.pixelSize: 12
                        }
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Search")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Max results per search:")
                            color: effectiveTheme.textColor
                        }
                        SpinBox {
                            id: resultsBox
                            from: 1
                            to: 50
                            value: settingsManager.maxResults
                            editable: true
                            palette.text: effectiveTheme.textColor
                            palette.buttonText: effectiveTheme.textColor
                            palette.button: effectiveTheme.qccButton
                            onValueModified: settingsManager.maxResults = value
                            Connections {
                                target: settingsManager
                                function onMaxResultsChanged() {
                                    if (resultsBox.value !== settingsManager.maxResults)
                                        resultsBox.value = settingsManager.maxResults
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Videos per channel in Home:")
                            color: effectiveTheme.textColor
                        }
                        SpinBox {
                            id: homeFeedBox
                            from: 1
                            to: 10
                            value: settingsManager.videosPerChannel
                            editable: true
                            palette.text: effectiveTheme.textColor
                            palette.buttonText: effectiveTheme.textColor
                            palette.button: effectiveTheme.qccButton
                            onValueModified: settingsManager.videosPerChannel = value
                            Connections {
                                target: settingsManager
                                function onVideosPerChannelChanged() {
                                    if (homeFeedBox.value !== settingsManager.videosPerChannel)
                                        homeFeedBox.value = settingsManager.videosPerChannel
                                }
                            }
                        }
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Appearance")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Dark theme")
                            color: effectiveTheme.textColor
                        }
                        Switch {
                            // Persisted via settingsManager.theme; Main.qml syncs
                            // the in-memory Theme object from it.
                            checked: effectiveTheme.isDark
                            onToggled: settingsManager.theme = checked ? "dark" : "light"
                            palette.highlight: effectiveTheme.qccHighlight
                            palette.mid: effectiveTheme.qccMid
                        }
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Data & Backups")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Export watch history, favorites, or subscriptions to clipboard as JSON, "
                                   + "or import a backup from a file. Importing replaces the existing list.")
                        color: effectiveTheme.textColor
                        opacity: 0.7
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: qsTr("Export History")
                            onClicked: {
                                clipboardHelper.copyText(historyModel.exportJson())
                                page.exportNotice = qsTr("Watch history copied to clipboard.")
                                exportTimer.restart()
                            }
                        }
                        Button {
                            text: qsTr("Export Favorites")
                            onClicked: {
                                clipboardHelper.copyText(favoritesModel.exportJson())
                                page.exportNotice = qsTr("Favorites copied to clipboard.")
                                exportTimer.restart()
                            }
                        }
                        Button {
                            text: qsTr("Export Subs")
                            onClicked: {
                                clipboardHelper.copyText(subscriptionsModel.exportJson())
                                page.exportNotice = qsTr("Subscriptions copied to clipboard.")
                                exportTimer.restart()
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: qsTr("Import History…")
                            onClicked: page.startImport(0)
                        }
                        Button {
                            text: qsTr("Import Favorites…")
                            onClicked: page.startImport(1)
                        }
                        Button {
                            text: qsTr("Import Subs…")
                            onClicked: page.startImport(2)
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: page.exportNotice.length > 0
                        text: page.exportNotice
                        color: "#2e7d32"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: page.importError.length > 0
                        text: page.importError
                        color: "#d32f2f"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("Maintenance")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: ytdlpUpdater.statusText.length > 0 ? ytdlpUpdater.statusText : qsTr("yt-dlp status unknown.")
                        color: effectiveTheme.textColor
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Button {
                            text: ytdlpUpdater.checking ? qsTr("Checking…") : qsTr("Check for updates")
                            enabled: !ytdlpUpdater.checking && !ytdlpUpdater.updating
                            onClicked: ytdlpUpdater.checkForUpdates()
                        }
                        Button {
                            text: ytdlpUpdater.updating ? qsTr("Updating…") : qsTr("Update yt-dlp")
                            enabled: !ytdlpUpdater.updating
                            onClicked: ytdlpUpdater.updateYtdlp()
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: dependencyChecker.missingMessage.length > 0
                        text: dependencyChecker.missingMessage
                        color: "#d32f2f"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: dependencyChecker.missingMessage.length === 0
                        text: qsTr("All dependencies (yt-dlp, ffmpeg) found.")
                        color: "#2e7d32"
                        font.pixelSize: 12
                    }
                }
            }

            GroupBox {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("About")
                        color: effectiveTheme.textColor
                        font.bold: true
                        font.pixelSize: 14
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr("PrimoTube — a Qt/QML YouTube client with libmpv playback, yt-dlp downloads, and local history, favorites, and subscriptions.")
                        color: effectiveTheme.textColor
                        opacity: 0.7
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: qsTr("Choose download folder")
        currentFolder: settingsManager.localFileToUrl(settingsManager.downloadDirectory)
        onAccepted: page.applyDir(page.folderUrlToPath(selectedFolder))
    }

    FileDialog {
        id: importDialog
        title: qsTr("Choose a JSON backup")
        nameFilters: [qsTr("JSON files (*.json)"), qsTr("All files (*)")]
        currentFolder: settingsManager.localFileToUrl(settingsManager.downloadDirectory)
        onAccepted: {
            page.pendingImportPath = settingsManager.urlToLocalFile(selectedFile)
            if (page.pendingImportPath.length === 0)
                page.importError = qsTr("Could not read that file path.")
            else
                importConfirm.open()
        }
    }

    MessageDialog {
        id: importConfirm
        title: qsTr("Confirm import")
        text: qsTr("Importing this file replaces your current %1. This cannot be undone.")
              .arg(page.importName(page.pendingImport))
        buttons: MessageDialog.Ok | MessageDialog.Cancel
        onAccepted: page.performImport()
    }

    Timer {
        id: qualityTimer
        interval: 6000
        onTriggered: page.qualityNotice = ""
    }

    Timer {
        id: exportTimer
        interval: 6000
        onTriggered: page.exportNotice = ""
    }
}
