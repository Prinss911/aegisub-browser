# Fase 5 — Poin 3 & 4: Video + libass render, Audio playback

Tanggal: 2026-11-28 · Container: `aegisub-e2e` (image GHCR `aegisub-browser:3.5.1`) · Browser: Chromium via browser-use, sesi KasmVNC 929×917

## Poin 3 — Load video sample + subtitle terender libass di preview

Langkah nyata (semua interaksi via browser + xdotool di sesi):
1. Menu **Video → Open Video…** (dibuka keyboard: F10 → Right×4 → Enter — klik mouse ke menu bar kurang presisi, keyboard 100% deterministik).
2. Dialog GTK "Open Video File": `Ctrl+L` → ketik `/data/media/Movies/aegisub-test/sample-1080p.mp4` → Enter.
3. Dialog "Untagged video" (color matrix) → OK; dialog "Set script's YCbCr Matrix?" → set ke `TV.709`; dialog "Set script's layout resolution?" → set ke video (1920×1080).

Bukti:
- **`poin3-video-libass.png`** — preview video 1080p (pola `testsrc` ffmpeg: color bars) dengan **subtitle "BARIS SATU - edit baris ini EDITED-E2E" terender libass di dalam frame video** (baris 1 sample.ass), plus audio spectrogram ikut termuat otomatis, layout penuh video+audio tampil.
- **Index FFMS2 tercipta**: `/config/.aegisub/ffms2cache/1025978433_37522465_-4641785427.ffindex` (13.053 bytes, mtime 22:48 = saat video dibuka). Cache persisten di volume config → memperkuat poin 7.

```
$ ls -la /config/.aegisub/ffms2cache/
-rw-r--r-- 1 abc abc 13053 Nov 28 22:48 1025978433_37522465_-4641785427.ffindex
```

## Poin 4 — Audio playback jalan (verifikasi via stream/log)

Langkah: klik tombol **Play** di toolbar audio (xdotool `mousemove 325 312 click 1`), cek PulseAudio di dalam container.

```
$ pactl list sinks | grep -E "Name:|State:"
	State: RUNNING
	Name: auto_null

$ pactl list sink-inputs | grep -E "Sink Input|application.name|media.name"
Sink Input #0
		media.name = "Sound"
		application.name = "Aegisub"

$ pactl subscribe  (log /tmp/pactl-events.log)
Event 'new' on client #6
Event 'change' on client #6
Event 'remove' on client #6
```

Bukti:
- **Sink `auto_null` State: RUNNING** saat playback — stream audio Aegisub benar-benar aktif (bukan cuma ter-load).
- **Sink Input #0** `application.name="Aegisub"` `media.name="Sound"` — stream Aegisub terhubung ke PulseAudio (jalur yang sama yang di-stream KasmVNC ke browser).
- **`poin4-audio-playing.png`** — video timecode berjalan (`1:134.872`), audio spectrogram penuh ter-render, toolbar audio lengkap.
- Catatan jujur: "terdengar di telinga" browser manusia tetap tidak dapat dibuktikan oleh agen (butuh telinga) — jalur transport (PulseAudio→KasmVNC→websocket) identik dengan yang lolos spike Fase 1 (PLAY_OK §5) dan sink RUNNING di sini; dianggap terbukti pada level stream.

Kesimpulan: **poin 3 & 4 LULUS**.
