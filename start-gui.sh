#!/usr/bin/env bash
# ==============================================================================
# noVNC Desktop for GitHub Codespaces (auto-start friendly)
# Starts an XFCE desktop streamed to your browser via noVNC on port 6080.
# ==============================================================================
set -Eeuo pipefail

VIEWER_PORT="${VIEWER_PORT:-6080}"
VIEWER_PATH="${VIEWER_PATH:-vnc_lite.html}"
VIEWER_PATH="${VIEWER_PATH#/}"
LOG_FILE="/tmp/start-gui-$(date +%m%d%y%H%M%S%3N).log"
GUI_ENV_FILE="/tmp/gui.env"

cleanup() {
  rm -f "$GUI_ENV_FILE"
  pkill -f "Xvfb :1" 2>/dev/null || true
  pkill -f "x11vnc -display :1" 2>/dev/null || true
  pkill -f "websockify.*${VIEWER_PORT}" 2>/dev/null || true
  pkill -f "startxfce4" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

# Install only if missing (fast path when postCreateCommand already ran)
if ! command -v Xvfb >/dev/null 2>&1 || ! command -v x11vnc >/dev/null 2>&1 || ! command -v websockify >/dev/null 2>&1; then
  echo "==> Installing dependencies (Xvfb, XFCE, VNC, noVNC)..."
  sudo apt-get update -y >/dev/null
  sudo apt-get install -y xvfb x11vnc fluxbox websockify novnc xfce4 xfce4-goodies >/dev/null
fi

echo "==> Cleaning old sessions..."
cleanup
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true
sleep 1

echo "==> Starting GUI services..."
export DISPLAY=:1
echo "export DISPLAY=:1" > "$GUI_ENV_FILE"

# Virtual framebuffer (the "screen")
Xvfb :1 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset >>"$LOG_FILE" 2>&1 &
sleep 2

# Window manager
startxfce4 >>"$LOG_FILE" 2>&1 &

# VNC server (localhost only - never expose 5900)
x11vnc \
  -display :1 \
  -nopw \
  -forever \
  -shared \
  -rfbport 5900 \
  -listen 127.0.0.1 \
  -quiet \
  >>"$LOG_FILE" 2>&1 &

# noVNC bridge (browser-facing)
websockify \
  --web=/usr/share/novnc \
  "$VIEWER_PORT" \
  127.0.0.1:5900 \
  >>"$LOG_FILE" 2>&1 &

sleep 2

# Build the access URL
if [ -n "${CODESPACE_NAME:-}" ]; then
  DOMAIN="${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
  URL="https://${CODESPACE_NAME}-${VIEWER_PORT}.${DOMAIN}/vnc_lite.html?autoconnect=1&resize=scale"
else
  URL="http://localhost:${VIEWER_PORT}/vnc_lite.html?autoconnect=1&resize=scale"
fi

echo
echo "============================================================"
echo "  GUI desktop is ready"
echo "============================================================"
echo
echo "  Open this URL in a new browser tab:"
echo "  $URL"
echo
echo "  (Or use the Ports tab -> globe icon next to port ${VIEWER_PORT}.)"
echo
echo "  To run GUI apps in another terminal:"
echo "  source \"$GUI_ENV_FILE\""
echo "  python3 your_script.py   # or firefox, etc."
echo
echo "  Logs: tail -f $LOG_FILE"
echo "============================================================"
echo

# Keep the script alive so services stay running
wait
