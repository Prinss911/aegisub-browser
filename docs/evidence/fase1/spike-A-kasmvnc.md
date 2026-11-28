# Fase 1 — Spike Opsi A: KasmVNC (linuxserver `baseimage-kasmvnc`)

> Tanggal: 2026-11-28 · Container: `aegisub-spike-a` di NAS `astrodrive` (ZimaOS v1.8.0, Docker 27.5.1)
> Semua perintah remote via `bash scripts/nas.sh "<perintah>"` dari root repo; kredensial NAS tidak pernah ditulis (ada di `.nas.env` gitignored).
> Image/tag/digest dari `docs/evidence/fase1/00-prep.md` §3: `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm`, digest `sha256:c6129530811450448ab760064b27e111fb3351fc3222af652f605a48eb518ed7`.
> Input dokumen: `docs/recon/phase0-recon.md` §8 (lingkungan NAS) dan §10 (temuan opsi A).
> Catatan kredensial: `CUSTOM_USER`/`PASSWORD` container di bawah adalah kredensial **sekali pakai untuk spike ini** (diizinkan tampil di bukti oleh ask; password NAS tidak pernah ditulis).

## 1. Start container

Perintah:

```
bash scripts/nas.sh "docker rm -f aegisub-spike-a >/dev/null 2>&1; docker run -d --name aegisub-spike-a -p 13000:3000 -p 13001:3001 -e CUSTOM_USER=aegisub -e PASSWORD=spike-fase1 -e TITLE=Aegisub-spike ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm && docker ps --filter name=aegisub-spike-a --format '{{.Names}} {{.Status}} {{.Ports}}'"
```

