# iroh-proxy-monitor

A COSMIC tray icon for [iroh-proxy](https://github.com/mr-karan/iroh-proxy). It shows whether the laptop reaches
the homelab directly, over the relay, or not at all.
Written in [Blood](https://blood-lang.org).

![The dropdown stuck on the relay in dark mode, and direct in light mode](docs/screenshot.png)

- **Icon:** a straight line is direct, a bent line is the relay, a cross is down. A red dot means stuck.
- **Stuck:** more than a minute on the relay without a direct route. Reconnecting does not reset the minute,
  and time offline or asleep does not count. You get one notification each time.
- **Restart:** always asks first and says how many open connections it cuts.

## Run

```sh
nix run .                       # the real connection
nix run . -- --scene stuck      # made-up data; see --help for the other scenes
nix run . -- --scene stuck --snap stuck.png
```

It reads `$XDG_RUNTIME_DIR/iroh-proxy/status.sock` every two seconds and keeps seven days of history in
`~/.local/state/iroh-proxy-monitor/history`. When it starts, it fills in what it missed from the journal of the
`iroh-proxy` user service. The server ID is never stored or shown.

## Install

With Home Manager, import `homeModules.default` and set `services.iroh-proxy-monitor.enable = true`.

## Develop

```sh
nix develop
blood test
blood build -o monitor
```

`nix build` runs the tests too. After changing `package.lock`, update `outputHash` in `nix/package.nix`.

| Folder | What is in it |
|---|---|
| `src/link` | Reading the status and journal, deciding "stuck", history |
| `src/panel` | The dropdown and COSMIC's colours |
| `src/tray`, `src/dbus` | The tray icon, its menu, and the D-Bus connection |

COSMIC does not tell tray apps where their icon is, so the dropdown opens at the top right.

## Licence

[MIT](LICENSE)
