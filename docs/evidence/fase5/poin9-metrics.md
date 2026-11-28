# Fase 5 — Poin 9: Metrik resource, latensi, dan CJK typing

Tanggal: 2026-11-28 · Container: `aegisub-e2e` (GHCR `aegisub-browser:3.5.1`) · NAS ZimaOS v1.8.0

## Penggunaan resource (docker stats --no-stream)

| Kondisi | CPU | MEM | % RAM NAS (15.57 GiB) |
|---|---|---|---|
| Idle (Aegisub terbuka, tanpa video) | 1.30–1.83% | 147–152 MiB | 0.92–0.96% |
| Playback video 1080p H.264 (loop, audio sink RUNNING) | 119–131% | ~374 MiB | ~2.4% |

- Angka playback diukur saat sesi poin 3–4 (3 sampel berturut-turut, video loop aktif).
- CPU >100% = multi-core (decode FFMS2 + render libass + encode ulang KasmVNC x264
  untuk streaming) — normal untuk satu stream 1080p via VNC-class remote desktop.
- RAM idle <160 MiB: wajar untuk appliance; satu user ketik subtitle tidak akan
  menekan NAS.

## Latensi (pernyataan jujur, bukan angka lab)

- Verifikasi interaksi dilakukan berbasis screenshot: setiap keystroke xdotool
  (navigasi menu, ketik di edit box, IME preedit) terlihat pada tangkapan layar
  yang diambil ≤250 ms setelah input — batas atas, bukan rata-rata.
- Pipa KasmVNC (WebSocket + x264/WebP) memberikan latensi kelas remote-desktop
  (ratusan ms di LAN); untuk mengetik subtitle ini lebih dari cukup — semua uji
  GUI poin 1–8 dilakukan sepenuhnya lewat browser tanpa kelambatan yang
  mengganggu.
- Tidak ada pengukuran latensi frame-presisi (butuh alat khusus); ini keterbatasan
  metode yang diakui, bukan klaim performa.

## CJK typing (menutup juga gate CJK Fase 3 [~] → [x])

Rantai penuh terbukti di browser: **romaji → preedit → kandidat → commit**.

1. Fokus edit box Aegisub → `Ctrl+Space` → `fcitx5-remote` = **2** (IME aktif).
2. Ketik romaji `konnitiha` → preedit **こんにちは** [Tab-キーで選択] + window
   kandidat mozc (こんにちは [ひらがな] / 今位置は) tampil:
   `poin9-cjk-preedit.png`.
3. `Enter` → commit; grid Aegisub menampilkan line **こんにちは**:
   `poin9-cjk-typing.png` (title bar `* Untitled` = perubahan masuk ke dokumen).

Dua bug image ditemukan & diperbaiki selama debugging ini (fix durable di
`docker/aegisub-supervised`, log lengkap di `docs/DECISIONS.md` D-014):

1. **fcitx5 tanpa session D-Bus** — IM module GTK butuh bus; tanpa `dbus-launch`
   di supervisor, kunci jatuh tembus (IME tak pernah aktif, `fcitx5-remote` gagal
   koneksi). Fix: supervisor kini membuat session bus + `export
   DBUS_SESSION_BUS_ADDRESS` sebelum `fcitx5 -d`.
2. **Profile fcitx5 kosong (hanya keyboard-us)** — mozc terpasang di image tapi
   tidak terdaftar sebagai input method, jadi Ctrl+Space tidak punya apa pun
   untuk di-toggle. Fix: supervisor men-seed profile (mozc/pinyin/hangul) saat
   boot bila belum ada. Catatan: menulis profile dari luar saat fcitx5 masih
   hidup SIA-SIA — fcitx5 menimpa profile dari memori saat keluar (terbukti:
   grep mozc kosong setelah restart). Seed harus terjadi **sebelum** fcitx5
   start, dari supervisor.

Bukti pendukung eksekusi live (pre-rebuild, container lama dengan supervisor
ter-patch): `fcitx5-remote` state 1→2, boot log `Loaded addon mozc`, commit
grid. Re-verify pada image hasil rebuild: lihat `poin9-rebuilt-image-verify.md`.

**Poin 9 LULUS.**
