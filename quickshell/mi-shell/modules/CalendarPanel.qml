// CalendarPanel — se despliega al hacer clic en la fecha de la barra.
// Mes completo (lunes primero), número de semana, hoy en rojo.
// ‹ › o la rueda del ratón cambian de mes; TODAY vuelve al actual; clic en un día lo marca.
// Clic en el mes = elegir mes; clic en el año = elegir año (de 12 en 12).
// Debajo: los eventos del día marcado (services/Events.qml) y una línea para crear uno
// ("HH:MM" opcional + título, Enter). Avisan 15 min antes y a la hora.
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
    property string view: "days"          // "days" | "months" | "years"
    property int yearPage: year - 4       // primer año de la página de años
    onVisibleChanged: if (visible) goToday()

    function goToday() { year = today.getFullYear(); month = today.getMonth(); picked = today; view = "days"; }
    function shift(n) {
        if (view === "years") { yearPage += 12 * n; return; }
        if (view === "months") { year += n; return; }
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

            // cabecera: MES AÑO   ‹ TODAY ›   (clic en mes / año para elegirlos)
            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: win.view === "years" ? win.yearPage + "–" + (win.yearPage + 11)
                        : win.loc.standaloneMonthName(win.month, Locale.LongFormat).toUpperCase()
                    font.family: Theme.fontDot
                    font.pixelSize: 22
                    font.weight: Font.Black
                    color: monthArea.containsMouse && win.view === "days" ? Theme.accent : Theme.text
                    MouseArea {
                        id: monthArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.view = win.view === "days" ? "months" : "days"
                    }
                }
                Label {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 2
                    visible: win.view !== "years"
                    text: win.year + " ▾"
                    color: yearArea.containsMouse ? Theme.accent : Theme.textDim
                    MouseArea {
                        id: yearArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { win.yearPage = win.year - 4; win.view = "years"; }
                    }
                }
                Item { Layout.fillWidth: true }
                Btn { text: "‹"; fontSize: 13; onClicked: win.shift(-1) }
                Btn { text: "TODAY"; active: win.view === "days" && win.year === win.today.getFullYear() && win.month === win.today.getMonth(); onClicked: win.goToday() }
                Btn { text: "›"; fontSize: 13; onClicked: win.shift(1) }
            }

            // elegir mes / año: 4 × 3
            GridLayout {
                Layout.fillWidth: true
                visible: win.view !== "days"
                columns: 3
                columnSpacing: 2
                rowSpacing: 2
                Repeater {
                    model: 12
                    delegate: Rectangle {
                        id: pick
                        required property int index
                        readonly property int value: win.view === "years" ? win.yearPage + index : index
                        readonly property bool isNow: win.view === "years" ? value === win.today.getFullYear()
                                                                           : (value === win.today.getMonth() && win.year === win.today.getFullYear())
                        readonly property bool isSel: win.view === "years" ? value === win.year : value === win.month
                        Layout.fillWidth: true
                        implicitHeight: 52
                        color: isNow ? Theme.accent : (pickArea.containsMouse ? Theme.surfaceHi : "transparent")
                        border.width: isSel && !isNow ? Theme.borderWidth : 0
                        border.color: Theme.text
                        Label {
                            anchors.centerIn: parent
                            text: win.view === "years" ? pick.value : win.loc.standaloneMonthName(pick.value, Locale.ShortFormat).toUpperCase()
                            font.family: Theme.fontDot
                            font.weight: Font.Black
                            font.pixelSize: 16
                        }
                        MouseArea {
                            id: pickArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (win.view === "years") { win.year = pick.value; win.view = "months"; }
                                else { win.month = pick.value; win.view = "days"; }
                            }
                        }
                    }
                }
            }

            // cuadrícula: columna de semana + 7 días
            GridLayout {
                Layout.fillWidth: true
                visible: win.view === "days"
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
                                    Label {               // previsión (los próximos 3 días)
                                        readonly property var w: Weather.forDay(cell.d)
                                        visible: w !== null && cell.inMonth
                                        anchors { top: parent.top; right: parent.right; topMargin: 1; rightMargin: 2 }
                                        text: w ? w.icon : ""
                                        color: cell.isToday ? Theme.text : Theme.textDim
                                        font.pixelSize: 9
                                    }
                                    Rectangle {           // hay eventos ese día
                                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 3 }
                                        width: 4; height: 4
                                        visible: (Events.count[Events.key(cell.d)] || 0) > 0
                                        color: cell.isToday ? Theme.text : Theme.accent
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

            // el tiempo: ahora + próximos días (wttr.in)
            RowLayout {
                Layout.fillWidth: true
                visible: Weather.ok && win.view === "days"
                spacing: 10
                Label { text: Weather.icon; font.pixelSize: 26; color: Theme.accent }
                ColumnLayout {
                    spacing: 0
                    Label {
                        text: Weather.temp + "°"
                        font.family: Theme.fontDot
                        font.weight: Font.Black
                        font.pixelSize: 20
                    }
                    Label { text: Weather.desc.toUpperCase(); color: Theme.textDim; font.pixelSize: 9; font.letterSpacing: 1 }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label { Layout.fillWidth: true; text: Weather.place.toUpperCase(); font.pixelSize: Theme.fontSmall }
                    Label { text: "FEELS " + Weather.feels + "°"; color: Theme.textDim; font.pixelSize: 9 }
                }
                Repeater {
                    model: Weather.days.slice(1)
                    ColumnLayout {
                        required property var modelData
                        spacing: 0
                        Label { Layout.alignment: Qt.AlignHCenter; text: win.loc.toString(modelData.date, "ddd").toUpperCase(); color: Theme.textDim; font.pixelSize: 9 }
                        Label { Layout.alignment: Qt.AlignHCenter; text: modelData.icon; font.pixelSize: 14 }
                        Label { Layout.alignment: Qt.AlignHCenter; text: modelData.max + "° " + modelData.min + "°"; color: Theme.textDim; font.pixelSize: 9 }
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

            // eventos del día marcado
            Repeater {
                model: Events.on(win.picked)
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    Label { text: modelData.time || "ALL DAY"; color: Theme.accent; font.pixelSize: Theme.fontSmall; Layout.preferredWidth: 48 }
                    Label { text: modelData.title; Layout.fillWidth: true }
                    Label {
                        text: "✕"
                        color: delArea.containsMouse ? Theme.accent : Theme.textDim
                        MouseArea { id: delArea; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Events.remove(modelData.id) }
                    }
                }
            }

            // nuevo evento:  [HH:MM] [título…]  Enter
            RowLayout {
                id: evRow
                Layout.fillWidth: true
                spacing: 4
                function addEvent() {
                    if (Events.add(win.picked, time.input.text, what.input.text)) { time.input.text = ""; what.input.text = ""; bad.visible = false; }
                    else bad.visible = what.input.text.trim() !== "";
                }
                Field { id: time; Layout.preferredWidth: 64; hint: "HH:MM"; onSubmit: evRow.addEvent(); onTab: what.input.forceActiveFocus() }
                Field { id: what; Layout.fillWidth: true; hint: "+ new event · warns " + Events.warnBefore + " min before"; onSubmit: evRow.addEvent(); onTab: time.input.forceActiveFocus() }
            }
            Label { id: bad; visible: false; text: "TIME LOOKS WRONG · use 9, 9:30 or 21:15"; color: Theme.accent; font.pixelSize: Theme.fontSmall }
        }
    }
}
