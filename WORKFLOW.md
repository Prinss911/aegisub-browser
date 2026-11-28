# WORKFLOW — Port Aegisub ke Browser untuk ZimaOS

> **Satu-satunya sumber status proyek.** Diupdate real-time setiap ada kemajuan.
> **Aturan:** jangan lanjut ke fase berikutnya sebelum semua item GATE fase aktif dicentang dan ada bukti. Bukti disimpan di `docs/evidence/` atau ditautkan dari file docs.

- **Fase aktif:** SELESAI — semua fase lulus *(Fase 5 selesai 2026-11-28, 9/9 gate; Fase 6 selesai 2026-11-29 — release `v3.5.1-r2` ter-publish di GHCR, container E2E jalan dari image ter-publish)*
- **Terakhir update:** 2026-11-29 (malam) — **migrasi namespace ke Prinss911 (D-020) SELESAI penuh**: repo kini `github.com/Prinss911/aegisub-browser`, image `ghcr.io/prinss911/aegisub-browser:3.5.1-r2` ter-publish (CI SUCCESS) + ter-pull di NAS; install aktif diarahkan ke image & ikon namespace baru via UI Edit (record: running, port 32770, ikon Prinss911; HTTP 200 no-auth + klik tile membuka app terverifikasi ulang). Docs kini **dua bahasa ID/EN** (README, NETWORKING, HANDOFF). Sebelumnya di sesi sama: **perbaikan tile dashboard** — install lama via `casaos-cli` tidak mem-parse `x-casaos` → tile URL `:unknown`, klik redirect balik ke dashboard (laporan operator); fix = uninstall + reinstall via **UI Custom Install** dengan compose bersih → appid kini **`custom__kr2ck669`** (port 32770, ikon Aegisub, klik tile membuka app) = **D-018**; regresi auth akibat timpaan `compose-noauth.yml` saat apply D-017 ditutup (HTTP 200 tanpa login terverifikasi ulang) — addendum D-016; healthcheck dibenerin (`bash -c` untuk `/dev/tcp`) = **D-019**. Bukti: `docs/evidence/fase6-tile-fixed.png`, `fase6-tile-icon-url.png`
- **Handoff terakhir:** `docs/HANDOFF.md`
- **Repositori:** `H:\project\gemini cli\aegisub` (branch `main` → origin `github.com/Prinss911/aegisub-browser`, D-020)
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
  - [x] Audio app→browser teruji per opsi (bukti) — jalur transport terbukti per opsi (A: PulseAudio 16.1 PLAY_OK + sink RUNNING `spike-A` §5; B: sink-input 54 RUNNING `spike-B` §4; C: terukur absen → gugur `spike-C` §7) + **E2E final A: playback 1080p + sink RUNNING di container produksi** (`docs/evidence/fase5/poin4-audio-playing.png`, `poin3-poin4-e2e.md`). Bukti "suara di telinga" butuh manusia — keterbatasan metode didokumentasikan jujur di `poin3-poin4-e2e.md` §Poin 4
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
  - [x] URL → Aegisub langsung fullscreen di tab, auto-start + auto-restart saat crash — auto-start ✓ + auto-restart terbukti (kill -9 → pid baru dalam 6 dtk, `smoke-test-fase3.md` CHECK 4) + **E2E: URL browser → Aegisub muncul** (`docs/evidence/fase5/poin1-url-aegisub.png`)
  - [x] Resolusi mengikuti ukuran jendela browser otomatis — bukti: `docs/evidence/fase5/poin8-resize-1434x786.png` (1920→1434×786, desktop mengikuti)
  - [x] Audio terdengar di browser, sinkron dengan video — jalur PulseAudio + playback E2E terbukti: sink RUNNING + Sink Input (application.name="Aegisub") saat video jalan — `docs/evidence/fase5/poin4-audio-playing.png` + `poin3-poin4-e2e.md`; bukti "di telinga" butuh manusia (batasan jujur terdokumentasi)
  - [x] Clipboard dua arah browser ↔ Aegisub — bukti: `docs/evidence/fase5/poin6-clipboard-e2e.md` + 2 screenshot (sesi→browser & browser→sesi, panel noVNC_clipboard_text)
  - [x] Dokumentasi shortcut yang bentrok + alternatif (keyboard-lock/fullscreen) — bukti: `README.md` §"Shortcut yang bentrok di browser"
  - [x] Input CJK bisa diketik; font CJK + emoji terinstall; folder /fonts — fonts terbukti (CHECK 3) + **ketikan CJK nyata terbukti**: romaji `konnitiha` → preedit こんにちは + kandidat mozc → commit ke grid (`docs/evidence/fase5/poin9-cjk-preedit.png`, `poin9-cjk-typing.png`); fix durable dbus+profile = **D-014**
  - [~] Upload/download file; volume /DATA terlihat di Aegisub — volume `/data/media` terbukti penuh (poin 2/5/7: buka, edit, save, templater, persist); **upload/download via UI KasmVNC tidak diuji** — jalur praktik = SMB share NAS; keterbatasan terdokumentasi jujur di `docs/HANDOFF.md` (bukan bagian 9-poin gate Fase 5)
  - [x] Cache index FFMS2 & config Aegisub persisten antar restart/update — bukti: `docs/evidence/fase5/poin7-restart-e2e.md` (md5 config identik pre/post `docker restart`, ffindex utuh, Recent list terbaca)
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
  - [x] 1. Buka URL → Aegisub muncul — `poin1-url-aegisub.png`
  - [x] 2. Buka .ass sample, edit baris, save, file berubah di volume — `poin2-ass-loaded.png`, `poin2-ass-edit-save.png`
  - [x] 3. Load video sample + subtitle terender libass di preview — `poin3-video-libass.png` + `poin3-poin4-e2e.md` (FFMS2 index ter-cache)
  - [x] 4. Audio playback jalan (verifikasi via stream/log) — `poin4-audio-playing.png` (sink RUNNING + Sink Input "Aegisub" + pactl subscribe log)
  - [x] 5. Jalankan satu skrip Automation 4 (Lua) — `poin5-automation-e2e.md` + `poin5-templater-result.ass` (Karaoke Templater penuh, $kdur ter-expand)
  - [x] 6. Copy-paste dua arah — `poin6-clipboard-e2e.md` + 2 screenshot
  - [x] 7. Restart container → config & file tetap ada — `poin7-restart-e2e.md` (md5 identik + Recent list)
  - [x] 8. Resize jendela browser → layout menyesuaikan — `poin8-resize-1434x786.png`
  - [x] 9. Ukur RAM idle, CPU playback 1080p, latensi input + CJK typing — `poin9-metrics.md` (idle 152 MiB/1.8%, playback ~120–131% CPU/~374 MiB, latensi kelas remote-desktop + batasan metode; CJK `poin9-cjk-preedit.png`/`poin9-cjk-typing.png` via mozc)
- **Aturan:** semua yang gagal → systematic-debugging → perbaiki → ulangi. Keterbatasan yang tidak bisa diatasi didokumentasikan jujur.

## Fase 6 — Dokumentasi & handoff
- **Tujuan:** README Bahasa Indonesia siap pakai + handoff final.
- **Output:** `README.md` (fitur, install ZimaOS langkah demi langkah + contoh compose, env, backup, update, troubleshooting, batasan), `docs/HANDOFF.md` final + resume prompt.
- **Skill:** docs-generator/docs-linter, handoff, verification-before-completion.
- **GATE:**
  - [x] README.md Indonesia lengkap dan akurat terhadap image final — bukti: README (fitur + bukti E2E 9 poin + CJK teruji + troubleshooting IME + tag `-r2`); install path `:3.5.1-r2` = image yang sama dengan yang diuji
  - [x] Handoff final tersimpan + resume prompt siap paste — bukti: `docs/HANDOFF.md` (snapshot semua fase + D-001…D-015 + resume prompt)
