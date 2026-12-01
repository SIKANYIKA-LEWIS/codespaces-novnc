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
WORKSPACE_DIR="$(cd "$(dirname "$0")" && pwd)"

# Kill any previous instance
pkill -f "websockify.*${VIEWER_PORT}" 2>/dev/null || true
pkill -f "x11vnc -display :1" 2>/dev/null || true
pkill -f "Xvfb :1" 2>/dev/null || true
pkill -f "startxfce4" 2>/dev/null || true
sleep 1
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1 2>/dev/null || true

# Install only if missing
MISSING=0
for bin in Xvfb x11vnc websockify startxfce4; do
  command -v "$bin" >/dev/null 2>&1 || MISSING=1
done
if [ "$MISSING" = "1" ]; then
  echo "==> Installing dependencies (this may take 2-3 min)..."
  SUDO=""
  command -v sudo >/dev/null 2>&1 && SUDO="sudo"
  $SUDO apt-get update -y 2>&1 | tail -3
  $SUDO apt-get install -y xvfb x11vnc fluxbox websockify novnc xfce4 xfce4-goodies 2>&1 | tail -10
  echo "==> Install finished"
fi

echo "==> Starting GUI services..." | tee -a "$LOG_FILE"

export DISPLAY=:1
echo "export DISPLAY=:1" > "$GUI_ENV_FILE"

# Virtual framebuffer
Xvfb :1 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset >>"$LOG_FILE" 2>&1 &
sleep 3

# Window manager
startxfce4 >>"$LOG_FILE" 2>&1 &
sleep 2

# VNC server (localhost only)
x11vnc \
  -display :1 \
  -nopw \
  -forever \
  -shared \
  -rfbport 5900 \
  -listen 127.0.0.1 \
  -quiet \
  >>"$LOG_FILE" 2>&1 &
sleep 2

# noVNC bridge
websockify \
  --web=/usr/share/novnc \
  "$VIEWER_PORT" \
  127.0.0.1:5900 \
  >>"$LOG_FILE" 2>&1 &
sleep 2

# Verify
if pgrep -f "websockify.*${VIEWER_PORT}" >/dev/null 2>&1; then
  echo "==> OK: websockify running on port ${VIEWER_PORT}" | tee -a "$LOG_FILE"
else
  echo "==> ERROR: websockify failed to start. Check $LOG_FILE" | tee -a "$LOG_FILE"
  cat "$LOG_FILE" | tail -20
  exit 1
fi

# Build URL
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
echo "  Open this URL:"
echo "  $URL"
echo
echo "  Or: Ports tab -> globe icon next to port ${VIEWER_PORT}"
echo
echo "  Run GUI apps: source /tmp/gui.env ; firefox &"
echo "  Logs: tail -f $LOG_FILE"
echo "============================================================"
echo

wait
