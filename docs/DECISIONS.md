# DECISIONS — Log Keputusan Teknis

> Semua keputusan teknis dicatat di sini: opsi, bukti, alasan. Satu entri per keputusan.
> Status: `PROPOSED` (belum dieksekusi) / `DECIDED` / `SUPERSEDED (by D-xxx)`.

---

## D-001 — Pin upstream Aegisub
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Build dari tag rilis stabil **v3.5.1** (commit `088ca6caa878209e279871f8897273f49342372b`, published 2026-10-17), bukan master.
- **Opsi:** (a) tag stabil terbaru, (b) master terbaru (`e63855b26`, 2026-11-23), (c) fork pihak ketiga.
- **Bukti:** releases page & API GitHub (tag v3.5.1, prerelease=false); `meson.build` master `version: '3.5.1'`; master aktif (commit 2026-11-23). Sumber: https://github.com/TypesettingTools/Aegisub/releases/tag/v3.5.1 · https://api.github.com/repos/TypesettingTools/Aegisub/git/tags/b7b3ffa4fb2149136e38f0c193a78d30f9e65963 · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson.build
- **Alasan:** tag stabil = reproducible untuk image yang dipush publik; master bisa berubah kapan saja. Fork dihindari sesuai aturan misi (patch dibuat sebagai file `.patch` terpisah bila terpaksa).
- **Catatan:** kalau ada bug rilis yang menghalangi integrasi browser, eskalasi ke pin commit master spesifik (bukan floating).

## D-002 — Target arsitektur
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** amd64 (x86_64) target utama; arm64 opsional/secondary, hanya kalau tidak menggandakan biaya build.
- **Alasan:** sesuai instruksi misi ("anggap x86_64 dulu; arm64 opsional").

## D-003 — Audio output backend di container: PulseAudio
- **Tanggal:** 2026-11-28
- **Status:** DECIDED (divalidasi ulang di Fase 1/2)
- **Keputusan:** Build Aegisub dengan backend audio **PulseAudio** (`-Dlibpulse=enabled`, `-Ddefault_audio_output=PulseAudio`) dan jalankan PulseAudio di dalam container untuk dialirkan ke browser oleh layer streaming.
- **Opsi:** PulseAudio / ALSA / PortAudio / OpenAL.
- **Bukti:** urutan cek dependensi audio di `meson.build`: libpulse → alsa → portaudio-2.0 → openal (https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson.build); PulseAudio adalah backend yang bisa diarahkan ke socket jaringan/UNIX (dasar streaming audio KasmVNC/Selkies — detail di Fase 1); ALSA murni lokal perangkat, tidak cocok untuk streaming.
- **Alasan:** kebutuhan WAJIB misi = audio terdengar di browser; hanya PulseAudio yang punya jalur transport yang dipakai layer streaming (module-native-protocol-tcp / sink virtual).
- **Risiko:** perilaku sinkronisasi audio-video di container perlu dibuktikan di Fase 5 poin 4.

