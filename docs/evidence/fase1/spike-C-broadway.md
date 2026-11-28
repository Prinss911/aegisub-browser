# Fase 1 — Spike Opsi C: GTK Broadway (aegisub-spike-c)

> Tanggal: 2026-11-28 · Mesin lokal: Windows 10 x64 (Git Bash) · Target: NAS `astrodrive` (ZimaOS v1.8.0, Docker 27.5.1)
> Semua perintah remote via `bash scripts/nas.sh "<perintah>"` dari root repo (kredensial di `.nas.env` gitignored — tidak pernah diecho).
> Input: `docs/recon/phase0-recon.md` §8 (lingkungan NAS) + §10.C (temuan dokumen Broadway), `docs/evidence/fase1/00-prep.md` (mapping port final + tag image).
> Status akhir: **partial** — container hidup, HTTP + sesi Broadway berfungsi, tetapi **audio absen** (kriteria wajib) dan **tanpa auth**.
> Catatan satuan: angka persen CPU ditulis **tanpa tanda persen**; `docker stats` CPUPerc dinormalisasi ke 1 core (bisa lebih dari 100 pada multi-core). Output mentah perintah dikutip apa adanya.

---

## 1. Start container (mapping dari 00-prep: host 18085 → container 8085)

Perintah:

```
bash scripts/nas.sh "docker ps -a --format '{{.Names}} {{.Status}} {{.Ports}}' | grep aegisub-spike || echo NONE"
```

Output (sebelum start; spike A dan B berjalan paralel, C belum ada):

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
aegisub-spike-a Up 10 minutes 0.0.0.0:13000->3000/tcp, [::]:13000->3000/tcp, 0.0.0.0:13001->3001/tcp, [::]:13001->3001/tcp
aegisub-spike-b Up 11 minutes (healthy) 0.0.0.0:18080->8080/tcp, [::]:18080->8080/tcp
```

Perintah:

```
bash scripts/nas.sh "docker run -d --name aegisub-spike-c -p 18085:8085 debian:trixie sleep infinity"
```

Output:

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
8c078d7aa38c1dedcf7f05964732bfff0c83a51b88667021697eb09deb196724
```

- **containerStarted = true** (id `8c078d7a…`, image `debian:trixie` dari 00-prep §3).

## 2. Install paket di dalam container

Perintah:

```
bash scripts/nas.sh "docker exec aegisub-spike-c bash -c 'export DEBIAN_FRONTEND=noninteractive; apt-get update -qq && apt-get install -y --no-install-recommends libgtk-3-bin gtk-3-examples ffmpeg pulseaudio-utils alsa-utils iproute2 procps 2>&1 | tail -n 8 && echo INSTALL_DONE'"
```

Output:

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
Setting up libavfilter10:amd64 (7:7.1.5-0+deb13u1) ...
Setting up libgtk-3-common (3.24.49-3) ...
Setting up libavdevice61:amd64 (7:7.1.5-0+deb13u1) ...
Setting up libgtk-3-0t64:amd64 (3.24.49-3) ...
Setting up ffmpeg (7:7.1.5-0+deb13u1) ...
Setting up libgtk-3-bin (3.24.49-3) ...
Setting up gtk-3-examples (3.24.49-3) ...
Processing triggers for libc-bin (2.41-12+deb13u5) ...
INSTALL_DONE
```

- GTK 3.24.49-3, ffmpeg 7.1.5, Debian 13 (trixie). `pulseaudio-utils`, `alsa-utils`, `iproute2`, `procps` ditambah untuk protokol audio/proses.

## 3. broadwayd :5 — verifikasi formula port

Dua sumber bertentangan: docs.gtk.org/gtk3/broadway.html → port = **8080 + display** (display :5 → 8085); manpage Debian broadwayd → port = **8080 + (DISPLAY − 1)** (display :5 → 8084). Verifikasi runtime:

Perintah:

```
bash scripts/nas.sh "docker exec -d aegisub-spike-c broadwayd :5 && sleep 2 && docker exec aegisub-spike-c ss -tlnp"
```

Output:

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
LISTEN 0      0                  *:8085            *:*    users:(("broadwayd",pid=3187,fd=3))
```

