# Flank

A lightweight, native macOS menu bar app that puts clean side docks on **both the far-left and far-right edges** of your dual, triple, or multi-monitor setup.

macOS natively allows only **one** Dock bar at a time — either the leftmost *or* rightmost outer edge, never both. **Flank** solves that with zero private APIs and zero Accessibility permissions: two sleek, native SwiftUI/AppKit floating docks that automatically mirror your pinned macOS Dock apps, running apps, Finder, and Trash.

![Flank flanking a triple-monitor setup](docs/images/triple-monitor-diagram.svg)

---

## Features

- **Simultaneous Far-Left & Far-Right Docks** — Automatically attaches to the outermost monitors in any dual, triple, or N-monitor layout (including staggered vertical offsets and negative display coordinates). On a single monitor, both docks flank it cleanly.
- **Interactive Monitor Illustration** — Click the clean three-monitor menu bar icon to view a live scaled diagram of your registered displays. Click either outer dock bar right inside the illustration (or use the switches below) to turn **Left** and **Right** docks On/Off independently.
- **Per-Side Auto-Hide & Fixed Modes** — Choose **Auto-Hide** (stays completely off-screen until your cursor touches the 4 px outer edge trigger) or **Fixed** (floating translucent pill) independently for each side.
- **Live macOS Dock Sync** — Mirrors your pinned Dock apps from `com.apple.dock.plist` in exact order, adds currently running apps after a separator, and includes **Finder** and **Trash** (with live empty/full icon detection).
- **Native Polish** — Smooth slide-in/out animations, hover magnification wave, inward app-name tooltips, outer-edge running indicator dots, native right-click context menus (*Show/Open*, *Show in Finder*, *Hide*, *Quit*), dynamic icon downscaling for shorter displays, and `Launch at Login` (`SMAppService`).
- **Modern Three-Monitor Menu Bar Icon** — Crisp vector template icon that adapts automatically to light and dark menu bars and visually indicates which sides are enabled.
- **Zero Dependencies & Zero Private APIs** — Pure Swift (`Package.swift`), AppKit, and SwiftUI. No Accessibility, Screen Recording, or Input Monitoring prompts required.

---

## Screenshots

### Menu Bar Popover (Triple & Dual Monitor Layouts)

| Triple-Monitor Setup (Left Auto-Hide, Right Fixed) | Dual-Monitor Setup (Both Auto-Hide) |
| :---: | :---: |
| ![Flank popover showing triple monitors](docs/images/popover-triple.png) | ![Flank popover showing dual monitors](docs/images/popover-dual.png) |

### Menu Bar Icon States

![Flank three-monitor menu bar icon preview](docs/images/menubar-icon-preview.png)

> Tip: Want to showcase Flank running on your physical desk setup? Drop a real desktop screenshot into `docs/images/` and link it here!

---

## Requirements

- **macOS 14.0 (Sonoma)** or later (tested on macOS 27.2.1 Apple Silicon)
- **Swift 6.0+** (via Xcode or Xcode Command Line Tools)

---

## Installation (Build from Source)

1. Clone the repository:
   ```bash
   git clone https://github.com/<your-username>/flank.git
   cd flank
   ```

2. Build the `.app` bundle and install it to `/Applications`:
   ```bash
   make install
   ```
   *(Or build without installing: `./scripts/build-app.sh` → outputs `build/Flank.app`.)*

3. Launch Flank:
   ```bash
   open /Applications/Flank.app
   ```

4. Look for the **three-monitor icon** in your menu bar (Flank runs as a menu-bar-only app with `LSUIElement = true`, so it won't clutter your main Dock).

### Opening in Xcode

Because Flank uses Swift Package Manager with no brittle `.xcodeproj`, you can open it directly in Xcode:

```bash
open Package.swift
```

---

## Development & Tests

```bash
# Run unit tests for display layout, plist parsing, panel positioning, settings & icons
make test

# Build release Flank.app bundle and ad-hoc sign it
make app

# Regenerate README popover & icon preview PNGs from the real SwiftUI views
make previews

# Remove build artifacts
make clean
```

### Architecture

```text
Sources/
├── FlankCore/            # Pure, unit-testable models, geometry, plist parser & icon renderer
│   ├── DisplayDescriptor.swift
│   ├── MonitorLayout.swift
│   ├── DockItem.swift
│   ├── DockPlistParser.swift
│   ├── DockItemsBuilder.swift
│   ├── DockPanelPositioner.swift
│   ├── FlankSettings.swift
│   └── MenuBarIconRenderer.swift
└── Flank/                # AppKit lifecycle, live services & SwiftUI UI
    ├── main.swift
    ├── AppDelegate.swift
    ├── PreviewRenderer.swift
    ├── Services/
    │   ├── DisplayManager.swift
    │   ├── DockMonitorService.swift
    │   ├── EdgeDockController.swift
    │   ├── EdgeDockPanel.swift
    │   └── LaunchAtLoginService.swift
    └── Views/
        ├── GlassBackground.swift
        ├── MonitorDiagramView.swift
        ├── MenuBarPopoverView.swift
        ├── DockContentView.swift
        └── DockItemView.swift
```

---

## Notes & Troubleshooting

- **Fixed mode vs. screen space:** Public macOS APIs don't let third-party apps shrink `NSScreen.visibleFrame` to push maximized windows aside. In **Fixed** mode, Flank floats as a slim translucent pill on the outer edge; in **Auto-Hide** mode (the default), it stays tucked completely off-screen until your cursor hits the edge.
- **Coexisting with the native macOS Dock:** Keep your native Dock auto-hidden at the bottom (or wherever you prefer) so it never competes with Flank's left and right outer edges.
- **Trash icon empty/full state:** If macOS restricts access to `~/.Trash`, Flank safely falls back to the standard Trash icon and still opens Trash when clicked.
- **Launch at Login:** `SMAppService.mainApp` works when Flank is launched as a bundled `.app` (e.g., `/Applications/Flank.app`), and is disabled automatically when run directly via `swift run`.

---

## License

Released under the [MIT License](LICENSE).
