# Fase 5 — Poin 7: Restart container → config & file tetap ada

Tanggal: 2026-11-28 · Container: `aegisub-e2e` · `docker restart` penuh (bukan reconnect)

## Pre-restart (state sebelum restart)

```
/config/.aegisub/mru.json      md5 84ed6514f56e996bcbb9d51fbf39d8fb
/config/.aegisub/hotkey.json   md5 e927897232736a0b66925f122706e644
/config/.aegisub/ffms2cache/1025978433_37522465_-4641785427.ffindex  (index FFMS2 dari video)
/data/media/Movies/aegisub-test/karaoke-template.ass  (hasil Karaoke Templater)
```

## Restart

```
$ docker restart aegisub-e2e
$ docker ps --filter name=aegisub-e2e --format '{{.Status}}'
Up 20 seconds
$ curl -o /dev/null -w '%{http_code}' http://192.168.7.10:13000/
401   ← NGINX auth hidup lagi
```

## Post-restart

```
/config/.aegisub/mru.json      md5 84ed6514f56e996bcbb9d51fbf39d8fb   ← IDENTIK
/config/.aegisub/hotkey.json   md5 e927897232736a0b66925f122706e644   ← IDENTIK
/config/.aegisub/ffms2cache/1025978433_37522465_-4641785427.ffindex  ← UTUH
/data/media/Movies/aegisub-test/karaoke-template.ass  ← UTUH (md5 7330989c...)
aegisub process: pid 285 (instance baru auto-start oleh supervisor)
```

Bukti visual:
- `poin7-fresh-window.png` — sesi baru "Untitled - Aegisub 3.5.1" (auto-start bekerja, panel KasmVNC tampil)
- `poin7-recent-list.png` — dialog Open Subtitles → sidebar **Recent** menampilkan
  `karaoke-template.ass` dan `sample.ass` dari sesi SEBELUM restart — mru.json
  terbaca oleh instance baru = config benar-benar ter-load, bukan cuma utuh di disk.

**Poin 7 LULUS.**
