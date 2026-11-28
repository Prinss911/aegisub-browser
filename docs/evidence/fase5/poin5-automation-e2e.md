# Fase 5 — Poin 5: Jalankan satu skrip Automation 4 (Lua)

Tanggal: 2026-11-28 · Container: `aegisub-e2e` (GHCR `aegisub-browser:3.5.1`) · Sesi KasmVNC via browser

## Yang dijalankan

**Karaoke Templater** (`kara-templater.lua`, autoload Automation 4 bawaan upstream) — skrip Lua penuh:
parse line template → karaskel split suku kata → expand variabel → generate output `fx` lines.

## Persiapan (file uji di volume NAS)

`/data/media/Movies/aegisub-test/karaoke-template.ass` — line karaoke + **template line**:

```
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,,{\k20}BA{\k20}RIS{\k20}SA{\k20}TU
Comment: 0,0:00:05.00,0:00:10.00,Default,,0,0,0,template line,{\c&H0000FF&\k$kdur}
Dialogue: 0,0:00:10.00,0:00:15.00,Default,,0,0,0,,BARIS TIGA
```

## Eksekusi

Menu **Automation → Apply karaoke template** (macro enabled setelah file punya template line —
validasi `macro_can_template`; lihat `poin5-automation-menu.png`). Dialog progress
"Applying templates..." tampil (`poin5-templater-progress.png`), 4 suku kata diproses.

## Hasil di disk (ground truth, `poin5-templater-result.ass`)

```
Comment: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,karaoke,{\k20}BA{\k20}RIS{\k20}SA{\k20}TU
Comment: 0,0:00:05.00,0:00:10.00,Default,,0,0,0,template line,{\c&H0000FF&\k$kdur}
Comment: 0,0:00:10.00,0:00:15.00,Default,,0,0,0,karaoke,BARIS TIGA
Dialogue: 0,0:00:00.00,0:00:05.00,Default,,0,0,0,fx,{\c&H0000FF&\k20}BA{\c&H0000FF&\k20}RIS{\c&H0000FF&\k20}SA{\c&H0000FF&\k20}TU
Dialogue: 0,0:00:10.00,0:00:15.00,Default,,0,0,0,fx,{\c&H0000FF&\k0}BARIS TIGA
```

Persis semantik Karaoke Templater:
- Line input jadi `Comment` dengan effect `karaoke` ✓
- **Variabel `$kdur` ter-expand** (20 per suku kata) ✓
- Output `fx` ter-generate dengan tag merah `\c&H0000FF&` per suku kata ✓
- Grid menampilkan teks fx **berwarna merah** (`poin5-templater-output.png`, `poin5-templater-grid.png`)

## Catatan debugging (jujur, terdokumentasi karena mewakili cara kerja nyata)

1. `{\be1}` misterius awalnya = **salah macro** — navigasi keyboard Down×2 mendarat di
   "Add edgeblur" (item ke-2), bukan "Apply karaoke template" (item ke-3). Add edgeblur
   menambahkan `{\be1}`. Di-undo, navigasi diverifikasi via screenshot sebelum Enter.
2. Template line harus ber-class **`Comment:`** — `parse_templates` hanya membaca comment
   lines; template sebagai `Dialogue:` diabaikan senyap (0 template ter-parse, 0 perubahan).
3. Variabel **`$syl` tidak ada** di varctx templater 3.5.1 (log dialog:
   "Unknown variable name: syl") — teks suku kata disuntik lewat mekanisme `addtext`
   (default), jadi template yang benar = `{\c&H0000FF&\k$kdur}` tanpa `$syl` dan tanpa `notext`.

## Kesimpulan

Skrip Automation 4 (Lua) **terbukti berjalan penuh** di image: load autoload, validasi macro,
parse template, expand variabel, generate output, undo point dibuat. **Poin 5 LULUS.**
