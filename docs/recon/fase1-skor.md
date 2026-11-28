# Fase 1 — Skor & Keputusan Arsitektur: Streaming GUI→Browser

> Tanggal: 2026-11-28 · Metode: skill `brainstorming` (constraints → options → kill pass → scoring table → decision).
> Input: hasil spike 3 opsi (ask Fase 1) · verdict verifikator independen (18 klaim dicek, semua `confirmed`, tidak ada `refuted` — verifikasi via `docker ps -a`, `curl` 401→200, `docker exec` pactl/ps, `docker stats --no-stream`, `docker images`) · `docs/recon/phase0-recon.md` §10 · `docs/evidence/fase1/spike-A-kasmvnc.md` · `docs/evidence/fase1/spike-B-selkies.md` · `docs/evidence/fase1/spike-C-broadway.md` · `docs/evidence/fase1/00-prep.md` · `docs/DECISIONS.md` (D-003 audio WAJIB, D-008 self-auth + satu port).
> Disiplin skor: tidak ada klaim yang di-`refuted` dipakai; semua item `unverified` (angka ms latensi, suara di telinga browser, overhead klien browser aktif, perilaku clipboard/resize/HiDPI di browser) dibatasi maksimal skor 4 dan selalu ditandai — nilai 5 hanya untuk yang terukur langsung.

---

## 1. Constraints — kriteria & bobot

**Framing:** kita perlu jalur streaming GUI Aegisub (X11) → browser di container Docker pada NAS ZimaOS dengan **audio terdengar di browser** (WAJIB — D-003) dan **self-auth satu port** (WAJIB misi — D-008).

| # | Kriteria | Bobot | Jenis | Definisi keberhasilan |
|---|---|---|---|---|
| K1 | Audio ke browser | **2** | **WAJIB** | suara app di dalam sesi (audio playback Aegisub) terdengar di browser |
| K2 | Latensi input | 1 | penting | mengetik/kursor terasa responsif di browser |
| K3 | Clipboard dua arah | 1 | penting | copy-paste teks lokal ↔ sesi |
| K4 | Auto-resize | 1 | penting | resolusi sesi mengikuti ukuran jendela browser |
| K5 | HiDPI | 1 | nice-to-have | tampilan tajam di monitor client high-DPI |
| K6 | Upload/download file | 1 | penting | file subtitle/video masuk-keluar container dari browser |
| K7 | CPU saat video | 1 | penting | beban CPU wajar saat video preview/playback bergerak di sesi |
| K8 | Kemudahan maintenance | 1 | penting | image siap pakai + auth bawaan + sedikit perekat (D-008) |

Catatan: auth tidak menjadi kolom skor terpisah (mengikuti daftar kriteria ask), tetapi tetap diuji sebagai hard constraint D-008: A terukur 401→200 di dua port (spike-A §3), B terukur 401→200 HTTPS (spike-B §3), C nihil (spike-C §6) — masuk ke kill pass dan skor K8.

**Rubrik skor (konsisten untuk semua sel):**

- **5** = kriteria terpenuhi penuh; komponen kunci terukur langsung di spike (runtime).
- **4** = klaim konkret terdokumentasi (§10) **dan** bukti runtime partial di spike; ujung kriteria (browser manusia) belum diuji.
- **3** = dukungan doc-based kualitatif saja (§10); angka/perilaku `unverified`.
- **2** = bukti lemah/tak langsung, atau isu terukur yang menghambat.
- **1** = terukur absen, atau tidak ada dokumentasi sama sekali (`unverified`).

---

## 2. Options considered

