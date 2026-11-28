# Fase 0 — Recon: Aegisub upstream + ZimaOS app format

> Semua klaim bersumber. `UNVERIFIED` = tidak ditemukan di sumber resmi, jangan dibangun tanpa spike.
> Metode: riset paralel (3 agen librarian, skill `dispatching-parallel-agents`) + spot-check mandiri (skill `source-driven-development`).

---

## 1. Upstream Aegisub — keadaan repo

| Item | Nilai | Sumber |
|---|---|---|
| Repo | TypesettingTools/Aegisub, default branch `master` | https://api.github.com/repos/TypesettingTools/Aegisub |
| Rilis stabil terakhir | **v3.5.1** ("3.5.1 Release", badge Latest, bukan prerelease), published 2026-10-17 | https://github.com/TypesettingTools/Aegisub/releases/tag/v3.5.1 |
| Commit untuk tag v3.5.1 | **`088ca6caa878209e279871f8897273f49342372b`** (GPG-signed) | https://api.github.com/repos/TypesettingTools/Aegisub/git/tags/b7b3ffa4fb2149136e38f0c193a78d30f9e65963 — spot-check mandiri halaman release: SHA ditampilkan `088ca6caa878209e279871f8897273f49342372b` ✅ |
| Commit master terbaru | `e63855b26fd9623bb5d4f461525383fb1f60cfdb` (2026-11-23, "Use video's display resolution in resample dialogue") | https://api.github.com/repos/TypesettingTools/Aegisub/commits/master |
| Lisensi | Per-file BSD-style (LICENCE, "Copyright (c) 2004-2012, Aegisub Project"); README: build official GNU/Linux **GPLv2 karena fftw3** | https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/LICENCE · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md |
| Lineage | 3.3/3.4/3.5 aktif; rilis: v3.4.0 → v3.4.2 → v3.5.0-beta → v3.5.0 → **v3.5.1**. 3.2.2 lama = lineage pra-TypesettingTools (UNVERIFIED di repo — tidak ada tag 3.2.2 di halaman releases) | https://github.com/TypesettingTools/Aegisub/releases |

**Keputusan pin:** D-001 di `docs/DECISIONS.md` → v3.5.1 / `088ca6c`.

## 2. Build system

- Meson ≥ **0.60.0**, C++20 (`cpp_std=c++20`) — https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson.build
- Perintah build resmi (README §"Linux or other"):
  ```
  meson setup build --prefix=/usr/local --buildtype=release --strip -Dsystem_luajit=false -Ddefault_library=static
  meson compile -C build
  meson install -C build --skip-subprojects luajit
  ```
  https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md
- LuaJIT **bundel** via meson subproject wrap `luajit-2.1.1720049189-2` dengan `lua52compat=true` — https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/subprojects/luajit.wrap
- Wrap lain tersedia (fallback build dari source): boost, curl, dav1d, expat, ffmpeg, ffms2, freetype2, fribidi, gtest, harfbuzz, hunspell, icu, libass, libpng, nasm, tronkko-dirent, uchardet, wxWidgets, zlib — https://api.github.com/repos/TypesettingTools/Aegisub/contents/subprojects
- Tools: ninja, pkg-config, gettext/intltool (terlihat di CI), Python 3.

## 3. Dependensi Linux build (dari meson.build)

