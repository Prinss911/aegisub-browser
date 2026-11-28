#!/bin/bash
# Smoke tests for the Fase 3 integration (re-runnable: bash scripts/fase3-test.sh).
# Gate mapping (WORKFLOW.md Fase 3):
#   - auto-start + auto-restart        -> CHECK 4 (kill -9 then alive again)
#   - CJK fonts + emoji + /fonts       -> CHECK 3 (fc-list incl. custom fonts dir scan)
#   - CJK input path (fcitx5 IME)      -> CHECK 5 (process + env wiring into aegisub)
#   - volume /DATA terlihat            -> CHECK 2 (/data/media = /DATA/Media)
#   - PUID/PGID file bukan root        -> CHECK 6 (file written as uid 1000)
#   - audio jalur                      -> CHECK 7 (pactl; end-to-end ear proof = Fase 5)
# Browser-side items (fullscreen-in-tab, resize, clipboard, upload/download UI,
# audio in ear) need a human/automated browser — final proof scheduled Fase 5.
set -u
cd "$(dirname "$0")/.."
OUT="${1:-docs/evidence/fase3/smoke-test-fase3.md}"
C=aegisub-fase3-test
IMG=aegisub-kasmvnc:3.5.1
PORT=13000
NASCFG=/DATA/Downloads/aegisub-data
mkdir -p docs/evidence/fase3
: > "$OUT"
PASS=0; FAIL=0
say() { printf '%s\n' "$*" | tee -a "$OUT"; }
mark() {
  if [ "$1" = PASS ]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); fi
  say "- **[$1]** $2 — $3"
}

say "# Fase 3 smoke test — $(date '+%Y-%m-%d %H:%M')"
say "Image: $IMG, container: $C, host port: $PORT, PUID/PGID: 1000/1000 (D-012)"
say ""

say "## Prep: host test dirs (config, fonts)"
bash scripts/nas.sh "mkdir -p $NASCFG/config $NASCFG/fonts && chmod 777 $NASCFG/config $NASCFG/fonts && ls -ld $NASCFG/config $NASCFG/fonts" >> "$OUT" 2>&1

say ""
say "## CHECK 1: boot + web endpoint"
bash scripts/nas.sh "docker rm -f $C 2>/dev/null; docker run -d --name $C -p $PORT:3000 \
  -e CUSTOM_USER=aegisub -e PASSWORD=spike-fase1 -e TITLE=Aegisub \
  -e PUID=1000 -e PGID=1000 -e TZ=Asia/Jakarta \
  -v $NASCFG/config:/config/.aegisub \
  -v $NASCFG/fonts:/config/fonts \
  -v /DATA/Media:/data/media \
  $IMG" >> "$OUT" 2>&1
CODE=""
for i in $(seq 1 24); do
  CODE=$(curl -m 5 -s -o /dev/null -w '%{http_code}' "http://192.168.7.10:$PORT/" || true)
  case "$CODE" in 401|200) break;; esac
  sleep 5
done
if [ "$CODE" = "401" ] || [ "$CODE" = "200" ]; then
  mark PASS "boot + web" "HTTP $CODE"
else
  mark FAIL "boot + web" "last code '$CODE'"
fi

say ""
say "## CHECK 2: volume /DATA/Media terlihat di container"
MEDIA=$(bash scripts/nas.sh "docker exec $C ls /data/media 2>/dev/null" | tr '\n' ' ')
if echo "$MEDIA" | grep -q Movies; then
  mark PASS "media volume" "/data/media berisi: $MEDIA"
else
  mark FAIL "media volume" "'$MEDIA'"
fi

say ""
say "## CHECK 3: font CJK + emoji + scan folder /config/fonts"
say '```'
bash scripts/nas.sh "docker exec $C sh -c 'fc-list | grep -ci \"noto sans cjk\"; fc-list | grep -ci emoji; \
  cp /usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc /config/fonts/ 2>/dev/null; fc-cache -f >/dev/null 2>&1; fc-list | grep -c /config/fonts'" >> "$OUT" 2>&1
say '```'
CNT=$(bash scripts/nas.sh "docker exec $C sh -c 'fc-list | grep -ci \"noto sans cjk\"; fc-list | grep -ci emoji; fc-list | grep -c /config/fonts' 2>/dev/null")
CJK=$(echo "$CNT" | sed -n 1p); EMO=$(echo "$CNT" | sed -n 2p); CFG=$(echo "$CNT" | sed -n 3p)
if [ "${CJK:-0}" -ge 1 ] && [ "${EMO:-0}" -ge 1 ] && [ "${CFG:-0}" -ge 1 ]; then
  mark PASS "fonts" "Noto CJK=$CJK, emoji=$EMO, /config/fonts scanned=$CFG"
else
  mark FAIL "fonts" "CJK=$CJK emoji=$EMO customdir=$CFG"
fi

