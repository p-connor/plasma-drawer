.pragma library

// Accept existing absolute paths and local file URLs without a host.
function localPath(value) {
    const path = String(value || "").replace(/^file:\/\//i, "");
    return /^\/[^/]/.test(path) ? path : "";
}

// The icon chooser also returns theme names such as "start-here-kde".
function iconSource(value) {
    const name = String(value || "");
    return /^[a-zA-Z0-9_+.-]+$/.test(name) ? name : localPath(name);
}
