const defaults = {
    NetworkToggle: 0,
    BluetoothToggle: 2,
    PowerSwitcher: 4,
    DoNotDisturb: 8,
    VpnToggle: 9,
    CaptureToggle: 10,
    ColorPicker: 11,
    BrightnessSlider: 12,
    AudioWidget: 16,
    AudioWidgetSource: 20,
};

const definitions = {
    NetworkToggle: ["Network", 2],
    BluetoothToggle: ["Bluetooth", 2],
    PowerSwitcher: ["Power profiles", 4],
    DoNotDisturb: ["DND", 1, "Do not disturb"],
    VpnToggle: ["VPN", 1],
    CaptureToggle: ["Record", 1, "Screen recording"],
    ColorPicker: ["Color", 1, "Color picker"],
    BrightnessSlider: ["Brightness", 4],
    AudioWidget: ["Output volume", 4],
};

function catalog(files) {
    const result = [];
    for (const file of files) {
        const name = file.slice(0, -4);
        if (name === "AudioList" || name === "VolumeSlider") continue;
        const [label, span, title] = definitions[name] ?? [
            name.replace(/([a-z])([A-Z])/g, "$1 $2"),
            4,
        ];
        const properties =
            name === "BrightnessSlider"
                ? { backend: "external", device: "1" }
                : {};
        result.push({
            key: name,
            file,
            label,
            title: title || label,
            span,
            properties,
        });
        if (name === "AudioWidget") {
            const input = label.replace("Output", "Input");
            result.push({
                key: name + "Source",
                file,
                label: input,
                title: input,
                span,
                properties: { type: "source" },
            });
        }
    }
    return result;
}

function fits(items, slot, span) {
    return (
        (slot % 4) + span <= 4 &&
        items.every((i) => slot + span <= i.slot || slot >= i.slot + i.span)
    );
}

function place(items, widget, start = 0) {
    let slot = start;
    while (!fits(items, slot, widget.span)) ++slot;
    return items.concat([Object.assign({}, widget, { slot })]);
}

function restore(catalog, json) {
    let slots;
    try {
        slots = JSON.parse(json);
    } catch (_) {}
    if (!slots || typeof slots !== "object" || Array.isArray(slots))
        slots = defaults;
    // Older layouts could store the slider and device list separately.
    for (const suffix of ["", "Source"]) {
        const key = "AudioWidget" + suffix;
        if (slots[key] === undefined && slots !== defaults)
            slots[key] = slots["VolumeSlider" + suffix] ?? slots["AudioList" + suffix];
    }
    let items = [];
    for (const widget of catalog) {
        const slot = slots[widget.key];
        if (Number.isSafeInteger(slot) && slot >= 0 && slot < 10000)
            items = place(items, widget, slot);
    }
    return compact(items);
}

function serialize(items) {
    const slots = {};
    for (const item of items) slots[item.key] = item.slot;
    return JSON.stringify(slots);
}

// Drop empty rows, preserving deliberate gaps within a row.
function compact(items) {
    const rows = [...new Set(items.map((i) => Math.floor(i.slot / 4)))].sort(
        (a, b) => a - b,
    );
    return items.map((i) =>
        Object.assign({}, i, {
            slot: rows.indexOf(Math.floor(i.slot / 4)) * 4 + (i.slot % 4),
        }),
    );
}

function move(items, widget, slot) {
    const others = items.filter((i) => i.key !== widget.key);
    const displaced = others.filter((i) => !fits([i], slot, widget.span));
    let result = place(
        others.filter((i) => !displaced.includes(i)),
        widget,
        slot,
    );
    for (const item of displaced) {
        const target = widget.slot + Math.max(0, item.slot - slot);
        result = place(
            result,
            item,
            fits(result, target, item.span) ? target : 0,
        );
    }
    return compact(result);
}