| Opsi | Mechanism (ringkas) | Image & ukuran | Angka terukur di spike | Risiko utama |
|---|---|---|---|---|
| **A — KasmVNC** | Xvnc KasmVNC `:1` + Openbox; NGINX basic auth; Kclient `node index.js` (UI+audio+file); PulseAudio 16.1 (s6), capture `auto_null.monitor` + mic `virtmic` | `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm` — 2.33 GB | idle 0.00% / 85.6 MiB; load 176.36–191.62 (jendela testsrc2 bergerak), 358.39 (encode x264), 46.51–98.23 (playback realtime); auth 401→200 (http+https); playback nyata PLAY_OK (spike-A §3, §5, §6, §7) | overhead encoder saat klien browser aktif belum terukur (`unverified`, spike-A §10.3); beberapa app butuh `seccomp=unconfined` [A1] |
| **B — Selkies** | Xvfb `:20` + LXQt; server Python Selkies mode websockets (encoder h264 60 fps) + capture **pcmflux** di proses server; PipeWire 1.6.2 (s6) | `ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04` — 5.35 GB | idle 0.49–0.74% / 323–344 MiB; load 305.62–339.97 (regimen gabungan ffplay 720p + encode x264 1080p); HTTPS-only + auth 401→200; playback nyata sink-input 54 RUNNING (spike-B §2, §3, §4, §5, §6) | HTTPS-only + cert snakeoil; pre-release 2.0.0rc0; `docker exec` wajib `-u 0`; rtkit absen → RT scheduling PipeWire disabled (spike-B §9) |
| **C — Broadway** | `broadwayd :5` (port 8080+display **terverifikasi** = 8085) + app GTK langsung, tanpa X11 sama sekali | `debian:trixie` + `libgtk-3-bin` (basis 120 MB) | idle 41% (app GTK redraw + komposit broadwayd, tanpa klien) / ~85 MiB; load ~109 (ffmpeg realtime); HTTP 200; **auth nihil**; **audio nihil** (spike-C §3, §6, §7, §8, §9) | audio & auth nihil; server HTTP/1.0 GET-only (HEAD→501); idle boros |

---

## 3. Kill pass

| Opsi | Keputusan | Alasan |
|---|---|---|
| **C — Broadway** | **GUGUR** | Melanggar kriteria WAJIB K1 (audio ke browser) — terukur absen total |
| A — KasmVNC | lolos | audio present terukur di container + jalur ke browser ada (Kclient); telinga browser diuji Fase 5 |
| B — Selkies | lolos (dengan catatan deploy) | audio present terukur (PipeWire + pcmflux); telinga browser diuji Fase 5; HTTPS-only → catatan Fase 2 |

**Bukti kill C (semua terukur, bukan asumsi) — `docs/evidence/fase1/spike-C-broadway.md` §7:**

1. `docker exec aegisub-spike-c pactl info` dan `pactl list short sinks` → `pa_context_connect() failed: Connection refused` (exit 1) — tidak ada server audio.
2. `ps aux | grep -E 'pulse|pipewire|alsa|jack'` → `TIDAK_ADA_PROSES_AUDIO`.
3. `ls /dev/snd` → `No such file or directory`.
4. Tiga playback nyata semuanya gagal: `speaker-test` → `Playback open error: -2,No such file or directory`; `paplay` → `pa_context_connect() failed: Connection refused`; `ffplay` sine → `SDL_OpenAudio: ALSA: Couldn't open audio device`.

Ditambah doc-based `phase0-recon.md` §10-C [C1]: Broadway tidak punya kanal audio yang didokumentasikan sama sekali ("displaying GTK applications in a web browser, using HTML5 and web sockets" — tanpa audio). **Tidak ada jalur perbaikan dalam cakupan opsi C**: kanal audio ke browser harus dibangun di luar Broadway — berarti bukan lagi opsi C. Kill bersifat final kecuali arsitektur out-of-band baru diusulkan.

Alasan sekunder yang menguatkan (bukan pembunuh utama): auth nihil terukur — 200 tanpa kredensial **dan** 200 dengan kredensial palsu `test:test`, tanpa challenge 401 (spike-C §6) → langsung melanggar D-008; server HTTP/1.0 GET-only (`501 Only GET implemented` untuk HEAD) menyulitkan pemasangan proxy/monitor standar.

---

## 4. Scoring table

Skala 1–5 sesuai rubrik §1; bobot K1 = 2, lainnya = 1. Setiap sel: skor — satu kalimat justifikasi + sumber bukti (terukur → file bukti; doc-based → §10; tak terbukti → `unverified`).

