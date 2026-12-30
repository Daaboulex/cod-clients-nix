{
  description = "Community Call of Duty clients packaged for NixOS - Home Manager launcher module (umu + Proton + bubblewrap)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    std = {
      url = "github:Daaboulex/nix-packaging-standard/release";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.git-hooks.follows = "git-hooks";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    let
      inherit (inputs.std.lib) jail;
      homeModule = inputs.nixpkgs.lib.modules.importApply ./hm-module.nix { inherit jail; };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        inputs.std.flakeModules.base
        {
          perSystem.std.option-reference = {
            "Home Manager module" = homeModule;
          };
        }
      ];

      flake.homeModules.default = homeModule;
      flake.homeModules.cod-clients = homeModule;

      flake.overlays.default = inputs.nixpkgs.lib.composeManyExtensions [
        inputs.self.overlays.probe
        (import ./fixes.nix inputs.nixpkgs.lib)
      ];

      flake.overlays.probe =
        _final: prev:
        let
          clients = (prev.callPackage ./pkgs/cod-launcher/clients.nix { inherit jail; }) { };
        in
        {
          cod-plutonium = clients.plutonium;
          cod-t7x = clients.t7x;
          cod-h1 = clients.h1;
          cod-h2 = clients.h2;
          cod-steamlink = clients.steamlink;
          cod-steam-add = clients.steamadd;
          cod-steam-native = clients.steamnative;
          cod-cleanops = clients.cleanops;
          cod-iw5 = clients.iw5;
          cod-iw6 = clients.iw6;
          cod-s1 = clients.s1;
          cod-iw2 = clients.iw2;
          cod-hmw = clients.hmw;
          cod-boiii = clients.boiii;
          cod-cblauncher = clients.cblauncher;
          cod-proton = clients.protonpicker;
        };

      perSystem =
        { system, ... }:
        let
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [ inputs.self.overlays.default ];
          };
        in
        {
          _module.args.pkgs = pkgs;

          packages.cod-plutonium = pkgs.cod-plutonium;
          packages.cod-t7x = pkgs.cod-t7x;
          packages.cod-h1 = pkgs.cod-h1;
          packages.cod-h2 = pkgs.cod-h2;
          packages.cod-steamlink = pkgs.cod-steamlink;
          packages.cod-steam-add = pkgs.cod-steam-add;
          packages.cod-steam-native = pkgs.cod-steam-native;
          packages.cod-cleanops = pkgs.cod-cleanops;
          packages.cod-iw5 = pkgs.cod-iw5;
          packages.cod-iw6 = pkgs.cod-iw6;
          packages.cod-s1 = pkgs.cod-s1;
          packages.cod-iw2 = pkgs.cod-iw2;
          packages.cod-hmw = pkgs.cod-hmw;
          packages.cod-boiii = pkgs.cod-boiii;
          packages.cod-cblauncher = pkgs.cod-cblauncher;
          packages.cod-proton = pkgs.cod-proton;
          packages.default = pkgs.cod-plutonium;

          checks.module-eval-hm = inputs.std.lib.homeModuleCheck {
            inherit (inputs) nixpkgs home-manager;
            inherit system;
            module = homeModule;
            config.programs.cod-clients =
              let
                tuned = {
                  enable = true;
                  extraWinetricks = [ "mf" ];
                  extraArgs = [ "-someflag" ];
                  env.PROTON_LOG = "1";
                };
                installedAt = option: tuned // { ${option} = "/games/probe"; };
              in
              {
                enable = true;
                maxFps = 117;
                protonPaths.s1 = "/probe-proton";
                desktopEntries.boiii = false;
                plutonium = tuned // {
                  dotnet = true;
                };
                t7x = installedAt "blackOps3Dir";
                h1 = installedAt "mwrDir";
                h2 = installedAt "mw2crDir";
                hmw = installedAt "mwrDir";
                boiii = installedAt "blackOps3Dir";
                alterware = inputs.nixpkgs.lib.genAttrs [ "iw5" "iw6" "s1" "iw2" ] (_: installedAt "gameDir");
                cblauncher = tuned // {
                  gameDirs = [ "/tmp/cb-games" ];
                  gameSettings."iw5mp.exe" = {
                    registry."".Version = "win7";
                    dxvk = "d3d9.maxFrameRate = 240";
                  };
                  subProton."probe.exe" = {
                    protonPath = "/probe-proton";
                    gameDir = "/tmp/cb-games/probe";
                    env.PROTON_ENABLE_WAYLAND = "1";
                  };
                  subProton."iw3mp.exe".protonPath = "/probe-proton";
                };
                steamAdd.enable = true;
                steamNative.enable = true;
                steamLink.enable = true;
                cleanops.enable = true;
              };
          };

          checks.sub-proton-build =
            ((pkgs.callPackage ./pkgs/cod-launcher/clients.nix { inherit jail; }) {
              cblauncherSubProton."probe.exe" = {
                protonPath = "/probe-proton";
                gameDir = "/probe-games";
              };
            }).cblauncher;

          std.vm = {
            sandbox = import ./pkgs/cod-launcher/sandbox-test.nix { inherit jail pkgs; };
            windows-program = import ./pkgs/cod-launcher/windows-program-test.nix { inherit jail pkgs; };
          };

          checks.newest-proton-fits-the-machine =
            let
              launcher =
                ((pkgs.callPackage ./pkgs/cod-launcher/clients.nix { inherit jail; }) { protonPath = "steam"; })
                .plutonium;
            in
            pkgs.runCommand "newest-proton-fits-the-machine" { nativeBuildInputs = [ launcher ]; } ''
              export HOME=$TMPDIR
              tools=$HOME/.steam/root/compatibilitytools.d
              for built_for in x86_64 aarch64; do
                mkdir -p "$tools/$built_for"
                touch "$tools/$built_for/proton"
              done
              echo '"require_tool_appid" "1628350"' >"$tools/x86_64/toolmanifest.vdf"
              echo '"require_tool_appid" "4185400"' >"$tools/aarch64/toolmanifest.vdf"
              rm -r "$tools/$(uname -m)"
              ! cod-plutonium >said 2>&1
              cat said
              grep "no valid Proton" said
              touch "$out"
            '';

          checks.steam-add-logic =
            let
              py = pkgs.python3.withPackages (ps: [ ps.vdf ]);
            in
            pkgs.runCommand "steam-add-logic" { nativeBuildInputs = [ py ]; } ''
              python3 ${./pkgs/cod-launcher/steam-add-test.py} ${./pkgs/cod-launcher/steam-add.py}
              touch $out
            '';

          checks.steam-native-logic =
            let
              py = pkgs.python3.withPackages (ps: [ ps.vdf ]);
            in
            pkgs.runCommand "steam-native-logic" { nativeBuildInputs = [ py ]; } ''
              python3 ${./pkgs/cod-launcher/steam-native-test.py} ${./pkgs/cod-launcher/steam-native.py}
              touch $out
            '';
        };
    };
}
