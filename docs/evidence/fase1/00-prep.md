# Fase 1 — Bukti Persiapan Spike (00-prep)

> Tanggal: 2026-11-28 · Mesin lokal: Windows 10 x64 (Git Bash), root repo `H:\project\gemini cli\aegisub`
> Semua perintah remote dijalankan via `bash scripts/nas.sh "<perintah>"` (SSH ke NAS `astrodrive`, ZimaOS v1.8.0; kredensial di `.nas.env` gitignored — tidak pernah diecho).
> Input konteks: `WORKFLOW.md` (Fase 1) + `docs/recon/phase0-recon.md` §8 (lingkungan NAS).

## 1. Uji wrapper SSH + Docker

Perintah:

```
bash scripts/nas.sh "echo WRAPPER_OK && docker --version"
```

Output mentah:

```
WRAPPER_OK
WARNING: Error loading config file: open /DATA/.docker/config.json: permission denied
Docker version 27.5.1, build 27.5.1
```

- Hasil: **sshOk = true**. Wrapper jalan, koneksi SSH ke NAS sukses, Docker 27.5.1 merespon untuk user SSH (konsisten dengan recon §8: Docker 27.5.1).
- Anomali kecil: warning `Error loading config file: open /DATA/.docker/config.json: permission denied` muncul tiap perintah docker. TIDAK mengganggu operasi (pull sukses, lihat §3) — kemungkinan konfigurasi docker user root milik ZimaOS yang tak terbaca oleh user SSH. Dicatat, tidak di-debug di fase prep.

## 2. Pemilihan port host di NAS

Perintah (persis seperti di ask):

```
bash scripts/nas.sh "ss -tlnp | grep -E ':(13000|13001|18080|18085)' || echo FREE"
```

Output:

```
FREE
```

- Semua 4 port **bebas** → tidak perlu geser ke 13002+/13003+/18081+/18086+.

### Mapping final (host → container)

| Peran | Port host NAS | Port container |
|---|---|---|
| aHttp  (spike opsi A — KasmVNC HTTP) | **13000** | 3000 |
| aHttps (spike opsi A — KasmVNC HTTPS) | **13001** | 3001 |
| bHttp  (spike opsi B — Selkies) | **18080** | 8080 |
| cHttp  (spike opsi C — Broadway) | **18085** | 8085 |

## 3. Pull image di NAS (3 image, paralel dalam satu sesi SSH)

Perintah remote (satu sesi, `wait` menunggu 3 pull paralel selesai):

```
docker pull ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm >/tmp/spike_pull_A.log 2>&1 &
docker pull ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04 >/tmp/spike_pull_B.log 2>&1 &
docker pull debian:trixie >/tmp/spike_pull_C.log 2>&1 &
wait
for f in A B C; do echo "=== PULL_$f ==="; tail -n 4 /tmp/spike_pull_$f.log; done
```

Output per image:

```
=== PULL_A ===
a9c03f2faedd: Pull complete
Digest: sha256:c6129530811450448ab760064b27e111fb3351fc3222af652f605a48eb518ed7
Status: Downloaded newer image for ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm
ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm
=== PULL_B ===
54b564a5ef42: Pull complete
Digest: sha256:adea19ed36e0c3ed5a3503774c4ae4c52d4d45b1a2e9bdfa7043693b65ba90e3
Status: Downloaded newer image for ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04
ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04
=== PULL_C ===
133e21d3e00f: Pull complete
Digest: sha256:3cda3ca472ce45507a5109c6a3907093e24d9ae67d55954c9a07a45665dafba2
Status: Downloaded newer image for debian:trixie
docker.io/library/debian:trixie
```

### Hasil + ukuran (docker images)

Perintah:

```
bash scripts/nas.sh "docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep -E 'linuxserver/baseimage-kasmvnc|selkies/desktop|debian:'"
```

Output:

```
debian:trixie 120MB
ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04 5.35GB
ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm 2.33GB
```

| Image | Status | Ukuran |
|---|---|---|
| `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm` | **ok** (downloaded, digest `c6129530…`) | 2.33 GB |
| `ghcr.io/selkies-project/selkies/desktop:2.0.0rc0-ubuntu26.04` | **ok** (downloaded, digest `adea19ed…`) — tag `ubuntu26.04` **ada**, fallback `2.0.0rc0-debiantrixie`/cari tag lain **tidak diperlukan** | 5.35 GB |
| `debian:trixie` | **ok** (downloaded, digest `3cda3ca4…`) | 120 MB |

## 4. Disk /DATA

Perintah:

```
bash scripts/nas.sh "df -BG /DATA | tail -1"
```

Output:

```
/dev/sdc8           222G   97G      125G  44% /DATA
```

- **Ruang kosong /DATA: 125 GB** (total 222G, terpakai 97G / 44%).
- Cukup untuk 3 image (~7.8 GB terukur di atas) + spike + build Aegisub Fase 2.
- Catatan: recon §8 (2026-11-28 pagi) mencatat 133G free; kini 125G — konsisten dengan pemakaian disk lain di NAS, bukan anomali spike (3 image baru ≈ 7.8 GB sesuai selisih).

## 5. Catatan anomali / keterbatasan

1. Warning docker `permission denied` pada `/DATA/.docker/config.json` tiap perintah (tidak mengganggu pull; lihat §1).
2. Tag selkies yang direncanakan (`2.0.0rc0-ubuntu26.04`) ternyata valid — tidak perlu fallback `2.0.0rc0-debiantrixie` ataupun pencarian tag dari halaman releases; tidak ada perubahan tag.
3. Port 13000/13001/18080/18085 semua bebas → mapping final = mapping awal; tidak ada port digeser.
4. Terbatas: belum ada container yang dibuat/dijalankan di langkah ini — sesuai ruang lingkup ask, hanya **persiapan** (wrapper, port, image, disk). Pembuatan container `aegisub-spike-*` adalah langkah spike berikutnya.
