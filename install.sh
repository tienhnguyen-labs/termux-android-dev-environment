set -eo pipefail

main() {
    termux-wake-lock
    echo termux-wake-lock > ~/.profile
    [ -e ~/storage ] || termux-setup-storage
    pkg upgrade -y
    declare -f sshd chromium-browser debian termux-x11 > ~/.bashrc
    cat <<'EOF'

Usage:
  sshd                    SSH server for this device, on port 8022
  chromium-browser [url]  Chromium, for this workspace
  debian [-- cmd]         Shell or command in Debian, for this workspace
  termux-x11 app          X11 app, for this workspace (needs the Termux:X11 app)

Examples:
  chromium-browser https://example.com
  debian -- java -version
  debian -- node --version
  debian -- claude
  termux-x11 xterm
  termux-x11 bash -ic 'debian -- java -jar app.jar'

Run this to use the commands in this session
  source ~/.bashrc
EOF
}

sshd() {
    [ -x "$PREFIX/bin/sshd" ] || pkg install -y openssh || return
    [ -f ~/.termux_authinfo ] || passwd || return

    command sshd "$@"
}

chromium-browser() {
    [[ $PWD =~ ^"$HOME"/workspaces/[^/]+ ]] || ! echo "chromium-browser: run this inside ~/workspaces/<project>" >&2 || return

    [ -x "$PREFIX/bin/chromium-browser" ] || {
        pkg install -y x11-repo || return
        pkg install -y chromium || return
    }

    termux-x11 env MESA_VK_WSI_PRESENT_MODE=mailbox bash -c 'chromium-browser --window-size="${TERMUX_X11_SIZE/x/,}" "$@"' bash \
        --user-data-dir="$BASH_REMATCH/.chromium" --password-store=basic --window-position=0,0 "$@"
}

debian() {
    [[ $PWD =~ ^"$HOME"/workspaces/[^/]+ ]] || ! echo "debian: run this inside ~/workspaces/<project>" >&2 || return

    [ -x "$PREFIX/bin/proot-distro" ] || pkg install -y proot-distro || return
    [ -n "$(proot-distro list -q | grep -x debian)" ] || {
        proot-distro install mcr.microsoft.com/devcontainers/base:debian --name debian || return
        proot-distro login debian -- bash -c '
            apt update &&
            apt upgrade -y &&
            apt install -y build-essential python3-full default-jdk gh &&

            echo "export PATH=\$HOME/.local/bin:\$PATH" >> ~/.bashrc &&
            \. ~/.bashrc &&

            curl -fsSL https://deb.nodesource.com/setup_lts.x | bash &&
            apt install -y nodejs &&

            curl -fsSL https://claude.ai/install.sh | bash &&
            echo "export CLAUDE_CONFIG_DIR=\$HOME/.claude" >> ~/.bashrc
        ' || {
            proot-distro remove debian
            return 1
        }
    }

    mkdir -p "$BASH_REMATCH/.ssh" "$BASH_REMATCH/.claude" "$BASH_REMATCH/.config" "$PREFIX/tmp/.X11-unix"
    [ "$1" != -- ] || set -- -- bash -lc 'env "$@"' bash "${@:2}"
    proot-distro login --isolated --shared-x11 --env DISPLAY=":$(stat -c %i "$BASH_REMATCH")" --env CHROME_DEVTOOLS_SESSION_ID=$$ \
        --bind "$BASH_REMATCH:${BASH_REMATCH#"$HOME"}" \
        --bind "$BASH_REMATCH/.ssh:/root/.ssh" \
        --bind "$BASH_REMATCH/.claude:/root/.claude" \
        --bind "$BASH_REMATCH/.config:/root/.config" \
        --work-dir "${PWD#"$HOME"}" debian "$@"
}

termux-x11() (
    [[ $PWD =~ ^"$HOME"/workspaces/[^/]+ ]] || ! echo "termux-x11: run this inside ~/workspaces/<project>" >&2 || return
    [ -n "$1" ] || ! echo "termux-x11: needs an app" >&2 || return
    [ -z "$(pgrep -f -- "-tag ${BASH_REMATCH##*/} --")" ] || ! echo "termux-x11: already open in this workspace" >&2 || return

    [ -x "$PREFIX/bin/termux-x11" ] || {
        pkg install -y x11-repo || return
        pkg install -y termux-x11-nightly pulseaudio || return
        [ "$(getprop ro.hardware.egl)" != adreno ] || pkg install -y mesa-vulkan-icd-freedreno || return
    }

    trap 'am broadcast -a com.termux.x11.ACTION_STOP -p com.termux.x11 --es document_tag "${BASH_REMATCH##*/}"' EXIT
    pulseaudio --start --exit-idle-time=-1 || return
    am start --user 0 -n com.termux.x11/com.termux.x11.MainActivity -d "${BASH_REMATCH##*/}" || return
    sleep 1
    export TERMUX_X11_SIZE="${TERMUX_X11_SIZE:-1280x1024}"
    timeout 10 termux-x11-preference displayResolutionMode:custom displayResolutionCustom:"$TERMUX_X11_SIZE"
    command termux-x11 ":$(stat -c %i "$BASH_REMATCH")" -tag "${BASH_REMATCH##*/}" -- "$@"
)

main </dev/tty
