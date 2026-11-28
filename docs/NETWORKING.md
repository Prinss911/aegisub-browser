# Networking — akses & reverse proxy

App ini mengekspos **satu port HTTP** (default `32770` → port 3000 di dalam container)
yang membawa semua traffic: halaman web KasmVNC, VNC (websocket), audio, dan keyboard/mouse.
Auth ditangani app sendiri (basic auth NGINX di dalam container — env `CUSTOM_USER`/`PASSWORD`,
lihat D-008), jadi **tidak perlu auth tambahan di proxy**.

## Langsung di LAN
Buka `http://<NAS-IP>:32770` → login sekali → langsung masuk Aegisub.

## Cloudflare Tunnel (cloudflared, sudah berjalan di NAS ini)
- **Websocket WAJIB diteruskan** — semua streaming (VNC + audio) lewat websocket
  (`/websockify`). `cloudflared` meneruskan websocket secara default untuk ingress
  HTTP biasa; cukup mapping:
  ```yaml
  ingress:
    - hostname: aegisub.domainkamu.com
      service: http://localhost:32770
    - service: http_status:404
  ```
- **Header**: `X-Forwarded-Proto`/`Host` — diteruskan otomatis oleh cloudflared; layer NGINX
  di container mengabaikannya (tidak ada rewrite URL), jadi tidak ada konfigurasi khusus.
- Jangan aktifkan Cloudflare Access di hostname ini kecuali mau double-auth.
- Video streaming butuh koneksi stabil; aktifkan HTTP/2/3 bawaan Cloudflare (default).

## Tailscale
- Buka `http://<tailscale-ip-NAS>:32770` dari device yang join tailnet.
- Tidak butuh konfigurasi tambahan; websocket jalan normal (TCP langsung, tanpa proxy HTTP).
- Untuk HTTPS di tailnet: opsional `tailscale serve` (L7) — websocket juga didukung.

## Reverse proxy generik (nginx/caddy, kalau dipakai)
- Upgrade websocket:
  ```
  proxy_set_header Upgrade $http_upgrade;
  proxy_set_header Connection "upgrade";
  ```
- `proxy_read_timeout` ≥ 3600s (sesi interaktif lama tidak boleh diputus).
- `proxy_buffering off;` untuk latensi terbaik.
- Tidak perlu auth di proxy (app sudah self-auth); boleh ditambah kalau mau double layer.

## Port & firewall
- Hanya 1 port inbound: `32770/tcp` (bisa diubah di compose; port_map di blok x-casaos ikut diubah).
- Tidak ada port TCP/UDP audio terpisah — audio melewat websocket yang sama.
