// CalendarPanel — se despliega al hacer clic en la fecha de la barra.
// Mes completo (lunes primero), número de semana, hoy en rojo.
// ‹ › o la rueda del ratón cambian de mes; TODAY vuelve al actual; clic en un día lo marca.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-calendar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.calendar ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Theme.barHeight
    implicitWidth: 340
    implicitHeight: content.implicitHeight + 2 * Theme.pad
    color: "transparent"
    visible: Ui.calendar

    HyprlandFocusGrab {
        active: Ui.calendar
        windows: [win]
        onCleared: Ui.calendar = false
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var loc: Qt.locale("en_US")
    readonly property date today: clock.date

    // mes mostrado (año, mes 0-11) y día seleccionado
    property int year: today.getFullYear()
    property int month: today.getMonth()
    property date picked: today
    onVisibleChanged: if (visible) goToday()

    function goToday() { year = today.getFullYear(); month = today.getMonth(); picked = today; }
    function shift(n) {
        const d = new Date(year, month + n, 1);
        year = d.getFullYear(); month = d.getMonth();
    }
    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }
    // número de semana ISO 8601
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }
    // 6 semanas × 7 días, empezando en lunes
    readonly property var days: {
        const first = new Date(year, month, 1);
        const lead = (first.getDay() + 6) % 7;            // días del mes anterior a mostrar
        const out = [];
        for (let i = 0; i < 42; i++) out.push(new Date(year, month, 1 - lead + i));
        return out;
    }

    Box {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.calendar = false
        Keys.onLeftPressed: win.shift(-1)
        Keys.onRightPressed: win.shift(1)

        WheelHandler {
            onWheel: e => win.shift(e.angleDelta.y > 0 ? -1 : 1)
        }

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.pad }
            spacing: 8

            // cabecera: MES AÑO   ‹ TODAY ›
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: win.loc.standaloneMonthName(win.month, Locale.LongFormat).toUpperCase()
                    font.family: Theme.fontDot
                    font.pixelSize: 22
                    font.weight: Font.Black
                }
                Label {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 2
                    text: win.year
                    color: Theme.textDim
                }
                Item { Layout.fillWidth: true }
                Btn { text: "‹"; fontSize: 13; onClicked: win.shift(-1) }
                Btn { text: "TODAY"; active: win.year === win.today.getFullYear() && win.month === win.today.getMonth(); onClicked: win.goToday() }
                Btn { text: "›"; fontSize: 13; onClicked: win.shift(1) }
            }

            // cuadrícula: columna de semana + 7 días
            GridLayout {
                Layout.fillWidth: true
                columns: 8
                columnSpacing: 2
                rowSpacing: 2

                // cabecera de días
                Label { text: "WK"; color: Theme.border; font.pixelSize: 9; Layout.preferredWidth: 22; horizontalAlignment: Text.AlignHCenter }   // mismo ancho que la columna de semanas
                Repeater {
                    model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
                    Label {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index >= 5 ? Theme.accent : Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                }

                // 6 filas
                Repeater {
                    model: 6
                    delegate: Item {
                        id: week
                        required property int index
                        Layout.columnSpan: 8
                        Layout.fillWidth: true
                        implicitHeight: 34

                        RowLayout {
                            anchors.fill: parent
                            spacing: 2
                            Label {
                                Layout.preferredWidth: 22
                                horizontalAlignment: Text.AlignHCenter
                                text: win.isoWeek(win.days[week.index * 7])
                                color: Theme.border
                                font.pixelSize: 9
                            }
                            Repeater {
                                model: 7
                                delegate: Rectangle {
                                    id: cell
                                    required property int index
                                    readonly property date d: win.days[week.index * 7 + index]
                                    readonly property bool inMonth: d.getMonth() === win.month
                                    readonly property bool isToday: win.sameDay(d, win.today)
                                    readonly property bool isPicked: win.sameDay(d, win.picked)
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    color: isToday ? Theme.accent : (dayArea.containsMouse ? Theme.surfaceHi : "transparent")
                                    border.width: isPicked && !isToday ? Theme.borderWidth : 0
                                    border.color: Theme.text
                                    Label {
                                        anchors.centerIn: parent
                                        text: cell.d.getDate()
                                        font.family: cell.isToday ? Theme.fontDot : Theme.fontMono
                                        font.weight: cell.isToday ? Font.Black : Font.Normal
                                        font.pixelSize: cell.isToday ? 16 : Theme.fontSize
                                        color: !cell.inMonth ? Theme.border
                                             : (cell.isToday ? Theme.text : (index >= 5 ? Theme.textDim : Theme.text))
                                    }
                                    MouseArea {
                                        id: dayArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            win.picked = cell.d;
                                            if (!cell.inMonth) { win.year = cell.d.getFullYear(); win.month = cell.d.getMonth(); }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // pie: el día seleccionado, en texto
            Section {
                Layout.fillWidth: true
                title: win.loc.toString(win.picked, "dddd d MMMM yyyy")
                       + (win.sameDay(win.picked, win.today) ? " · today"
                          : " · " + Math.round((new Date(win.picked.getFullYear(), win.picked.getMonth(), win.picked.getDate())
                                              - new Date(win.today.getFullYear(), win.today.getMonth(), win.today.getDate())) / 86400000)
                            + " days")
            }
        }
    }
}
