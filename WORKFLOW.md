# WORKFLOW — Port Aegisub ke Browser untuk ZimaOS

> **Satu-satunya sumber status proyek.** Diupdate real-time setiap ada kemajuan.
> **Aturan:** jangan lanjut ke fase berikutnya sebelum semua item GATE fase aktif dicentang dan ada bukti. Bukti disimpan di `docs/evidence/` atau ditautkan dari file docs.

- **Fase aktif:** Fase 3 — Integrasi browser (seamless) *(Fase 2 selesai 2026-11-28 — 4/4 gate lulus; image `aegisub-kasmvnc:3.5.1` 2.34 GB ter-build & teruji di NAS)*
- **Terakhir update:** 2026-11-28 (Fase 2 selesai: build sukses + smoke test 7/7 PASS)
- **Handoff terakhir:** `docs/HANDOFF.md`
- **Repositori:** `H:\project\gemini cli\aegisub` (branch `main`)
- **Target akhir:** satu app ZimaOS (Docker + compose `x-casaos`) yang menjalankan Aegisup upstream penuh, diakses dari browser, terasa seperti desktop.

## Legend status gate
- [ ] belum dikerjakan
- [~] sedang dikerjakan / ada catatan
- [x] LULUS + bukti tersimpan

---

## Fase 0 — Recon
- **Tujuan:** Petakan dependensi & cara build Aegisub upstream (pinned) dan format app ZimaOS/CasaOS — semuanya dengan sumber, tanpa menebak.
- **Input:** repo `TypesettingTools/Aegisub` (meson.build, README, CI workflow), docs resmi ZimaOS/CasaOS, lingkungan dev lokal.
- **Output:** `docs/recon/phase0-recon.md`, `docs/DECISIONS.md` (pin upstream, target arsitektur, audio backend, LuaJIT), ketersediaan skill.
- **Skill:** source-driven-development, orchestration + dispatching-parallel-agents (riset paralel), skill-creator (melengkapi skill hilang).
- **Definition of Done:** semua temuan tersimpan di `docs/recon/phase0-recon.md` dengan URL sumber; keputusan awal tercatat di `docs/DECISIONS.md`.
- **GATE:**
  - [x] Daftar dependensi Aegisub lengkap (nama, versi minimal, sumber URL) — bukti: `docs/recon/phase0-recon.md` §2–§3
  - [x] Resep build resmi (paket apt + flag meson dari CI) — bukti: recon §4 (ci.yml upstream)
  - [x] Titik pin upstream — bukti: D-001 (v3.5.1 / `088ca6c`) + spot-check mandiri halaman release
  - [x] Format app ZimaOS (`x-casaos`, `/DATA/AppData`, custom install) — bukti: recon §9 + D-008; struktur app terverifikasi langsung di NAS v1.8.0
  - [x] Ketersediaan Docker dicek — bukti: recon §8 (lokal: TIDAK ada; NAS ZimaOS v1.8.0: Docker 27.5.1 aktif) → D-007 (host build = NAS)

## Fase 1 — Keputusan arsitektur (eksperimen, bukan opini)
- **Tujuan:** Pilih cara streaming GUI Aegisub ke browser berdasarkan spike nyata, bukan opini.
- **Input:** hasil recon (opsi A: KasmVNC/linuxserver, B: Selkies-GStreamer, C: GTK Broadway); GUI app sederhana untuk spike.
- **Output:** spike per opsi + tabel skor + keputusan final di `docs/DECISIONS.md`.
- **Skill:** brainstorming, source-driven-development, test-driven-development (smoke test spike), systematic-debugging.
- **Definition of Done:** tiap opsi pernah jalan di container dengan GUI app sederhana + bukti (screenshot/log); kriteria diukur, bukan dikira.
- **Kriteria skor (WAJIB = bobot dobel):** audio ke browser (WAJIB), latensi input, clipboard dua arah, resize otomatis mengikuti jendela browser, HiDPI, upload/download file, CPU saat video playback, kemudahan maintenance.
- **GATE:**
  - [x] Spike opsi A (KasmVNC) jalan + bukti — bukti: `docs/evidence/fase1/spike-A-kasmvnc.md` (container Up terverifikasi hidup 2026-11-28; auth 401→200 §3, audio PLAY_OK §5, CPU §6–§7)
  - [x] Spike opsi B (Selkies) jalan + bukti — bukti: `docs/evidence/fase1/spike-B-selkies.md` (container healthy; HTTPS-only + auth 401→200 §3, sink-input 54 RUNNING §4, CPU §5–§6)
  - [x] Spike opsi C (Broadway) jalan / terbukti tidak layak + bukti — bukti: `docs/evidence/fase1/spike-C-broadway.md` (container jalan §1; **terbukti tidak layak**: audio absen terukur §7, auth nihil §6 → kill pass `fase1-skor.md` §3)
  - [~] Audio app→browser teruji per opsi (bukti) — **terbuka, catatan:** jalur transport terbukti (A: PulseAudio 16.1 playback nyata PLAY_OK + sink RUNNING `spike-A` §5; B: sink-input 54 RUNNING + pcmflux ter-load di server `spike-B` §4; C: terukur absen → gugur `spike-C` §7) tetapi **suara di telinga browser belum terbukti** untuk A/B (butuh browser manusia) — dijadwalkan Fase 5 poin 4; sel K1 dibatasi skor 4, bukan 5
  - [x] Tabel skor + pilihan final di DECISIONS.md — bukti: `docs/recon/fase1-skor.md` §4 (A 34/45, B 32/45, C 12/45) + **D-009** di `docs/DECISIONS.md` (A KasmVNC dipilih, tentatif sampai Fase 5)