- **Kesimpulan: formula docs.gtk.org (8080 + display) yang benar** untuk `libgtk-3-bin 3.24.49-3` (Debian trixie): `broadwayd :5` mendengarkan di **8085**. Manpage Debian (8080 + display − 1 → 8084) **tidak cocok** dengan build ini.
- Mapping 00-prep (host 18085 → container 8085) langsung cocok; tidak perlu geser port maupun re-create container.

## 4. App GTK di dalam sesi Broadway

Perintah:

```
bash scripts/nas.sh "docker exec -d aegisub-spike-c env GDK_BACKEND=broadway BROADWAY_DISPLAY=:5 gtk3-widget-factory && sleep 3 && docker exec aegisub-spike-c ps aux | grep -v grep | grep -E 'broadwayd|gtk3'"
```

Output:

```
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
root        3187  9.0  0.1 110532 21276 ?        Ssl  22:07   0:00 broadwayd :5
root        3201 17.7  0.2 497332 41976 ?        Ssl  22:08   0:00 gtk3-widget-factory
```

- Kedua proses hidup. App GTK jalan penuh di sesi Broadway tanpa X11/Xvfb (ini nilai unik opsi C: tidak butuh display server X).

## 5. Kesiapan HTTP dari mesin lokal (curl → http://192.168.7.10:18085)

Perintah (loop lokal, maks 3 menit, `curl -s -o /dev/null -m 5 -w "%{http_code}"` per percobaan, jeda 5 detik):

```
for i in $(seq 1 36); do code=$(curl -s -o /dev/null -m 5 -w "%{http_code}" "http://192.168.7.10:18085/"); echo "percobaan=$i http_code=$code"; if [ "$code" = "200" ]; then echo READY; break; fi; sleep 5; done
```

Output:

```
percobaan=1 http_code=200
READY
```

- **httpOk = true** — merespons 200 pada percobaan pertama (< 5 detik sejak broadwayd siap).

## 6. HTTP & auth (protokol 2)

Perintah:

```
curl -s -o /dev/null -m 10 -w "http_code=%{http_code}\n" "http://192.168.7.10:18085/"            # tanpa kredensial
curl -s -o /dev/null -m 10 -w "http_code=%{http_code}\n" -u "test:test" "http://192.168.7.10:18085/"  # kredensial PALSU
curl -sI -m 10 "http://192.168.7.10:18085/" | head -n 12                                          # header (HEAD)
curl -s -m 10 "http://192.168.7.10:18085/" | head -c 400                                          # awal konten
```

Output:

```
--- tanpa kredensial ---
http_code=200
--- dengan kredensial palsu (test:test) ---
http_code=200
--- header respons ---
HTTP/1.0 501 Only GET implemented

--- coba akses konten awal ---
<!DOCTYPE html>
<html>
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<title>broadway 2.0</title>
<style type="text/css">
body { overflow: hidden; }
</style>
<script type="text/javascript" src="broadway.js"></script>
</head>

<body onload="connect()" onclick="if
```

Temuan:
- 200 tanpa kredensial dan 200 dengan kredensial palsu → **tidak ada gerbang auth sama sekali** (tidak ada challenge 401; kredensial apa pun diteruskan). Konsisten dengan recon §10.C [C2] ("tidak ada; bind default `http://127.0.0.1:PORT`") — di spike ini broadwayd bind `*:8085` di dalam container sehingga terekspos publik via port host tanpa proteksi.
- **authOk = false.** Isu keamanan dicatat: sesi Aegisub (input subtitle, akses file) akan terbuka untuk siapa pun yang bisa menjangkau port; auth harus ditambah sendiri (recon D-008: container harus auth sendiri).
- HTTP server bawaan Broadway: **HTTP/1.0, hanya GET** (HEAD → `501 Only GET implemented`). Halaman "broadway 2.0" menyerve `broadway.js` (client WebSocket).

## 7. Audio (protokol 3) — bukti absennya jalur audio

### 7.1 pactl (PulseAudio) + proses penyedia audio + /dev/snd

