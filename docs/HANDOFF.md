# HANDOFF — Snapshot state (bukan status hidup; sumber status tetap `WORKFLOW.md`)

- **Tanggal:** 2026-11-28
- **Fase:** 2 SELESAI (4/4 gate + Automation 4 lulus, smoke test 7/7 PASS) → berikutnya **Fase 3 — Integrasi browser (seamless)**

## Selesai
- **Fase 0**: recon lengkap (`docs/recon/phase0-recon.md`), 7 skill wajib dibuat, D-001…D-008 dicatat.
- **Fase 1 (selesai 2026-11-28)**: spike 3 opsi streaming (`docs/evidence/fase1/`) → **D-009 KasmVNC 34/45** (fallback Selkies 32/45; Broadway gugur). Gate audio [~] (suara di telinga browser = Fase 5 poin 4).
- **Fase 2 (selesai 2026-11-28)**: image `aegisub-kasmvnc:3.5.1` (2.34 GB) ter-build di NAS + smoke test **7/7 PASS**:
  - Multi-stage Dockerfile (`docker/Dockerfile`): stage build `ubuntu:noble` (git clone tag v3.5.1 + verifikasi commit `088ca6c`, meson release+strip, semua fitur enabled, LuaJIT bundled) → stage runtime baseimage-kasmvnc **ubuntunoble** (D-010) + bundling lib via ldd-closure (SONAME-preserving) + autostart.
  - Fitur terbukti: fontconfig 2.15.0, libass 0.17.1, wx 3.2.4, libpulse 16.1, ffms2 5.0.0, fftw3 3.3.10, hunspell 1.7.2, uchardet 0.0.8, default_audio_output=PulseAudio, LuaJIT bundled 2.1.1720049189, Automation 4 (kara-templater.lua) — `docs/evidence/fase2/build-summary.md` + `smoke-test.md` CHECK 4.
  - ldd 0 "not found"; auth 401; GUI Aegisub 3.5.1 hidup + screenshot `aegisub-window.png`; pactl `Server String: /defaults/native`.
  - Skrip re-runnable: `scripts/fase2-build.sh` (push context ke `/DATA/Downloads/aegisub-build` + build detached via setsid), `scripts/fase2-test.sh` (6 checks + evidence otomatis).

## Keputusan
- D-001 pin v3.5.1; D-002 amd64-first; D-003 audio PulseAudio; D-004 LuaJIT bundled; D-005 tidak ada headless → X11+streaming; D-006 lisensi GPLv2 (fftw3); D-007 build/verifikasi di NAS; D-008 app self-auth + 1 port; **D-009 streaming = KasmVNC (34/45, tentatif sampai Fase 5)**; **D-010 runtime base = `baseimage-kasmvnc:ubuntunoble`** (wx 3.2.4 ≥ minimum 3.2.2 = identik resep CI upstream; bookworm wx 3.2.1 < minimum); **D-011 build image via BuildKit daemon container** (CLI ZimaOS tidak punya `docker build`/`buildx` — terukur; buildctl-daemonless gagal karena ENTRYPOINT buildkitd; pola final: daemon container privileged + `buildctl` exec + `docker load`).

## Blokir / risiko
- **Gate audio Fase 1 masih [~]** + flip conditions D-009 (margin A–B 2/45) — pembuktian & keputusan final di Fase 5 (suara di telinga browser, latensi ms, clipboard/resize/HiDPI dgn browser nyata).
- Build ulang tanpa cache (BuildKit daemon ephemeral) → ~10–15 menit per build; Dockerfile harus tetap benar karena dipakai lagi di CI GHCR (Fase 4).
- `/DATA` root-owned → build context di `/DATA/Downloads/aegisub-build` (writable); `/DATA/docker-stuff` TIDAK bisa dibuat sebagai user astronime.
- Docker CLI NAS warning `config.json permission denied` (HOME=/DATA tak writable) — harmless, semua operasi docker tetap jalan.
- Fase 3/5 butuh browser manusia untuk bukti audio/latensi — koordinasi dengan operator.
- Sudo non-interaktif di NAS: jangan di-retry agresif; deploy via UI Custom Install.
- Kredensial NAS hanya di `.nas.env` (gitignored) — scan bukti Fase 2: bersih (0 kecocokan).

## Langkah berikutnya (Fase 3 — Integrasi browser seamless)
1. Autostart sudah jalan (`/defaults/autostart`=aegisub); bukti "buka URL → langsung Aegisub" dgn browser nyata.
2. Volume `/DATA/AppData/aegisub/{config,fonts}` + folder media (PUID/PGID, file save bukan root-owned) + persistensi config & cache FFMS2.
3. Font CJK + emoji + folder `/fonts` di-mount ke fontconfig.
4. Clipboard 2-arah, resize otomatis, shortcut bentrok, audio sinkron — uji dgn browser (partial di Fase 3, final di Fase 5).

## Resume prompt (paste di sesi baru)
```
Lanjutkan proyek port Aegisub→browser di ZimaOS. Repo: H:\project\gemini cli\aegisub.
Baca WORKFLOW.md (sumber status) dan docs/HANDOFF.md dulu. Fase 0–2 SELESAI.
Image aegisub-kasmvnc:3.5.1 (2.34 GB) sudah ter-build & lulus smoke test 7/7 di NAS
192.168.7.10 (kredensial .nas.env, akses via scripts/nas.sh; build via BuildKit daemon = D-011,
runtime base ubuntunoble = D-010, streaming KasmVNC = D-009 tentatif sampai Fase 5).
Sekarang Fase 3: integrasi seamless — volume /DATA/AppData/aegisub (config/fonts, PUID/PGID),
persistensi config + cache FFMS2, font CJK/emoji, clipboard 2-arah, resize otomatis, audio,
shortcut bentrok. Bukti ke docs/evidence/fase3/. Keputusan ke docs/DECISIONS.md, gate ke
WORKFLOW.md. Pakai skill: systematic-debugging, security-and-hardening, browser-use:web-gui-tester.
```
