#!/bin/bash
# usage: tools/export_web.sh <path to the Godot console executable>
# Exports the web build and adds the co-op files (guest page, WebRTC and QR libraries)
# that live outside the Godot project in web_extra/.
set -e
cd "$(dirname "$0")/.."
"$1" --headless --path . --export-release "Web" build/web/index.html
cp web_extra/join.html web_extra/mp_host.js web_extra/peerjs.min.js web_extra/qrcode.js build/web/
echo "web build ready in build/web"
