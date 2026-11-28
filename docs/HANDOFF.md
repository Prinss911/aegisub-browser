# HANDOFF — Snapshot state (bukan status hidup; sumber status tetap `WORKFLOW.md`)

- **Tanggal:** 2026-11-28
- **Fase:** 0–5 SELESAI (Fase 5: 9/9 gate E2E lulus) → **Fase 6 — Dokumentasi & handoff** (sedang finalisasi)
- **Status proyek:** MISI SELESAI secara teknis — app jalan di NAS dari image GHCR, semua gate terbukti; Fase 6 hanya penutupan dokumen.

## Ringkasan per fase

- **Fase 0 — Recon**: `docs/recon/phase0-recon.md` (dependensi, resep CI upstream, format app ZimaOS, keputusan awal D-001…D-008).
- **Fase 1 — Spike streaming**: 3 opsi diuji nyata (`docs/evidence/fase1/`) → **D-009 KasmVNC 34/45** (Selkies 32/45 fallback, Broadway gugur: audio absen).
- **Fase 2 — Image**: multi-stage `docker/Dockerfile` (build Aegisub v3.5.1 pinned `088ca6c` di ubuntu:noble → runtime `baseimage-kasmvnc:ubuntunoble`); smoke test 7/7 (`docs/evidence/fase2/`); build via BuildKit daemon container (**D-011**, CLI ZimaOS tanpa `docker build`/`buildx`).
- **Fase 3 — Integrasi browser**: autostart supervised, volume `/config/.aegisub` + `/config/fonts` + `/data/media`, PUID/PGID 1000 (**D-012**), font Noto CJK + emoji, fcitx5 + GTK IM module, shortcut bentrok di README.
- **Fase 4 — Packaging**: `docker-compose.yml` `x-casaos` valid (**D-013** password default), GitHub Actions multi-arch… amd64 (**D-002**) → GHCR `ghcr.io/reffbtc/aegisub-browser:3.5.1` (CI run 46158175630 SUCCESS; pull test dari NAS 2.58 GB); `docs/NETWORKING.md` (cloudflared/Tailscale).
- **Fase 5 — Verifikasi E2E**: 9/9 poin lulus di container `aegisub-e2e` (port 13000, image GHCR, auth aegisub/spike-fase1) — bukti lengkap `docs/evidence/fase5/`:
  1. URL → Aegisub (`poin1-url-aegisub.png`); 2. edit+save `.ass` (`poin2-*`); 3. video 1080p + libass (`poin3-*`); 4. audio sink RUNNING (`poin4-*`); 5. Karaoke Templater penuh, `$kdur` ter-expand (`poin5-automation-e2e.md` + `poin5-templater-result.ass`); 6. clipboard 2 arah (`poin6-*`); 7. restart persist md5 identik (`poin7-*`); 8. resize (`poin8-*`); 9. metrik + CJK (`poin9-metrics.md`: idle 152 MiB/1.8% CPU, playback ~120–131% CPU/~374 MiB, latensi kelas remote-desktop + batasan metode jujur; **CJK typing こんにちは via mozc terbukti** — `poin9-cjk-preedit.png`, `poin9-cjk-typing.png`).
- **Fix image terakhir**: **D-014** — supervisor kini membuat session D-Bus (`dbus-launch` + export) dan men-seed profile fcitx5 (mozc/pinyin/hangul) sebelum fcitx5 start; versi lama image punya 2 bug IME (tanpa bus → kunci jatuh tembus; profile hanya keyboard-us → Ctrl+Space tanpa target). **Ter-publish sebagai release `v3.5.1-r2`** (CI run 46168560793 SUCCESS, `ghcr.io/reffbtc/aegisub-browser:3.5.1-r2`, compose install mengarah ke sini); verifikasi first-boot + CJK pada image rebuild & image ter-publish: `docs/evidence/fase5/poin9-rebuilt-image-verify.md` + `poin9-e2e-r2-live.png`.
- **Baseimage pin (D-015)**: tag ubuntunoble berubah diam-diam antar build (xdotool hilang di digest baru; paket produk identik) → `ARG RUNTIME_IMAGE` kini di-pin per digest `sha256:c6d902c2…`; bump digest = keputusan sengaja terdokumentasi.

