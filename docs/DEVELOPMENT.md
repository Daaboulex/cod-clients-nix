# Development

## Commands

```bash
nix develop
nix fmt
nix build .#cod-plutonium
nix build .#cod-t7x
nix build .#cod-steamlink
nix flake check
```

- `nix develop` enters the dev shell, which carries the git hooks and the nil
  language server.
- `nix fmt` formats the Nix files with nixfmt-rfc-style.
- `nix build .#<name>` builds one launcher or helper. Every `cod-*` command is
  a package of the same name, and `default` is `cod-plutonium`.
- `nix flake check` runs the evaluation, the builds, std-conformance and the
  module evaluation.

## Checks this flake declares

| Check | What it covers |
|---|---|
| `module-eval-hm` | Evaluates the Home Manager module with every client and helper enabled |
| `sub-proton-build` | Builds CB Launcher with a `cblauncher.subProton` entry |
| `newest-proton-fits-the-machine` | Starts a launcher with `protonPath = "steam"` where Steam has only a Proton for another processor, which it must refuse |
| `vm-sandbox` | Boots a virtual machine and starts a launcher in its sandbox, with a stand-in for the game that reports what it can reach: the home, the Steam library, the machine's processes, the user's service manager, a controller and a keyboard made in software |
| `steam-add-logic` | Runs `pkgs/cod-launcher/steam-add-test.py` against `steam-add.py` |
| `steam-native-logic` | Runs `pkgs/cod-launcher/steam-native-test.py` against `steam-native.py` |

One more test needs the network, so no CI run starts it. It opens a small
Windows program with the real umu, Proton and Steam Runtime inside the sandbox,
and asks it what it can read and whether it has Direct3D:

```bash
nix build .#vm.windows-program-sway.driver && ./result/bin/nixos-test-driver
```

## Platform and inputs

The flake builds for `x86_64-linux` and `aarch64-linux` and follows nixpkgs
`nixos-unstable`. The clients are x86 Windows programs on both. On aarch64
GE-Proton's own ARM build translates them, in Valve's ARM runtime.

## CI

CI runs from [ci.yml](../.github/workflows/ci.yml). The scheduled lock refresh
runs from [maintenance.yml](../.github/workflows/maintenance.yml). The
workflows and what the standard supplies are described in
[ARCHITECTURE.md](../ARCHITECTURE.md), which also has the steps for adding a
client.
