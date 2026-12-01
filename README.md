# Codespaces + noVNC Desktop

Free cloud desktop (XFCE) streamed to your browser via noVNC, running in GitHub Codespaces. Auto-starts on open.

## Use it
1. Open this repo in a Codespace (Code → Codespaces → Create).
2. Wait ~2–3 min for the build.
3. Open the **Ports** tab → port `6080` → click the globe icon 🌐.
4. Desktop loads in a new tab.

Desktop URL pattern:
```
https://<codespace-name>-6080.app.github.dev/vnc_lite.html?autoconnect=1&resize=scale
```

## Run apps
In a Codespace terminal:
```
source /tmp/gui.env
firefox &
python3 your_script.py
```

## Troubleshooting
- Port 6080 missing → wait for build; check `tail -f /tmp/gui-start.log`
- Port is "Private" → right-click → Port Visibility → Public
- Black screen → wait 10 s, refresh; check `tail -f /tmp/start-gui-*.log`
- Auto-start didn't run → terminal: `./start-gui.sh`
- Permission denied → `chmod +x start-gui.sh`

## Notes
- Free tier: 60 core-hours/month. Auto-stops after 30 min idle.
- Files persist across restarts (15 GB storage).
- Use for dev/testing only (GitHub AUP). No sound (no audio device).
- Clipboard: use the noVNC side panel.
