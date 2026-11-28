#!/bin/bash
# Push the Fase 2 build context to the NAS and start the image build there (detached).
# Re-runnable: bash scripts/fase2-build.sh
# Progress: build.log on the NAS; completion marker: build.done (contains exit code).
set -eu
cd "$(dirname "$0")/.."
CTX=/DATA/Downloads/aegisub-build

bash scripts/nas.sh "mkdir -p '$CTX'"
cat docker/Dockerfile | bash scripts/nas.sh "cat > '$CTX/Dockerfile'"
cat docker/aegisub-supervised | bash scripts/nas.sh "cat > '$CTX/aegisub-supervised'"

cat <<'EOF' | bash scripts/nas.sh "cat > '$CTX/build.sh'"
#!/bin/sh
cd "$(dirname "$0")"
exec > build.log 2>&1
rm -f build.done image.tar
# ZimaOS docker CLI has no build/buildx subcommand; run BuildKit as a daemon
# container (image already present on the NAS) and drive it with buildctl.
docker rm -f buildkitd-aegisub 2>/dev/null
docker run -d --name buildkitd-aegisub --privileged -v "$PWD":/work \
  moby/buildkit:buildx-stable-1
i=0
until docker exec buildkitd-aegisub buildctl debug info >/dev/null 2>&1; do
  i=$((i+1))
  if [ $i -gt 60 ]; then echo "buildkitd not ready"; docker logs buildkitd-aegisub | tail -20; exit 1; fi
  sleep 2
done
docker exec buildkitd-aegisub buildctl build \
  --frontend dockerfile.v0 \
  --local context=/work --local dockerfile=/work \
  --output type=docker,name=aegisub-kasmvnc:3.5.1,dest=/work/image.tar
rc=$?
docker rm -f buildkitd-aegisub >/dev/null 2>&1
if [ "$rc" = 0 ] && [ -f image.tar ]; then
  docker load -i image.tar && rm -f image.tar || rc=1
fi
echo $rc > build.done
exit $rc
EOF

cat <<'EOF' | bash scripts/nas.sh "cat > '$CTX/.dockerignore'"
build.log
build.done
image.tar
build.sh
EOF

# setsid: fully detach from the SSH session so closing it cannot kill the build.
bash scripts/nas.sh "chmod +x '$CTX/build.sh' && rm -f '$CTX/build.done' && setsid sh -c \"'$CTX/build.sh' </dev/null >/dev/null 2>&1\" & echo LAUNCHED"
echo "Monitor: bash scripts/nas.sh \"tail -20 $CTX/build.log\""
