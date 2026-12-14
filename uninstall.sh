#!/bin/bash
set -euo pipefail

bin=$HOME/.local/bin/omarchy-wifi-passwords
program=$HOME/.local/share/omarchy-wifi-passwords/omarchy-wifi-passwords
plugin=sumoward.wifi-passwords

if [[ -L $bin && $(readlink -- "$bin") == "$program" ]]; then
  rm -f -- "$bin" "$program"
  rmdir -- "${program%/*}" 2>/dev/null || true
fi

if [[ -e $HOME/.config/omarchy/plugins/$plugin ]]; then
  omarchy plugin remove "$plugin" --yes
fi

printf 'Removed Omarchy Wi-Fi Passwords.\n'