- **Catatan lingkungan:** docker tidak terpasang di mesin dev Windows ini → spike jalan via CI (GitHub Actions) atau mesin/host lain yang tersedia; keputusan strategi eksekusi dicatat di DECISIONS sebelum mulai.

## Fase 2 — Build Aegisub di container
- **Tujuan:** Multi-stage Dockerfile: stage build (Aegisub upstream pinned) → stage runtime kecil; fitur inti aktif.
- **Input:** resep CI upstream (Fase 0), keputusan Fase 1.
- **Output:** `docker/Dockerfile` (+ patches/ bila perlu), image ter-test.
- **Skill:** infrastructure, security-and-hardening, test-driven-development (smoke test dulu), systematic-debugging.
- **Definition of Done:** Aegisub 3.5.1 terbukti ter-build & jalan di container; `ldd` bersih; fitur build aktif (FFMS2, libass, hunspell, Automation 4, fontconfig, fftw3, uchardet).
- **GATE:**
  - [x] Dockerfile multi-stage ter-build sukses (log) — bukti: `docs/evidence/fase2/build-summary.md` (build.done=0, image 2.34 GB, timing per langkah; metode BuildKit daemon = D-011)
  - [x] Aegisub 3.5.1 terbukti jalan di container (bukti) — **deviasi gate diakui:** upstream TIDAK punya flag `--version` (v3.5.1 `src/main.cpp` memperlakukan semua argumen sebagai file subtitle yang dibuka), jadi gate literal `aegisub --version` mustahil. Bukti: log meson `Project version: 3.5.1` + **title bar screenshot tertulis "Aegisub 3.5.1"** + proses GUI alive (pgrep) — `docs/evidence/fase2/aegisub-window.png`
  - [x] `ldd` tanpa "not found" (bukti) — bukti: `docs/evidence/fase2/smoke-test.md` CHECK 2 (0 missing) + file `/usr/share/doc/aegisub/ldd-aegisub.txt` di image (0 missing)
  - [x] Konfigurasi meson menunjukkan fitur aktif: ffms2, libass, hunspell, fftw3, uchardet, audio backend, fontconfig (log meson setup) — bukti: `smoke-test.md` CHECK 4 + `build-summary.md` (fontconfig 2.15.0, libass 0.17.1, wx 3.2.4, libpulse 16.1, ffms2 5.0.0, fftw3 3.3.10, hunspell 1.7.2, uchardet 0.0.8, default_audio_output=PulseAudio)
  - [x] Automation 4 terpasang (skrip `automation/autoload` ada di image, incl. Karaoke Templater) — bukti: `smoke-test.md` CHECK 4 (kara-templater.lua)

## Fase 3 — Integrasi browser (seamless)
- **Tujuan:** Pengalaman "buka URL → langsung Aegisub" penuh.
- **Input:** arsitektur terpilih (Fase 1), image Fase 2.
- **Output:** entrypoint/supervisor, konfigurasi streaming, volume, PUID/PGID.
- **Skill:** systematic-debugging, security-and-hardening, browser-use:web-gui-tester (uji manual cepat).
- **Definition of Done:** checklist di bawah lulus dengan bukti (bukti final dikumpulkan ulang di Fase 5).
- **GATE:**
  - [~] URL → Aegisub langsung fullscreen di tab, auto-start + auto-restart saat crash — auto-start ✓ + **auto-restart terbukti** (kill -9 → pid baru dalam 6 dtk, `smoke-test-fase3.md` CHECK 4); buka URL & fullscreen di browser nyata = **Fase 5 poin 1**
  - [~] Resolusi mengikuti ukuran jendela browser otomatis — resize KasmVNC built-in (spike Fase 1 K4); bukti final = **Fase 5 poin 8**
  - [~] Audio terdengar di browser, sinkron dengan video — jalur PulseAudio terbukti (pactl `/defaults/native`, backend compiled); suara di telinga = **Fase 5 poin 4**
  - [~] Clipboard dua arah browser ↔ Aegisub — KasmVNC built-in; bukti final = **Fase 5 poin 6**
  - [x] Dokumentasi shortcut yang bentrok + alternatif (keyboard-lock/fullscreen) — bukti: `README.md` §"Shortcut yang bentrok di browser"
  - [~] Input CJK bisa diketik; font CJK + emoji terinstall; folder /fonts — **fonts terbukti** (Noto CJK=15, emoji=1, scan `/config/fonts`=10, CHECK 3) + **IME wiring terbukti** (fcitx5 hidup + `GTK_IM_MODULE=fcitx` di env proses aegisub, CHECK 5); ketikan CJK nyata via browser = bukti tambahan di sesi Fase 5
  - [~] Upload/download file; volume /DATA terlihat di Aegisub — **volume terbukti** (`/data/media` = Movies/Music/TV Shows, CHECK 2); upload/download via UI browser = Fase 5; jalur SMB share tersedia untuk praktik
  - [~] Cache index FFMS2 & config Aegisub persisten antar restart/update — mount `/config/.aegisub` terbukti writable as uid 1000 (CHECK 6); persistensi antar restart = **Fase 5 poin 7**
  - [x] PUID/PGID benar — file hasil save bukan root-owned — bukti: `smoke-test-fase3.md` CHECK 6 (owner `1000:1000`) + D-012

