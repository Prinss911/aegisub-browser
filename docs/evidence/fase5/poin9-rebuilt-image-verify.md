# Fase 5 — Re-verify image hasil rebuild (fix D-014 durable)

Tanggal: 2026-11-29 · Image: `aegisub-kasmvnc:3.5.1` build ulang di NAS (BuildKit, D-011)
dengan `docker/aegisub-supervised` baru (D-014) · Container uji: `aegisub-verify`
port 13001, **volume `/config` KOSONG** (first-boot sejati, bukan state warisan).

## Checklist verifikasi

| Check | Hasil |
|---|---|
| Supervisor ter-bake di image (grep mozc) | 4 referensi ✓ |
| Profile fcitx5 ter-seed saat first-boot (grep mozc `/config/.config/fcitx5/profile`) | 2 referensi ✓ (file sebelumnya tidak ada → dibuat supervisor) |
| Boot log fcitx5 | `Loaded addon mozc` ✓ |
| Ctrl+Space toggle (`fcitx5-remote`) | 1 → **2** ✓ |
| Ketik romaji `konnitiha` → commit → grid | Line **こんにちは** di grid Aegisub ✓ (`poin9-rebuilt-cjk-committed.png`) |

Artinya: fix D-014 bekerja dari image dingin tanpa volume — user baru yang install
app mendapat IME CJK aktif tanpa langkah manual.

## Temuan tambahan: baseimage berubah diam-diam (→ D-015)

Build ulang me-resolve tag `ubuntunoble` ke digest **baru** (`c6d902c2…`, build
2026-11-28 ~16:54 UTC) — berbeda dari yang ter-resolve saat CI pagi hari. Delta yang
terukur: **`xdotool` tidak lagi ada** di base baru (bukan dependensi runtime Aegisub;
hanya alat debug di sesi). Paket produk identik: fcitx5/mozc = 20 paket, versi
`fcitx5-mozc 2.28.4715.102+dfsg-2.2build7` sama, semua fitur jalan.

Tindak lanjut: `ARG RUNTIME_IMAGE` di `docker/Dockerfile` kini **di-pin per digest**
— build CI dan lokal jadi identik; bump digest dilakukan sengaja. (D-015.)

Catatan proses: uji ketik di container verify memasang `xdotool` sementara via
`docker exec` (ephemeral, tidak mengubah image) untuk mengulang prosedur uji yang
persis sama dengan container E2E.

Container uji dihapus setelah verifikasi (`docker rm aegisub-verify`).

**Fix D-014 terverifikasi durable di image rebuild.**

## Pasca-publish (2026-11-29)

CI run 46168560793 (tag `v3.5.1-r2`) SUCCESS 1m30s → `ghcr.io/reffbtc/aegisub-browser:3.5.1-r2`
ter-publish & ter-pull di NAS. Container E2E di-recreate dari image ter-publish itu
(docker run ulang, port 13000): supervisor 4 mozc, profile ter-seed di volume baru,
Aegisub alive, HTTP 401 — `poin9-e2e-r2-live.png`. Compose install (`:3.5.1-r2`)
kini membawa fix D-014 ke jalur install kanonis.
