.pragma library

// Parsers for the facts shown by "About This Computer".

function firstLine(text) {
    return String(text).split("\n")[0].trim();
}

// Value of KEY="value" (or KEY=value) in os-release text; "" when absent.
function osReleaseValue(text, key) {
    const match = String(text).match(new RegExp("^" + key + "=(.*)$", "m"));
    return match ? match[1].trim().replace(/^"|"$/g, "") : "";
}

// "16.0 GB" from /proc/meminfo text; "" when MemTotal is missing.
function memoryText(meminfo) {
    const match = String(meminfo).match(/^MemTotal:\s+(\d+)\s+kB/m);
    if (!match)
        return "";
    return (parseInt(match[1], 10) / 1048576).toFixed(1) + " GB";
}

// First "model name" in /proc/cpuinfo text; "" when absent (some architectures have none).
function processorName(cpuinfo) {
    const match = String(cpuinfo).match(/^model name\s*:\s*(.+)$/m);
    return match ? match[1].trim() : "";
}

// ---------------------------------------------------------------------------------------------
// "About This Computer" laid out like KDE's Info Center ("About this System"): a Software and a
// Hardware section of "Label: value" rows. The functions below only turn text into strings.
// ---------------------------------------------------------------------------------------------

// Output of the start-up probe (SystemInfo.qml): `key=value` lines. `pci` lines (lspci -mm) repeat,
// so they are collected into a list; for any other key the last line wins.
function parseProbe(text) {
    const found = { pci: [] };
    const lines = String(text).split("\n");
    for (let i = 0; i < lines.length; ++i) {
        const at = lines[i].indexOf("=");
        if (at <= 0)
            continue;
        const key = lines[i].slice(0, at);
        const value = lines[i].slice(at + 1).trim();
        if (key === "pci") {
            if (value !== "")
                found.pci.push(value);
        } else {
            found[key] = value;
        }
    }
    return found;
}

// "6.8.7-arch1-1 (64-bit)": the kernel release plus the word size of the machine it runs on.
function kernelText(release, arch) {
    if (!release)
        return "";
    const machine = String(arch || "");
    if (/64/.test(machine))
        return release + " (64-bit)";
    if (/^(i[3-6]86|arm|armv\d.*)$/.test(machine))
        return release + " (32-bit)";
    return release;
}

// "8 × Intel® Core™ i7-8550U CPU @ 1.80GHz": logical processors and the model name, the way Info
// Center words it. "" when /proc/cpuinfo has no model name (some architectures).
function processorsText(cpuinfo) {
    const name = processorName(cpuinfo);
    if (name === "")
        return "";
    const pretty = name.replace(/\(R\)/gi, "\u00ae").replace(/\(TM\)/gi, "\u2122").replace(/\s+/g, " ");
    const count = (String(cpuinfo).match(/^processor\s*:/gm) || []).length;
    return count > 0 ? count + " \u00d7 " + pretty : pretty;
}

// "15.5 GiB of RAM" from /proc/meminfo text; "" when MemTotal is missing.
function ramText(meminfo) {
    const match = String(meminfo).match(/^MemTotal:\s+(\d+)\s+kB/m);
    if (!match)
        return "";
    return (parseInt(match[1], 10) / 1048576).toFixed(1) + " GiB of RAM";
}

// Version in the first line of `hyprctl version` ("Hyprland 0.50.1 built from branch ..."); "" if none.
function hyprlandVersion(line) {
    const match = String(line).match(/^Hyprland\s+v?(\d[^\s,]*)/);
    return match ? match[1] : "";
}

// Version in `quickshell --version` ("quickshell 0.2.1, revision ..."); "" if none.
function quickshellVersion(line) {
    const match = String(line).match(/^quickshell\s+v?(\d[^\s,]*)/i);
    return match ? match[1] : "";
}

// "6.9.1" from `qtpaths6 --qt-version` or from `pacman -Q qt6-base` ("qt6-base 6.9.1-1"); "" if none.
function qtVersion(line) {
    const match = String(line).match(/(\d+\.\d+(?:\.\d+)?)/);
    return match ? match[1] : "";
}