Output mentah:

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
b142aa27738c281b948522fc13ea5ecaae7abad1b405db9b2d295d1d28bb66e6
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
aegisub-spike-a Up Less than a second 0.0.0.0:13000->3000/tcp, [::]:13000->3000/tcp, 0.0.0.0:13001->3001/tcp, [::]:13001->3001/tcp
```

- Mapping port sesuai prep: host 13000→3000 (http), 13001→3001 (https). ✅
- `WARNING ... /DATA/.docker/config.json: permission denied` = anomali yang sudah dicatat di prep §1 (tidak mengganggu operasi).

## 2. Tunggu siap (curl dari mesin lokal, maks 3 menit)

Perintah (loop lokal, interval 5 s):

```
for i in $(seq 1 36); do code=$(curl -s -o /dev/null -w '%{http_code}' --connect-timeout 3 -m 5 http://192.168.7.10:13000/ 2>/dev/null); if [ "$code" != "000" ] && [ -n "$code" ]; then echo "READY attempt=$i http_code=$code"; break; fi; sleep 5; done; echo "final_code=$code"
```

Output:

```
READY attempt=1 http_code=401
final_code=401
```

- Siap di **percobaan pertama** (beberapa detik setelah start) dengan HTTP 401 — 401 adalah challenge basic auth NGINX baseimage, bukan kegagalan.

## 3. HTTP & auth (status code tanpa vs dengan kredensial)

Perintah:

```
curl -s -o /dev/null -w 'http_code=%{http_code}\n' http://192.168.7.10:13000/
curl -s -o /dev/null -w 'http_code=%{http_code}\n' -u aegisub:spike-fase1 http://192.168.7.10:13000/
curl -sk -o /dev/null -w 'http_code=%{http_code}\n' https://192.168.7.10:13001/
curl -sk -o /dev/null -w 'http_code=%{http_code}\n' -u aegisub:spike-fase1 https://192.168.7.10:13001/
```

Output:

```
=== tanpa kredensial (13000) ===
http_code=401
=== dengan kredensial (13000) ===
http_code=200
=== tanpa kredensial (13001 https) ===
http_code=401
=== dengan kredensial (13001 https) ===
http_code=200
```

- Basic auth berfungsi di kedua port (http 401→200, https 401→200). Konsisten dengan recon §10-A baris Auth ("NGINX basic auth `-e CUSTOM_USER / -e PASSWORD`" [A1]). ✅

## 4. GUI app sederhana + autostart

Install (per ask: xterm + ffmpeg):

```
bash scripts/nas.sh "docker exec aegisub-spike-a bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xterm ffmpeg 2>&1 | tail -n 3; echo EXIT=\$?; which xterm ffmpeg ffplay paplay pactl'"
```

Output (dipangkas tail):

```
Setting up ffmpeg (7:5.1.9-0+deb12u1) ...
Processing triggers for man-db (2.11.2-2) ...
Processing triggers for libc-bin (2.36-9+deb12u10) ...
EXIT=0
/usr/bin/xterm
/usr/bin/ffmpeg
/usr/bin/ffplay
/usr/bin/paplay
/usr/bin/pactl
```

Autostart (README baseimage: file `/defaults/autostart`) — mudah, dilakukan:

```
printf "xterm\n" > /defaults/autostart && cat /defaults/autostart
```

Output:

```
xterm
```

- File `/defaults/autostart` berisi `xterm` → efektif untuk start berikutnya.
- Buktinya di sesi berjalan: `docker exec -d aegisub-spike-a bash -c 'DISPLAY=:1 xterm -geometry 100x30+40+40'` sukses (xterm PID 859 muncul di `ps aux` §6). Selain itu `ps aux` menunjukkan `sh /config/.config/openbox/autostart` → `xterm` PID 296: baseimage sudah menjalankan xterm via rantai autostart default-nya, jadi sesi Openbox default memang menampilkan app GUI. ✅

Proses kunci di container (`docker exec aegisub-spike-a ps aux`, dipangkas):

```
abc   202  /usr/bin/pulseaudio --log-level=0 --log-target=stderr --exit-idle-time=-1
abc   207  /usr/local/bin/Xvnc :1 -PublicIP 127.0.0.1 -drinode /dev/dri/renderD128 -disableBasicAuth -SecurityTypes None -AlwaysShared -http-header ... -geometry 1024x768 -sslOnly 0 -RectThreads 0 -websocketPort 6901 -interface 0.0.0.0 -Log *:stdout:10
abc   215  node index.js
root  223  nginx: master process /usr/sbin/nginx -g daemon off;
abc   242  /usr/bin/openbox --startup /usr/lib/x86_64-linux-gnu/openbox-autostart OPENBOX
abc   296  xterm
root  859  xterm -geometry 100x30+40+40
```

- Display X11: socket `X1` (`ls /tmp/.X11-unix/` → `X1`) → sesi `DISPLAY=:1` (Xvnc = KasmVNC server sendiri, websocket 6901 di belakang nginx).
- `svc-pulseaudio` (s6) + `pulseaudio` + `node index.js` (Kclient helper) + `nginx` = proses penyedia jalur audio & streaming. Detail di §5.

## 5. Audio — sink ada + playback nyata

### 5.1 pactl info + sinks

```
docker exec aegisub-spike-a bash -c 'pactl info; echo ---; pactl list short sinks'
```

```
Server String: /defaults/native
Library Protocol Version: 35
Server Protocol Version: 35
Is Local: yes
Client Index: 3
Tile Size: 65472
User Name: abc
Host Name: b142aa27738c
Server Name: pulseaudio
Server Version: 16.1
Default Sample Specification: s16le 2ch 44100Hz
Default Channel Map: front-left,front-right
Default Sink: auto_null
Default Source: virtmic
Cookie: c87f:19b4
---
0	auto_null	module-null-sink.c	s16le 2ch 44100Hz	SUSPENDED
```

- PulseAudio **server 16.1** jalan di dalam container (user `abc`). Sink ada: `auto_null`. Default source `virtmic` → jalur capture KasmVNC. (pulseaudio-utils sudah tersedia di baseimage — tidak perlu install.)

### 5.2 Modul & sources (jalur audio terdokumentasi)

```
docker exec aegisub-spike-a bash -c 'pactl list short modules; echo ---; pactl list short sources'
```

```
9	module-null-sink	sink_name=auto_null sink_properties='device.description="Dummy Output"'
17	module-pipe-source	source_name=virtmic file=/defaults/mic.sock source_properties=device.description=LSIOMic format=s16le rate=44100 channels=1
---
0	auto_null.monitor	module-null-sink.c	s16le 2ch 44100Hz	SUSPENDED
1	virtmic	module-pipe-source.c	s16le 1ch 44100Hz	SUSPENDED
```

- Playback app → sink `auto_null` (+ monitor `auto_null.monitor` yang dibaca KasmVNC utk streaming ke browser), dan mic virtual `virtmic` via socket `/defaults/mic.sock` (utk arah browser→app). `/defaults/` berisi `mic.sock` dan `native` (socket protocol-native, cocok dgn `Server String: /defaults/native`).
- Catatan: tidak ada `/config/.kasmvnc.yaml` (`/config/` hanya berisi `ssl/`) — konfigurasi audio mengikuti default baseimage + flag Xvnc di atas.

### 5.3 Playback nyata (paplay)

Generate wav 8 dtk lalu mainkan detached; sink-input dicek saat bermain:

```
ffmpeg -y -f lavfi -i sine=frequency=440:duration=8 -ar 44100 -ac 2 /tmp/test.wav   # 1411278 bytes
docker exec -d aegisub-spike-a bash -c 'paplay /tmp/test.wav && echo PLAY_OK > /tmp/play_result || echo PLAY_FAIL > /tmp/play_result'
sleep 2; docker exec aegisub-spike-a bash -c 'pactl list short sink-inputs; echo ---; pactl list short sinks'
```

Output saat playback:

```
0	0	8	protocol-native.c	s16le 2ch 44100Hz
---
0	auto_null	module-null-sink.c	s16le 2ch 44100Hz	RUNNING
```

Setelah selesai (±8 dtk):

```
PLAY_OK
PAPLAY_GONE
0	auto_null	module-null-sink.c	s16le 2ch 44100Hz	SUSPENDED
```

- Bukti playback nyata: stream paplay terdaftar sebagai **sink-input 0** (`protocol-native.c`), status sink berubah **SUSPENDED → RUNNING** selama bermain dan kembali SUSPENDED setelah selesai, proses paplay keluar dengan hasil **PLAY_OK** (exit 0). ✅
- Proses penyedia jalur audio: `/usr/bin/pulseaudio` (PID 202, user abc, service s6 `svc-pulseaudio`) — bukan pcmflux/alsa; streaming ke browser lewat Kclient (`node index.js`) sesuai [A1] recon §10-A.

## 6. CPU idle

```
bash scripts/nas.sh "docker stats --no-stream --format '{{.CPUPerc}} {{.MemUsage}}' aegisub-spike-a"
```

Output (idle, setelah install + xterm jalan):

```
0.00% 79.59MiB / 15.57GiB
```

- **CPU idle: 0.00**, RAM idle: 79.59MiB (total RAM host 15.57GiB).

## 7. CPU/video-load (di dalam sesi)

Tool yang dipakai: **ffmpeg/ffplay testsrc2** (satu-satunya yang di-install; glmark2 tidak tersedia di repo Debian bookworm tanpa repo tambahan, mpv tidak di-install — ffmpeg sudah cukup dan terverifikasi jalan). Tiga regimen:

### 7.1 Jendela video bergerak di sesi (ffplay testsrc2 live)

```
docker exec -d aegisub-spike-a bash -c 'DISPLAY=:1 ffplay -loglevel warning -f lavfi -i testsrc2=size=1280x720:rate=30 -t 60 -window_title spike-load > /tmp/ffplay.log 2>&1; echo EXIT=$? > /tmp/ffplay_result'
```

- ffplay jalan (PID 965, ps: 161→150→139 CPU), `/tmp/ffplay.log` kosong → jendela video 1280x720@30 terbuka di `DISPLAY=:1` dan ter-stream KasmVNC.
- **Catatan kejujuran:** `-t 60` mengikat input lavfi tapi tanpa `-autoexit` ffplay tidak menutup diri → dihentikan manual (`pkill -f ffplay`). Sampel docker stats di bawah diambil selama jendela benar-benar bergerak, jadi tetap valid.

docker stats selama jendela video bergerak (3 sampel):

```
S1=04:57:18  176.36% 154.5MiB / 15.57GiB
S2=04:57:26  191.62% 154.7MiB / 15.57GiB
S3=04:57:33  176.53% 154.9MiB / 15.57GiB
```

### 7.2 Encode (render) testsrc2 → libx264

```
ffmpeg -y -f lavfi -i testsrc2=size=1280x720:rate=30 -f lavfi -i sine=frequency=440 -t 45 -c:v libx264 -preset veryfast -pix_fmt yuv420p -c:a aac /tmp/load.mp4   → GEN_OK, video:15423594 bytes, kb/s:2663.94
ffmpeg -y -f lavfi -i testsrc2=size=1280x720:rate=30 -f lavfi -i sine=frequency=440 -t 60 -c:v libx264 -preset medium  -pix_fmt yuv420p -c:a aac /tmp/load2.mp4  → GEN2_OK, video:22119kB, kb/s:3019.90
```

docker stats saat encode kedua (preset medium — selesai ~12 dtk untuk video 60 dtk, CPU NAS cepat; sampel S1 tertangkap tengah render):

```
S1=04:59:16  358.39% 338.7MiB / 15.57GiB
S2=04:59:24  0.00%   82.43MiB / 15.57GiB   (encode sudah selesai)
S3=04:59:31  0.00%   82.43MiB / 15.57GiB
```

- Puncak encode: **358.39** CPU (≈3.6 core) — beban render tertinggi terukur.

### 7.3 Playback file hasil di sesi (jalur penuh: decode video + audio pulse + stream KasmVNC)

```
docker exec -d aegisub-spike-a bash -c 'DISPLAY=:1 ffplay -autoexit -loglevel warning /tmp/load.mp4 > /tmp/ffplay2.log 2>&1; echo EXIT=$? > /tmp/ffplay2_result'
```

docker stats saat playback realtime (file 45 dtk, video+audio):

```
S1=04:59:52  46.51% 166.6MiB / 15.57GiB
S2=05:00:03  48.73% 166.5MiB / 15.57GiB
S3=05:00:13  98.23% 166.8MiB / 15.57GiB
```

Setelah file selesai:

```
EXIT=0
FFPLAY_DONE   (proses ffplay tidak ada; ffplay2.log kosong)
```

Idle pasca-beban:

```
0.00% 85.62MiB / 15.57GiB
```

- **CPU saat beban video di sesi (docker stats): 176.36–191.62** (jendela live testsrc2), puncak encode 358.39, playback realtime 46.51–98.23 — semuanya pulih ke 0.00 saat idle. ✅
- Batasan: pengukuran dilakukan **tanpa klien browser yang terhubung** (hanya curl) → overhead encoder streaming KasmVNC saat client aktif belum ikut terukur (diuji dengan browser manusia di Fase 5).

## 8. RAM idle + ukuran image

```
docker stats --no-stream --format '{{.CPUPerc}} {{.MemUsage}}' aegisub-spike-a   →  0.00% 85.62MiB / 15.57GiB  (idle akhir; idle awal 79.59MiB)
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep baseimage-kasmvnc
docker ps -s --filter name=aegisub-spike-a --format '{{.Names}} {{.Size}}'
```

```
ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm 2.33GB
aegisub-spike-a 81.6MB (virtual 2.41GB)
```

- **RAM idle: 79.59–85.62 MiB** · **Image: 2.33 GB** (≈2330 MB) · layer tulis container (apt install xterm+ffmpeg): 81.6 MB (virtual 2.41 GB).

## 9. Kriteria yang tak terukur tanpa browser manusia (doc-based, dibuktikan di Fase 5)

Kutipan `docs/recon/phase0-recon.md` §10-A (KasmVNC):

| Kriteria | Temuan dokumen (recon §10-A) | Status di spike ini |
|---|---|---|
| Clipboard | ✅ dua arah default-on (`server_to_client/client_to_server enabled`) [A2]; Firefox default-off (overlay menu Paste) [A3] | doc-based — butuh browser manusia |
| Latensi | Angka ms **tidak didokumentasikan (UNVERIFIED)**; kualitatif: rect JPEG/WebP + "Full screen video detection … configurable video mode" [A2]; opsional H.264/H.265/AV1 HW (VAAPI/NVENC) sejak 1.5.0 [A3] | doc-based — angka ms dilarang dikarang; diukur Fase 5 |
| Auto-resize | ✅ `desktop: resolution: … allow_resize: true` [A2] | doc-based |
| HiDPI | ✅ "native resolution on high DPI monitors" (1.1.0) [A3] | doc-based |
| Upload/download | ✅ via Kclient (NodeJS Iframe wrapper) [A1] | doc-based; proses `node index.js` terverifikasi jalan (§4) |
| Auth | ✅ NGINX basic auth [A1] | **terverifikasi terukur** — 401→200 di §3 |
| Audio | ✅ PulseAudio capture desktop → browser via Kclient helper [A1] | **terverifikasi terukur** — sink + playback nyata di §5 |

Sumber: [A1] github.com/linuxserver/docker-baseimage-kasmvnc · [A2] github.com/kasmtech/KasmVNC · [A3] github.com/kasmtech/KasmVNC/releases · [A4] docs.kasmvnc.com

## 10. Catatan anomali / keterbatasan

1. `WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied` di setiap perintah docker (dari NAS, bukan container) — sudah dicatat di prep §1; tidak mengganggu pull/run/exec/stats.
2. ffplay pertama (7.1) tidak auto-exit karena tanpa `-autoexit` (`-t` mengikat input lavfi) → di-kill manual; regimen 7.2/7.3 memakai beban bounded (`-t` di encode, `-autoexit` di playback) dengan exit code terverifikasi.
3. Beban diukur tanpa klien browser terhubung → angka CPU = render/playback app di dalam sesi, bukan overhead streaming end-to-end (encoder KasmVNC aktif hanya saat ada client); latensi/clipboard/resize/HiDPI → Fase 5.
4. Jam container (UTC, 21:54–22:00) vs jam NAS lokal (WIB, 04:54–05:00) berbeda zona — bukan anomali.
5. Container dibiarkan berjalan (`Up`) untuk dipakai fase/opsi lanjutan; semua container spike berawalan `aegisub-spike-*`.
