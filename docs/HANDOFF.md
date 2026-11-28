# HANDOFF — Snapshot state (bukan status hidup; sumber status tetap `WORKFLOW.md`)

> 🇮🇩 **Bahasa Indonesia** (di bawah) · 🇬🇧 [English](#english)

- **Tanggal:** 2026-11-29
- **Fase:** 0–6 **SELESAI SEMUA** (Fase 5: 9/9 gate E2E; Fase 6: dokumen final + release ter-publish + install aktif)
- **Status proyek:** MISI SELESAI — app jalan di NAS dari image GHCR, semua gate terbukti, tile dashboard beres.

## Ringkasan per fase

- **Fase 0 — Recon**: `docs/recon/phase0-recon.md` (dependensi, resep CI upstream, format app ZimaOS, keputusan awal D-001…D-008).
- **Fase 1 — Spike streaming**: 3 opsi diuji nyata (`docs/evidence/fase1/`) → **D-009 KasmVNC 34/45** (Selkies 32/45 fallback, Broadway gugur: audio absen).
- **Fase 2 — Image**: multi-stage `docker/Dockerfile` (build Aegisub v3.5.1 pinned `088ca6c` di ubuntu:noble → runtime `baseimage-kasmvnc:ubuntunoble`); smoke test 7/7 (`docs/evidence/fase2/`); build via BuildKit daemon container (**D-011**, CLI ZimaOS tanpa `docker build`/`buildx`).
- **Fase 3 — Integrasi browser**: autostart supervised, volume `/config/.aegisub` + `/config/fonts` + storage, PUID/PGID 1000 (**D-012**), font Noto CJK + emoji, fcitx5 + GTK IM module, shortcut bentrok di README.
- **Fase 4 — Packaging**: `docker-compose.yml` `x-casaos` valid (**D-013** password default), GitHub Actions amd64 (**D-002**) → GHCR (CI run 46158175630 SUCCESS; pull test dari NAS 2.58 GB); `docs/NETWORKING.md` (cloudflared/Tailscale).
- **Fase 5 — Verifikasi E2E**: 9/9 poin lulus di container `aegisub-e2e` (port 13000, image GHCR, auth aegisub/spike-fase1) — bukti lengkap `docs/evidence/fase5/`:
  1. URL → Aegisub (`poin1-url-aegisub.png`); 2. edit+save `.ass` (`poin2-*`); 3. video 1080p + libass (`poin3-*`); 4. audio sink RUNNING (`poin4-*`); 5. Karaoke Templater penuh, `$kdur` ter-expand (`poin5-automation-e2e.md` + `poin5-templater-result.ass`); 6. clipboard 2 arah (`poin6-*`); 7. restart persist md5 identik (`poin7-*`); 8. resize (`poin8-*`); 9. metrik + CJK (`poin9-metrics.md`: idle 152 MiB/1.8% CPU, playback ~120–131% CPU/~374 MiB, latensi kelas remote-desktop + batasan metode jujur; **CJK typing こんにちは via mozc terbukti** — `poin9-cjk-preedit.png`, `poin9-cjk-typing.png`).
- **Fix image terakhir**: **D-014** — supervisor kini membuat session D-Bus (`dbus-launch` + export) dan men-seed profile fcitx5 (mozc/pinyin/hangul) sebelum fcitx5 start; versi lama image punya 2 bug IME (tanpa bus → kunci jatuh tembus; profile hanya keyboard-us → Ctrl+Space tanpa target). **Ter-publish sebagai release `v3.5.1-r2`** (CI run 46168560793 SUCCESS, `ghcr.io/prinss911/aegisub-browser:3.5.1-r2`, compose install mengarah ke sini); verifikasi first-boot + CJK pada image rebuild & image ter-publish: `docs/evidence/fase5/poin9-rebuilt-image-verify.md` + `poin9-e2e-r2-live.png`.
- **Baseimage pin (D-015)**: tag ubuntunoble berubah diam-diam antar build (xdotool hilang di digest baru; paket produk identik) → `ARG RUNTIME_IMAGE` kini di-pin per digest `sha256:c6d902c2…`; bump digest = keputusan sengaja terdokumentasi.
- **Perbaikan tile dashboard (2026-11-29 malam)**: laporan operator — klik tile di dashboard malah balik ke dashboard. Akar: install awal via `casaos-cli` tidak mem-parse `x-casaos` (record `ports: null` → URL `:unknown`). Fix: uninstall + reinstall via **UI "Install Custom App" (Import → Docker compose)** dengan compose bersih tanpa auth-env; appid kini **`custom__kr2ck669`** (record `port: 32770`, `index: /`, `icon:` raw SVG; klik tile membuka tab baru ber-title "Aegisub"); ikon di-set via Edit → Custom icon url = **D-018** (bukti `docs/evidence/fase6-tile-fixed.png`, `fase6-tile-icon-url.png`). Regresi auth (varian compose tertimpa saat apply D-017 → auth nyala lagi diam-diam) ditutup di **addendum D-016** — HTTP 200 tanpa login terverifikasi ulang, config lama (hotkey.json) di-restore dari backup. Healthcheck compose dibenerin (`/dev/tcp` harus dibungkus `bash -c`; dash selalu gagal) = **D-019** — badge "unhealthy" pada install aktif tetap (kosmetik; CLI apply tak kompatibel dengan record v2app), install berikutnya langsung healthy.
- **Migrasi namespace GitHub (2026-11-29 malam)**: repo + image pindah dari `reffbtc` ke **`Prinss911`** = **D-020** — repo kini `github.com/Prinss911/aegisub-browser`, image `ghcr.io/prinss911/aegisub-browser` (CI pakai `${{ github.repository }}` jadi otomatis ngikut). Docs kini dua bahasa (ID + EN): README, NETWORKING, HANDOFF.

## Keputusan (D-001…D-020, detail di `docs/DECISIONS.md`)

Pin v3.5.1 (D-001) · amd64-first (D-002) · PulseAudio (D-003) · LuaJIT bundled (D-004) · X11+streaming (D-005) · GPLv2 fftw3 (D-006) · build host = NAS (D-007) · app self-auth 1 port (D-008) · **KasmVNC (D-009)** · **baseimage ubuntunoble (D-010)** · BuildKit daemon container (D-011) · PUID/PGID 1000 (D-012) · password default + wajib ganti (D-013) · **IME: session D-Bus + seed profile fcitx5 di supervisor (D-014)** · **baseimage pin digest (D-015)** · **install aktif operator TANPA login (D-016 + addendum regresi auth; app kini `custom__kr2ck669` port 32770)** · **mount penuh semua storage `/DATA`→`/data` + `/media` (D-017)** · **jalur install resmi = UI Custom Install, bukan casaos-cli (D-018)** · **healthcheck `/dev/tcp` wajib bash (D-019)** · **namespace resmi repo+image = Prinss911 (D-020)**.

## Blokir / risiko sisa (jujur)

- **"Suara di telinga browser"** tidak bisa dibuktikan tanpa manusia — jalur audio terbukti penuh via pactl (sink RUNNING, sink-input "Aegisub"); user cukup dengar sendiri sekali.
- **Upload/download via UI KasmVNC tidak diuji** (bukan bagian 9-poin gate) — jalur praktik = SMB share NAS; volume media terbukti penuh (buka/edit/save/templater).
- Build ulang tanpa cache (BuildKit daemon ephemeral) → ~15–20 menit per build.
- Sudo non-interaktif di NAS: jangan di-retry agresif; kredensial NAS hanya di `.nas.env` (gitignored) — jangan pernah masuk log/repo/CI.
- Badge "unhealthy" pada install aktif tetap sampai compose app-nya diedit (D-019) — kosmetik.

## Operasional harian

- Akses NAS: `bash scripts/nas.sh "<cmd>"` dari root repo (kredensial `.nas.env`).
- Install aktif operator: app **`custom__kr2ck669`** (container `aegisub-web`), URL `http://192.168.7.10:32770/`, TANPA login (D-016). Varian compose bersih (tanpa auth-env) tersimpan di NAS: `/DATA/Downloads/aegisub-build/compose-noauth.yml`.
- **Wajib setelah setiap install/apply**: `curl -o /dev/null -w '%{http_code}' http://localhost:32770/` (200 = no-auth utuh — pelajaran addendum D-016) + `docker inspect <ctr> --format '{{json .HostConfig.Binds}}'`.
- Reinstall / ubah besar: **hanya via UI ZimaOS "Install Custom App"** (D-018); `casaos-cli install` merusak metadata tile, `casaos-cli apply` ditolak untuk record v2app (`500 compose app not match`).
- Ikon tile: Edit app → hover kotak ikon → Custom icon url → `https://raw.githubusercontent.com/Prinss911/aegisub-browser/main/docker/aegisub.svg` (D-018).
- Build image di NAS: `bash scripts/fase2-build.sh` (context `/DATA/Downloads/aegisub-build`, monitor `build.log`, selesai = `build.done` berisi exit code).
- Smoke test cepat: `bash scripts/fase2-test.sh` / `scripts/fase3-test.sh`.
- Container E2E: `aegisub-e2e`, port 13000, URL `http://192.168.7.10:13000/` (user `aegisub`).
- Debug IME: `docker exec -u 1000 aegisub-e2e sh -c 'DISPLAY=:1 fcitx5-remote'` (butuh `DBUS_SESSION_BUS_ADDRESS` dari `/proc/<pid aegisub>/environ`).

## Resume prompt (paste di sesi baru)

```
Lanjutkan proyek port Aegisub→browser di ZimaOS. Repo: H:\project\gemini cli\aegisub
(origin = github.com/Prinss911/aegisub-browser). Baca WORKFLOW.md (sumber status) dan
docs/HANDOFF.md dulu. STATUS: PROYEK SELESAI — Fase 0–6 lulus, 9/9 gate E2E (bukti
docs/evidence/fase5/), release v3.5.1-r2 ter-publish di GHCR (ghcr.io/prinss911/
aegisub-browser), install aktif di NAS 192.168.7.10 (kredensial .nas.env, akses
scripts/nas.sh): app custom__kr2ck669 port 32770 TANPA login (D-016), tile dashboard
beres (D-018), docs dua bahasa ID/EN (README/NETWORKING/HANDOFF).
Opsional sisa: badge "unhealthy" di install aktif (D-019, kosmetik — edit compose app
via UI Edit ganti test: healthcheck ke bash -c).
Pakai skill: handoff, verification-before-completion, docs-linter.
```

---

## English

> 🇮🇩 [Bahasa Indonesia](#handoff--snapshot-state-bukan-status-hidup-sumber-status-tetap-workflowmd) · 🇬🇧 **English** (below)

Snapshot of the finished project — the live status source stays `WORKFLOW.md`.

- **Date:** 2026-11-29
- **Phases:** 0–6 **ALL DONE** (Phase 5: 9/9 E2E gates; Phase 6: final docs + published release + live install)
- **Project status:** MISSION COMPLETE — the app runs on the NAS from the GHCR image, all gates have evidence, the dashboard tile is fixed.

### Phase summary

- **Phase 0 — Recon**: `docs/recon/phase0-recon.md` (dependencies, upstream CI recipe, ZimaOS app format, initial decisions D-001…D-008).
- **Phase 1 — Streaming spike**: 3 options really tested (`docs/evidence/fase1/`) → **D-009 KasmVNC 34/45** (Selkies 32/45 fallback, Broadway rejected: no audio).
- **Phase 2 — Image**: multi-stage `docker/Dockerfile` (build Aegisub v3.5.1 pinned `088ca6c` on ubuntu:noble → runtime `baseimage-kasmvnc:ubuntunoble`); smoke tests 7/7 (`docs/evidence/fase2/`); built via a BuildKit daemon container (**D-011** — ZimaOS CLI has no `docker build`/`buildx`).
- **Phase 3 — Browser integration**: supervised autostart, volumes, PUID/PGID 1000 (**D-012**), Noto CJK + emoji fonts, fcitx5 + GTK IM module, browser-shortcut conflicts documented in the README.
- **Phase 4 — Packaging**: valid `docker-compose.yml` with an `x-casaos` block (**D-013** default password), GitHub Actions amd64 (**D-002**) → GHCR (run 46158175630 SUCCESS; pull test from the NAS 2.58 GB); `docs/NETWORKING.md` (cloudflared/Tailscale).
- **Phase 5 — E2E verification**: 9/9 points passed in the `aegisub-e2e` container (port 13000, GHCR image) — full evidence in `docs/evidence/fase5/`: URL→Aegisub; open/edit/save `.ass`; 1080p video + libass; audio sink RUNNING; full Karaoke Templater; two-way clipboard; restart-persistent config (identical md5); window resize; resource metrics + CJK typing こんにちは via mozc.
- **Final image fix — D-014**: the supervisor now creates a D-Bus session (`dbus-launch` + export) and seeds the fcitx5 profile (mozc/pinyin/hangul) before `fcitx5 -d`. Published as release **`v3.5.1-r2`** → `ghcr.io/prinss911/aegisub-browser:3.5.1-r2`; verified on the rebuilt and the published image (`docs/evidence/fase5/poin9-rebuilt-image-verify.md`, `poin9-e2e-r2-live.png`).
- **D-015**: the runtime baseimage is digest-pinned (`sha256:c6d902c2…`) — the moving tag changed underneath us (xdotool dropped); digest bumps are deliberate and documented.
- **Dashboard tile fix (2026-11-29 evening)**: the operator reported that clicking the tile bounced back to the dashboard. Root cause: the original install went through `casaos-cli`, which does not parse `x-casaos` (`ports: null` → URL `:unknown`). Fix: uninstall + reinstall via the **UI "Install Custom App"** path with a clean no-auth compose; the app record is now **`custom__kr2ck669`** (port 32770, index /, Aegisub icon set via Edit → Custom icon url) = **D-018**. The auth regression from the D-017 apply (the variant compose got overwritten, silently re-enabling basic auth) is closed in the **D-016 addendum** — HTTP 200 without login re-verified, old config restored from backup. The compose healthcheck now wraps `/dev/tcp` in `bash -c` = **D-019** (dash has no `/dev/tcp`; the live install keeps the cosmetic "unhealthy" badge, future installs are healthy).
- **GitHub namespace migration (2026-11-29 evening)**: repo + image moved from `reffbtc` to **`Prinss911`** = **D-020** — the repo is now `github.com/Prinss911/aegisub-browser`, the image `ghcr.io/prinss911/aegisub-browser` (CI uses `${{ github.repository }}`, so it follows automatically). Docs are now bilingual (ID + EN): README, NETWORKING, HANDOFF.

### Decisions (D-001…D-020, details in `docs/DECISIONS.md`)

Pin v3.5.1 (D-001) · amd64-first (D-002) · PulseAudio (D-003) · bundled LuaJIT (D-004) · X11+streaming (D-005) · GPLv2 fftw3 (D-006) · build host = NAS (D-007) · app self-auth on one port (D-008) · **KasmVNC (D-009)** · **ubuntunoble baseimage (D-010)** · BuildKit daemon container (D-011) · PUID/PGID 1000 (D-012) · default password + must change (D-013) · **IME: D-Bus session + fcitx5 profile seeding in the supervisor (D-014)** · **baseimage digest pin (D-015)** · **operator's live install WITHOUT login (D-016 + regression addendum; app now `custom__kr2ck669` port 32770)** · **full-storage mounts `/DATA`→`/data` + `/media` (D-017)** · **official install path = UI Custom Install, not casaos-cli (D-018)** · **healthcheck `/dev/tcp` must run under bash (D-019)** · **official repo+image namespace = Prinss911 (D-020)**.

### Remaining risks (honest)

- "Sound actually reaching ears" can't be proven without a human — the audio path is fully proven via pactl (sink RUNNING, sink-input "Aegisub"); the user just needs to hear it once.
- Upload/download via the KasmVNC UI wasn't tested (not part of the 9-point gate) — the practical path is the NAS SMB share; the media volume is fully proven (open/edit/save/templater).
- Rebuilds without cache (ephemeral BuildKit daemon) → ~15–20 min per build.
- Non-interactive sudo on the NAS: don't retry aggressively; NAS credentials live only in `.nas.env` (gitignored) — never in logs/repo/CI.
- The "unhealthy" badge on the live install stays until that app's compose is edited (D-019) — cosmetic.

### Daily operations

- NAS access: `bash scripts/nas.sh "<cmd>"` from the repo root (credentials in `.nas.env`).
- Live install: app **`custom__kr2ck669`** (container `aegisub-web`), URL `http://192.168.7.10:32770/`, no login (D-016). The clean compose variant lives on the NAS at `/DATA/Downloads/aegisub-build/compose-noauth.yml`.
- **Mandatory after every install/apply**: `curl -o /dev/null -w '%{http_code}' http://localhost:32770/` (200 = no-auth intact — D-016 addendum lesson) + `docker inspect <ctr> --format '{{json .HostConfig.Binds}}'`.
- Reinstalls / big changes: **only via the ZimaOS UI "Install Custom App"** (D-018); `casaos-cli install` breaks tile metadata, `casaos-cli apply` is rejected for v2app records (`500 compose app not match`).
- Tile icon: Edit app → hover the icon box → Custom icon url → the repo's raw SVG (D-018).
- NAS image builds: `bash scripts/fase2-build.sh`; quick smoke tests: `scripts/fase2-test.sh` / `scripts/fase3-test.sh`; E2E container `aegisub-e2e` port 13000 (user `aegisub`); IME debug via `fcitx5-remote` with the D-Bus address from `/proc/<pid>/environ`.
