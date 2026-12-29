function width(m) {
    return Math.round((m.transform % 2 ? m.height : m.width) / m.scale);
}

function height(m) {
    return Math.round((m.transform % 2 ? m.width : m.height) / m.scale);
}

function bounds(outputs) {
    const x = Math.min(...outputs.map((m) => m.x));
    const y = Math.min(...outputs.map((m) => m.y));
    return {
        x,
        y,
        width: Math.max(...outputs.map((m) => m.x + width(m))) - x,
        height: Math.max(...outputs.map((m) => m.y + height(m))) - y,
    };
}

function overlaps(a, b) {
    return (
        a.x < b.x + width(b) &&
        b.x < a.x + width(a) &&
        a.y < b.y + height(b) &&
        b.y < a.y + height(a)
    );
}

function issue(outputs) {
    if (outputs.length < 2) return "";
    const connected = new Set([outputs[0]]);
    for (const a of outputs) {
        if (outputs.some((b) => b !== a && overlaps(a, b)))
            return "Displays overlap. Drag them apart.";
    }

    connected.forEach((a) => {
        for (const b of outputs) {
            const dx =
                Math.min(a.x + width(a), b.x + width(b)) - Math.max(a.x, b.x);
            const dy =
                Math.min(a.y + height(a), b.y + height(b)) - Math.max(a.y, b.y);
            if ((dx === 0 && dy > 0) || (dy === 0 && dx > 0)) connected.add(b);
        }
    });
    return connected.size === outputs.length
        ? ""
        : "Join the edges of all displays.";
}

function snap(outputs, index, x, y, threshold) {
    const m = outputs[index];
    const others = outputs.filter((_, i) => i !== index);

    let best = { x, y };
    let distance = Infinity;

    function consider(px, py) {
        const d = (px - x) ** 2 + (py - y) ** 2;
        if (
            d < distance &&
            !others.some((o) =>
                overlaps(Object.assign({}, m, { x: px, y: py }), o),
            )
        ) {
            distance = d;
            best = { x: px, y: py };
        }
    }

    function align(pos, start, size, own) {
        const end = start + size - own;
        const anchors = [start, Math.round((start + end) / 2), end];
        const near = anchors.sort(
            (a, b) => Math.abs(a - pos) - Math.abs(b - pos),
        )[0];

        return Math.abs(near - pos) <= threshold
            ? near
            : Math.max(start - own + 1, Math.min(start + size - 1, pos));
    }

    for (const o of others) {
        const ax = align(x, o.x, width(o), width(m));
        const ay = align(y, o.y, height(o), height(m));
        consider(o.x - width(m), ay);
        consider(o.x + width(o), ay);
        consider(ax, o.y - height(m));
        consider(ax, o.y + height(o));
    }
    return best;
}