| Dependensi | Versi minimal | Kegunaan | Catatan |
|---|---|---|---|
| wxWidgets | **≥ 3.2.2** (option `wx_version` default `'3.2.2'`) | GUI | modul `std, stc, gl`; GTK3; `wxUSE_WEBVIEW: false` ("breaks build on linux") |
| boost | **≥ 1.70.0** | core | modul chrono, locale (+regex utk boost<1.77) |
| icu-uc / icu-i18n | **≥ 4.8.1.1** | teks/unicode | required |
| libass | **≥ 0.9.7** | renderer subtitle | fallback subproject |
| ffms2 | **≥ 2.22** | sumber video/audio | wrap menarik ffmpeg (+dav1d) |
| fftw3 | (unspecified) | spektrum audio | auto |
| hunspell | (unspecified) | spellcheck | auto |
| uchardet | (unspecified) | deteksi charset | auto |
| zlib | (unspecified) | kompresi | |
| libpulse | (unspecified) | audio PulseAudio | prioritas cek #1 |
| alsa | (unspecified) | audio ALSA | prioritas #2 |
| portaudio-2.0 | (unspecified) | audio PortAudio | prioritas #3 |
| openal | ≥ 0.0.8 | audio OpenAL | prioritas #4 |
| fontconfig | (unspecified) | enumerasi font | non-Windows/macOS |
| libportal-gtk3 | (unspecified) | XDG portal | saat `__WXGTK3__` |
| luajit | ≥ 2.0.0 | Automation/Lua | HARUS di-build dengan Lua 5.2 compat (README + issue #239) |
| iconv | (unspecified) | encoding | |
| gl | (unspecified) | OpenGL (video preview) | required: false |
| libcurl | (unspecified) | update checker | bisa dimatikan |
| libstdc++ (runtime) | ≥ 6.0.32 | runtime | README: "Aegisub needs libstdc++ 6.0.32 or later due to gcc bug 95048" |

Sumber utama: https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson.build · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson_options.txt · README.md

## 4. Resep resmi CI (autoritatif untuk Dockerfile)

`.github/workflows/ci.yml` (job "Ubuntu Debug"/"Ubuntu Release", `ubuntu-latest`):

```bash
apt-get install ninja-build build-essential libx11-dev libfreetype6-dev pkg-config \
  libfontconfig1-dev libass-dev libasound2-dev libffms2-dev intltool libboost-all-dev \
  libhunspell-dev libcurl4-openssl-dev libuchardet-dev libgtest-dev libgmock-dev \
  libwxgtk3.2-dev libportal-gtk3-dev
meson setup build -Dbuildtype=release ...
```
https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/.github/workflows/ci.yml

⚠️ **Perhatian:** daftar CI TIDAK memuat `libicu-dev`, `libpulse-dev`, `libopenal-dev`, `libfftw3-dev`, `zlib1g-dev` — opsi-opsi itu `auto` sehingga mati kalau header-nya tidak datang transitif. README (§ Debian-based, Ubuntu 24.04) memuat daftar yang lebih lengkap termasuk `libicu-dev libpulse-dev libopenal-dev libfftw3-dev zlib1g-dev libgl1-mesa-dev` — **daftar README-lah yang dipakai Dockerfile kita**, karena semua fitur WAJIB misi (audio, fftw3/spektrum, ICU).

## 5. Audio backend

- Urutan prioritas cek di `meson.build`: **libpulse → alsa → portaudio-2.0 → openal**; option `default_audio_output` = `auto|ALSA|OpenAL|PulseAudio|PortAudio|DirectSound`.
- Keputusan D-003: pakai **PulseAudio** (satu-satunya yang punya jalur transport jaringan/sink virtual untuk streaming ke browser; ALSA lokal-perangkat saja).
- Sumber: https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson.build · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson_options.txt

## 6. Feature toggles (meson_options.txt)

Opsi bertipe `feature` default-nya **auto** → untuk memaksa fitur WAJIB aktif, Dockerfile harus pakai `=enabled` eksplisit: `ffms2, hunspell, uchardet, fftw3, libpulse, fontconfig(auto via dep)`. `system_luajit=false` (boolean default false). `tests=true` (matikan di build release image). Automation/Lua **tidak punya toggle** — selalu ter-build.
https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson_options.txt

## 7. Display / OpenGL / Wayland

- README: "Aegisub uses OpenGL through wxWidgets. For Aegisub to work directly on Wayland … wxWidgets needs to be built with EGL enabled." dan "Aegisub will automatically fall back to X11 when it detects missing EGL support."
- Implikasi container: jalankan **X11** (Xvfb/Xorg-dummy) — semua opsi streaming Fase 1 berbasis X11. Video preview pakai GL → wajib diuji di spike.
- Tidak ada jalur headless/web/remote upstream (README, developer_docs, meson_options tidak menyebutnya) → D-005: app GUI X11 penuh + streaming layer.
- https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md

## 8. Lingkungan (2026-11-28)

### Mesin dev (Windows)
- Windows 10 x64, Git Bash, git 2.48.1, plink 0.78, OpenSSH 9.9p1.
- **Docker: TIDAK TERPASANG** (`docker: command not found`) → build/spike container tidak jalan lokal.

### Target deploy & host build: NAS ZimaOS (ditambah 2026-11-28, dari operator)
- Hostname `astrodrive`, **ZimaCube**, **ZimaOS v1.8.0**, kernel 6.18.9, **x86_64** (`uname -a`, `/etc/os-release` via SSH).
- SSH port 22 (OpenSSH_10.2, banner); login password non-interaktif via OpenSSH 9.9 + `SSH_ASKPASS_REQUIRE=force` (kredensial di `.nas.env` — **gitignored, tidak masuk repo**).
- **Docker 27.5.1 berfungsi** untuk user `astronime` (uid 999; groups: docker, wheel, samba) — `docker ps` menampilkan 12 container berjalan.
- Plugin `docker compose` TIDAK ada di CLI user — komposisi app dikelola service internal ZimaOS yang meng-embed compose v2.23.3 (lihat §9.2). Custom Install lewat UI tidak butuh CLI.
- `/DATA`: 222G (133G free), berisi AppData, Backup, Documents, Downloads, Gallery, Media + folder user.
- Struktur app internal terverifikasi langsung: `/var/lib/casaos/apps/<nama>/docker-compose.yml` (listing 15+ app). File compose root-only read — wajar, install via UI, bukan via CLI.
- Catatan debugging: sudo non-interaktif gagal 3× karena salah pipa (dikirim source skrip, bukan output) — diperbaiki pemahaman, TIDAK di-retry agar terhindar dari lockout; sudo tidak diperlukan untuk jalur deploy UI.

---

## 9. ZimaOS / CasaOS app format

### 9.1 Relasi & cara install
- ZimaOS "evolved from CasaOS" (README resmi) — https://github.com/IceWhaleTech/ZimaOS
- App = container Docker biasa yang dikelola lewat compose; service lifecycle = CasaOS-AppManagement (embed `docker/compose/v2 v2.23.3`, `compose-go v1.20.2`) — https://github.com/IceWhaleTech/CasaOS-AppManagement · https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppManagement/main/go.mod
- Install: App Store ATAU **Custom Install** — "clicks 'Install a Custom App,' and pastes in the Docker Compose YAML. ZimaOS handles the rest." — https://shop.zimaspace.com/blogs/zima-campaign-hub/nas-101-first-docker-app-zimaos · jalur klik komunitas: App Store → Custom install → Import → paste compose → Install — https://github.com/IceWhaleTech/ZimaOS/issues/541
- Custom Install menerima YAML arbitrary; auto-assign `WEBUI_PORT` bila tidak ditentukan — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppManagement/main/service/compose_app.go
- **Korelasi langsung di target (v1.8.0):** struktur `/var/lib/casaos/apps/<nama>/docker-compose.yml` terverifikasi dari listing SSH (§8) — cocok dengan layout "Apps/<Name>/docker-compose.yml" spec AppStore.

### 9.2 Skema blok `x-casaos`
Spesifikasi v2: https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/docs/specs/compose-and-x-casaos.md

- Tingkat **top-level** (metadata app): `id` (reverse-domain, wajib), `main` (service dengan web UI utama, wajib), `index` (path entri), `port_map` (**string port tunggal ber-quote**, mis. `"8080"`), `scheme` (http/https, default http), `icon` (wajib; SVG disarankan), `title`/`tagline`/`description` (objek locale, minimal `en_US`), `author`, `developer`, `category` (wajib; v2: Media/Productivity/Home/Networking/AI/Finance/Social/Developer/Others), `architectures`, `version` (semver, wajib), `update_at`, `website`, `repo`, `support`, `docs`, `tips`.
- Tingkat **service** (legacy, dipakai Custom Install form): `x-casaos.ports` (`container`, `protocol`, `description`), `x-casaos.volumes` (`container`, `description`), `x-casaos.envs` (`container`, `description`) — contoh fixture: https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppManagement/main/common/fixtures/sample.docker-compose.yaml
- Parser: service membaca `Extensions["x-casaos"]`, default `scheme=http`, URL entri = `scheme://host:port_map/index` — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppManagement/main/service/compose_app.go

### 9.3 Contoh nyata (2FAuth, AppStore resmi)
Sumber: https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/Apps/2FAuth/docker-compose.yml (string locale multi-bahasa dipangkas di sini)
```yaml
name: 2fauth
services:
  2fauth:
    image: 2fauth/2fauth:6.1.3
    deploy:
      resources:
        reservations:
          memory: 64M
    network_mode: bridge
    ports:
      - target: 8000
        published: "8000"
        protocol: tcp
    restart: always
    volumes:
      - type: bind
        source: /DATA/AppData/$AppID
        target: /2fauth
    environment:
      APP_KEY: SomeRandomStringOf32CharsExactly
    x-casaos:
      ports:
        - container: "8000"
          description: { en_US: "" }
      volumes:
        - container: /2fauth
          description: { en_US: "" }
    container_name: 2fauth
x-casaos:
  id: org.icewhale.2fauth
  architectures: [amd64, "386", arm64, arm]
  main: 2fauth
  author: ZimaOS Team
  category: Productivity
  developer: Bubka
  icon: https://cdn.jsdelivr.net/gh/IceWhaleTech/CasaOS-AppStore@main/Apps/2FAuth/icon.svg
  title: { en_US: 2FAuth }
  index: /
  port_map: "8000"
  version: "6.1.3"
  update_at: "2026-04-03"
  website: "https://2fauth.app"
```

### 9.4 Konvensi `/DATA`
- Config app: bind `source: /DATA/AppData/$AppID/config` → `/config` (doc resmi: "On your drives it lives under your App data location") — https://www.zimaspace.com/docs/zimaos/docker-app-paths · fixture AppManagement di atas
- Media: `/DATA/Media` → `/Media` (Jellyfin) — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/Apps/Jellyfin/docker-compose.yml
- Downloads: `/DATA/Downloads` (Transmission) — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/Apps/Transmission/docker-compose.yml
- Set default `/DATA` di NAS terverifikasi langsung (§8): AppData, Backup, Documents, Downloads, Gallery, Media.

### 9.5 Batasan web-UI app
- **Tidak ada reverse-proxy/auth bawaan terdokumentasi** — app dibuka langsung di `scheme://host:port_map/index` (compose_app.go); websocket tergantung port app sendiri. Implikasi: **container kita harus auth sendiri** (D-008).
- Icon: SVG/PNG/JPG/WebP, `icon.svg` disarankan — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/docs/specs/assets-and-i18n.md
- Interpolasi khusus: `$AppID`, `$PUID/$PGID/$TZ`, escaping `$$`, `${WEBUI_PORT:-xxx}` — https://www.zimaspace.com/docs/developer/docker-app-publishing
- Tag image harus spesifik (bukan `:latest`) — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/v0.4.4/CONTRIBUTING.md
- Validasi: "compose must pass `docker compose config -q`"; top-level `name` wajib; tanpa key `version:` — https://raw.githubusercontent.com/IceWhaleTech/CasaOS-AppStore/main/docs/specs/compose-and-x-casaos.md

## 10. Opsi streaming GUI→browser (bahan Fase 1)

Riset dokumen resmi selesai (spike runtime tetap wajib di Fase 1). Catatan penting: repo `selkies-gstreamer` sudah redirect ke `selkies` — proyek mengalami pivot besar di 2.0.

### A) KasmVNC — linuxserver `baseimage-kasmvnc`
| Kriteria | Temuan (sumber) |
|---|---|
| Audio→browser | ✅ "PulseAudio - Sound subsystem used to capture audio from the active desktop session and send it to the browser via the Kclient helper application." [A1] |
| Latensi | Angka ms tidak didokumentasikan (UNVERIFIED); kualitatif: rect JPEG/WebP + "Full screen video detection … configurable video mode" [A2]; opsional H.264/H.265/AV1 HW (VAAPI/NVENC) sejak 1.5.0 [A3] |
| Clipboard | ✅ dua arah default-on (`server_to_client/client_to_server enabled`) [A2]; Firefox default-off (overlay menu Paste) [A3] |
| Auto-resize | ✅ `desktop: resolution: … allow_resize: true` [A2] |
| HiDPI | ✅ "native resolution on high DPI monitors" (1.1.0) [A3] |
| Upload/download | ✅ "Kclient - NodeJS Iframe wrapper … providing audio and file access" [A1] |
| Auth | ✅ NGINX basic auth `-e CUSTOM_USER / -e PASSWORD` [A1]; KasmVNC `kasm_password_file` + require_ssl + brute-force protection [A2] |
| Auto-launch single app | ✅ Openbox + `root/defaults/autostart` berisi nama app [A1]; `NO_FULL`/`NO_DECOR` untuk PWA-like [A1] |
| Image siap pakai | `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm` (tanpa tag latest — cocok dgn kebijakan pin) [A1] |
| Catatan risiko | Beberapa app butuh `--security-opt seccomp=unconfined` di Docker [A1] |

Sumber: [A1] https://github.com/linuxserver/docker-baseimage-kasmvnc · [A2] https://github.com/kasmtech/KasmVNC · [A3] https://github.com/kasmtech/KasmVNC/releases · [A4] https://docs.kasmvnc.com/

### B) Selkies (eks `selkies-gstreamer`, v2.0.0rc0 pre-release)
| Kriteria | Temuan (sumber) |
|---|---|
| Audio→browser | ✅ Opus ("pcmflux"), satu port TCP 8080 untuk video+audio+input+clipboard+file [B2] |
| Transport | WebSocket default; WebRTC opt-in; "The default WebSocket transport does not" butuh STUN/TURN [B1][B2] |
| Latensi | Klaim kelas cloud-gaming: "at least 60 frames per second on Full HD" [B1]; angka ms UNVERIFIED |
| Clipboard | ✅ dua arah teks+gambar [B2] |
| Auto-resize | ✅ display per browser page "each at its own resolution and density" [B2] |
| Upload/download | ✅ dua arah, paced terhadap video stream [B2] |
| Encoding | HW NVENC/VA-API, fallback x264/OpenH264/MJPEG; decode via WebCodecs [B2] |
| Auth | ✅ `-e PASSWD=` / `--basic-auth-*` [B2] |
| Status | ⚠️ pre-release 2.0.0rc0 (2026-09-12), "in need of maintainers", runtime diganti total (GStreamer keluar) [B1][B2][B3] |
| Image siap pakai | `ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04` [B2][B3] |

Sumber: [B1] https://github.com/selkies-project/selkies · [B2] https://github.com/selkies-project/selkies/releases · [B3] https://github.com/selkies-project/selkies/releases/tag/2.0.0rc0

### C) GTK Broadway
| Kriteria | Temuan |
|---|---|
| Audio→browser | ❌ tidak ada kanal audio yang didokumentasikan (docs hanya "displaying GTK applications in a web browser, using HTML5 and web sockets") [C1] |
| Clipboard / resize / HiDPI / files | UNVERIFIED — tidak didokumentasikan [C1] |
| Auth | ❌ tidak ada; bind default `http://127.0.0.1:PORT` [C2] |
| Image siap pakai | Tidak ada; rakit sendiri + `libgtk-3-bin` [C2] |

Sumber: [C1] https://docs.gtk.org/gtk3/broadway.html · [C2] https://manpages.debian.org/broadwayd

### Implikasi awal (bukan keputusan final — spike Fase 1 yang memutuskan)
- **C (Broadway) terancam kill di gate Fase 1**: audio = kriteria WAJIB dan Broadway tidak punya jalur audio terdokumentasi. Spike tetap dijalankan singkat untuk bukti formal.
- **A vs B**: A = out-of-the-box paling lengkap + stable + dasar image yang bisa kita kontrol (build Aegisub dari source di atasnya). B = ceiling performa lebih tinggi tapi pre-release, stack baru (pixelflux/pcmflux), dan mode single-app penuh UNVERIFIED.
- Keyboard-lock/gaming mode (shortcut bentrok): B jelas Chromium-only; A punya "Keyboard API for Chromium based browsers" (1.4.0) — perilaku Ctrl+W dll. diuji di Fase 3.
