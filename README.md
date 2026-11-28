# Aegisub di Browser — untuk ZimaOS

Aegisub 3.5.1 penuh (upstream resmi, tanpa fork) yang dijalankan di NAS dan dipakai
**langsung dari browser** — terasa seperti app desktop: timing, typesetting, karaoke
templater, Automation Lua, audio, video preview. Satu container, satu port, login
sekali, langsung masuk.

![Aegisub di browser](docs/evidence/fase2/aegisub-window.png)

## Fitur

- **Aegisub asli 3.5.1** — build resmi dari upstream TypesettingTools (commit di-pin), semua fitur inti aktif: FFMS2, libass, hunspell, fftw3, uchardet, Automation 4 (LuaJIT), fontconfig.
- **Audio di browser** — backend PulseAudio di dalam container dialirkan KasmVNC ke tab browser.
- **Input CJK** — tekan `Ctrl+Spasi` untuk ganti IME (Jepang/Mandarin/Korea via fcitx5 + mozc/pinyin/hangul). Font Noto CJK + emoji terpasang. **Teruji E2E**: romaji `konnitiha` → preedit こんにちは + window kandidat mozc → commit ke grid (`docs/evidence/fase5/poin9-cjk-preedit.png`, `poin9-cjk-typing.png`).
- **Folder font kustom** — drop font `.ttf/.otf` ke folder `fonts` app, langsung dikenali (tanpa restart).
- **Semua storage NAS langsung terbaca** — `/DATA` (share unified: Media, Downloads, Documents, Gallery, ...) mount di `/data`, dan drive tambahan (SSD-Storage, HDD-Storage*) mount di `/media`. Buka video/audio/subtitle dari mana pun lewat dialog File, tanpa setting tambahan.
- **Config persisten** — setting Aegisub + cache index FFMS2 tersimpan di `/DATA/AppData/aegisub-web/config`, aman saat container restart/update.
- **Auto-restart** — kalau Aegisub crash, dia nyalain lagi sendiri dalam 2 detik.
- **Bukan root** — file hasil save dimiliki `1000:1000` (PUID/PGID), normal dibaca lewat share Samba ZimaOS.

## Install di ZimaOS (1 menit)

1. Buka ZimaOS → **App Store** → ikon ⚙ / **Custom Install** (Install via Compose).
2. Paste isi [docker-compose.yml](docker-compose.yml) dari repo ini.
3. **PENTING**: ganti baris `- PASSWORD=changeme` jadi password kamu sendiri.
4. (Opsional) ganti `- "32770:3000"` kalau port 32770 sudah dipakai app lain.
5. Install → tunggu image ditarik → buka app dari dashboard ZimaOS.
6. Login dengan `aegisub` + password yang tadi di-set → selamat subtitle-an!

> **Tile dashboard:** kalau ikon app masih kotak default dan/atau klik tile malah
> balik ke dashboard, itu karena install lewat jalur CLI/layar lain tidak membaca
> metadata app — **wajib install lewat "Install Custom App" (Import → Docker
> compose)** seperti langkah di atas. Ikon juga di-set manual sekali: menu `…` di
> tile → **Manage/Edit** → hover kotak ikon → **Custom icon url** → paste
> `https://raw.githubusercontent.com/reffbtc/aegisub-browser/main/docker/aegisub.svg`
> → Save (lihat [docs/DECISIONS.md](docs/DECISIONS.md) D-018).

> Image di-publish otomatis ke `ghcr.io/reffbtc/aegisub-browser` oleh GitHub Actions
> setiap tag rilis (tag = versi Aegisub + suffix revisi packaging seperti `-r2`,
> tidak ada `:latest` untuk install; Aegisub upstream tetap pin v3.5.1).

## Install tanpa login (varian LAN pribadi)

Default compose di atas pakai login (`CUSTOM_USER`/`PASSWORD`, D-013). Kalau mau
langsung masuk tanpa prompt username/password (mis. hanya dipakai sendiri di LAN
rumah): **hapus dua baris env `CUSTOM_USER` dan `PASSWORD`** dari compose sebelum
install — basic-auth KasmVNC otomatis mati (terverifikasi: HTTP 200 langsung,
tanpa htpasswd).

> ⚠️ Sesi jadi terbuka untuk siapa pun di jaringan — dan app punya akses tulis ke
> `/DATA/Media`. Jangan port-forward app ini ke internet; untuk akses dari luar
> rumah pakai Cloudflare Tunnel/Tailscale yang punya auth di layer-nya sendiri
> ([docs/NETWORKING.md](docs/NETWORKING.md)). Mau login lagi? Tambahkan saja
> kembali dua baris env tersebut (lihat `docs/DECISIONS.md` D-016).

## Env & volume

| Env | Default | Arti |
|---|---|---|
| `CUSTOM_USER` | `aegisub` | username login |
| `PASSWORD` | `changeme` | password login — **WAJIB diganti** |
| `PUID` / `PGID` | `1000` / `1000` | kepemilikan file hasil save |
| `TZ` | `Asia/Jakarta` | zona waktu |
| `TITLE` | `Aegisub` | judul tab browser |