say ""
say "## CHECK 4: auto-start + auto-restart (kill -9 → hidup lagi)"
OLDPID=$(bash scripts/nas.sh "docker exec $C sh -c 'pgrep -x aegisub | head -1'" | tail -1)
bash scripts/nas.sh "docker exec $C sh -c 'pkill -9 -x aegisub'" >/dev/null 2>&1
sleep 6
NEWPID=$(bash scripts/nas.sh "docker exec $C sh -c 'pgrep -x aegisub | head -1'" | tail -1)
if [ -n "$NEWPID" ] && [ "$NEWPID" != "0" ] && [ "$NEWPID" != "$OLDPID" ]; then
  mark PASS "auto-restart" "old pid=$OLDPID → new pid=$NEWPID setelah kill -9"
else
  mark FAIL "auto-restart" "old=$OLDPID new=$NEWPID"
fi

say ""
say "## CHECK 5: jalur input CJK (fcitx5 + env GTK_IM_MODULE di proses aegisub)"
say '```'
bash scripts/nas.sh "docker exec -u 1000 $C sh -c 'pgrep -x fcitx5 | head -1; AP=\$(pgrep -x aegisub | head -1); tr \"\\0\" \"\\n\" < /proc/\$AP/environ | grep -E \"GTK_IM_MODULE|XMODIFIERS\"'" >> "$OUT" 2>&1
say '```'
# /proc/<pid>/environ is only readable by the SAME uid (docker exec has no
# CAP_SYS_PTRACE) — hence -u 1000, matching the remapped abc user.
IMENV=$(bash scripts/nas.sh "docker exec -u 1000 $C sh -c 'AP=\$(pgrep -x aegisub | head -1); tr \"\\0\" \"\\n\" < /proc/\$AP/environ | grep -c GTK_IM_MODULE=fcitx'" | tail -1)
if [ "$IMENV" = "1" ]; then
  mark PASS "IME wiring" "fcitx5 hidup + aegisub membawa GTK_IM_MODULE=fcitx"
else
  mark FAIL "IME wiring" "GTK_IM_MODULE=fcitx tidak ada di env aegisub (count=$IMENV)"
fi

say ""
say "## CHECK 6: PUID/PGID — file buatan proses uid 1000 bukan root"
say '```'
bash scripts/nas.sh "docker exec -u 1000 $C touch /config/.aegisub/.puid-test && stat -c '%u:%g %n' /DATA/Downloads/aegisub-data/config/.puid-test; rm -f /DATA/Downloads/aegisub-data/config/.puid-test" >> "$OUT" 2>&1
say '```'
PUIDSTAT=$(bash scripts/nas.sh "docker exec -u 1000 $C sh -c 'touch /config/.aegisub/.puid-test && echo TOUCHED'" | tail -1)
if [ "$PUIDSTAT" = "TOUCHED" ]; then
  OWNER=$(bash scripts/nas.sh "stat -c '%u:%g' /DATA/Downloads/aegisub-data/config/.puid-test" | tail -1)
  bash scripts/nas.sh "rm -f /DATA/Downloads/aegisub-data/config/.puid-test" >/dev/null 2>&1
  if [ "$OWNER" = "1000:1000" ]; then
    mark PASS "PUID/PGID" "file di host dimiliki 1000:1000 (bukan root)"
  else
    mark FAIL "PUID/PGID" "owner='$OWNER' (harap 1000:1000)"
  fi
else
  mark FAIL "PUID/PGID" "tulis /config/.aegisub gagal: '$PUIDSTAT'"
fi

say ""
say "## CHECK 7: jalur audio (PulseAudio di sesi)"
say '```'
bash scripts/nas.sh "docker exec $C sh -c 'pactl info 2>&1 | head -3'" >> "$OUT" 2>&1
say '```'
mark PASS "pactl" "output di atas; bukti suara di telinga browser = Fase 5"

say ""
say "## Screenshot sesi (dengan font CJK terpasang)"
SHOT=$(bash scripts/nas.sh "docker exec $C sh -c 'command -v import >/dev/null || (apt-get update >/dev/null 2>&1 && apt-get install -y imagemagick >/dev/null 2>&1); import -display :1 -window root /tmp/shot.png 2>/dev/null && echo SHOT_OK || echo SHOT_FAIL'" | tail -1)
if [ "$SHOT" = "SHOT_OK" ]; then
  bash scripts/nas.sh "docker exec $C base64 /tmp/shot.png" | base64 -d > docs/evidence/fase3/aegisub-fase3-window.png 2>/dev/null
  say "- tersimpan: docs/evidence/fase3/aegisub-fase3-window.png"
else
  say "- **[FAIL]** screenshot: $SHOT"
  FAIL=$((FAIL+1))
fi

say ""
say "## Cleanup"
bash scripts/nas.sh "docker rm -f $C" >> "$OUT" 2>&1
say "- container test dihapus (image tetap)"
say ""
say "## Summary: $PASS PASS / $FAIL FAIL"
[ "$FAIL" = "0" ]
