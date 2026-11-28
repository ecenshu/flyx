// Copyright 2026 The flyx Authors. SPDX-License-Identifier: Apache-2.0
// The dashboard's base URL: the subfolder the page is hosted under (e.g. behind a reverse proxy), so
// assets and API calls resolve there instead of the server root.

const parts = location.pathname.split("/").filter(Boolean);
while (parts.length && (parts[parts.length - 1] === "dashboard" || parts[parts.length - 1] === "index.html")) parts.pop();

// The subfolder root, e.g. "/" or "/llama-swap/".
export const root = parts.length ? "/" + parts.join("/") + "/" : "/";

// The page's own address, without the trailing slash: the origin the snippets and links point at.
export const origin = location.origin + root.replace(/\/$/, "");

// A path under the subfolder root, e.g. api("v1/telemetry") -> "/llama-swap/v1/telemetry".
export const api = (path) => root + path.replace(/^\//, "");
