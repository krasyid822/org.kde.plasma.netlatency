# AGENTS.md — Realtime Network Monitor (Plasmoid KDE Plasma 6)

## 1. Ikhtisar Proyek
Proyek ini adalah applet/widget kustom (**Plasmoid**) untuk desktop **KDE Plasma 6 (teruji pada Plasma 6.8.2 / Qt 6)** yang menampilkan metrik jaringan secara *realtime* (interval 1 detik) di panel/taskbar dengan beban CPU/RAM seminimal mungkin:
- **P (Ping / Latensi):** Mengukur RTT (ms) ke server target (default `1.1.1.1`) dengan batang indikator warna status di sebelah kiri.
- **D (Download):** Kecepatan unduh dalam satuan IEC (`B/s`, `KiB/s`, `MiB/s`) tanpa batang warna.
- **U (Upload):** Kecepatan unggah dalam satuan IEC (`B/s`, `KiB/s`, `MiB/s`) tanpa batang warna.

**Lokasi Instalasi Lokal:**
`~/.local/share/plasma/plasmoids/org.kde.plasma.netlatency/`

---

## 2. Struktur Direktori & File

```text
org.kde.plasma.netlatency/
├── metadata.json                  # Identitas applet Plasma 6 (X-Plasma-API-Minimum-Version: 6.0)
└── contents/
    ├── config/
    │   ├── config.qml             # Definisi kategori tab pada dialog Configure...
    │   └── main.xml               # Skema KConfig (useSystemFont, customFontSize, barHeight, targetHost)
    └── ui/
        ├── configGeneral.qml      # Halaman GUI pengaturan (KCM.SimpleKCM + Kirigami.FormLayout)
        └── main.qml               # Logika utama DataSource, Timer, kalkulasi jaringan, dan UI panel
```

---

## 3. Aturan Teknis & Larangan Keras (Lessons Learned)

Agen **WAJIB** mematuhi aturan berikut saat memodifikasi kode QML/Plasma 6 pada proyek ini:

### A. API & Impor KDE Plasma 6

1. **Gunakan impor tanpa nomor versi** (`import QtQuick`, `import org.kde.kirigami as Kirigami`, `import org.kde.plasma.plasmoid`).
2. **DILARANG menggunakan `PlasmaCore.Theme`:** API tersebut telah dihapus di Plasma 6. Selalu gunakan `Kirigami.Theme` (mis. `Kirigami.Theme.textColor`, `Kirigami.Theme.defaultFont`).
3. **Gunakan `org.kde.plasma.plasma5support` untuk `DataSource`:** Modul ini adalah jembatan resmi yang dipertahankan di Plasma 6 untuk mengakses engine `executable`.

### B. Eksekusi Proses & Efisiensi CPU

1. **DILARANG menggunakan shell pipeline (`|`, `grep`, `awk`) atau `LC_ALL=C` di dalam `DataSource`:** Memasukkan karakter shell akan memaksa `QProcess` melakukan *fork* `/bin/sh` setiap detik. Jalankan binary langsung (`ping -c 1 -W 1 <host>` dan `cat /proc/net/dev`).
2. **DILARANG menjalankan proses persisten tanpa batas (`ping -i 1` tanpa `-c`):** Sinyal `onNewData` pada engine `executable` **hanya terpicu ketika proses selesai (`QProcess::finished`)**, bukan per baris *stream* `stdout`. Selalu gunakan `ping -c 1 -W 1` dan panggil `disconnectSource(sourceName)` di akhir `onNewData`.
3. **Cegah antrean proses menumpuk:** Selalu cek `if (connectedSources.indexOf(cmd) === -1)` sebelum memanggil `connectSource(cmd)`.
4. **Parsing Multi-Locale:** Karena `ping` berjalan tanpa `LC_ALL=C`, regex ekstraksi waktu wajib mendukung format multi-bahasa: `/(?:time|waktu|zeit|temps)=([0-9.,]+)\s*ms/i` dan mengubah koma desimal menjadi titik sebelum `parseFloat`.
5. **Filter Antarmuka `/proc/net/dev`:** Lewati 2 baris header pertama, serta abaikan interface `lo`, `virbr*`, `docker*`, dan `veth*` agar penghitungan *bandwidth* tidak ganda.

### C. Tata Letak QML, Font, & Anti-Jitter

1. **DILARANG menggabungkan `font:` dan `font.features:` pada satu komponen `Label`:** Di QML, hal ini memicu error `Property has already been assigned a value`. Definisikan `Qt.font({ ..., features: { "tnum": 1 } })` di properti `activeFont` tingkat root, lalu ikat `font: root.activeFont` pada setiap `Label`.
2. **Wajib Tabular Numbers (`tnum: 1`) & `TextMetrics`:** Angka berubah setiap 1 detik. Gunakan `TextMetrics` (`"999 ms"` dan `"999,9 KiB/s"`) dengan `horizontalAlignment: Text.AlignRight` pada label nilai agar posisi teks dan batang indikator diam tidak bergeser-geser (*layout jitter*).
3. **Kunci Tinggi Batang Indikator (`Rectangle`):** Di dalam `RowLayout` panel, selalu tetapkan `height`, `Layout.minimumHeight`, `Layout.preferredHeight`, dan `Layout.maximumHeight` ke nilai yang sama (`root.barHeight`) agar terhindar dari *subpixel rounding*.
4. **DILARANG memakai `anchors` di dalam `*Layout`:** Jangan meletakkan `MouseArea` dengan `anchors.fill: parent` langsung di dalam `RowLayout`.
5. **Gunakan `Plasmoid.constraintHints: Plasmoid.CanFillArea**` pada `PlasmoidItem` dan langsung jadikan `RowLayout` sebagai root `compactRepresentation` agar tidak menyusut menjadi `0px` di panel.

---

## 4. Perintah Pengujian & Reload

* **Uji sintaks & pratinjau terisolasi (memerlukan paket `plasma-sdk`):**
```bash
plasmoidviewer -a ~/.local/share/plasma/plasmoids/org.kde.plasma.netlatency -f horizontal

```
*(Catatan: Log `isScreenUiReady` dari `org.kde.desktopcontainment` dan `DeclarativeDropArea` adalah noise bawaan `plasmoidviewer`, abaikan selama tidak ada error yang menunjuk ke path `org.kde.plasma.netlatency`).*

* **Perbarui cache metadata & terapkan perubahan langsung ke taskbar:**
```bash
kbuildsycoca6 --noincremental
plasmashell --replace &
```