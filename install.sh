#!/usr/bin/env bash
set -euo pipefail
app="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/app"
link="$HOME/.config/quickshell/pinboard"

command -v qs >/dev/null || { echo "Install Quickshell first: sudo pacman -S quickshell" >&2; exit 1; }
if [[ -e $link && ! -L $link ]]; then
    echo "$link is a real folder, not a link. Move it away first." >&2
    exit 1
fi
mkdir -p "${link%/*}"
ln -sfn "$app" "$link"
echo "Linked $link"
