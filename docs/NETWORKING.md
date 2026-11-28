# Networking — akses & reverse proxy

> 🇮🇩 **Bahasa Indonesia** (di bawah) · 🇬🇧 [English](#english)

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

---

## English

> 🇮🇩 [Bahasa Indonesia](#networking--akses--reverse-proxy) · 🇬🇧 **English** (below)

The app exposes **a single HTTP port** (default `32770` → port 3000 inside the
container) that carries all traffic: the KasmVNC web page, VNC (websocket), audio,
and keyboard/mouse. Auth is handled by the app itself (NGINX basic auth inside the
container — the `CUSTOM_USER`/`PASSWORD` envs, see D-008), so **no extra proxy auth
is needed**.

### Direct on the LAN
Open `http://<NAS-IP>:32770` → log in once → straight into Aegisub.

### Cloudflare Tunnel (cloudflared — already running on this NAS)
- **Websockets MUST be forwarded** — all streaming (VNC + audio) rides on the
  websocket (`/websockify`). `cloudflared` forwards websockets by default for plain
  HTTP ingress; a simple mapping is enough:
  ```yaml
  ingress:
    - hostname: aegisub.yourdomain.com
      service: http://localhost:32770
    - service: http_status:404
  ```
- **Headers**: `X-Forwarded-Proto`/`Host` are forwarded automatically by cloudflared;
  the NGINX layer inside the container ignores them (no URL rewriting), so nothing
  special to configure.
- Don't enable Cloudflare Access on this hostname unless you want double auth.
- Video streaming needs a stable connection; Cloudflare's built-in HTTP/2/3 (default)
  is fine.

### Tailscale
- Open `http://<tailscale-ip-of-NAS>:32770` from any device joined to the tailnet.
- No extra configuration needed; websockets work normally (direct TCP, no HTTP proxy).
- For HTTPS on the tailnet: optional `tailscale serve` (L7) — websockets supported too.

### Generic reverse proxy (nginx/caddy, if you use one)
- Websocket upgrade:
  ```
  proxy_set_header Upgrade $http_upgrade;
  proxy_set_header Connection "upgrade";
  ```
- `proxy_read_timeout` ≥ 3600s (long interactive sessions must not be cut).
- `proxy_buffering off;` for the best latency.
- No auth needed at the proxy (the app self-auths); you may add some for a double layer.

### Ports & firewall
- Only 1 inbound port: `32770/tcp` (change it in the compose; update `port_map` in the
  x-casaos block to match).
- There is no separate TCP/UDP audio port — audio rides the same websocket.