| Kriteria (bobot) | A — KasmVNC | B — Selkies | C — Broadway (gugur) |
|---|---|---|---|
| **K1 Audio ke browser (×2)** | **4** — PulseAudio 16.1 + sink `auto_null` + playback nyata terukur (sink-input 0, sink RUNNING, `PLAY_OK`) dengan jalur capture terdokumentasi (`auto_null.monitor`/`virtmic`) dan Kclient `node index.js` jalan [A1], tetapi suara di telinga browser belum diuji. (spike-A §4–§5; §10-A; Fase 5) | **4** — PipeWire 1.6.2 + playback nyata terukur (sink-input 54, sink RUNNING) dengan capture pcmflux 2.1.0rc0 terverifikasi ter-load di proses server Selkies + log "Audio capture + mic playback available", tetapi suara di telinga browser belum diuji. (spike-B §4; §10-B; Fase 5) | **1** — terukur absen total: pactl `Connection refused`, tanpa proses audio, `/dev/snd` tidak ada, 3 playback nyata gagal, dan tidak ada kanal audio terdokumentasi [C1]. (spike-C §7; §10-C) |
| **K2 Latensi input (×1)** | **3** — mekanisme adaptif rect JPEG/WebP + video detection dan opsi HW H.264/H.265/AV1 [A2][A3] menjanjikan, tetapi tidak ada angka ms terdokumentasi (`unverified`) dan belum diukur. (spike-A §9; §10-A) | **4** — encoder streaming h264 framerate 60 terlihat di log runtime + klaim "at least 60 frames per second on Full HD" [B1]; bukti runtime partial, angka ms tetap `unverified`. (spike-B §2; §10-B) | **2** — tidak ada klaim latensi sama sekali (§10-C `unverified`) dan server HTTP/1.0 GET-only terukur mempersempit opsi transport. (spike-C §6; §10-C) |
| **K3 Clipboard dua arah (×1)** | **4** — doc-based dua arah default-on [A2] (catatan: browser Firefox default-off [A3]), konsisten dengan Kclient jalan; belum diuji di browser. (spike-A §4, §9; §10-A) | **4** — doc-based dua arah teks+gambar [B2] pada satu port yang terbukti melayani web UI+streaming runtime; belum diuji di browser. (spike-B §3, §8; §10-B) | **1** — "tidak didokumentasikan" di §10-C → `unverified`, tidak ada dasar nilai. (spike-C §11; §10-C) |
| **K4 Auto-resize (×1)** | **4** — parameter konkret `desktop: resolution: … allow_resize: true` terdokumentasi [A2]; perilaku resize belum diuji di browser. (spike-A §9; §10-A) | **4** — klaim desain konkret display per browser page "each at its own resolution and density" [B2]; belum diuji di browser. (spike-B §8; §10-B) | **1** — "tidak didokumentasikan" di §10-C → `unverified`. (spike-C §11; §10-C) |
| **K5 HiDPI (×1)** | **3** — klaim rilis kualitatif "native resolution on high DPI monitors" sejak 1.1.0 [A3] tanpa detail perilaku; `unverified` sampai Fase 5. (spike-A §9; §10-A) | **3** — ter-cover klaim kualitatif per-page "resolution and density" [B2] yang sama dengan K4; `unverified` sampai Fase 5. (spike-B §8; §10-B) | **1** — "tidak didokumentasikan" di §10-C → `unverified`. (spike-C §11; §10-C) |
| **K6 Upload/download file (×1)** | **4** — jalur via Kclient NodeJS wrapper terdokumentasi [A1] dan proses `node index.js` terverifikasi jalan di runtime; transfer file aktual belum diuji. (spike-A §4, §9; §10-A) | **3** — doc-based dua arah "paced terhadap video stream" [B2]; komponen file tidak punya bukti runtime khusus di spike (`unverified`). (spike-B §8; §10-B) | **1** — "tidak didokumentasikan" di §10-C → `unverified`. (spike-C §11; §10-C) |
| **K7 CPU saat video (×1)** | **3** — puncak 176.36–191.62 saat jendela testsrc2 bergerak dan 46.51–98.23 saat playback realtime, pulih 0.00 saat idle; overhead encoder saat klien browser aktif belum terukur (`unverified`). (spike-A §6–§7, §10.3) | **3** — 305.62–339.97 (median 320.54) untuk regimen gabungan ffplay 720p di desktop + encode x264 1080p — regimen lebih berat sehingga tidak apples-to-apples dengan A; overhead klien aktif `unverified`. (spike-B §6) | **2** — idle boros 41% satu core hanya karena app GTK redraw + komposit broadwayd tanpa klien (broadwayd sendiri 0.00), load realtime ≈109%. (spike-C §8–§9) |
| **K8 Kemudahan maintenance (×1)** | **5** — image resmi siap pakai dengan auth NGINX bawaan (401→200 terukur), service audio s6 bawaan, autostart `/defaults/autostart`, apt jalan sebagai user default, tag stabil `debianbookworm` — semua komponen terukur langsung, tanpa perekat. (spike-A §1, §3, §4, §5; 00-prep §3) | **3** — fungsional runtime, tetapi friksi terukur nyata: HTTPS-only + cert snakeoil butuh reverse-proxy TLS/trust, `docker exec` wajib `-u 0`, rtkit absen (RT scheduling off), pre-release 2.0.0rc0, image 5.35 GB. (spike-B §2, §3, §4.2, §9; §10-B) | **2** — basis 120 MB mudah dirakit (apt terukur), tetapi auth nihil (200/200), audio nihil, dan HTTP/1.0 GET-only memaksa membangun sendiri semua yang di A/B sudah bawaan — melanggar D-008 tanpa kerja tambahan. (spike-C §2, §6, §7) |
| **Total tertimbang** | **34 / 45** | **32 / 45** | **12 / 45** |