// Names to try in the icon theme for the distribution's logo, best first. os-release names it in
// LOGO; Breeze calls the same pictures distributor-logo-<name>.
function logoCandidates(logo, id) {
    const names = [];
    if (logo)
        names.push(logo);
    if (id) {
        names.push("distributor-logo-" + id);
        names.push("distributor-logo-" + id + "linux");
    }
    return names;
}

function shortVendor(vendor) {
    const name = String(vendor);
    if (/advanced micro devices|\bamd\b|ati technologies/i.test(name))
        return "AMD";
    if (/nvidia/i.test(name))
        return "NVIDIA";
    if (/^intel/i.test(name))
        return "Intel";
    return name.replace(/\s*\[[^\]]*\]/g, "").replace(/,?\s*(inc\.?|corporation|corp\.?|ltd\.?|co\.?)\s*$/i, "").trim();
}

// "NVIDIA GeForce RTX 3070" from the vendor and device of an lspci -mm line: the marketing name in
// [brackets] when there is one ("GA104 [GeForce RTX 3070]"), else the device name as it is.
function gpuName(vendor, device) {
    const bracket = String(device).match(/\[([^\]]+)\]/);
    const model = (bracket ? bracket[1] : String(device)).trim();
    const maker = shortVendor(vendor);
    if (maker === "" || model.toLowerCase().indexOf(maker.toLowerCase()) === 0)
        return model;
    return maker + " " + model;
}

// Names of the graphics adapters among `lspci -mm` lines (VGA, 3D and display controllers).
function gpuNames(pciLines) {
    const wanted = ["VGA compatible controller", "3D controller", "Display controller"];
    const names = [];
    for (let i = 0; i < pciLines.length; ++i) {
        const match = String(pciLines[i]).match(/"([^"]*)"\s+"([^"]*)"\s+"([^"]*)"/);
        if (match && wanted.indexOf(match[1]) >= 0)
            names.push(gpuName(match[2], match[3]));
    }
    return names;
}

// A value from /sys/class/dmi/id; "" for what firmware leaves as a placeholder.
function dmiValue(value) {
    const text = String(value || "").replace(/\s+/g, " ").trim();
    const placeholders = ["to be filled by o.e.m.", "system manufacturer", "system product name", "system version",
                          "default string", "not specified", "not applicable", "none", "unknown", "o.e.m.", "n/a", "default"];
    return placeholders.indexOf(text.toLowerCase()) >= 0 ? "" : text;
}

// The rows of the dialog: [{ title, rows: [{ label, value }] }]. Rows without a value are left out,
// and so is a section with no rows. `info` holds the strings SystemInfo.qml collected.
function aboutSections(info) {
    function rows(list) {
        return list.filter(entry => entry.value !== "" && entry.value !== undefined && entry.value !== null);
    }
    const gpus = info.gpus || [];
    const graphics = gpus.length === 1
        ? [{ label: "Graphics Processor", value: gpus[0] }]
        : gpus.map((name, i) => ({ label: "Graphics Processor " + (i + 1), value: name }));

    const software = rows([
        { label: "Operating System", value: info.osName },
        { label: "Hyprland Version", value: info.hyprlandVersion },
        { label: "Quickshell Version", value: info.quickshellVersion },
        { label: "Qt Version", value: info.qtVersion },
        { label: "Kernel Version", value: info.kernelVersion },
        { label: "Graphics Platform", value: info.graphicsPlatform }
    ]);
    const hardware = rows([
        { label: "Processors", value: info.processors },
        { label: "Memory", value: info.ram }
    ].concat(graphics, [
        { label: "Manufacturer", value: info.manufacturer },
        { label: "Product Name", value: info.productName },
        { label: "System Version", value: info.systemVersion }
    ]));

    return [{ title: "Software", rows: software }, { title: "Hardware", rows: hardware }].filter(section => section.rows.length > 0);
}

// What "Copy to Clipboard" puts on the clipboard: "Label: value" lines, a blank line between sections.
function clipboardText(sections) {
    return sections.map(section => section.rows.map(row => row.label + ": " + row.value).join("\n")).join("\n\n");
}
