pragma Singleton

import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io

// Shows the workspaces on the island when one is switched to, a window is moved to one
// or one wants attention (urgent)
Singleton {
    id: root

    readonly property var list: [...I3.workspaces.values].sort((a, b) =>
        (a.number < 0) - (b.number < 0) || a.number - b.number || a.name.localeCompare(b.name))
    property string target: "" // where a window was just moved to
    property var visibleOn: ({}) // workspace name by monitor
    property int moved: 0 // id of the moved window
    property string peekedOn: "" // monitor whose hovered pill already lists them

    function show(output) {
        if (output !== peekedOn) Osd.show("workspaces", output);
    }

    // Where a window is in the tree, null if it's gone
    function locate(node, id, place = {}) {
        if (node.type === "output") place = { output: node.name };
        if (node.type === "workspace") place = { output: place.output, workspace: node.name };
        if (node.id === id) return place;
        for (const child of [...node.nodes, ...node.floating_nodes]) {
            const found = locate(child, id, place);
            if (found) return found;
        }
        return null;
    }

    I3IpcListener {
        subscriptions: ["workspace", "window"]
        onIpcEvent: event => {
            const data = JSON.parse(event.data);
            if (event.type === "workspace" && data.change === "focus") {
                const { name, output } = data.current;
                // The same one: only the focus went to another monitor, for example with the mouse
                if (root.visibleOn[output] === name) return;
                root.visibleOn[output] = name;
                root.target = "";
                root.show(output);
            } else if (event.type === "workspace" && data.change === "urgent") {
                // Also sent when it is over. With Peace on, only the dot next to the clock appears.
                if (!data.current.urgent || Settings.peace) return;
                root.target = "";
                root.show(data.current.output);
            } else if (event.type === "workspace" && data.change === "move") {
                visible.running = true;
            } else if (event.type === "window" && data.change === "move") {
                root.moved = data.container.id;
                tree.running = true;
            }
        }
    }

    Process {
        id: visible
        running: true
        command: ["swaymsg", "-r", "-t", "get_workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = {};
                for (const w of JSON.parse(text)) if (w.visible) now[w.output] = w.name;
                root.visibleOn = now;
            }
        }
    }

    // Moves inside a workspace look the same, so see where the window is now
    Process {
        id: tree
        command: ["swaymsg", "-r", "-t", "get_tree"]
        stdout: StdioCollector {
            onStreamFinished: {
                const { output, workspace } = root.locate(JSON.parse(text), root.moved) ?? {};
                if (!workspace || workspace.startsWith("__i3") || workspace === I3.focusedWorkspace?.name) return;
                root.target = workspace;
                root.show(output); // where it went, each monitor only lists its own
            }
        }
    }
}
