# Fase 1 — Spike Opsi B: Selkies (`selkies/desktop:2.0.0rc0-ubuntu26.04`)

> Tanggal: 2026-11-28 · Mesin lokal: Windows 10 x64 (Git Bash) · Target: NAS ZimaOS `astrodrive`
> Semua perintah remote via `bash scripts/nas.sh "<perintah>"` dari root repo (kredensial NAS di `.nas.env` gitignored — tidak pernah ditulis/di-echo di file ini).
> Password container di bawah adalah **kredensial sekali pakai khusus spike** yang diinstruksikan di ask Fase 1 — bukan kredensial NAS.
> Referensi: `docs/recon/phase0-recon.md` §8 (lingkungan), §10 (temuan dokumen opsi B); `docs/evidence/fase1/00-prep.md` (mapping port + tag image).

## 1. Ringkasan hasil

| Cek | Hasil |
|---|---|
| Container jalan | ✅ `aegisub-spike-b`, Up + healthy |
| HTTP siap (dari mesin lokal) | ✅ — tapi **HTTPS-only** (lihat §3, temuan penting) |
| Auth | ✅ 401 tanpa kredensial → 200 dengan basic auth `ubuntu` + `PASSWD` |
| Audio (jalur capture di container) | ✅ PipeWire 1.6.2 + pipewire-pulse; playback nyata `paplay` sukses; capture oleh **pcmflux** di dalam proses server Selkies |
| CPU idle | ✅ 0.59 / 0.57 / 0.49 (final 0.73 / 0.74) |
| CPU/video-load | ✅ ffplay (render bergerak di desktop) + ffmpeg encode → 339.97 / 305.62 / 320.54 |
| RAM idle | ✅ ±323–344 MiB dari total 15.57 GiB host |
| Ukuran image | 5.35 GB |

## 2. Start container

Perintah (mapping port dari 00-prep.md: host 18080 → container 8080):

```
bash scripts/nas.sh "docker run -d --name aegisub-spike-b --shm-size 2g -p 18080:8080 -e PASSWD=spike-fase1 ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04"
```

Output:

```
ce50026cbb8664d7cfe2cfd6b8c1225df7b6db4c1cc6816dc99ca409f13231d0
```

Status + logs awal:

```
$ docker ps --filter name=aegisub-spike-b --format '{{.Names}} {{.Status}} {{.Ports}}'
aegisub-spike-b Up 4 seconds (health: starting) 0.0.0.0:18080->8080/tcp, [::]:18080->8080/tcp
```

Log startup (potongan penting, verbatim):

```
Changing password for ubuntu.
GPU: none here
Waiting for X Socket
[xvfb] :20 is serving clients
X Server is ready
INFO:resize:Successfully applied RandR mode '1920x1080' (1920x1080).
INFO:data_websocket:pcmflux library found. Audio capture + mic playback available.
INFO:selkies.__main__:Initiating server with websockets mode
INFO:stream_server:Starting service: websockets
INFO:main:Initializing DataStreamingServer with encoder: h264enc, Framerate: 60
INFO:main:DataStreamingServer initialization complete.
INFO:main:Starting DataStreamingServer...
INFO:stream_server:Selkies server running on https://0.0.0.0:8080, https://[::]:8080
```

Catatan dari log:
- Sesi desktop = LXQt + Xvfb `:20` (default image), RandR 1920x1080.
- Encoder streaming default `h264enc`, framerate 60, mode **websockets** (bukan WebRTC) — sesuai recon §10.
- Peringatan cert: `No certificate at the configured path, so HTTPS runs on a self-signed one written to /etc/ssl/certs/ssl-cert-snakeoil.pem` — browser akan warning sekali (normal, spike).
- Warning non-fatal: realtime scheduling PipeWire disabled (tak ada rtkit di container), `mkdir: Permission denied` (rootfs read-only bagi user), libcamera "No IPA found" (tidak relevan, tanpa kamera).

## 3. HTTP & auth (dari mesin lokal, bukan dari NAS)

**Temuan penting: image ini melayani HTTPS saja di port 8080.** Loop readiness sesuai protokol ask (`curl http://192.168.7.10:18080`) berjalan 90 iterasi (187 detik) dan **tidak pernah mendapat respons** (HTTP code 000):

```
$ for i in $(seq 1 90); do code=$(curl -s -o /dev/null -w '%{http_code}' --connect-timeout 5 --max-time 10 http://192.168.7.10:18080/); ...; done
NOT_READY after 187s
```

Diagnosis dengan verbose:

```
$ curl -sv http://192.168.7.10:18080/
* Connected to 192.168.7.10 (192.168.7.10) port 18080
> GET / HTTP/1.1
* Request completely sent off
* Empty reply from server
```