Perintah:

```
bash scripts/nas.sh "docker exec aegisub-spike-c pactl info; echo EXIT_PACTL_INFO=$?"
bash scripts/nas.sh "docker exec aegisub-spike-c pactl list short sinks; echo EXIT_PACTL_SINKS=$?"
bash scripts/nas.sh "docker exec aegisub-spike-c ps aux | grep -E 'pulse|pipewire|alsa|jack' | grep -v grep || echo TIDAK_ADA_PROSES_AUDIO"
bash scripts/nas.sh "docker exec aegisub-spike-c ls -la /dev/snd 2>&1 || echo DEV_SND_ABSEN"
```

Output:

```
=== pactl info ===
Connection failure: Connection refused
pa_context_connect() failed: Connection refused
EXIT_PACTL_INFO=1
=== pactl list short sinks ===
Connection failure: Connection refused
pa_context_connect() failed: Connection refused
EXIT_PACTL_SINKS=1
=== proses penyedia audio ===
TIDAK_ADA_PROSES_AUDIO
=== /dev/snd ===
ls: cannot access '/dev/snd': No such file or directory
DEV_SND_ABSEN
```

### 7.2 Playback nyata (3 alat dicoba)

Perintah: `speaker-test -t sine -f 440 -c 2 -l 1` (alsa-utils), `paplay /usr/share/sounds/alsa/Front_Center.wav` (pulseaudio-utils), `ffplay -autoexit -f lavfi -i sine=frequency=440:duration=1` (ffmpeg).

Output (inti; di ffplay baris error difilter dari banner):

```
=== speaker-test ALSA ===
ALSA lib confmisc.c:855:(parse_card) cannot find card '0'
...
speaker-test 1.2.14
Playback device is default
Stream parameters are 48000Hz, S16_LE, 2 channels
Sine wave rate is 440.0000Hz
Playback open error: -2,No such file or directory
=== paplay ===
Connection failure: Connection refused
pa_context_connect() failed: Connection refused
=== ffplay ===
error: XDG_RUNTIME_DIR is invalid or not set in the environment.
Failed to initialize a hardware accelerated renderer: Couldn't find matching render driver
ALSA lib confmisc.c:855:(parse_card) cannot find card '0'
...
SDL_OpenAudio (1 channels, 44100 Hz): ALSA: Couldn't open audio device: No such file or directory
```

Kesimpulan audio:
- **audioStatus = absent**, dibuktikan perintah (bukan asumsi):
  1. Tidak ada server PulseAudio (`pa_context_connect() failed: Connection refused` pada `pactl info` maupun `pactl list short sinks`).
  2. Tidak ada proses penyedia audio apa pun (`pulse|pipewire|alsa|jack` → kosong).
  3. Node device ALSA tidak ada (`/dev/snd: No such file or directory`).
  4. Ketiga playback nyata gagal: speaker-test (`Playback open error: -2`), paplay (refused), ffplay (`SDL_OpenAudio ... Couldn't open audio device`).
- Ini cocok dengan recon §10.C [C1]: Broadway "using HTML5 and web sockets" **tidak punya kanal audio yang didokumentasikan** — dan runtime-nya memang tidak menyediakan apa pun yang bisa jadi sumber audio. Audio = kriteria wajib (recon §10 implikasi) → **opsi C jatuh di kriteria ini**.

## 8. CPU idle (protokol 4)

Perintah: `docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' aegisub-spike-c`

Sesi lengkap (broadwayd + gtk3-widget-factory, tanpa klien browser) — 6 sampel:

```
aegisub-spike-c 37.35% 77.52MiB / 15.57GiB
aegisub-spike-c 40.05% 77.26MiB / 15.57GiB
aegisub-spike-c 44.09% 77.74MiB / 15.57GiB
aegisub-spike-c 38.73% 78MiB / 15.57GiB
aegisub-spike-c 41.34% 84.91MiB / 15.57GiB   (setelah app di-restart)
aegisub-spike-c 42.60% 84.92MiB / 15.57GiB
```

- **cpuIdlePercent ≈ 41** (median 6 sampel; semua 37-44). Satu core, tanpa klien browser.

