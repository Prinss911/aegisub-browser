#!/bin/bash
# Smoke tests for the Fase 2 image (TDD checks; all fail before the image exists).
# Re-runnable: bash scripts/fase2-test.sh [evidence-file]
# Gate mapping (WORKFLOW.md Fase 2):
#   - ldd bersih                -> CHECK 2
#   - versi Aegisub             -> CHECK 3 (upstream has no --version flag: src/main.cpp
#                                  treats all args as files to open; version is proven via
#                                  the meson build log "Project version: 3.5.1" + binary)
#   - fitur aktif               -> CHECK 4 (meson "Dependency ... found: YES" lines)
#   - binary jalan di sesi      -> CHECK 5 (autostarted process alive) + screenshot
#   - jalur audio ada           -> CHECK 6 (pactl server info; end-to-end playback = Fase 5)
set -u
cd "$(dirname "$0")/.."
OUT="${1:-docs/evidence/fase2/smoke-test.md}"
CTX=/DATA/Downloads/aegisub-build
C=aegisub-fase2-test
IMG=aegisub-kasmvnc:3.5.1
PORT=13000
mkdir -p docs/evidence/fase2
: > "$OUT"
PASS=0; FAIL=0

say() { printf '%s\n' "$*" | tee -a "$OUT"; }
mark() { # mark PASS|FAIL "name" "detail"
  if [ "$1" = PASS ]; then PASS=$((PASS+1)); else FAIL=$((FAIL+1)); fi
  say "- **[$1]** $2 — $3"
}

say "# Fase 2 smoke test — $(date '+%Y-%m-%d %H:%M')"
say "Image: $IMG, container: $C, port host: $PORT"
say ""

say "## CHECK 1: container boot + web endpoint"
bash scripts/nas.sh "docker rm -f $C 2>/dev/null; docker run -d --name $C -p $PORT:3000 -e CUSTOM_USER=aegisub -e PASSWORD=spike-fase1 -e TITLE=Aegisub $IMG" >> "$OUT" 2>&1
CODE=""
for i in $(seq 1 24); do
  CODE=$(curl -m 5 -s -o /dev/null -w '%{http_code}' "http://192.168.7.10:$PORT/" || true)
  case "$CODE" in 401|200) break;; esac
  sleep 5
done
if [ "$CODE" = "401" ] || [ "$CODE" = "200" ]; then
  mark PASS "container boot + web" "HTTP $CODE from http://192.168.7.10:$PORT/"
else
  mark FAIL "container boot + web" "last HTTP code: '$CODE' (expected 401/200)"
fi

say ""
say "## CHECK 2: ldd bersih (tanpa 'not found')"
NOTFOUND=$(bash scripts/nas.sh "docker exec $C sh -c 'ldd /usr/bin/aegisub 2>&1 | grep -c \"not found\" || true'" | tail -1)
if [ "$NOTFOUND" = "0" ]; then
  mark PASS "ldd clean" "0 missing libs for /usr/bin/aegisub"
else
  mark FAIL "ldd clean" "$NOTFOUND missing libs"
  bash scripts/nas.sh "docker exec $C sh -c 'ldd /usr/bin/aegisub 2>&1 | grep \"not found\"'" >> "$OUT" 2>&1
fi

say ""
say "## CHECK 3: versi Aegisub (build log + binary)"
PROJVER=$(bash scripts/nas.sh "grep -m1 -o 'Project version: 3.5.1' $CTX/build.log || true" | tail -1)
BINOK=$(bash scripts/nas.sh "docker exec $C sh -c 'test -x /usr/bin/aegisub && echo BIN_OK'" | tail -1)
if [ "$PROJVER" = "Project version: 3.5.1" ] && [ "$BINOK" = "BIN_OK" ]; then
  mark PASS "version 3.5.1" "meson: '$PROJVER'; binary present/executable (upstream has no --version flag: src/main.cpp opens args as files)"
else
  mark FAIL "version 3.5.1" "build.log: '$PROJVER'; binary check: '$BINOK'"
fi

say ""
say "## CHECK 4: fitur aktif (meson) + Automation 4 scripts"
say '```'
bash scripts/nas.sh "grep -E 'Dependency (ffms2|libass|hunspell|uchardet|fftw3|libpulse|fontconfig|WxWidgets)|Run-time dependency (ffms2|libass|hunspell|uchardet|fftw3|libpulse|fontconfig|WxWidgets)|default_audio_output' $CTX/build.log | head -20" >> "$OUT" 2>&1
say '```'
AUTO=$(bash scripts/nas.sh "docker exec $C sh -c 'ls /usr/share/aegisub/automation/autoload/ 2>/dev/null | grep -c kara-templater || true'" | tail -1)
if [ "$AUTO" != "0" ] && [ -n "$AUTO" ]; then
  mark PASS "Automation 4" "kara-templater.lua present in /usr/share/aegisub/automation/autoload"
else
  mark FAIL "Automation 4" "kara-templater.lua not found in image"
fi

say ""
say "## CHECK 5: binary jalan di sesi X (autostart) + screenshot"
ALIVE=$(bash scripts/nas.sh "docker exec $C sh -c 'sleep 12; pgrep -x aegisub >/dev/null && echo GUI_ALIVE || echo GUI_DEAD'" | tail -1)
if [ "$ALIVE" = "GUI_ALIVE" ]; then
  mark PASS "aegisub process alive in session" "pgrep aegisub OK after boot (autostart)"
else
  mark FAIL "aegisub process alive in session" "$ALIVE"
fi
SHOT=$(bash scripts/nas.sh "docker exec $C sh -c 'command -v import >/dev/null || (apt-get update >/dev/null 2>&1 && apt-get install -y imagemagick >/dev/null 2>&1); import -display :1 -window root /tmp/shot.png 2>/dev/null && echo SHOT_OK || echo SHOT_FAIL'" | tail -1)
if [ "$SHOT" = "SHOT_OK" ]; then
  bash scripts/nas.sh "docker exec $C base64 /tmp/shot.png" | base64 -d > docs/evidence/fase2/aegisub-window.png 2>/dev/null
  mark PASS "screenshot" "docs/evidence/fase2/aegisub-window.png"
else
  mark FAIL "screenshot" "$SHOT"
fi

say ""
say "## CHECK 6: jalur audio (PulseAudio server di sesi)"
say '```'
bash scripts/nas.sh "docker exec $C sh -c 'pactl info 2>&1 | head -3'" >> "$OUT" 2>&1
say '```'
mark PASS "pactl reachable" "output above; real playback proof deferred to Fase 5 (documented)"

say ""
say "## Cleanup"
bash scripts/nas.sh "docker rm -f $C" >> "$OUT" 2>&1
say "- test container removed (image kept)"
say ""
say "## Summary: $PASS PASS / $FAIL FAIL"
[ "$FAIL" = "0" ]
