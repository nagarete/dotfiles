#!/bin/bash
# Start Ardia only once the shell's notification server is on the session bus.
# If Ardia starts first, Chromium falls back to the XDG portal for web notifications
# for its whole run, and WhatsApp cards lose the app name ("web.whatsapp.com" in the text).
for _ in $(seq 1 60); do
  busctl --user status org.freedesktop.Notifications >/dev/null 2>&1 && break
  sleep 0.5
done
sleep 1
exec /usr/bin/ardia "$@"
