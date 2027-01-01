import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

import "Widgets"
import "../../Services"
import ".."
import "../ControlCenter"
import "../Calendar"
import "../Weather"
import "../SystemMonitor"

Scope {
    id: bar

    SystemClock {
        id: barClock
        precision: SystemClock.Seconds
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWindow

            required property var modelData
            screen: modelData

            color: "transparent"

            property var activePopup: null
            readonly property var pills: [workspacesPill, mediaPill, capture, weatherPill, centerPill, sysPill, trayPill]

            function leftGrowth(pill, extra) {
                const index = pills.indexOf(pill);
                const x = pill.parent.x + pill.x;
                let left = x;
                let right = width - x - pill.width;

                for (let i = 0; i < pills.length; ++i) {
                    const neighbor = pills[i];
                    if (!neighbor.visible || i === index)
                        continue;

                    if (i < index)
                        left -= neighbor.width + 10;
                    else
                        right -= neighbor.width + 10;
                }

                const minimum = Math.max(0, extra - right);
                const maximum = Math.min(extra, left);
                if (minimum <= maximum)
                    return Math.round(Math.max(minimum, Math.min(extra / 2, maximum)));

                const preferred = left <= 0 ? 0 : right <= 0 ? extra : extra / 2;
                return Math.max(0, Math.min(x, Math.max(preferred, x + pill.width + extra - width)));
            }

            function togglePopup(popup) {
                if (activePopup && activePopup !== popup)
                    activePopup.visible = false;
                activePopup = popup;
                popup.toggle();
            }

            readonly property var shifts: {
                const offsets = pills.map(() => 0);
                const popup = activePopup;
                if (!popup || !popup.progress)
                    return offsets;

                const index = pills.indexOf(popup.pill);
                let left = popup.pillX - popup.leftGrowth * popup.progress;
                let right = left + popup.pill.width + popup.extra * popup.progress;
                for (let i = index - 1; i >= 0; --i) {
                    const pill = pills[i];
                    if (!pill.visible)
                        continue;

                    const x = pill.parent.x + pill.x;
                    offsets[i] = Math.min(0, left - 10 - pill.width - x);
                    left = x + offsets[i];
                }

                for (let i = index + 1; i < pills.length; ++i) {
                    const pill = pills[i];
                    if (!pill.visible)
                        continue;

                    const x = pill.parent.x + pill.x;
                    offsets[i] = Math.max(0, right + 10 - x);
                    right = x + offsets[i] + pill.width;
                }
                return offsets;
            }

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: 33

            margins {
                right: 5
                left: 5
                top: 3
            }

            RowLayout {
                spacing: 10
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                BarPill {
                    id: workspacesPill
                    transform: Translate {
                        x: barWindow.shifts[0]
                    }
                    leftMargin: 4
                    rightMargin: 4

                    Workspaces {
                        screen: barWindow.modelData
                        hyprMonitor: Hyprland.monitorFor(barWindow.modelData)
                    }
                }

                BarPill {
                    id: mediaPill
                    transform: Translate {
                        x: barWindow.shifts[1]
                    }
                    interactive: true
                    leftMargin: 6
                    opacity: 1 - mediaPopup.reveal
                    onClicked: barWindow.togglePopup(mediaPopup)

                    MediaPopup {
                        id: mediaPopup
                        visible: false
                        anchor.window: barWindow
                        leftGrowth: barWindow.leftGrowth(pill, extra)
                        pill: mediaPill
                    }

                    Media {
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onTapped: MprisCtl.active?.next()
                        }

                        TapHandler {
                            acceptedButtons: Qt.MiddleButton
                            onTapped: MprisCtl.active?.previous()
                        }
                    }
                }
            }

            CaptureIndicator {
                id: capture
                transform: Translate {
                    x: barWindow.shifts[2]
                }
                anchors.right: centerWidgets.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
            }

            RowLayout {
                id: centerWidgets

                spacing: 10
                anchors.centerIn: parent

                BarPill {
                    id: weatherPill
                    transform: Translate {
                        x: barWindow.shifts[3]
                    }
                    interactive: true
                    opacity: 1 - weatherPopup.reveal
                    onClicked: barWindow.togglePopup(weatherPopup)
                    visible: Weather.currentTemp !== "--"

                    WeatherPopup {
                        id: weatherPopup
                        visible: false
                        anchor.window: barWindow
                        leftGrowth: barWindow.leftGrowth(pill, extra)
                        pill: weatherPill
                    }

                    WeatherWidget {}
                }

                BarPill {
                    id: centerPill
                    transform: Translate {
                        x: barWindow.shifts[4]
                    }
                    interactive: true
                    opacity: 1 - calendarPopup.reveal
                    onClicked: barWindow.togglePopup(calendarPopup)

                    CalendarPopup {
                        id: calendarPopup
                        visible: false
                        anchor.window: barWindow
                        leftGrowth: barWindow.leftGrowth(pill, extra)
                        pill: centerPill
                    }

                    Clock {}
                }
            }

            RowLayout {
                spacing: 10
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                BarPill {
                    id: sysPill
                    transform: Translate {
                        x: barWindow.shifts[5]
                    }
                    interactive: true
                    opacity: 1 - sysPopup.reveal
                    onClicked: barWindow.togglePopup(sysPopup)

                    SysPopup {
                        id: sysPopup
                        visible: false
                        anchor.window: barWindow
                        leftGrowth: barWindow.leftGrowth(pill, extra)
                        pill: sysPill
                    }

                    Cpu {}
                    Memory {}
                    Gpu {}
                }

                BarPill {
                    id: trayPill
                    transform: Translate {
                        x: barWindow.shifts[6]
                    }
                    interactive: true
                    opacity: 1 - controlCenter.reveal
                    onClicked: barWindow.togglePopup(controlCenter)

                    ControlCenter {
                        id: controlCenter
                        visible: false
                        anchor.window: barWindow
                        leftGrowth: barWindow.leftGrowth(pill, extra)
                        pill: trayPill
                    }

                    Volume {}
                    Battery {}
                    SystemTray {}
                }
            }
        }
    }
}
