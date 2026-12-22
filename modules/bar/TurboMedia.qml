pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.mediaControls.components
import qs.services
import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

// Personalizado (modo turbo): carátula + canción · álbum. Clic: popup con la letra sincronizada.
// Clic central: pausa.
MouseArea {
    id: root
    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property string title: MprisController.titleOf(player)
    readonly property string artist: MprisController.artistOf(player)
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string detail: album || artist   // los navegadores no informan álbum
    readonly property real maxMediaWidth: 300 * Appearance.fontSizeScale
    readonly property real minimumWidth: 60
    property bool lyricsOpen: false

    // Mantiene la letra cargada para TurboLyrics.
    Component.onCompleted: LyricsService.subscribe()
    Component.onDestruction: LyricsService.unsubscribe()

    readonly property color textColor: Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
    readonly property color subColor: Appearance.inirEverywhere ? Appearance.inir.colTextSecondary : Appearance.colors.colSubtext

    implicitWidth: Math.min(maxMediaWidth, 20 + 8 + titleText.implicitWidth + 8 + detailText.implicitWidth + 12)
    implicitHeight: Appearance.sizes.barHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    onClicked: event => {
        if (event.button === Qt.MiddleButton) MprisController.togglePlaying()
        else root.lyricsOpen = !root.lyricsOpen
    }

    component Cover: ClippingRectangle {
        id: cover
        property real size: 20
        implicitWidth: size
        implicitHeight: size
        color: Appearance.colors.colLayer2
        MaterialSymbol {
            anchors.centerIn: parent
            text: "music_note"
            iconSize: cover.size * 0.7
            color: root.subColor
        }
        Image {
            anchors.fill: parent
            source: MediaArtwork.displaySource
            sourceSize: Qt.size(cover.size * 2, cover.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 8
        spacing: 8
        opacity: root.player?.isPlaying ? 1 : 0.6

        Cover { radius: 5; Layout.alignment: Qt.AlignVCenter }
        BarText {
            id: titleText
            Layout.fillWidth: true
            Layout.maximumWidth: Math.ceil(implicitWidth)
            Layout.minimumWidth: Math.min(implicitWidth, root.width * 0.5)
            text: root.title
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: Font.Medium
            color: root.textColor
        }
        BarText {
            id: detailText
            Layout.fillWidth: true
            text: root.detail
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.small
            color: ColorUtils.applyAlpha(root.textColor, 0.75)   // sobre el fondo de carátula el gris se pierde
        }
    }

    component Control: RippleButton {
        id: control
        property string symbol
        implicitWidth: 34
        implicitHeight: 34
        buttonRadius: Appearance.rounding.full
        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: control.symbol
            fill: 1
            iconSize: Appearance.font.pixelSize.larger
            color: root.textColor
        }
    }

    StyledPopup {
        hoverTarget: root
        hoverActivates: false
        closeOnOutsideClick: true
        active: root.lyricsOpen
        onRequestClose: root.lyricsOpen = false

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            RowLayout {
                Layout.preferredWidth: 400
                spacing: 12
                Cover { size: 56; radius: Appearance.rounding.small }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    BarText {
                        Layout.fillWidth: true
                        text: root.title
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: root.textColor
                    }
                    BarText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.artist
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: root.subColor
                    }
                    BarText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: root.album
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: root.subColor
                    }
                }
                RowLayout {
                    spacing: 0
                    Control { symbol: "skip_previous"; onClicked: MprisController.previous() }
                    Control { symbol: root.player?.isPlaying ? "pause" : "play_arrow"; onClicked: MprisController.togglePlaying() }
                    Control { symbol: "skip_next"; onClicked: MprisController.next() }
                }
            }
            PlayerLyrics {
                Layout.fillWidth: true
                Layout.preferredHeight: 250
            }
        }
    }
}