Koneksi TCP sukses, server memutus koneksi plain HTTP → konsisten dengan log `Selkies server running on https://0.0.0.0:8080`. Kesimpulan: container siap, tetapi endpoint-nya **https**. Readiness dikonfirmasi via HTTPS:

```
$ curl -sk -o /dev/null -w 'code=%{http_code}\n' https://192.168.7.10:18080/
code=401
```

Auth (basic): tanpa kredensial vs dengan kredensial:

```
$ curl -sk -D - -o /dev/null https://192.168.7.10:18080/
HTTP/1.1 401 Unauthorized
WWW-Authenticate: Basic realm="Selkies Restricted", charset="UTF-8"
Content-Type: text/plain; charset=utf-8
Content-Length: 22
Server: Python/3.14 aiohttp/3.14.3

$ curl -sk -o /dev/null -w 'code=%{http_code} size=%{size_download} type=%{content_type}\n' -u ubuntu:spike-fase1 https://192.168.7.10:18080/
code=200 size=786 type=text/html
```

Halaman yang dilayani (dengan auth) adalah client Selkies:

```
$ curl -sk -u ubuntu:spike-fase1 https://192.168.7.10:18080/ | grep -oE '<title>[^<]*</title>'
<title>Selkies</title>
```

## 4. Audio

### 4.1 Proses penyedia jalur audio di container

Stack audio image = **PipeWire** (bukan pulseaudio daemon) dengan jembatan PulseAudio:

```
$ docker exec aegisub-spike-b sh -c "ps aux | grep -iE 'pulse|pipewire|pcmflux|wireplumber' | grep -v grep"
ubuntu   56  s6-supervise pipewire-pulse
ubuntu   57  s6-supervise pipewire
ubuntu   59  s6-supervise wireplumber
ubuntu   64  dbus-run-session -- /usr/bin/pipewire
ubuntu   67  dbus-run-session -- /usr/bin/pipewire-pulse
ubuntu   71  dbus-run-session -- /usr/bin/wireplumber
ubuntu   81  /usr/bin/pipewire
ubuntu  108  /usr/bin/pipewire-pulse
ubuntu  109  /usr/bin/wireplumber
```

Server Selkies (PID 66) me-load library **pcmflux** — verifikasi via `/proc/<pid>/maps`:

```
$ docker exec aegisub-spike-b bash -c 'for p in /proc/[0-9]*; do if grep -l pcmflux $p/maps >/dev/null 2>&1; then echo PID=${p##*/} CMD=$(tr "\0" " " < $p/cmdline | cut -c1-120); fi; done'
PID=66 CMD=/usr/bin/python3 /usr/local/bin/selkies --addr=0.0.0.0,:: --port=8080

$ docker exec aegisub-spike-b bash -c 'find / -name "*pcmflux*" 2>/dev/null | head -n 5'
/usr/local/lib/python3.14/dist-packages/pcmflux.cpython-314-x86_64-linux-gnu.so
/usr/local/lib/python3.14/dist-packages/pcmflux-2.1.0rc0.dist-info
/usr/local/lib/python3.14/dist-packages/pcmflux.libs
```

Plus garis log startup: `INFO:data_websocket:pcmflux library found. Audio capture + mic playback available.`

### 4.2 pactl (pulseaudio-utils di-install di dalam container — sesuai instruksi ask)

`pactl` tidak ada bawaan; `docker exec` default user-nya `ubuntu` (non-root) sehingga apt gagal, lalu di-install dengan `-u 0`:

```
$ docker exec aegisub-spike-b bash -c 'apt-get install -y pulseaudio-utils ...'
dpkg: error: requested operation requires superuser privilege
$ docker exec -u 0 aegisub-spike-b bash -c 'DEBIAN_FRONTEND=noninteractive apt-get install -y -qq pulseaudio-utils; which pactl paplay'
Setting up pulseaudio-utils (1:17.0+dfsg1-2ubuntu4) ...
INSTALL_DONE
/usr/bin/pactl
/usr/bin/paplay
```

`pactl info` (env `XDG_RUNTIME_DIR=/run/user/1000` tidak dipakai; runtime pulse user ada di `/tmp/runtime-ubuntu/pulse/native`):

```
$ docker exec aegisub-spike-b bash -c 'export XDG_RUNTIME_DIR=/run/user/1000; pactl info'
Server String: unix:/tmp/runtime-ubuntu/pulse/native
Library Protocol Version: 35
Server Protocol Version: 35
Is Local: yes
User Name: ubuntu
Host Name: ce50026cbb86
Server Name: PulseAudio (on PipeWire 1.6.2)
Server Version: 15.0.0
Default Sample Specification: float32le 2ch 48000Hz
Default Channel Map: front-left,front-right
Default Sink: auto_null
Default Source: auto_null.monitor
Cookie: fc48:76ee
```