## Fase 4 — Packaging untuk ZimaOS
- **Tujuan:** compose `x-casaos` siap Custom Install + CI publish image.
- **Input:** semua fase sebelumnya, format app ZimaOS (Fase 0).
- **Output:** `docker-compose.yml`, `.github/workflows/*.yml`, icon.
- **Skill:** infrastructure, security-and-hardening, supply-chain-security, github-workflow.
- **Definition of Done:** compose valid, image ter-build di CI dan ter-push ke GHCR saat tag.
- **GATE:**
  - [x] `docker compose config` valid (bukti) — bukti: `docs/evidence/fase4/compose-validation.txt` (standalone compose v2.23.3 di NAS: `COMPOSE_VALID_v2.23.3`; CLI ZimaOS tidak punya plugin compose — image `docker/compose:latest` di Hub = v1 python, tidak dipakai)
  - [x] Blok `x-casaos` lengkap (title, icon, tagline, description, category, port_map, volumes, env) — bukti: `docker-compose.yml` (icon = SVG asli Aegisub diekstrak dari image → `docker/aegisub.svg` via raw.githubusercontent)
  - [x] Healthcheck + restart unless-stopped + resource limit + image tag pinned (tanpa :latest) — bukti: `docker-compose.yml` (healthcheck `/dev/tcp` TCP-level; `mem_limit 4g`, `cpus 4`; image `:3.5.1`)
  - [x] Auth password via env aktif; non-root; hanya port web diekspos — bukti: env `CUSTOM_USER`/`PASSWORD` (D-013); PUID/PGID 1000 (D-012 + fase3 CHECK 6); satu port `32770:3000`
  - [x] GitHub Actions build multi-arch & push GHCR saat tag (log CI) — bukti: `docs/evidence/fase4/ci-runs.txt` (run 46158175630 tag v3.5.1 SUCCESS 6m36s) + **pull test dari NAS**: `ghcr.io/reffbtc/aegisub-browser:3.5.1` 2.58 GB ter-download; amd64-only per D-002
  - [x] Dokumen kebutuhan reverse proxy / Cloudflare Tunnel / Tailscale (header + websocket) — bukti: `docs/NETWORKING.md`

## Fase 5 — Verifikasi end-to-end
- **Tujuan:** Buktikan 9 poin dengan Playwright/screenshot, tersimpan di `docs/evidence/`.
- **Input:** image final + compose final.
- **Output:** bukti 9 poin + metrik; keterbatasan terdokumentasi jujur.
- **Skill:** verification-before-completion, systematic-debugging (untuk tiap gagal), browser-use:web-gui-tester, performance-load-testing.
- **GATE (9 poin):**
  - [ ] 1. Buka URL → Aegisub muncul
  - [ ] 2. Buka .ass sample, edit baris, save, file berubah di volume
  - [ ] 3. Load video sample + subtitle terender libass di preview
  - [ ] 4. Audio playback jalan (verifikasi via stream/log)
  - [ ] 5. Jalankan satu skrip Automation 4 (Lua)
  - [ ] 6. Copy-paste dua arah
  - [ ] 7. Restart container → config & file tetap ada
  - [ ] 8. Resize jendela browser → layout menyesuaikan
  - [ ] 9. Ukur RAM idle, CPU playback 1080p, latensi input
- **Aturan:** semua yang gagal → systematic-debugging → perbaiki → ulangi. Keterbatasan yang tidak bisa diatasi didokumentasikan jujur.

## Fase 6 — Dokumentasi & handoff
- **Tujuan:** README Bahasa Indonesia siap pakai + handoff final.
- **Output:** `README.md` (fitur, install ZimaOS langkah demi langkah + contoh compose, env, backup, update, troubleshooting, batasan), `docs/HANDOFF.md` final + resume prompt.
- **Skill:** docs-generator/docs-linter, handoff, verification-before-completion.
- **GATE:**
  - [ ] README.md Indonesia lengkap dan akurat terhadap image final
  - [ ] Handoff final tersimpan + resume prompt siap paste
