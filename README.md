# Aegisub di Browser — untuk ZimaOS

> 🇮🇩 **Bahasa Indonesia** (di bawah) · 🇬🇧 [English](#english)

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
- **Config persisten** — setting Aegisub + cache index FFMS2 tersimpan di `/DATA/AppData/<appid>/config`, aman saat container restart/update.
- **Auto-restart** — kalau Aegisub crash, dia nyalain lagi sendiri dalam 2 detik.
- **Bukan root** — file hasil save dimiliki `1000:1000` (PUID/PGID), normal dibaca lewat share Samba ZimaOS.

## Install di ZimaOS (1 menit)

1. Buka ZimaOS → **App Store** → ikon ⚙ / **Custom Install** (Install via Compose).
2. Paste isi [docker-compose.yml](docker-compose.yml) dari repo ini.
3. **PENTING**: ganti baris `- PASSWORD=changeme` jadi password kamu sendiri.
4. (Opsional) ganti `- "32770:3000"` kalau port 32770 sudah dipakai app lain.
5. Install → tunggu image ditarik → buka app dari dashboard ZimaOS.
6. Login dengan `aegisub` + password yang tadi di-set → selamat subtitle-an!

> Image di-publish otomatis ke `ghcr.io/prinss911/aegisub-browser` oleh GitHub Actions
> setiap tag rilis (tag = versi Aegisub + suffix revisi packaging seperti `-r2`,
> tidak ada `:latest` untuk install; Aegisub upstream tetap pin v3.5.1).

> **Tile dashboard:** kalau ikon app masih kotak default dan/atau klik tile malah
> balik ke dashboard, itu karena install lewat jalur CLI/layar lain tidak membaca
> metadata app — **wajib install lewat "Install Custom App" (Import → Docker
> compose)** seperti langkah di atas. Ikon juga di-set manual sekali: menu `…` di
> tile → **Manage/Edit** → hover kotak ikon → **Custom icon url** → paste
> `https://raw.githubusercontent.com/Prinss911/aegisub-browser/main/docker/aegisub.svg`
> → Save (lihat [docs/DECISIONS.md](docs/DECISIONS.md) D-018).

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
| `/config/.aegisub` → `/DATA/AppData/<appid>/config` | config Aegisub + autosave + index FFMS2 |
| `/config/fonts` → `/DATA/AppData/<appid>/fonts` | font kustom kamu |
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

- **Backup**: copy folder `/DATA/AppData/<appid>/config` (config + autosave) dan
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

---

## English

> 🇮🇩 [Bahasa Indonesia](#aegisub-di-browser--untuk-zimaos) · 🇬🇧 **English** (below)

Full official Aegisub 3.5.1 (upstream, no fork) running on your NAS, used **directly
from the browser** — feels like a desktop app: timing, typesetting, karaoke templater,
Automation Lua, audio, video preview. One container, one port, one login, straight in.

![Aegisub in the browser](docs/evidence/fase2/aegisub-window.png)

### Features

- **Real Aegisub 3.5.1** — built from the pinned upstream TypesettingTools commit with every core feature enabled: FFMS2, libass, hunspell, fftw3, uchardet, Automation 4 (LuaJIT), fontconfig.
- **Audio in the browser** — a PulseAudio backend inside the container is streamed to your browser tab by KasmVNC.
- **CJK input** — press `Ctrl+Space` to switch IME (Japanese/Mandarin/Korean via fcitx5 + mozc/pinyin/hangul). Noto CJK + emoji fonts installed. **E2E-tested**: romaji `konnitiha` → mozc preedit こんにちは + candidate window → committed into the grid (`docs/evidence/fase5/poin9-cjk-preedit.png`, `poin9-cjk-typing.png`).
- **Custom fonts folder** — drop `.ttf/.otf` fonts into the app's `fonts` folder; they are picked up immediately (no restart).
- **All NAS storage visible out of the box** — `/DATA` (ZimaOS unified share: Media, Downloads, Documents, Gallery, ...) mounts at `/data`, and extra drives (SSD-Storage, HDD-Storage*) mount at `/media`. Open video/audio/subtitles from anywhere via the File dialog, zero extra setup.
- **Persistent config** — Aegisub settings + FFMS2 index cache live in `/DATA/AppData/<appid>/config` and survive container restarts/updates.
- **Auto-restart** — if Aegisub crashes, the supervisor relaunches it within 2 seconds.
- **Not root** — saved files are owned `1000:1000` (PUID/PGID), readable through the normal ZimaOS Samba share.

### Install on ZimaOS (1 minute)

1. Open ZimaOS → **App Store** → the ⚙ icon / **Custom Install** (Install via Compose).
2. Paste the contents of [docker-compose.yml](docker-compose.yml) from this repo.
3. **IMPORTANT**: change the `- PASSWORD=changeme` line to your own password.
4. (Optional) change `- "32770:3000"` if port 32770 is already taken by another app.
5. Install → wait for the image to pull → open the app from the ZimaOS dashboard.
6. Log in with `aegisub` + the password you set — happy subtitling!

> The image is published automatically to `ghcr.io/prinss911/aegisub-browser` by
> GitHub Actions on every release tag (tag = Aegisub version + a packaging-revision
> suffix like `-r2`; installs never use `:latest`; upstream Aegisub stays pinned to
> v3.5.1).

> **Dashboard tile:** if the app icon is still the default cube and/or clicking the
> tile bounces you back to the dashboard, the app was installed through a path that
> doesn't read app metadata — **always install via "Install Custom App" (Import →
> Docker compose)** as above. The icon is also a one-time manual step: tile `…` menu
> → **Manage/Edit** → hover the icon box → **Custom icon url** → paste
> `https://raw.githubusercontent.com/Prinss911/aegisub-browser/main/docker/aegisub.svg`
> → Save (see [docs/DECISIONS.md](docs/DECISIONS.md) D-018).

### Install without login (private-LAN variant)

The default compose above uses login (`CUSTOM_USER`/`PASSWORD`, D-013). If you want
to land straight in the session with no username/password prompt (e.g. personal use
on your home LAN): **delete the two `CUSTOM_USER` and `PASSWORD` env lines** from
the compose before installing — the KasmVNC basic-auth layer turns off automatically
(verified: instant HTTP 200, no htpasswd).

> ⚠️ The session becomes open to everyone on the network — and the app has write
> access to `/DATA/Media`. Never port-forward this app to the internet; for remote
> access use Cloudflare Tunnel/Tailscale which bring their own auth
> ([docs/NETWORKING.md](docs/NETWORKING.md)). Want login back? Just re-add the two
> env lines (see `docs/DECISIONS.md` D-016).

### Env & volumes

| Env | Default | Meaning |
|---|---|---|
| `CUSTOM_USER` | `aegisub` | login username |
| `PASSWORD` | `changeme` | login password — **MUST be changed** |
| `PUID` / `PGID` | `1000` / `1000` | ownership of saved files |
| `TZ` | `Asia/Jakarta` | timezone |
| `TITLE` | `Aegisub` | browser tab title |

| Container volume | Contents |
|---|---|
| `/config/.aegisub` → `/DATA/AppData/<appid>/config` | Aegisub config + autosave + FFMS2 indices |
| `/config/fonts` → `/DATA/AppData/<appid>/fonts` | your custom fonts |
| `/data` → `/DATA` | the whole ZimaOS shared storage (Media, Downloads, Documents, Gallery, ...) |
| `/media` → `/media` | extra NAS drives (SSD-Storage, HDD-Storage, HDD-Storage1) |

### Shortcuts browsers steal (and workarounds)

| Shortcut | Owned by | Workaround |
|---|---|---|
| `Ctrl+W` | closes the browser tab | use the ✕ icon in the KasmVNC session toolbar instead; don't close the tab with unsaved subtitles |
| `Ctrl+T` / `Ctrl+N` | new tab/window | not used by Aegisub; safe |
| `F11` | browser fullscreen | use the session panel's fullscreen button; browser fullscreen works too (similar effect) |
| `F5` / `Ctrl+R` | page reload | careful: reload = new session (Aegisub keeps running on the NAS, config safe) |
| `Ctrl+Tab` | switch tabs | leave fullscreen first |
| `Alt+Tab` / `Win` | OS | use the taskbar inside the session (KasmVNC) |
| `Ctrl+Space` | IME toggle (fcitx5) | that's the CJK feature — press it to switch input language |

Tip: for long typing sessions, enable browser fullscreen (F11) so browser shortcuts
stay out of the way, and save regularly (or enable autosave in Preferences → Backup).

### Backup & update

- **Backup**: copy the `/DATA/AppData/<appid>/config` folder (config + autosave) and
  the `fonts` folder. Your `.ass` files live in `/DATA/Media` — covered by your
  normal media backup.
- **Update**: change the image tag in the compose (e.g. `:3.6.0` on a new release) →
  ZimaOS restarts with the new image; config & fonts survive (different container
  folder, same host folder).

### Remote access

The app only needs **a websocket + plain HTTP** — compatible with the cloudflared
tunnel and Tailscale already running on this NAS. Full guide:
[docs/NETWORKING.md](docs/NETWORKING.md).

### Troubleshooting

- **"Connection refused"** → the container hasn't finished booting (~20 s) or the port clashes; check container logs in the ZimaOS UI.
- **No audio** → make sure the browser tab isn't muted; check `pactl info` inside the container if you want to get nerdy.
- **Custom fonts not showing** → put them in the app's `fonts` folder (not inside the config folder), then reopen Aegisub.
- **CJK IME not toggling** (Ctrl+Space does nothing) → restart the container first (the IME profile is seeded at boot, see `docs/DECISIONS.md` D-014); if it still misbehaves, check `docker exec <container> fcitx5-remote` over SSH — it must respond.
- **Forgot the password** → edit the compose in the ZimaOS UI, change `PASSWORD`, save → the app restarts.
- **Slow video** → 1080p preview needs CPU; lower the preview zoom or use lighter files for timing.
- **App status "unhealthy"** → older compose used `/dev/tcp` in the healthcheck without `bash` (dash has no such feature → it always failed). The repo compose is fixed (D-019); for an older install, edit the app's compose in the ZimaOS UI and change the healthcheck `test:` line to `bash -c '(echo > /dev/tcp/127.0.0.1/3000)' 2>/dev/null || exit 1`. Aegisub itself runs fine even with this badge showing.

### Verified end-to-end (evidence in `docs/evidence/fase5/`)

Nine acceptance points were tested directly from a browser against a production
container on the NAS:

1. open URL → Aegisub appears; 2. open/edit/save a `.ass` (file changes in the
volume); 3. 1080p video + libass preview rendering; 4. audio playback (PulseAudio
sink RUNNING); 5. full Karaoke Templater run; 6. two-way clipboard; 7. container
restart → config & files intact; 8. window resize → layout follows; 9. resource
metrics + CJK typing via mozc. Per-point details + method limits:
[docs/evidence/fase5/](docs/evidence/fase5/).

### Honest limitations

- GUI streaming input latency: VNC-class (comfortable for timing & editing, not gaming).
- Aegisub has many shortcuts; the ones browsers intercept are listed above — not all can be made 100% invisible.
- Multi-user is not designed: one session per container; two tabs = two clients seeing the same session.

### License

Aegisub upstream is per-file BSD-style; official GNU/Linux builds are GPLv2 because
fftw3 is bundled (see `docs/DECISIONS.md` D-006). This packaging does not fork
upstream code — the image is built from the official `v3.5.1` tag (commit `088ca6c`)
with this repo's Dockerfile.