Perhitungan total (K1×2 + K2..K8): A = 8+3+4+4+3+4+3+5 = **34** · B = 8+4+4+4+3+3+3+3 = **32** · C = 2+2+1+1+1+1+2+2 = **12**.

**Keterangan tabel:**

- Regimen CPU A vs B tidak apples-to-apples (A: jendela ffplay 720p30 di sesi saja + regimen encode/playback terpisah; B: ffplay 720p30 + encode x264 1080p30 berbarengan) — keduanya dinilai 3 dengan catatan regimen, bukan dikonversi karangan.
- Pengukuran beban ketiga spike dilakukan **tanpa klien browser terhubung** → overhead streaming end-to-end `unverified` (Fase 5); sel K2–K6 doc-based belum terbukti di browser (Fase 5) sehingga nilainya terbatas per rubrik.
- Konsistensi verifikator: 18/18 klaim yang diverifikasi ber-verdict `confirmed` (tidak ada `refuted`); playback A/B tidak diulang verifikator namun klaim keputusan audio terkonfirmasi via cek independen (pactl/ps/stats); klaim pcmflux `/proc maps` B dan `ss -tlnp` C tidak diulang — keduanya bukan dasar skor penuh (skor audio tetap 4, bukan 5).

---

## 5. Decision

**Rekomendasi final: A — KasmVNC (`ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm`) — 34/45.**

Alasan: satu-satunya opsi yang lolos gate WAJIB audio sambil membawa stack out-of-the-box terlengkap yang terukur (auth bawaan terukur 401→200, service PulseAudio bawaan terukur playback nyata, autostart bawaan, image resmi stabil 2.33 GB) — perekat paling sedikit untuk Fase 2 (build Aegisub di atasnya) dan D-008 (satu port + self-auth sudah terpenuhi desainnya). Keunggulan atas B tipis (2 poin) dan berasal dari K8 maintenance (+2) dan K6 file (+1), dikurangi K2 latensi (−1); karena pembuat selisih itu sebagian besar akan diuji ulang dengan browser manusia di Fase 5, keputusan ini **tentatif sampai Fase 5** — container `aegisub-spike-a` dan `aegisub-spike-b` dibiarkan berjalan untuk itu.

