# Aegisub (upstream, pinned) packaged on the linuxserver KasmVNC streaming base.
#
# Stage "build"  : compiles Aegisub from the pinned upstream tag; no streaming stack.
# Stage "runtime": linuxserver KasmVNC base + the compiled binary + only its linked libs.
#
# Runtime base = ubuntunoble, not debianbookworm (D-010): the dependency matrix then
# matches upstream CI (Ubuntu 24.04) verbatim, incl. wxWidgets 3.2.4 >= the project's
# default minimum 3.2.2, so no wx version tweak is needed. Bookworm would ship 3.2.1.

# Digest-pinned: linuxserver rebuilds this tag frequently and the moving tag
# silently changed the base between our CI build and a local rebuild (xdotool
# dropped). Pinning makes CI and local builds identical; bump it deliberately.
ARG RUNTIME_IMAGE=ghcr.io/linuxserver/baseimage-kasmvnc:ubuntunoble@sha256:c6d902c207d6e4a66ca41ce36dda549cd58a5bc8d353468b24b0cf780eb528c8

# ---------------------------------------------------------------- build stage
FROM ubuntu:noble AS build

# Human tag + exact commit identity (tag page: v3.5.1 "Latest", 2026-10-17).
ARG AEGISUB_TAG=v3.5.1
ARG AEGISUB_COMMIT=088ca6caa878209e279871f8897273f49342372b

ENV DEBIAN_FRONTEND=noninteractive

# Build deps = upstream README "Ubuntu 24.04" list, minus what we disable:
# no ALSA/OpenAL/PortAudio dev libs (audio = PulseAudio only, D-003),
# no libcurl (update checker disabled: pointless in a self-hosted container),
# targeted boost modules instead of libboost-all-dev.
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential ninja-build meson git pkg-config gettext intltool python3 \
      ca-certificates \
      libx11-dev libfreetype6-dev libfontconfig1-dev libgl1-mesa-dev \
      libass-dev libffms2-dev libhunspell-dev libicu-dev libfftw3-dev libuchardet-dev \
      libboost-chrono-dev libboost-locale-dev libboost-regex-dev libboost-thread-dev \
      libpulse-dev libwxgtk3.2-dev libportal-gtk3-dev zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
# Clone the pinned tag, then verify the commit hash is what we expect.
RUN git clone --depth 1 --branch "${AEGISUB_TAG}" \
      https://github.com/TypesettingTools/Aegisub.git . \
    && [ "$(git rev-parse HEAD)" = "${AEGISUB_COMMIT}" ]

# Feature toggles explicit on purpose: `auto` would silently drop any missing dep
# and the gate requires these features proven enabled (recon §6).
# LuaJIT stays bundled (system_luajit=false, D-004) with upstream's lua52compat.
RUN meson setup build --prefix=/usr --buildtype=release --strip \
      -Dsystem_luajit=false -Ddefault_library=static \
      -Dffms2=enabled -Dhunspell=enabled -Duchardet=enabled -Dfftw3=enabled \
      -Dlibpulse=enabled -Dalsa=disabled -Dopenal=disabled -Dportaudio=disabled \
      -Ddefault_audio_output=PulseAudio \
      -Dtests=false -Denable_update_checker=false \
    && meson compile -C build \
    && meson install -C build --skip-subprojects luajit --destdir /stage

# Record the linked-library closure, then bundle every non-base shared lib into the
# staging tree so the runtime layer needs no guessed package names. glibc/gcc runtime
# libs are excluded: the runtime base is the same Ubuntu noble, so its copies are used.
# Each /lib/... path is remapped to /usr/lib/...: on merged-usr noble /lib is a
# SYMLINK to usr/lib, and COPYing a lib/ tree into the runtime root collides with it
# (BuildKit: "cannot copy to non-directory"). The SONAME filename is preserved
# (ld.so looks up libfoo.so.N) while cp follows the symlink to capture the content —
# readlink -f would copy under the real .so.N.x.y name and ld.so would find nothing.
RUN ldd /stage/usr/bin/aegisub > /tmp/ldd-aegisub.txt \
    && mkdir -p /stage-extras/usr/share/doc/aegisub \
    && cp /tmp/ldd-aegisub.txt /stage-extras/usr/share/doc/aegisub/ \
    && ldd /stage/usr/bin/aegisub | awk '{print $3}' | grep '^/' \
       | grep -vE 'libc\.|libm\.|libpthread\.|libdl\.|librt\.|libgcc_s\.|libstdc\+\+|ld-linux' \
       | while read -r lib; do \
           case "$lib" in /lib/*) lib="/usr/${lib}";; esac; \
           cp --parents "$lib" /stage-extras/; \
         done

# --------------------------------------------------------------- runtime stage
FROM ${RUNTIME_IMAGE}

LABEL org.opencontainers.image.title="Aegisub (browser)" \
      org.opencontainers.image.description="Aegisub v3.5.1 streamed to the browser via KasmVNC" \
      org.opencontainers.image.version="3.5.1" \
      org.opencontainers.image.source="https://github.com/TypesettingTools/Aegisub"

# Runtime extras the KasmVNC base may lack:
# - libpulse0: audio client; hunspell-en-us: dictionary for the enabled spellchecker.
# - Noto CJK + color emoji: gate requires CJK/emoji glyphs (libass rendering + UI).
# - fcitx5 + JP/ZH/KR engines: gate requires CJK *typing* (Ctrl+Space toggles IME),
#   wired to the session via ENV below; fcitx5-frontend-gtk3 covers Aegisub (GTK3).
RUN apt-get update && apt-get install -y --no-install-recommends \
      libpulse0 hunspell-en-us \
      fonts-noto-cjk fonts-noto-color-emoji \
      fcitx5 fcitx5-frontend-gtk3 fcitx5-mozc fcitx5-chinese-addons fcitx5-hangul \
    && rm -rf /var/lib/apt/lists/*

# Route IME input through fcitx for GTK/Qt apps in the streamed session.
ENV GTK_IM_MODULE=fcitx \
    QT_IM_MODULE=fcitx \
    XMODIFIERS=@im=fcitx \
    INPUT_METHOD=fcitx

# Custom fonts folder: /config/fonts is the volume mount target (Fase 3) — make
# fontconfig scan it so libass + UI pick up user-installed fonts without extra setup.
RUN mkdir -p /etc/fonts && printf '%s\n' \
      '<?xml version="1.0"?>' \
      '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">' \
      '<fontconfig>' \
      '  <dir>/config/fonts</dir>' \
      '</fontconfig>' > /etc/fonts/local.conf

COPY --from=build /stage/ /
COPY --from=build /stage-extras/usr/ /usr/

# Supervised launcher: start the IME daemon once, then keep Aegisub alive —
# if it crashes, it restarts after 2s instead of leaving an empty desktop.
COPY aegisub-supervised /usr/local/bin/aegisub-supervised
RUN chmod +x /usr/local/bin/aegisub-supervised \
    && mkdir -p /defaults && echo "aegisub-supervised" > /defaults/autostart