Sumber beban idle — per proses di dalam container:

```
docker exec aegisub-spike-c bash -c 'top -b -n1 -o %CPU | head -n 14'
```

```
    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   3187 root      20   0  110532  21280  11568 S  50.0   0.1   0:27.15 broadwa+
   3201 root      20   0  497332  41980  27636 S  10.0   0.3   0:09.02 gtk3-wi+
```

Uji pemisahan — broadwayd saja (app GTK di-pkill), 2 sampel:

```
bash scripts/nas.sh "docker exec aegisub-spike-c pkill -f gtk3-widget-factory; sleep 3; docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' aegisub-spike-c; sleep 5; docker stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemUsage}}' aegisub-spike-c"
```

```
aegisub-spike-c 0.00% 58.32MiB / 15.57GiB
aegisub-spike-c 0.00% 58.3MiB / 15.57GiB
```

- **Temuan penting:** broadwayd sendiri idle 0.00; beban ~41 idle datang dari **app GTK yang terus redraw** (gtk3-widget-factory punya widget animasi) + broadwayd yang komposit terus — walau tidak ada satu pun klien browser terhubung. Untuk Aegisub nanti, app GUI-nya memang selalu hidup, jadi ~41 satu core adalah idle yang realistis — jauh lebih mahal dibanding server VNC/RDP yang hanya mengirim rect saat berubah.

## 9. CPU saat beban video/render (protokol 5)

Alat dipilih: **ffmpeg `-f lavfi -i testsrc2` + encode libx264** (paling ringan yang pasti jalan; mpv dan glmark2 tidak layak di sesi Broadway — bukti: ffplay/SDL di §7.2 gagal karena butuh X11/SDL; Broadway tidak menyediakan backend GL, dan ffmpeg sendiri terbukti berjalan).

Catatan proses: percobaan pertama **tanpa `-re`** selesai < 10 detik (ffmpeg encode lebih cepat dari realtime, log: `kb/s:2662.30`) sehingga sampel stats keburu melewatinya; diulang dengan `-re` (pacing realtime) 90 detik agar beban sustained — kegagalan/disimpalan ini didokumentasikan, bukan disembunyikan.

Perintah:

```
bash scripts/nas.sh "docker exec -d aegisub-spike-c bash -c 'ffmpeg -re -f lavfi -i testsrc2=size=1280x720:rate=30 -c:v libx264 -preset veryfast -t 90 -f null /dev/null >/tmp/ffload2.log 2>&1'; sleep 12; docker exec aegisub-spike-c bash -c 'ps aux | grep -v grep | grep ffmpeg | head -n 2'; docker stats ... (3 sampel, jeda 6 detik)"
```

Output proses saat beban (dipangkas):

```
root        3418  0.1  0.0   4064  3204 ?        Ss   22:12   0:00 bash -c ffmpeg -re -f lavfi ...
root        3424 81.4  1.1 1046652 190828 ?        Sl   22:12   0:09 ffmpeg -re -f lavfi -i testsrc2=size=1280x720:rate=30 ...
frame=   10 fps=0.0 ... time=00:00:00.26 ... speed=0.533x
...
frame=  341 fps= 30 q=29.0 ... time=00:00:11.30 ... speed=0.982x
```

docker stats saat beban (3 sampel, jeda 6 detik):

```
aegisub-spike-c 108.53% 231.5MiB / 15.57GiB
aegisub-spike-c 114.75% 231.6MiB / 15.57GiB
aegisub-spike-c 108.20% 231.6MiB / 15.57GiB
```

- **cpuLoadPercent ≈ 109** (median 3 sampel; > 100 karena normalisasi 1 core — ffmpeg memakai multi-thread). RAM naik ke ~231.6 MiB saat beban.
- Encode berjalan stabil ~30 fps realtime (`speed≈0.99x`) selama jendela pengukuran.

## 10. RAM idle + ukuran image (protokol 6)

