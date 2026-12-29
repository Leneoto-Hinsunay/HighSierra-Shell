pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/sysinfo.js" as Parse

// Facts shown by "About This Computer", laid out like KDE's Info Center ("About this System").
// Most are read from /etc and /proc; the rest (machine type, graphics adapter, versions of
// Hyprland, Quickshell and Qt) come from one short probe that runs at start-up.
Singleton {
    id: root

    // From /etc and /proc.
    property string osName: ""
    property string osId: ""
    property string osLogo: ""
    property string hostName: ""
    property string kernel: ""
    property string processor: ""
    property string memory: ""
    property string processors: ""
    property string ram: ""

    // From the probe below. Each stays "" (or empty) when the program or file is not there, and
    // the dialog leaves that row out.
    property string arch: ""
    property string hyprlandVersion: ""
    property string quickshellVersion: ""
    property string qtVersion: ""
    property var gpus: []
    property string manufacturer: ""
    property string productName: ""
    property string systemVersion: ""
    // wl-copy is installed, so "Copy to Clipboard" can work.
    property bool canCopy: false

    // Hyprland only runs on Wayland.
    readonly property string graphicsPlatform: "Wayland"
    readonly property string kernelVersion: Parse.kernelText(kernel, arch)

    // The distribution's logo from the icon theme ("" when the theme has none: the dialog then draws
    // the Hyprland mark).
    readonly property string logoUrl: {
        const names = Parse.logoCandidates(osLogo, osId);
        for (let i = 0; i < names.length; ++i) {
            const url = Quickshell.iconPath(names[i], true);
            if (url && url !== "")
                return url;
        }
        return "";
    }

    // What the dialog lists: [{ title, rows: [{ label, value }] }].
    readonly property var sections: Parse.aboutSections({
        osName: osName,
        hyprlandVersion: hyprlandVersion,
        quickshellVersion: quickshellVersion,
        qtVersion: qtVersion,
        kernelVersion: kernelVersion,
        graphicsPlatform: graphicsPlatform,
        processors: processors,
        ram: ram,
        gpus: gpus,
        manufacturer: manufacturer,
        productName: productName,
        systemVersion: systemVersion
    })

    FileView {
        path: "/etc/os-release"
        onLoaded: {
            root.osName = Parse.osReleaseValue(text(), "PRETTY_NAME");
            root.osId = Parse.osReleaseValue(text(), "ID");
            root.osLogo = Parse.osReleaseValue(text(), "LOGO");
        }
    }

    FileView {
        path: "/proc/sys/kernel/hostname"
        onLoaded: root.hostName = Parse.firstLine(text())
    }

    FileView {
        path: "/proc/sys/kernel/osrelease"
        onLoaded: root.kernel = Parse.firstLine(text())
    }

    FileView {
        path: "/proc/meminfo"
        onLoaded: {
            root.memory = Parse.memoryText(text());
            root.ram = Parse.ramText(text());
        }
    }

    FileView {
        path: "/proc/cpuinfo"
        onLoaded: {
            root.processor = Parse.processorName(text());
            root.processors = Parse.processorsText(text());
        }
    }

    // One `key=value` line per fact; a program that is missing just leaves its value empty.
    readonly property var probeScript: [
        'echo "arch=$(uname -m)"',
        'echo "hyprland=$(hyprctl version 2>/dev/null | head -n 1)"',
        'echo "quickshell=$( (quickshell --version || qs --version) 2>/dev/null | head -n 1)"',
        'echo "qt=$( (qtpaths6 --qt-version || qmake6 -query QT_VERSION || pacman -Q qt6-base) 2>/dev/null | head -n 1)"',
        'for f in sys_vendor product_name product_version; do echo "dmi_$f=$(cat /sys/class/dmi/id/$f 2>/dev/null)"; done',
        'lspci -mm 2>/dev/null | while IFS= read -r l; do echo "pci=$l"; done',
        'command -v wl-copy >/dev/null 2>&1 && echo "wlcopy=1"',
        'true'
    ].join("\n")

    Process {
        id: probe

        command: ["sh", "-c", root.probeScript]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const found = Parse.parseProbe(text);
                root.arch = found.arch ? found.arch : "";
                root.hyprlandVersion = Parse.hyprlandVersion(found.hyprland);
                root.quickshellVersion = Parse.quickshellVersion(found.quickshell);
                root.qtVersion = Parse.qtVersion(found.qt);
                root.gpus = Parse.gpuNames(found.pci);
                root.manufacturer = Parse.dmiValue(found.dmi_sys_vendor);
                root.productName = Parse.dmiValue(found.dmi_product_name);
                root.systemVersion = Parse.dmiValue(found.dmi_product_version);
                root.canCopy = found.wlcopy === "1";
            }
        }
    }
}