| Volume container | Isi |
|---|---|
| `/config/.aegisub` → `/DATA/AppData/aegisub-web/config` | config Aegisub + autosave + index FFMS2 |
| `/config/fonts` → `/DATA/AppData/aegisub-web/fonts` | font kustom kamu |
| `/data` → `/DATA` | seluruh storage share ZimaOS (Media, Downloads, Documents, Gallery, ...) |
| `/media` → `/media` | drive tambahan NAS (SSD-Storage, HDD-Storage, HDD-Storage1) |

## Shortcut yang bentrok di browser (dan solusinya)

Browser "mencuri" beberapa kombinasi sebelum sampai ke Aegisub:

| Shortcut | Kepunyaan siapa | Alternatif |
|---|---|---|
| `Ctrl+W` | tutup tab browser | pakai ikon ✕ di toolbar sesi KasmVNC untuk keluar; jangan tutup tab saat subtitle belum di-save |
| `Ctrl+T` / `Ctrl+N` | tab/window baru browser | tidak dipakai Aegisub; aman |
| `F11` | fullscreen browser | fullscreen kanvas pakai tombol fullscreen di panel sesi; fullscreen browser juga boleh (efeknya mirip) |
| `F5` / `Ctrl+R` | reload halaman | hati-hati: reload = sesi baru (Aegisub tetap jalan di NAS, config aman) |
| `Ctrl+Tab` | pindah tab | keluar fullscreen dulu, baru pindah tab |
| `Alt+Tab` / `Win` | OS | pakai taskbar di dalam sesi (KasmVNC) |
| `Ctrl+Space` | toggle IME (fcitx5) | ini justru fitur CJK — tekan untuk ganti bahasa input |

Tips: kalau mau fokus ngetik panjang, aktifkan fullscreen browser (F11) supaya hampir
semua shortcut browser tidak muncul, dan autosave Aegisub (`File → Save` rutin atau
aktifkan autosave di Preferences → Backup).

## Backup & update

- **Backup**: copy folder `/DATA/AppData/aegisub-web/config` (config + autosave) dan
  folder `fonts`. File `.ass` kamu ada di `/DATA/Media` — ikut backup media biasa.
- **Update**: ganti tag image di compose (mis. `:3.6.0` saat rilis baru) → ZimaOS akan
  restart dengan image baru; config & font tidak hilang (beda folder container, sama
  folder host).

## Akses dari luar rumah

App hanya butuh **websocket + HTTP biasa** — kompatibel dengan cloudflared tunnel dan
Tailscale yang sudah jalan di NAS ini. Panduan lengkap: [docs/NETWORKING.md](docs/NETWORKING.md).

## Troubleshooting

- **"Connection refused"** → container belum selesai boot (~20 detik) atau port bentrok; cek log container di UI ZimaOS.
- **Audio tidak keluar** → pastikan volume tab browser tidak di-mute; cek `pactl info` di dalam container kalau mau rakus teknis.
- **Font kustom tidak muncul** → taruh file di folder `fonts` app (bukan di dalam folder config), lalu buka ulang Aegisub.
- **IME CJK tidak aktif** (Ctrl+Spasi tidak berubah) → restart container dulu (profile IME di-seed otomatis saat boot, lihat `docs/DECISIONS.md` D-014); kalau masih ngeyel, cek `docker exec <container> fcitx5-remote` lewat SSH — harus merespons.
- **Lupa password** → edit compose di UI ZimaOS, ubah `PASSWORD`, save → app restart.
- **Video lambat** → preview 1080p butuh CPU; kecilkan zoom preview atau gunakan file yang lebih ringan untuk timing.
- **Status app "unhealthy"** → compose versi lama memakai `/dev/tcp` di healthcheck tanpa `bash` (dash tidak punya fitur itu → selalu gagal). Compose repo sudah diperbaiki (D-019); untuk install lama, edit compose app-nya di UI ZimaOS dan ganti baris `test:` healthcheck menjadi `bash -c '(echo > /dev/tcp/127.0.0.1/3000)' 2>/dev/null || exit 1`. Aegisub sendiri tetap jalan normal walau badge ini muncul.

## Sudah diuji end-to-end (bukti di `docs/evidence/fase5/`)

Sembilan poin acceptance diuji langsung dari browser di container produksi NAS:

1. Buka URL → Aegisub muncul; 2. buka/edit/save `.ass` (file berubah di volume);
3. video 1080p + render libass di preview; 4. audio playback (sink PulseAudio
RUNNING); 5. Automation 4 Karaoke Templater jalan penuh; 6. clipboard dua arah;
7. restart container → config & file utuh; 8. resize jendela → layout mengikuti;
9. metrik resource + ketik CJK via mozc. Detail per poin + batasan metode:
[docs/evidence/fase5/](docs/evidence/fase5/).

## Batasan (jujur)

- Latensi input streaming GUI: kelas VNC (cukup nyaman untuk timing & editing, bukan gaming).
- Aegisub punya banyak shortcut; beberapa shortcut yang bertabrakan dengan browser
  diperlihatkan di tabel di atas — tidak semuanya bisa 100% samar.
- Multi-user belum didesain: satu sesi per container; buka dua tab = dua klien melihat
  sesi yang sama.

## Lisensi

Aegisub upstream per-file BSD-style; build GNU/Linux resmi GPLv2 karena menyertakan
fftw3 (lihat `docs/DECISIONS.md` D-006). Packaging ini tidak memfork kode upstream —
image di-build dari tag resmi `v3.5.1` (commit `088ca6c`) dengan Dockerfile di repo ini.