- **ramIdleMB ≈ 85** (median sampel idle sesi lengkap: 77.26–84.92 MiB; 84.91/84.92 pada sampel terakhir). Referensi: broadwayd saja = 58.3 MiB; saat beban video = 231.6 MiB.
- Ukuran image (re-verifikasi, konsisten dengan 00-prep §3):

```
bash scripts/nas.sh "docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep -E 'debian:'"
```

```
debian:trixie 120MB
```

- **imageMB = 120** (image dasar; bukan total image aplikasi final — ini justru nilai jual opsi C: basis terkecil dari ketiga spike).

Status container akhir:

```
bash scripts/nas.sh "docker ps --format '{{.Names}} {{.Status}} {{.Ports}}' | grep aegisub-spike-c && docker inspect aegisub-spike-c --format '{{.State.Status}} pid={{.State.Pid}}'"
```

```
aegisub-spike-c Up 7 minutes 0.0.0.0:18085->8085/tcp, [::]:18085->8085/tcp
running pid=689837
```

- Container dibiarkan berjalan untuk inspeksi browser manusia di Fase 5.

## 11. Kriteria tak terukur tanpa browser manusia — doc-based (protokol 7)

Dikutip dari `docs/recon/phase0-recon.md` §10.C (tabel "C) GTK Broadway") — **tidak ada angka yang dikarang**; semua klaim ini dibuktikan di Fase 5 dengan browser manusia:

| Kriteria | Temuan §10.C (sumber) |
|---|---|
| Audio→browser | ❌ "tidak ada kanal audio yang didokumentasikan (docs hanya 'displaying GTK applications in a web browser, using HTML5 and web sockets')" [C1: https://docs.gtk.org/gtk3/broadway.html] |
| Clipboard / auto-resize / HiDPI / files | UNVERIFIED — "tidak didokumentasikan" [C1] |
| Latensi ms | Tidak ada angka yang didokumentasikan (UNVERIFIED) — hanya klaim kualitatif transport WebSocket [C1] |
| Auth | ❌ "tidak ada; bind default `http://127.0.0.1:PORT`" [C2: https://manpages.debian.org/broadwayd] — runtime spike mengonfirmasi (§6 di atas) |
| Image siap pakai | ❌ "Tidak ada; rakit sendiri + `libgtk-3-bin`" [C2] — sesuai, spike ini merakit sendiri dari `debian:trixie` |

## 12. Kesimpulan spike C

| Metrik | Nilai | Metode |
|---|---|---|
| containerStarted | true | `docker run -d` id `8c078d7a…`, status `running` |
| httpOk | true | curl → 200 percobaan pertama |
| authOk | false | 200 dengan kredensial palsu; tidak ada challenge 401 |
| audioStatus | absent | §7 (pactl/ps//dev/snd/3 playback) |
| cpuIdlePercent | 41 (satu core) | `docker stats --no-stream`, median 6 sampel |
| cpuLoadPercent | 109 (satu core) | `docker stats` saat ffmpeg testsrc2 720p30 realtime |
| ramIdleMB | 85 | `docker stats` idle sesi lengkap |
| imageMB | 120 | `docker images` debian:trixie |

Isu:
1. **Audio absen total** (kriteria wajib, recon §10) → opsi C jatuh di gate Fase 1 kecuali ada jalur audio out-of-band yang dibangun terpisah — bukan Broadway itu sendiri.
2. **Tanpa auth** — sesi terbuka untuk siapa pun yang menjangkau port host; wajib solusi auth sendiri bila opsi ini dilanjutkan (D-008).
3. **Idle CPU tinggi saat app GTK hidup** (~41 satu core tanpa klien browser) — pola redraw/komposit Broadway jauh lebih boros daripada model dirty-rect VNC; pertanyaan terbuka apakah Aegisub (redraw sparser) menghasilkan angka serendah itu — diuji di Fase 2.
4. HTTP server Broadway HTTP/1.0 GET-only (501 untuk HEAD) — tidak masalah untuk client-nya sendiri, tapi membatasi pemasangan proxy/monitor standar di depannya.
5. Formula port terverifikasi: **8080 + display** (docs.gtk.org benar; manpage Debian salah utk build ini) — mapping 18085→8085 dari 00-prep tepat.