## D-004 — LuaJIT: pakai bundled subproject (bukan system)
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** `-Dsystem_luajit=false` (default) — LuaJIT bundel upstream (`luajit-2.1.1720049189-2`, `lua52compat=true`).
- **Bukti:** README "Linux or other" merekomendasikan `-Dsystem_luajit=false -Ddefault_library=static`; subprojects/luajit.wrap; catatan "requires LuaJIT to be build with Lua 5.2 compatibility enabled" (README + issue #239). https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md
- **Alasan:** Automation 4 (Karaoke Templater dll.) butuh LuaJIT mode 5.2; paket distro sering di-build tanpa flag itu.

## D-005 — Tidak ada jalur headless upstream
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Aegisub dianggap app GUI X11 penuh; integrasi browser = X server virtual + streaming, BUKAN port headless. Patch source dihindari.
- **Bukti:** tidak ada opsi headless/CLI di meson_options.txt; README & developer_docs tidak menyebut headless/remote; OpenGL via wxWidgets dengan fallback X11 otomatis bila EGL tak ada. https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/meson_options.txt
- **Implikasi:** semua opsi streaming (Fase 1) harus menyediakan X11 (Xvfb/Xorg-dummy) + WM minimal, dan kesesuaian OpenGL wajib diuji di spike (video preview butuh GL).

## D-006 — Lisensi packaging
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Image disertakan atribusi lisensi Aegisub (per-file BSD-style; build resmi GNU/Linux GPLv2 karena fftw3). fftw3 tetap di-enable → distribusi binary image mengikuti GPLv2 untuk komponen tersebut.
- **Bukti:** LICENCE + README ("The official Windows and OS X builds are GPLv2 due to including fftw3"). https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/LICENCE · https://raw.githubusercontent.com/TypesettingTools/Aegisub/master/README.md
- **Alasan:** kepatuhan lisensi untuk image yang dipublikasikan lewat GHCR.

## D-007 — Host build & verifikasi: NAS ZimaOS via SSH
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Build spike (Fase 1), build image (Fase 2), dan verifikasi end-to-end (Fase 5) dijalankan di NAS operator (ZimaOS v1.8.0, x86_64, Docker 27.5.1, user `astronime` @ group docker) lewat SSH non-interaktif. GitHub Actions tetap dipakai untuk build multi-arch + publish GHCR (Fase 4).
- **Bukti:** `docs/recon/phase0-recon.md` §8 (login SSH OK, `docker ps` 12 container, kernel/x86_64 tercatat).
- **Alasan:** mesin dev Windows tanpa Docker; NAS = target deploy sekaligus satu-satunya host Docker yang tersedia dan arch-identical dengan deployment.
- **Risiko:** kompilasi wx/ffmpeg memakan CPU NAS (produksi tetap jalan) → build dijalankan di jam idle/`nice`; pantau di Fase 2. File compose internal ZimaOS root-only — deploy via UI Custom Install, bukan CLI.

## D-008 — Auth & proxy: app self-auth, satu port web
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Container Aegisub menangani autentikasi sendiri (basic auth password via env di layer streaming), mengekspos **satu** port web via `port_map` (string quote), tanpa bergantung proxy bawaan ZimaOS. Wajib kompatibel di belakang cloudflared/tailscale yang sudah berjalan di NAS (websocket + X-Forwarded-*).
- **Bukti:** parser app ZimaOS membuka app langsung di `scheme://host:port_map/index`, tidak ada proxy auth terdokumentasi (docs AppStore/AppManagement; UNVERIFIED proxy → diperlakukan sebagai tidak ada); NAS terverifikasi menjalankan `cloudflared` + `tailscale` (recon §8).
- **Alasan:** kebutuhan WAJIB misi (password) + arsitektur ZimaOS yang memang membuka port app langsung.

## D-009 — Layer streaming GUI→browser: KasmVNC (linuxserver)
- **Tanggal:** 2026-11-28
- **Status:** DECIDED (tentatif sampai Fase 5 — lihat Risiko: flip conditions; reviu independen ask: `approved`, tanpa objection)
- **Keputusan:** Layer streaming = **opsi A — KasmVNC** via image resmi `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm` (digest `sha256:c6129530811450448ab760064b27e111fb3351fc3222af652f605a48eb518ed7`, 2.33 GB). Aegisub (Fase 2) dibangun di atas image ini; auth NGINX bawaan (`CUSTOM_USER`/`PASSWORD` env) dipakai untuk memenuhi D-008.
- **Opsi:**
  - **A — KasmVNC: 34/45** (DIPILIH) — Xvnc KasmVNC `:1` + Openbox + NGINX auth + Kclient `node index.js` + PulseAudio 16.1 (s6).
  - **B — Selkies: 32/45** (runner-up, fallback hidup) — `ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04` (5.35 GB); encoder h264 60 fps satu port websockets, idle 0.49–0.74%; friksi terukur: HTTPS-only + cert snakeoil (butuh reverse-proxy TLS/trust di Fase 2), pre-release rc0, `docker exec` wajib `-u 0`, rtkit absen (RT scheduling PipeWire disabled).
  - **C — Broadway: 12/45** (GUGUR di kill pass) — `debian:trixie` + `libgtk-3-bin`; audio WAJIB (K1) terukur absen total dan auth nihil.
- **Bukti:** `docs/recon/fase1-skor.md` (kill pass §3, tabel skor §4, keputusan §5) + `docs/evidence/fase1/spike-A-kasmvnc.md`, `spike-B-selkies.md`, `spike-C-broadway.md`, `00-prep.md` — semua dengan output perintah mentah. Angka kunci terukur di spike:
  - A: auth 401→200 di http 13000 **dan** https 13001 (§3); PulseAudio 16.1 + playback nyata `PLAY_OK` (sink-input 0, sink `auto_null` SUSPENDED→RUNNING, §5); idle CPU 0.00% / 79.59–85.62 MiB (§6, §8); beban video 176.36–191.62, encode puncak 358.39, playback realtime 46.51–98.23 (§7); image 2.33 GB.
  - B: auth 401→200 HTTPS (§3); playback nyata sink-input 54 RUNNING + pcmflux 2.1.0rc0 ter-load di proses server (`/proc/66/maps`, §4); idle 0.49–0.74% / 323–344 MiB (§5); beban gabungan 305.62–339.97 (§6); HTTPS-only terukur — plain HTTP empty reply 187 dtk (§3).
  - C: audio absen terukur — `pactl` → `Connection refused`, `TIDAK_ADA_PROSES_AUDIO`, `/dev/snd` tidak ada, 3 playback (speaker-test/paplay/ffplay) gagal (§7); auth nihil — 200 tanpa kredensial **dan** dengan `test:test`, tanpa challenge 401 (§6); idle 41% satu core tanpa klien (§8); HTTP/1.0 GET-only (§6).
  - Verifikasi hidup 2026-11-28 (sebelum cleanup): `docker ps -a --filter name=aegisub-spike` → `aegisub-spike-a Up 41 minutes`, `aegisub-spike-b Up 42 minutes (healthy)`, `aegisub-spike-c Up 30 minutes`; 3 image tersedia di NAS.
  - **Belum terbukti** (dibatasi skor 4 per rubrik, tidak pernah dikarang): suara di telinga browser (K1 A/B), latensi ms (K2), clipboard/resize/HiDPI/upload-download di browser nyata, overhead CPU saat klien browser aktif — semua dijadwalkan Fase 3/5.
- **Alasan:** A satu-satunya opsi yang lolos gate WAJIB audio (D-003) sambil membawa stack out-of-the-box terlengkap yang terukur langsung (auth NGINX bawaan 401→200, PulseAudio + playback nyata, autostart `/defaults/autostart`, image resmi stabil) → perekat paling sedikit untuk Fase 2 dan D-008 (satu port + self-auth sudah terpenuhi desainnya). Selisih atas B tipis (2/45: K8 maintenance +2, K6 file +1, K2 latensi −1) dan pembuat selisih sebagian besar diuji ulang dengan browser manusia di Fase 5, karena itu keputusan bertatus tentatif.
- **Risiko:**
  1. **Audio**: jalur `auto_null.monitor`→Kclient→browser belum terbukti menghasilkan suara di telinga (Fase 5 poin 4); kalau gagal sementara audio B jernih → gate WAJIB pecah dari seri 4–4 → flip ke B.
  2. **Margin tipis A–B (2 poin)**: kondisi flip lain terdokumentasi di `fase1-skor.md` §5 — latensi B terasa jauh lebih responsif; CPU encoder A saat klien aktif jauh lebih berat (unverified di kedua spike); maintenance B membaik (HTTPS/cert sepele di ZimaOS + rilis 2.0.0 stabil); A gagal HiDPI/auto-resize di monitor client nyata. C tidak punya jalur flip dalam cakupan opsi C (audio out-of-band = arsitektur baru, bukan Broadway).
  3. **Beberapa app butuh `seccomp=unconfined`** [A1, spike-A §10] — diuji saat build Aegisub Fase 2.
  4. Container spike `aegisub-spike-a/b/c` dihapus di akhir Fase 1 (bukti + skor sudah tersimpan); fallback B tetap hidup sebagai **image + dokumentasi spike** — jalankan ulang `docker run` dari `spike-B-selkies.md` §2 bila flip terjadi. Image ketiganya dipertahankan di NAS untuk Fase 2.

## D-010 — Tag baseimage runtime: ubuntunoble (bukan debianbookworm)
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Runtime image Fase 2 dibangun di atas `ghcr.io/linuxserver/baseimage-kasmvnc:ubuntunoble` (baseimage sama dengan D-009, hanya tag berbeda dari `debianbookworm` yang dipakai di spike).
- **Opsi:** (a) `debianbookworm`, (b) `ubuntunoble`, (c) tweak versi wx di build-config Aegisub di atas bookworm.
- **Bukti:** Aegisub `meson.build` default `wx_version: '3.2.2'` (recon §3); upstream CI menjalankan Ubuntu dengan `libwxgtk3.2-dev` (`docs/recon/phase0-recon.md` §4, ci.yml) → Ubuntu 24.04 (noble) memasok wx **3.2.4** ≥ 3.2.2; Debian 12 bookworm memasok wx **3.2.1** < minimum default → opsi (a) memaksa opsi (c), satu tempel tambahan yang tidak perlu.
- **Alasan:** matriks dependensi runtime identik dengan resep CI upstream (nol tweak build-config), satu-satunya jalan tanpa patch source (aturan misi: hindari patch).
- **Risiko:** tag ubuntunoble baseimage-kasmvnc masih tersedia di GHCR (dicek saat build Fase 2 berjalan — bila hilang, flip terdokumentasi).

## D-011 — Tooling build image di NAS: BuildKit daemon container
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Build image di NAS tidak memakai `docker build`/`docker buildx` (tidak ada di CLI ZimaOS) — memakai **BuildKit v0.34.2** sebagai kontainer daemon `moby/buildkit:buildx-stable-1` (privileged, ephemeral, image sudah ada di NAS), dikendalikan `buildctl` via `docker exec`, output `type=docker` → tar → `docker load`. Script: `scripts/fase2-build.sh` → `build.sh` di context NAS.
- **Opsi:** (a) `docker build` CLI — TIDAK ADA (terukur: subcommand tidak dikenal, balas usage generik); (b) plugin buildx — TIDAK ADA (`'buildx' is not a docker command`); (c) BuildKit daemonless satu-shot — gagal: image buildx-stable punya ENTRYPOINT buildkitd sehingga `buildctl-daemonless.sh` di-parse sebagai argumen daemon (`buildkitd: flag provided but not defined: -frontend`); (d) BuildKit daemon container + buildctl exec (DIPILIH); (e) build via GitHub Actions dulu lalu pull — valid tapi menunda verifikasi lokal dan butuh setup repo/remote dulu (Fase 4).
- **Bukti:** log uji langsung 2026-11-28: `docker version` Client 27.5.1; `docker build --help` → usage generik; `docker buildx version` → `'buildx' is not a docker command`; `docker run ... buildctl-daemonless.sh build --frontend ...` → `buildkitd: flag provided but not defined: -frontend`; probe `buildctl --version` → `buildkitd github.com/moby/buildkit v0.34.2` OK; build Fase 2 jalan (build.log berisi apt install berjalan).
- **Alasan:** satu-satunya jalur yang terbukti berjalan dengan infrastruktur NAS saat ini, tanpa install tambahan; GitHub Actions (Fase 4) tetap jalan normal karena CLI GitHub runner lengkap.
- **Risiko:** kontainer buildkitd berjalan `--privileged` selama build (standar untuk BuildKit; container dihapus otomatis setelah build); build ulang tidak memakai cache daemon (container ephemeral) → build lambat sedikit setiap kali.

## D-012 — PUID/PGID = 1000/1000
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** Container berjalan dengan `PUID=1000, PGID=1000` (mekanisme resmi baseimage linuxserver) — semua file yang di-save Aegisub dimiliki `1000:1000`, bukan root.
- **Opsi:** (a) 1000/1000, (b) 999/1000 (uid user astronime), (c) root.
- **Bukti:** `ls -ld /DATA/Media` → `drwxr-xr-x 5 1000 samba` (library media dimiliki uid 1000, group samba); `id astronime` → uid 999, gid 1000 (samba). Direktori `/DATA/AppData` dimiliki uid 10000 (dibuat sistem ZimaOS saat install app).
- **Alasan:** file hasil save harus terbaca lewat share Samba ZimaOS; uid 1000 + group samba = identitas pemilik share media. Root (opsi c) melanggar gate Fase 4.
- **Risiko:** bila user mengubah kepemilikan media, env bisa dioverride di compose tanpa build ulang.

## D-013 — Kredensial default & penggantian password
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** compose memakai `CUSTOM_USER=aegisub` + `PASSWORD=changeme` (placeholder), dan README WAJIB menyuruh mengganti password sebelum install. ZimaOS Custom Install tidak mem-prompt env arbitrer → nilai fallback harus aman-untuk-LAN, bukan kosong.
- **Bukti:** recon §9 (format env ZimaOS: hanya `$AppID/$PUID/$PGID/$TZ` yang diinterpolasi); D-008 (app self-auth via env layer KasmVNC).
- **Alasan:** satu-satunya cara compose langsung jalan saat Custom Install sambil tetap memaksa perubahan manual terdokumentasi; NAS biasanya tak ter-expose publik (cloudflared/tailscale = akses private), tapi tetap tidak ada password kosong.
- **Risiko:** user yang skip README terexpose password default di LAN — mitigasi: catatan di README + healthcheck tidak menyembunyikan masalah ini; password mudah diganti lewat edit compose di UI ZimaOS.

## D-014 — IME CJK: session D-Bus + seed profile fcitx5 di supervisor
- **Tanggal:** 2026-11-28
- **Status:** DECIDED
- **Keputusan:** `docker/aegisub-supervised` (baked di image) melakukan dua hal sebelum `fcitx5 -d`: (1) membuat **session D-Bus** sendiri via `dbus-launch` + `export DBUS_SESSION_BUS_ADDRESS`; (2) **men-seed `/config/.config/fcitx5/profile`** (keyboard-us + mozc + pinyin + hangul) **bila file belum mengandung mozc**. Ini menutup dua bug image yang menyebabkan input CJK mustahil meski fcitx5 + fcitx5-mozc + GTK IM module sudah terpasang.
- **Opsi:** (a) seed profile sekali via `docker exec` dari luar container (DIPILIH dulu untuk debugging, GAGAL sebagai fix durable); (b) seed di supervisor sebelum fcitx5 start (DIPILIH final); (c) copy /defaults mekanisme baseimage (butuh init path tambahan, tidak perlu).
- **Bukti:** (a) terukur gagal: profile ditulis saat fcitx5 masih hidup → saat `docker restart`, fcitx5 lama menyimpan profile in-memory-nya (keyboard-us saja) dan menimpa seed — grep mozc kosong setelah restart, boot log tanpa `Loaded addon mozc`, `fcitx5-remote` tetap 1. Setelah opsi (b): boot log `Loaded addon mozc`, `fcitx5-remote` 1→2 setelah Ctrl+Space, ketik `konnitiha` → preedit こんにちは + window kandidat mozc → commit → line こんにちは di grid Aegisub (`docs/evidence/fase5/poin9-cjk-preedit.png`, `poin9-cjk-typing.png`, `poin9-metrics.md`). Bug D-Bus: tanpa `dbus-launch`, GTK IM module tak punya bus → kunci jatuh tembus, `fcitx5-remote` "Failed to create dbus connection" (log di sesi Fase 5); dengan fix, addon dbus/dbusfrontend/xim load bersih di boot log.
- **Alasan:** supervisor adalah satu-satunya titik eksekusi yang berjalan **sebelum** fcitx5 di setiap boot container — seed di sana idempotent dan kebal urutan shutdown fcitx5; guard `grep -q mozc` menjaga customisasi user tidak tertimpa.
- **Risiko:** user yang menghapus mozc dari profile akan di-seed ulang hanya bila mozc hilang total (guard membandingkan keberadaan string mozc, bukan struktur file); bila fcitx5 menyimpan profile di lokasi lain di versi baseimage mendatang, seed jadi no-op — terlihat langsung di `fcitx5-remote` toggle.

## D-015 — Baseimage runtime di-pin per digest
- **Tanggal:** 2026-11-29
- **Status:** DECIDED
- **Keputusan:** `ARG RUNTIME_IMAGE` di `docker/Dockerfile` berubah dari tag murni (`…:ubuntunoble`) menjadi **tag + digest** (`…:ubuntunoble@sha256:c6d902c2…`). Bump digest ke depan dilakukan sengaja dan terdokumentasi.
- **Opsi:** (a) tag murni (DIPILIH dulu, terbukti berbahaya); (b) pin digest (DIPILIH); (c) pin + Dependabot/renovate otomatis — overkill untuk proyek ini.
- **Bukti:** build ulang NAS 2026-11-28 malam me-resolve tag `ubuntunoble` ke digest baru (`c6d902c2…`) — berbeda dari yang ter-resolve saat CI pagi; delta terukur: `xdotool` hilang dari base (`dpkg -l` kosong vs `ii xdotool 1:3.20160805.1-5build1` di image CI), paket produk identik (fcitx5/mozc = 20 paket, versi sama; lihat `docs/evidence/fase5/poin9-rebuilt-image-verify.md`). Tag baseimage linuxserver di-rebuild rutin oleh upstream, jadi "build ulang besok" ≠ "build hari ini" tanpa pin.
- **Alasan:** reproducibility (CI ≡ build lokal) + supply-chain: perubahan base harus lewat review, bukan side-effect pull.
- **Risiko:** base tidak menerima security fix otomatis — mitigasi: bump digest sengaja saat ada advisory atau kebutuhan fitur; delta diuji ulang smoke test tiap bump.

## D-016 — Install aktif operator: TANPA login (basic-auth dimatikan)
- **Tanggal:** 2026-11-29
- **Status:** DECIDED (permintaan eksplisit operator)
- **Keputusan:** App yang ter-install di NAS (`aegisub-web`, port 32770, via `casaos-cli app-management install`) berjalan **tanpa CUSTOM_USER/PASSWORD** — basic-auth layer KasmVNC hanya aktif bila kedua env diset; tanpa env, nginx tidak membuat htpasswd dan sesi terbuka langsung. Compose repo TETAP membawa `CUSTOM_USER=aegisub` + `PASSWORD=changeme` (D-013) sebagai default aman-untuk-umum; varian tanpa login dibuat saat install (hapus dua baris env).
- **Opsi:** (a) default D-013 dengan auth; (b) tanpa auth (DIPILIH — permintaan operator); (c) auth di layer reverse proxy/tunnel — tidak dibutuhkan sekarang.
- **Bukti:** container uji tanpa env auth → `curl` **200** langsung + `no_htpasswd` (tidak ada file auth; grep nginx tanpa directive auth); install via casaos-cli dry-run lalu install → `aegisub-web` running; buka `http://192.168.7.10:32770/` dari browser → Aegisub langsung tampil tanpa prompt login (`docs/evidence/fase6-install-noauth.png`).
- **Alasan:** operator minta akses tanpa hambatan login untuk penggunaan pribadi di LAN; auth layer app hanya menghalangi, keamanan nyata berada di boundary jaringan (tunnel/Tailscale punya auth sendiri).
- **Risiko:** **siapa pun di LAN bisa membuka sesi** — dan container memount `/DATA/Media` read-write + config writable, jadi pengguna LAN mana pun bisa mengubah file. Mitigasi terdokumentasi di README: jangan port-forward app ini ke internet; untuk akses luar rumah pakai tunnel/Tailscale (authnya masing-masing). Bila suatu saat dibutuhkan, aktifkan kembali dengan menambah dua env di compose (D-013).

## D-017 — Mount penuh semua storage NAS (zero per-folder setup)
- **Tanggal:** 2026-11-29
- **Status:** DECIDED (permintaan eksplisit operator)
- **Keputusan:** compose default kini memount **`/DATA:/data`** (unified share ZimaOS: Media, Downloads, Documents, Gallery, ...) dan **`/media:/media`** (drive tambahan: SSD-Storage, HDD-Storage, HDD-Storage1) — menggantikan mount sempat `/DATA/Media:/data/media`. Sudah di-apply ke app ter-install `aegisub-web` via `casaos-cli app-management apply`.
- **Opsi:** (a) mount per-folder (lama — tiap storage baru = edit compose lagi); (b) mount `/DATA` saja; (c) `/DATA` + `/media` (DIPILIH — dua mount menutup semua filesystem NAS).
- **Bukti:** `./compose config -q` valid; apply async sukses; `docker inspect` → `/DATA -> /data`, `/media -> /media`, config/fonts tetap ter-mount; akses baca **sebagai uid 1000** (identitas Aegisub) terbukti ke `/data/Media`, `/data/Downloads`, `/data/Documents`, `/media/HDD-Storage`, `/media/SSD-Storage`, `/media/HDD-Storage1`; bukti visual: dialog "Open Subtitles File" GTK menampilkan `/data/Media/` (Movies/Music/TV Shows) + sidebar HDD-Storage/HDD-Storage1/SSD-Storage — `docs/evidence/fase6-storage-all.png`.
- **Alasan:** operator minta app langsung baca semua storage tanpa setting tambahan; workflow inti (save `.ass` di samping video di drive mana pun) langsung jalan.
- **Risiko:** blast radius — dikombinasi D-016 (tanpa login), pengguna LAN mana pun bisa baca-tulis SELURUH `/DATA` + drive dari sesi browser. Mitigasi: jangan pernah expose app ke internet; bila app dibagikan ke orang lain, aktifkan auth (D-013) dan pertimbangkan mount per-folder lagi.

### Addendum D-016 (2026-11-29) — regresi auth & reinstall
Saat apply D-017, file varian `/DATA/Downloads/aegisub-build/compose-noauth.yml` tidak sengaja tertimpa compose repo (yang membawa `CUSTOM_USER`/`PASSWORD`) → apply D-017 mengaktifkan kembali basic-auth **secara diam-diam**; verifikasi pasca-apply waktu itu tidak me-re-check state HTTP. **Pelajaran: setelah setiap `apply`/`install`, verifikasi wajib menyertakan `curl -o /dev/null -w '%{http_code}' http://localhost:<port>/`.** Diperbaiki dengan uninstall (`casaos-cli app-management uninstall aegisub-web -n`; config dulu di-backup ke `/DATA/Downloads/aegisub-build/aegisub-config-backup`) + reinstall via **UI Custom Install** dengan compose bersih (env hanya `PUID/PGID/TZ/TITLE`) → appid berubah `aegisub-web` → **`custom__kr2ck669`**, config lama di-restore. `curl http://localhost:32770/` kembali **200** tanpa auth.

## D-018 — Jalur install yang benar: UI "Install Custom App", bukan casaos-cli
- **Tanggal:** 2026-11-29
- **Status:** DECIDED
- **Keputusan:** install dan reinstall app ke depan **hanya via UI ZimaOS "Install Custom App"** (Import → Docker compose). `casaos-cli app-management install` TIDAK mem-parse blok `x-casaos` → record lahir tanpa port/index/icon → tile dashboard pakai URL `:unknown` dan **klik tile redirect balik ke dashboard** (bug yang dilaporkan operator). `casaos-cli apply` pada record hasil UI-install (tipe *v2app*) juga ditolak: `500 Internal Server Error - compose app not match`.
- **Opsi:** (a) casaos-cli install (GAGAL — metadata kosong, tile rusak); (b) UI Custom Install + Import compose (DIPILIH); (c) edit record internal ZimaOS langsung di host (ditolak — struktur internal tidak terdokumentasi, rawan).
- **Bukti:** record lama `casaos-cli app-management show local aegisub-web` → `"ports": null`, Web UI `http://192.168.7.10:unknown/`; setelah reinstall via UI: `/v2/app_management/installed/list` → `port: "32770"`, `index: "/"`, `icon: <raw URL aegisub.svg>`; klik tile terbukti membuka tab baru `http://192.168.7.10:32770/` ber-title "Aegisub" (`docs/evidence/fase6-tile-fixed.png`).
- **Catatan ikon:** UI install juga tidak mengambil `icon` dari `x-casaos` → tile tampil ikon default. Set sekali manual: menu "…" pada tile → **Manage/Edit** → hover kotak ikon → **Custom icon url** → paste `https://raw.githubusercontent.com/reffbtc/aegisub-browser/main/docker/aegisub.svg` → Save (`docs/evidence/fase6-tile-icon-url.png`).
- **Risiko:** jalur UI butuh interaksi manual (tidak bisa full-otomasi) — diterima; install hanya sekali, dan perubahan env/volume kecil tetap bisa lewat edit compose per-app di UI.

## D-019 — Healthcheck wajib membungkus /dev/tcp dengan bash
- **Tanggal:** 2026-11-29
- **Status:** DECIDED
- **Keputusan:** `healthcheck.test` di compose diubah menjadi `bash -c '(echo > /dev/tcp/127.0.0.1/3000)' 2>/dev/null || exit 1`. `/dev/tcp` hanya tersedia di **bash**; Docker mengeksekusi `CMD-SHELL` lewat `/bin/sh` yang di Ubuntu = **dash** → cek lama selalu exit 1 → container berstatus "unhealthy" permanen sejak Fase 4 (belum terlihat karena status health baru teramati di install aktif).
- **Bukti:** di container jalan: `sh -c '(echo > /dev/tcp/…)'` → exit 2; `bash -c '…'` → exit 0. `docker inspect aegisub-web --format {{json .State.Health}}` → `FailingStreak: 15`, seluruh log `ExitCode: 1`.
- **Catatan install aktif:** record v2app hasil UI-install tidak bisa di-apply via casaos-cli (lihat D-018) → badge "unhealthy" pada install sekarang **tetap** (kosmetik — TCP server hidup, app normal; tidak memicu restart-loop). Fix berlaku untuk compose repo: install berikutnya langsung healthy.

## D-020 — Namespace resmi repo + image: Prinss911
- **Tanggal:** 2026-11-29
- **Status:** DECIDED (permintaan eksplisit operator)
- **Keputusan:** repo dan GHCR image memakai namespace **`Prinss911`** — `github.com/Prinss911/aegisub-browser` dan `ghcr.io/prinss911/aegisub-browser`. Namespace `reffbtc` (hasil auth `gh` bawaan mesin yang terpakai di Fase 4–6) dibuang dari semua referensi hidup: compose (image, icon raw URL, `author`/`developer`), README, HANDOFF, dan install aktif.
- **Opsi:** (a) biarkan reffbtc (DITOLAK — bukan akun operator); (b) transfer repo GitHub reffbtc→Prinss911 (butuh accept manual + package GHCR pindah terpisah); (c) repo baru di Prinss911 + push penuh main & tags (DIPILIH — instan, CI publish ulang image di namespace baru otomatis karena workflow memakai `${{ github.repository }}`).
- **Bukti:** repo baru dibuat + `main`, `v3.5.1`, `v3.5.1-r2` ter-push; CI jalan di repo Prinss911 → image `ghcr.io/prinss911/aegisub-browser:3.5.1-r2` (+ `:3.5.1`, `:latest`). Install aktif di NAS diarahkan ke image + ikon namespace baru via UI Edit app — hasilnya dicatat di WORKFLOW.md.
- **Risiko:** image lama `ghcr.io/reffbtc/...` masih ada (harmless); repo lama `reffbtc/aegisub-browser` masih hidup sampai dihapus/diarsipkan manual oleh pemiliknya — link lama tidak mati tapi bukan lagi sumber resmi. Refs historis di DECISIONS/evidence dibiarkan apa adanya (kondisi saat itu); referensi hidup semuanya sudah Prinss911.
