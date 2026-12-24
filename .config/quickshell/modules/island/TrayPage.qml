import QtQuick
import Quickshell

// The menu of a tray icon. Submenus open in place, back returns from them.
Page {
    id: page

    property var item: null
    property var path: [] // the opened submenus
    signal closed

    function back() {
        if (path.length) path = path.slice(0, -1);
        else closed();
    }

    implicitWidth: 300
    title: path.length ? path[path.length - 1].text : item?.title || item?.id || ""
    onItemChanged: path = []
    onActiveChanged: if (active) path = []
    onDone: back()

    QsMenuOpener {
        id: menu
        menu: page.path.length ? page.path[page.path.length - 1] : page.item?.menu ?? null
    }

    // Keeps the menus above a submenu loaded, it would vanish along with them
    Instantiator {
        model: ScriptModel { values: page.active && page.item?.menu ? [page.item.menu, ...page.path] : [] }

        QsMenuOpener {
            required property var modelData
            menu: modelData
        }
    }

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: menu.children

            Item {
                id: entry

                required property var modelData

                width: parent.width
                height: modelData.isSeparator ? 9 : 32

                Rectangle {
                    visible: entry.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 1
                    color: Theme.surface
                }

                ListRow {
                    visible: !entry.modelData.isSeparator
                    opacity: entry.modelData.enabled ? 1 : 0.45
                    text: entry.modelData.text
                    value: entry.modelData.hasChildren ? "\u203A" : ""
                    selected: entry.modelData.checkState === Qt.Checked
                    clickable: page.active && entry.modelData.enabled
                    onClicked: {
                        if (entry.modelData.hasChildren) {
                            page.path = [...page.path, entry.modelData];
                        } else {
                            entry.modelData.triggered();
                            page.closed();
                        }
                    }
                }
            }
        }
    }
}
