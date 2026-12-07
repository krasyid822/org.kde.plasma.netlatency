# NetLatency

## Preview
![](_media/image.png)
![](_media/image-2.png)

## Content

**NetLatency** is a lightweight KDE Plasma 6 applet that shows live network metrics in the panel, refreshed every second:

| Label | Metric | Description |
|-------|--------|-------------|
| **P** | Ping / Latency | RTT in milliseconds to the target host, with a color-coded status bar on the left |
| **D** | Download | Incoming throughput in IEC units (`B/s`, `KiB/s`, `MiB/s`) |
| **U** | Upload | Outgoing throughput in IEC units (`B/s`, `KiB/s`, `MiB/s`) |

The ping status bar color indicates connection quality:

- **Blue** (`#3daee9`) — under 60 ms
- **Orange** (`#f67400`) — 60–149 ms
- **Red** (`#da4453`) — 150 ms or more, or unreachable (`Offline` / `Err`)

Clicking the applet opens the full representation, which lists Ping, Download, and Upload on separate lines.

## Requirements

- KDE Plasma 6.0 or newer (tested on Plasma 6.8.2 / Qt 6)
- `ping` (usually provided by `iputils`)
- `/proc/net/dev` (standard Linux kernel interface)

## Installation

```bash
git clone https://github.com/krasyid822/netlatency.git
mkdir -p ~/.local/share/plasma/plasmoids
cp -r netlatency ~/.local/share/plasma/plasmoids/org.kde.plasma.netlatency
kbuildsycoca6 --noincremental
```

Or install directly from a local checkout:

```bash
kpackagetool6 --type Plasma/Applet --install .
```

Then restart Plasma Shell or add the widget from **Add Widgets… → System Information → Realtime Network Monitor**.

To apply changes after editing the source:

```bash
kbuildsycoca6 --noincremental
kstart plasmashell --replace &
```

## Configuration

Open **Configure Realtime Network Monitor…** to adjust:

| Option | Default | Description |
|--------|---------|-------------|
| Use system font size | On | Follow the theme's default font size |
| Custom font size | 10 pt | Used when the system font option is disabled (6–24 pt) |
| Indicator bar height | 16 px | Height of the ping status bar (8–32 px) |
| Target ping host | `1.1.1.1` | Hostname or IP address used for latency measurement |

## How it works

- Latency is measured with `ping -c 1 -W 1 <host>` executed once per tick.
- Throughput is derived from the RX/TX byte counters in `/proc/net/dev`, ignoring `lo`, `virbr*`, `docker*`, and `veth*` interfaces.
- Values are rendered with tabular numbers (`tnum`) and fixed-width slots based on `TextMetrics`, so the text and indicator bar do not jitter as numbers change.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
