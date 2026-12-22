import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Effects

// Personalizado (modo turbo): fondo de la barra con la carátula desenfocada, como el reproductor.
// El desenfoque se calcula una vez por canción y queda en una textura; después solo se desplaza.
Item {
    id: root
    property bool active: false
    readonly property string art: active ? MediaArtwork.displaySource : ""
    readonly property bool playing: MprisController.activePlayer?.isPlaying ?? false
    property bool topIsA: false
    property bool loaded: false
    property real phase: 0
    clip: true
    opacity: active && loaded ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

    // Carga en la imagen de abajo; al estar lista sube y se funde sobre la anterior.
    function load(): void {
        if (!root.art) return
        const next = root.topIsA ? coverB : coverA
        if (String(next.source) === root.art && next.status === Image.Ready) root.reveal(next)
        else next.source = root.art
    }
    function reveal(img): void {
        if (img !== (root.topIsA ? coverB : coverA) || String(img.source) !== root.art) return
        root.topIsA = !root.topIsA
        root.loaded = true
        fade.target = img
        fade.restart()
    }
    onArtChanged: load()
    Component.onCompleted: load()
    NumberAnimation { id: fade; property: "opacity"; from: 0; to: 1; duration: 900; easing.type: Easing.InOutQuad }

    // Deriva lenta de los colores. Timer a 10 Hz para no redibujar a los Hz del monitor.
    Timer {
        interval: 100
        repeat: true
        running: root.visible && root.playing
        onTriggered: root.phase = (root.phase + 2 * Math.PI / 800) % (2 * Math.PI)
    }

    component Cover: Image {
        anchors.fill: parent
        sourceSize: Qt.size(48, 48)
        fillMode: Image.Stretch
        smooth: true
        asynchronous: true
        onStatusChanged: if (status === Image.Ready) root.reveal(this)
    }
    Item {
        id: covers
        width: root.width * 1.4
        height: 160   // más alto que la barra: el centro no toca los bordes del desenfoque
        visible: false
        Cover { id: coverA; z: root.topIsA ? 1 : 0 }
        Cover { id: coverB; z: root.topIsA ? 0 : 1 }
    }
    MultiEffect {
        source: covers
        width: covers.width
        height: covers.height
        y: (root.height - height) / 2
        x: -root.width * 0.2 + Math.sin(root.phase) * root.width * 0.14
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        saturation: 1
        layer.enabled: true
    }
    Rectangle {   // velo: el texto claro se lee incluso con carátulas blancas
        anchors.fill: parent
        color: "#9c000000"
    }
}
