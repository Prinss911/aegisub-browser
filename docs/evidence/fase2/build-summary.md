# Fase 2 — Build summary (NAS 192.168.7.10)

- **Tanggal:** 2026-11-28
- **Image:** `aegisub-kasmvnc:3.5.1` — 2.34 GB (ter-load di NAS, `docker images`)
- **Build result:** `build.done` = `0` (sukses) — `/DATA/Downloads/aegisub-build/build.done`
- **Metode:** BuildKit v0.34.2 daemon container (`moby/buildkit:buildx-stable-1`, privileged, ephemeral) + `buildctl` via `docker exec`, output `type=docker` → tar → `docker load` (lihat D-011; CLI ZimaOS tidak punya `docker build`/`buildx` — terukur)

## Timing langkah build (build.log)

```
#9  DONE 0.5s     (git clone v3.5.1 + verifikasi commit 088ca6c)
#10 DONE 7.5s     (ldd closure + bundling libs ke /stage-extras)
#11 DONE 185.4s   (apt deps + meson setup + meson compile + meson install)
#12 DONE 2.3s     (stage-1 apt: libpulse0 + hunspell-en-us)
#13 DONE 1.2s     (COPY /stage/ /)
#14 DONE 2.8s     (COPY /stage-extras/usr/ /usr/)
#15 DONE 2.5s     (autostart aegisub)
#16 DONE 17.3s    (export image.tar)
```

## Versi & fitur (log meson — kutipan verbatim)

```
#11 31.34 Project version: 3.5.1
#11 11.85 Run-time dependency fontconfig found: YES 2.15.0
#11 11.85 Run-time dependency libass found: YES 0.17.1
#11 11.85 Run-time dependency WxWidgets found: YES 3.2.4
#11 11.85 Run-time dependency libpulse found: YES 16.1
#11 11.85 Run-time dependency ffms2 found: YES 5.0.0
#11 11.85 Run-time dependency fftw3 found: YES 3.3.10
#11 11.85 Run-time dependency hunspell found: YES 1.7.2
#11 11.85 Run-time dependency uchardet found: YES 0.0.8
#11 32.07 Dependency luajit found: YES 2.1.1720049189 (overridden)  # bundled, D-004
#11 30.47     default_audio_output : PulseAudio
```

Catatan: `Run-time dependency luajit found: NO (tried pkgconfig)` diikuti
`Dependency luajit found: YES ... (overridden)` = memang pakai subproject bundel
(system_luajit=false), bukan kegagalan.

## Verifikasi runtime

- `ldd /usr/bin/aegisub` di container: **0 "not found"** (smoke-test.md CHECK 2)
- File `/usr/share/doc/aegisub/ldd-aegisub.txt` di dalam image: **0 "not found"**
- `aegisub` autostart + pgrep alive + screenshot: `aegisub-window.png`
  (title bar tertulis "Untitled - Aegisub 3.5.1")
- Web endpoint: HTTP 401 → auth NGINX aktif (smoke-test.md CHECK 1)
- PulseAudio server terjangkau: `pactl info` → `Server String: /defaults/native`

## Riwayat perbaikan (systematic-debugging)

1. Build #1 gagal: `docker build`/`buildx` tidak ada di CLI ZimaOS → D-011 (BuildKit daemon).
2. Build #1 gagal lagi: `COPY /stage-extras/ /` vs symlink `/lib` (merged-usr noble) —
   "cannot copy to non-directory" → remap path ke `/usr/lib/...`.
3. Build #2 sukses tapi smoke test: 10 libs "not found" — bundling `readlink -f` menyalin
   di bawah nama real (`.so.0.2.4`), ld.so mencari nama SONAME (`.so.0`) → fix: salin
   path SONAME asli dengan remap `/lib→/usr/lib` (cp mengikuti symlink, nama dipertahankan).
4. Build #3 + smoke test: **7 PASS / 0 FAIL** (`smoke-test.md`, 2026-11-28 09:35).
