import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.modules.sidebarRight.calendar

Item {
    id: root
    property bool borderless: Config.options?.bar?.borderless ?? false
    property bool showDate: Config.options?.bar?.verbose ?? true
    readonly property string _timeFontFamily: Config.options?.bar?.clock?.timeFontFamily ?? ""
    readonly property int _timePixelSize: Config.options?.bar?.clock?.timePixelSize ?? 0
    readonly property string _dateFontFamily: Config.options?.bar?.clock?.dateFontFamily ?? ""
    readonly property int _datePixelSize: Config.options?.bar?.clock?.datePixelSize ?? 0
    implicitWidth: rowLayout.implicitWidth
    // Personalizado: clic en la fecha abre un calendario emergente.
    property bool calendarOpen: false
    implicitHeight: Appearance.sizes.barHeight

    // Easter egg: long-press the clock → bedtime lecture, whatever the hour
    TapHandler {
        enabled: Config.options?.mascot?.enable ?? false
        onLongPressed: Quickshell.execDetached([Quickshell.shellPath("scripts/inir"), "mascot", "appear", "late-night", "top"])
    }

    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: Appearance.editorialEverywhere ? Math.round(8 * Appearance.editorial.spacing) : 4

        BarText {
            font.family: root._timeFontFamily.length > 0
                ? root._timeFontFamily : (Config.options?.bar?.fontFamily || Appearance.font.family.main)
            font.pixelSize: root._timePixelSize > 0
                ? root._timePixelSize : Appearance.font.pixelSize.large
            font.weight: Appearance.editorialEverywhere ? Appearance.editorial.titleWeight : Font.Normal
            font.letterSpacing: Appearance.editorialEverywhere ? Appearance.editorial.titleTracking : 0
            font.features: { "tnum": 1 }
            color: Appearance.editorialEverywhere ? Appearance.editorial.accent : Appearance.angelEverywhere ? Appearance.angel.colText
                : Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
            text: DateTime.timeDisplay
        }

        Revealer {
            reveal: root.showDate
            BarText {
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.editorialEverywhere ? Appearance.editorial.rule : Appearance.angelEverywhere ? Appearance.angel.colTextSecondary
                    : Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
                text: "•"
            }
        }

        Revealer {
            reveal: root.showDate
            BarText {
                font.family: root._dateFontFamily.length > 0
                    ? root._dateFontFamily : (Config.options?.bar?.fontFamily || Appearance.font.family.main)
                font.pixelSize: root._datePixelSize > 0
                    ? root._datePixelSize : Appearance.font.pixelSize.small
                color: Appearance.editorialEverywhere ? Appearance.editorial.muted : Appearance.angelEverywhere ? Appearance.angel.colText
                    : Appearance.inirEverywhere ? Appearance.inir.colText : Appearance.colors.colOnLayer1
                text: DateTime.date
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.calendarOpen = !root.calendarOpen

        ClockWidgetTooltip {
            hoverTarget: mouseArea
            hoverActivates: !root.calendarOpen
        }
    }

    StyledPopup {
        id: calendarPopup
        hoverTarget: mouseArea
        hoverActivates: false
        closeOnOutsideClick: true
        active: root.calendarOpen
        onRequestClose: root.calendarOpen = false

        Item {
            implicitWidth: 330
            implicitHeight: calendar.implicitHeight
            CalendarWidget {
                id: calendar
                anchors.left: parent.left
                anchors.right: parent.right
            }
        }
    }
}
