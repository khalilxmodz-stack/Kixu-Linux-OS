# Launch Kixu Terminal Studio automatically on the primary live consoles.
# This file is sourced by /etc/profile for the auto-logged-in live user.

[ -t 0 ] && [ -t 1 ] || return 0

case "$(tty 2>/dev/null)" in
    /dev/tty0|/dev/tty1|/dev/ttyS0) ;;
    *) return 0 ;;
esac

[ "${KIXU_AUTOSTART_STARTED:-0}" = 1 ] && return 0
KIXU_AUTOSTART_STARTED=1
export KIXU_AUTOSTART_STARTED

if [ -x /usr/local/bin/kixu ]; then
    printf "\\nKIXU TERMINAL STUDIO: starting...\\n"
    /usr/local/bin/kixu
fi