`pactl list short sinks`:

```
37	auto_null	PipeWire	float32le 2ch 48000Hz	SUSPENDED
```

Catatan: sink `auto_null` (null device) normal untuk container tanpa perangkat ALSA fisik — jalur ke browser tetap lewat capture `auto_null.monitor` oleh pcmflux (default source, lihat di atas).

### 4.3 Playback nyata di dalam container

`paplay` wav bawaan alsa-utils (`speaker-test` juga tersedia bawaan); selama playback dicek sink-input dan status sink:

```
$ docker exec aegisub-spike-b bash -c 'export XDG_RUNTIME_DIR=/run/user/1000; nohup paplay /usr/share/sounds/alsa/Front_Center.wav >/tmp/paplay.log 2>&1 & sleep 0.7; pactl list short sink-inputs; pactl list short sinks'
--- sink-inputs saat playback ---
54	37	53	PipeWire	s16le 1ch 48000Hz
--- sinks saat playback ---
37	auto_null	PipeWire	float32le 2ch 48000Hz	RUNNING
--- exit paplay ---
/tmp/paplay.log kosong (tanpa error)
```

→ Playback nyata **berhasil**: stream masuk ke graph (sink-input 54), sink `auto_null` berubah SUSPENDED→RUNNING, `paplay` exit bersih.

Batasan: yang terverifikasi di spike ini adalah **capture side di dalam container** (paplay→PipeWire→siap di-capture pcmflux). Terafili ke telinga browser (WebAudio/pcmflux client) butuh browser manusia → uji Fase 5 (doc-based §10: Opus "pcmflux", satu port 8080).

## 5. CPU idle (`docker stats --no-stream`)

```
$ docker stats --no-stream --format 'CPUPerc={{.CPUPerc}} MemUsage={{.MemUsage}}' aegisub-spike-b   # ×3, jeda 2 detik
idle CPUPerc=0.59% MemUsage=344MiB / 15.57GiB
idle CPUPerc=0.57% MemUsage=323.4MiB / 15.57GiB
idle CPUPerc=0.49% MemUsage=323.6MiB / 15.57GiB
```

Setelah semua beban dimatikan (sampel final, jeda beberapa detik):

```
final_idle  CPUPerc=0.73% MemUsage=333.6MiB / 15.57GiB
final_idle2 CPUPerc=0.74% MemUsage=333.5MiB / 15.57GiB
```

→ **CPU idle ≈ 0.5–0.7** (satu digit terendah dari semua yang mungkin; sangat murah).

## 6. CPU/video-load di dalam sesi

Tool teringan yang tersedia di image: **ffmpeg 8.0.1 + ffplay** (bawaan image; `mpv` dan `glmark2` tidak ada). Beban bergerak dua arah:

1. Render bergerak **di dalam sesi desktop**: `DISPLAY=:20 ffplay -f lavfi testsrc2=size=1280x720:rate=30` (video tampil di desktop X11 yang di-stream).
2. Beban encode: `ffmpeg -f lavfi -i testsrc2=size=1920x1080:rate=30 -c:v libx264 -preset veryfast -f null -`.

```
$ docker exec aegisub-spike-b ps aux | grep -E 'ffplay|ffmpeg' | grep -v grep
ubuntu  631  67.0  ffplay -loglevel error -f lavfi -i testsrc2=size=1280x720:rate=30 -autoexit
ubuntu  632 269    ffmpeg -loglevel error -f lavfi -i testsrc2=size=1920x1080:rate=30 -c:v libx264 -preset veryfast -f null -
```

`docker stats` saat beban (×3, jeda 3 detik):

```
load CPUPerc=339.97% MemUsage=810.7MiB / 15.57GiB
load CPUPerc=305.62% MemUsage=811MiB / 15.57GiB
load CPUPerc=320.54% MemUsage=811MiB / 15.57GiB
```

→ **CPU saat beban ≈ 306–340** (±3–3.4 core) pada host 15.57 GiB / beberapa core (ffmpeg x264 1080p multi-thread + ffplay render desktop). RAM naik ke ±811 MiB.

Catatan proses: `pkill -f` awal hanya membunuh ffmpeg; `ffplay` (PID 631, 94.1 CPU) harus di-`kill -9` eksplisit. Setelah itu kembali idle 0.73/0.74 (lihat §5) — tidak ada proses liar tersisa.

## 7. RAM idle + ukuran image

- RAM idle: ±323–344 MiB (sampel §5) dari total host 15.57 GiB — `docker stats`.
- Ukuran image:

```
$ docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep selkies
ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04 5.35GB
```

- Verifikasi opsi run:

```
$ docker inspect aegisub-spike-b --format '{{.HostConfig.ShmSize}}'
2147483648        (= 2 GB, sesuai instruksi --shm-size 2g)
$ docker ps --filter name=aegisub-spike-b --format '{{.Ports}}'
0.0.0.0:18080->8080/tcp, [::]:18080->8080/tcp   (sesuai mapping 00-prep.md)
```

- Health akhir: `Up 7 minutes (healthy)`; judul halaman web `<title>Selkies</title>`.

## 8. Kriteria yang TIDAK diukur di spike ini (doc-based §10 — dibuktikan di Fase 5)

Spike ini **tanpa browser manusia**, jadi kriteria berikut tidak diukur dengan angka (tidak ada angka dikarang). Semua dikutip dari `docs/recon/phase0-recon.md` §10 tabel B (Selkies), yang mana pembuktian runtime-nya dijadwalkan Fase 5:

| Kriteria | Klaim dokumen (recon §10, sumber [B2] release Selkies 2.0.0rc0) |
|---|---|
| Clipboard | ✅ dua arah teks+gambar |
| Latensi ms | Tidak ada angka ms yang didokumentasikan (UNVERIFIED); klaim kualitatif "at least 60 frames per second on Full HD" [B1] |
| Auto-resize | ✅ display per browser page "each at its own resolution and density" |
| HiDPI | Ter-cover klaim yang sama (per-page "resolution and density") — pengujian nyata Fase 5 |
| Upload/download | ✅ dua arah, paced terhadap video stream |

Yang **terbukti runtime di spike ini** (temuan baru, di luar §10):
- Satu port 8080 memang membawa web UI + streaming (log `Initiating server with websockets mode`, `Starting service: websockets`, encoder `h264enc` framerate 60) — konsisten dengan klaim "satu port TCP 8080 untuk video+audio+input+clipboard+file".
- Auth basic aktif (`WWW-Authenticate: Basic realm="Selkies Restricted"`) — konsisten klaim `-e PASSWD=` [B2].
- **HTTPS-only**: plain HTTP dibungkam (empty reply) — di §10 tidak dieksplisitkan; implikasi deploy ZimaOS (D-008 auth mandiri): akses app selalu https + cert snakeoil, atau perlu reverse-proxy TLS.

## 9. Catatan anomali / keterbatasan

1. **HTTPS-only**: `curl http://…:18080` tidak pernah merespons (187 detik, code 000) — bukan container gagal, tapi skema endpoint-nya https. Protokol readiness ask terpenuhi dalam arti "berespons", hanya dengan skema https (`-k`).
2. Cert self-signed (`ssl-cert-snakeoil`) — browser akan warning sekali; untuk deploy ZimaOS nanti: reverse-proxy TLS atau trust cert (catatan untuk Fase 2).
3. `mkdir: Permission denied` di log startup (rootfs image read-only bagi user untuk direktori tertentu) — tidak mengganggu apa pun yang diuji.
4. PipeWire realtime scheduling disabled (tanpa rtkit/portal di container) — hanya latensi audio yang mungkin sedikit terdampak; tidak diukur (Fase 5).
5. `docker exec` default user `ubuntu` non-root → install paket wajib `-u 0`. `pulseaudio-utils` (pactl/paplay) di-install di dalam container; `alsa-utils` (speaker-test/aplay) sudah bawaan.
6. mpv/glmark2 tidak tersedia di image; beban video memakai ffmpeg+ffplay bawaan (ffmpeg 8.0.1-3ubuntu2).
7. Preview video Aegisub (OpenGL) belum diuji — belum ada Aegisub di image ini; itu ruang lingkup Fase 2 (build Aegisub di atas base image pemenang).

## 10. Kesimpulan spike B (Selkies)

- Container jalan sehat, satu port (18080→8080) dengan HTTPS + basic auth yang bekerja.
- Jalur audio di sisi container lengkap dan teruji: PipeWire 1.6.2 + pipewire-pulse + capture pcmflux 2.1.0rc0 di proses server Selkies; playback `paplay` nyata sukses.
- Sangat murah saat idle (CPU < 1), dan naik wajar saat beban video (±3–3.4 core utk ffplay 720p di desktop + encode x264 1080p) — profil cocok untuk streaming desktop di NAS.
- Risiko sesuai recon §10 tetap: pre-release 2.0.0rc0, plus temuan baru **HTTPS-only** dan UI client butuh browser untuk menguji latensi/clipboard/resize/audio-ke-telinga (Fase 3/5).
