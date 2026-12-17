# Omarchy Wi-Fi Passwords

Edit saved Wi-Fi passwords on known NetworkManager profiles right from the Omarchy bar — without forgetting and rejoining the network.

![Preview](preview.png)

> **Styling:** The popup panel uses a Financial Times-inspired look — paper `#fff1e5`, cards `#fff7ef`, ink `#33302e`, muted `#66605c`, claret `#990f3d`, teal `#0d7680`, rules `#ccc1b7`, and Georgia display headings with clean rules. The bar widget itself stays tasteful and theme-aware, and theme status colours are kept for urgent semantics. `preview.png` predates this restyle and is stale until it is recaptured on Omarchy; there is no preview-generation script in this repo.

## Why

When a saved Wi-Fi profile holds an outdated or mistyped password, Omarchy's built-in network panel only lets you reconnect with the stale PSK or Forget and rejoin the SSID. This plugin gives every known Wi-Fi profile a direct **Edit Password** action (with optional instant reconnect).

## Features

- **List all saved Wi-Fi profiles**: Distinguishes currently active connections from saved, disconnected profiles.
- **Direct Edit Password action**: Update `802-11-wireless-security.psk` in place without losing static IP, DNS, or autoconnect profile settings.
- **Optional reconnect after save**: Immediately brings the updated connection up via NetworkManager.
- **Security-first credential handling**: Passwords are never passed in `argv` (never visible in `ps` or `/proc/<pid>/cmdline`). QML pipes the new password over `stdin` to the CLI, which passes it over `stdin` to `nmcli connection edit uuid <uuid>`. Strict UUID and WPA-PSK validation prevents control-character injection, and passwords are never logged or written to plugin state files.

## Installation

```bash
omarchy plugin add https://github.com/sumoward/omarchy-wifi-passwords
```

Or install locally from a clone:

```bash
./install.sh
```

## CLI Usage

```bash
omarchy-wifi-passwords status
omarchy-wifi-passwords status --json
omarchy-wifi-passwords set-password --uuid <uuid> --reconnect
printf '%s\n' "$NEW_PSK" | omarchy-wifi-passwords set-password --uuid <uuid> --stdin --reconnect
omarchy-wifi-passwords connect --uuid <uuid>
omarchy-wifi-passwords autoconnect --uuid <uuid> on
```

## Removal

```bash
omarchy plugin remove sumoward.wifi-passwords
```

## Development

```bash
make check
```

## Documentation

- Wiki seed (to be published to the GitHub wiki): [wiki/Home.md](wiki/Home.md); once published: https://github.com/sumoward/omarchy-wifi-passwords/wiki
- Contributing: [CONTRIBUTING.md](CONTRIBUTING.md)
- Security: [SECURITY.md](SECURITY.md)
- Code of conduct: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)

## Licence

MIT — see [LICENSE](LICENSE).

## Styling

Financial Times look and feel: salmon paper (`#fff1e5`), dark ink (`#33302e`), claret (`#990f3d`) and teal (`#0d7680`) accents, clean rules and serif display headings. Status colours for warnings/errors are retained. Preview images may need recapture on Omarchy to reflect the current styling.
