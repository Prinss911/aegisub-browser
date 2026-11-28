# Fase 2 smoke test — 2026-11-28 09:35
Image: aegisub-kasmvnc:3.5.1, container: aegisub-fase2-test, port host: 13000

## CHECK 1: container boot + web endpoint
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
dbaa4bdf546f565d23c73d467cf0c3674dfcd7609ba058cd87f703c5f3354cb0
- **[PASS]** container boot + web — HTTP 401 from http://192.168.7.10:13000/

## CHECK 2: ldd bersih (tanpa 'not found')
- **[PASS]** ldd clean — 0 missing libs for /usr/bin/aegisub

## CHECK 3: versi Aegisub (build log + binary)
- **[PASS]** version 3.5.1 — meson: 'Project version: 3.5.1'; binary present/executable (upstream has no --version flag: src/main.cpp opens args as files)

## CHECK 4: fitur aktif (meson) + Automation 4 scripts
```
#11 [build 5/6] RUN meson setup build --prefix=/usr --buildtype=release --strip       -Dsystem_luajit=false -Ddefault_library=static       -Dffms2=enabled -Dhunspell=enabled -Duchardet=enabled -Dfftw3=enabled       -Dlibpulse=enabled -Dalsa=disabled -Dopenal=disabled -Dportaudio=disabled       -Ddefault_audio_output=PulseAudio       -Dtests=false -Denable_update_checker=false     && meson compile -C build     && meson install -C build --skip-subprojects luajit --destdir /stage
#11 11.85 Run-time dependency fontconfig found: YES 2.15.0
#11 11.85 Run-time dependency libass found: YES 0.17.1
#11 11.85 Run-time dependency WxWidgets found: YES 3.2.4
#11 11.85 Run-time dependency libpulse found: YES 16.1
#11 11.85 Run-time dependency ffms2 found: YES 5.0.0
#11 11.85 Run-time dependency fftw3 found: YES 3.3.10
#11 11.85 Run-time dependency hunspell found: YES 1.7.2
#11 11.85 Run-time dependency uchardet found: YES 0.0.8
#11 30.47     default_audio_output : PulseAudio
```
- **[PASS]** Automation 4 — kara-templater.lua present in /usr/share/aegisub/automation/autoload

## CHECK 5: binary jalan di sesi X (autostart) + screenshot
- **[PASS]** aegisub process alive in session — pgrep aegisub OK after boot (autostart)
- **[PASS]** screenshot — docs/evidence/fase2/aegisub-window.png

## CHECK 6: jalur audio (PulseAudio server di sesi)
```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
Server String: /defaults/native
Library Protocol Version: 35
Server Protocol Version: 35
```
- **[PASS]** pactl reachable — output above; real playback proof deferred to Fase 5 (documented)

## Cleanup
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
aegisub-fase2-test
- test container removed (image kept)

## Summary: 7 PASS / 0 FAIL