## Keputusan (D-001…D-017, detail di `docs/DECISIONS.md`)

Pin v3.5.1 (D-001) · amd64-first (D-002) · PulseAudio (D-003) · LuaJIT bundled (D-004) · X11+streaming (D-005) · GPLv2 fftw3 (D-006) · build host = NAS (D-007) · app self-auth 1 port (D-008) · **KasmVNC (D-009)** · **baseimage ubuntunoble (D-010)** · BuildKit daemon container (D-011) · PUID/PGID 1000 (D-012) · password default + wajib ganti (D-013) · **IME: session D-Bus + seed profile fcitx5 di supervisor (D-014)** · **baseimage pin digest (D-015)** · **install aktif operator TANPA login (D-016, app `aegisub-web` port 32770 via casaos-cli)** · **mount penuh semua storage `/DATA`→`/data` + `/media` (D-017)**.

## Blokir / risiko sisa (jujur)

- **"Suara di telinga browser"** tidak bisa dibuktikan tanpa manusia — jalur audio terbukti penuh via pactl (sink RUNNING, sink-input "Aegisub"); user cukup dengar sendiri sekali.
- **Upload/download via UI KasmVNC tidak diuji** (bukan bagian 9-poin gate) — jalur praktik = SMB share NAS; volume media terbukti penuh (buka/edit/save/templater).
- Build ulang tanpa cache (BuildKit daemon ephemeral) → ~15–20 menit per build.
- Sudo non-interaktif di NAS: jangan di-retry agresif; kredensial NAS hanya di `.nas.env` (gitignored) — jangan pernah masuk log/repo/CI.
- Tag GHCR `:3.5.1` sudah pernah ter-publish → CI ulang untuk tag sama butuh re-tag (mis. `v3.5.1-r2`) atau hapus tag remote; D-014 masuk image via CI push baru.

## Operasional harian

- Akses NAS: `bash scripts/nas.sh "<cmd>"` dari root repo (kredensial `.nas.env`).
- Build image di NAS: `bash scripts/fase2-build.sh` (context `/DATA/Downloads/aegisub-build`, monitor `build.log`, selesai = `build.done` berisi exit code).
- Smoke test cepat: `bash scripts/fase2-test.sh` / `scripts/fase3-test.sh`.
- Container E2E: `aegisub-e2e`, port 13000, URL `http://192.168.7.10:13000/` (user `aegisub`).
- Debug IME: `docker exec -u 1000 aegisub-e2e sh -c 'DISPLAY=:1 fcitx5-remote'` (butuh `DBUS_SESSION_BUS_ADDRESS` dari `/proc/<pid aegisub>/environ`).

## Resume prompt (paste di sesi baru)

```
Lanjutkan proyek port Aegisub→browser di ZimaOS. Repo: H:\project\gemini cli\aegisub.
Baca WORKFLOW.md (sumber status) dan docs/HANDOFF.md dulu. STATUS: Fase 0–5 SELESAI
(9/9 gate E2E lulus, bukti docs/evidence/fase5/), Fase 6 finalisasi dokumen.
App jalan di NAS 192.168.7.10 (kredensial .nas.env, akses scripts/nas.sh) dari GHCR
ghcr.io/reffbtc/aegisub-browser:3.5.1, container aegisub-e2e port 13000 (auth aegisub).
Fix IME terakhir = D-014 (dbus + seed profile fcitx5 di docker/aegisub-supervised).
Sisa pekerjaan: cek WORKFLOW.md Fase 6 gate — README akurat, HANDOFF final + resume
prompt, commit+push, CI GHCR, laporan akhir ke operator. Pakai skill: handoff,
verification-before-completion, docs-linter.
```