**Runner-up: B — Selkies (`ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04`) — 32/45.** Ceiling performa lebih tinggi (encoder h264 60 fps terlihat di log runtime, audio pcmflux ter-load, satu port websockets) dan idle paling kecil kedua (0.5–0.7%), tetapi friksi terukur nyata: HTTPS-only + cert snakeoil (butuh reverse-proxy TLS di Fase 2), versi pre-release rc0, `docker exec` wajib `-u 0`, rtkit absen. Dipertahankan sebagai fallback hidup — bukan dihapus.

**Kondisi yang bisa membalik keputusan (flip conditions):**

1. **Audio A gagal di telinga browser** di Fase 5 (jalur `auto_null.monitor`→Kclient tidak menghasilkan suara saat klien nyata) sementara audio B (Opus/pcmflux) jernih → kriteria WAJIB K1 pecah dari seri 4–4 menjadi merugikan A; kelayakan WAJIB B mengambil alih posisi A.
2. **Latensi nyata**: jika B (h264 60 fps websockets) terasa jauh lebih responsif daripada A (rect JPEG/WebP adaptif) dalam uji mengetik subtitle → selisih K2 (−1) melebar; dikombinasikan dengan kondisi 3 atau 4, total B menyusul/melewati A (margin saat ini hanya 2 poin).
3. **CPU streaming dengan klien aktif** (belum terukur di kedua spike — `unverified`): jika encoder KasmVNC A saat klien browser terhubung memakan CPU jauh lebih besar daripada B pada skenario kerja yang sama → keunggulan efisiensi berpindah ke B.
4. **Maintenance B membaik**: jika HTTPS-only/cert snakeoil diselesaikan sepele di ZimaOS (reverse-proxy TLS atau trust cert) dan Selkies merilis 2.0.0 stabil (bukan rc0) → selisih K8 (5 vs 3) menyempit; kebalikannya (rc0 blocking bug, cert ribet) mengunci A lebih kuat.
5. **HiDPI/auto-resize di monitor client nyata**: jika A gagal mengikuti resolusi/density monitor high-DPI sementara B per-page density bekerja → sel K4/K5 seri 4–4/3–3 pecah ke arah B.
6. **C tidak punya jalur flip realistis** dalam cakupan opsi C: hanya arsitektur out-of-band (layer audio terpisah di luar Broadway) yang bisa menghidupkannya kembali — itu bukan opsi C dan tidak ada bukti pendukung saat ini (spike-C §7, §10-C).

**Follow-up proses** (di luar dokumen ini): catat keputusan sebagai **D-009 (PROPOSED → DECIDED)** di `docs/DECISIONS.md` (opsi A/B/C, bukti, alasan — sesuai langkah 3 Fase 1 di `docs/HANDOFF.md`) dan centang gate Fase 1 di `WORKFLOW.md`; langkah eksekusinya milik sesi workflow utama.

---

### Sumber bukti

- `docs/recon/phase0-recon.md` §10 (matriks doc-based A/B/C, [A1][A2][A3][B1][B2][B3][C1][C2]) · §5/D-003 (audio WAJIB) · §9.5/D-008 (self-auth satu port).
- `docs/evidence/fase1/spike-A-kasmvnc.md` §1–§10 (auth 401→200 §3, autostart/Kclient §4, audio §5, CPU §6–§7, RAM/image §8, doc-based §9).
- `docs/evidence/fase1/spike-B-selkies.md` §1–§10 (HTTPS-only/auth §3, audio+pcmflux §4, CPU §5–§6, RAM/image §7, doc-based §8, anomali §9).
- `docs/evidence/fase1/spike-C-broadway.md` §1–§12 (port §3, auth §6, audio-absen §7, CPU idle/load §8–§9, doc-based §11).
- `docs/evidence/fase1/00-prep.md` §3 (image + digest + ukuran) · verdict verifikator Fase 1 (14 klaim `confirmed`) yang dilampirkan pada ask.
