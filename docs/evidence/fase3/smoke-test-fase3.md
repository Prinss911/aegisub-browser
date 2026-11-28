# Fase 3 smoke test — 2026-11-28 22:21
Image: aegisub-kasmvnc:3.5.1, container: aegisub-fase3-test, host port: 13000, PUID/PGID: 1000/1000 (D-012)

## Prep: host test dirs (config, fonts)
drwxrwxrwx 3 astronime samba 4096 Nov 28 22:18 /DATA/Downloads/aegisub-data/config
drwxrwxrwx 2 astronime samba 4096 Nov 28 22:18 /DATA/Downloads/aegisub-data/fonts

## CHECK 1: boot + web endpoint
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
08958a14d5844db8680909ebb71209dfc7a9f2ea75fd4905b0a970816fafbd38
- **[PASS]** boot + web — HTTP 401

## CHECK 2: volume /DATA/Media terlihat di container
- **[PASS]** media volume — /data/media berisi: Movies Music TV Shows 

## CHECK 3: font CJK + emoji + scan folder /config/fonts
```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
15
1
10
```
- **[PASS]** fonts — Noto CJK=15, emoji=1, /config/fonts scanned=10

## CHECK 4: auto-start + auto-restart (kill -9 → hidup lagi)
- **[PASS]** auto-restart — old pid=320 → new pid=388 setelah kill -9

## CHECK 5: jalur input CJK (fcitx5 + env GTK_IM_MODULE di proses aegisub)
```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
319
GTK_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
```
- **[PASS]** IME wiring — fcitx5 hidup + aegisub membawa GTK_IM_MODULE=fcitx

## CHECK 6: PUID/PGID — file buatan proses uid 1000 bukan root
```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
1000:1000 /DATA/Downloads/aegisub-data/config/.puid-test
```
- **[PASS]** PUID/PGID — file di host dimiliki 1000:1000 (bukan root)

## CHECK 7: jalur audio (PulseAudio di sesi)
```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
Server String: /defaults/native
Library Protocol Version: 35
Server Protocol Version: 35
```
- **[PASS]** pactl — output di atas; bukti suara di telinga browser = Fase 5

## Screenshot sesi (dengan font CJK terpasang)
- tersimpan: docs/evidence/fase3/aegisub-fase3-window.png

## Cleanup
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
aegisub-fase3-test
- container test dihapus (image tetap)

## Summary: 7 PASS / 0 FAIL
