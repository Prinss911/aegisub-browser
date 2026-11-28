# Fase 5 — Poin 6: Copy-paste dua arah (browser ↔ Aegisub)

Tanggal: 2026-11-28 · Container: `aegisub-e2e` · KasmVNC seamless clipboard

## Konfigurasi (dari URL iframe client)

```
/vnc/index.html?...&clipboard_up=true&clipboard_down=true&clipboard_seamless=true&...
```

Ketiga arah clipboard diaktifkan oleh image (konfigurasi NGINX/baseimage).

## Arah 2: Aegisub → browser (session → client)

Langkah: select-all (`Ctrl+A`) + copy (`Ctrl+C`) di edit box Aegisub via xdotool, lalu baca
state client dari DOM:

```js
// document.querySelector('iframe.vnc').contentDocument
document.getElementById('noVNC_clipboard_text').value
// → "{\\k20}BA{\\k20}RIS{\\k20}SA{\\k20}TU"
```

Panel clipboard KasmVNC menerima teks persis seperti yang di-copy di Aegisub —
**sync sesi→browser bekerja otomatis** (seamless).

## Arah 1: browser → Aegisub (client → session)

Langkah: set nilai panel clipboard client + dispatch event `input`:

```js
const ta = doc.getElementById('noVNC_clipboard_text');
ta.value = 'TEKS-CLIPBARU-DARI-BROWSER';
ta.dispatchEvent(new win.Event('input', {bubbles: true}));
```

Lalu di sesi: klik edit box → `Ctrl+A` → `Ctrl+V` (xdotool). Hasil
(`poin6-clipboard-editbox-pasted.png`, full frame `poin6-clipboard-browser-to-aegisub.png`):

Edit box Aegisub berubah menjadi **`TEKS-CLIPBARU-DARI-BROWSER`** — teks dari browser
ter-paste ke aplikasi di sesi. **Sync browser→sesi bekerja.**

## Catatan

- `navigator.clipboard` tidak tersedia karena halaman ber-HTTP (bukan secure context) —
  baca/tulis dilakukan lewat panel clipboard bawaan KasmVNC (noVNC_clipboard_text), yang
  juga persis UI yang dipakai user manusia. Untuk HTTPS (Cloudflare Tunnel/Tailscale serve),
  clipboard API browser standar ikut aktif.
- Bukti visual: `poin6-clipboard-editbox-pasted.png` (crop edit box) +
  `poin6-clipboard-browser-to-aegisub.png` (frame penuh saat paste).
- State aplikasi dikembalikan (undo) dan file di-save bersih setelah pengujian.

**Poin 6 LULUS** — dua arah terbukti.
