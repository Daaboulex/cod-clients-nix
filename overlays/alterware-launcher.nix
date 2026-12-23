{
  meta = {
    reason = "nixpkgs removed alterware-launcher because its GitHub repository is archived; the project moved to git.alterware.dev and the AlterWare clients still update through the launcher";
    upstream = "https://github.com/NixOS/nixpkgs/pull/601007";
  };
  dropWhen = pkgs: (builtins.tryEval pkgs.alterware-launcher.drvPath).success;
  overlay = final: _prev: {
    alterware-launcher = final.callPackage (
      {
        lib,
        fetchFromGitea,
        rustPlatform,
        openssl,
        pkg-config,
      }:
      rustPlatform.buildRustPackage (finalAttrs: {
        pname = "alterware-launcher";
        version = "0.11.6";

        src = fetchFromGitea {
          domain = "git.alterware.dev";
          owner = "alterware";
          repo = "alterware-launcher";
          rev = "v${finalAttrs.version}";
          hash = "sha256-cJ5JRFXmy3/OKgEX/A5KOkNV3TiRXpZlgEdWJJTghhE=";
        };

        cargoHash = "sha256-O1Amsc0DwKwe1rgElQSWME9b92WsOin3urvme7EqJYg=";

        buildInputs = [ openssl ];
        nativeBuildInputs = [ pkg-config ];

        env.OPENSSL_NO_VENDOR = true;

        meta = {
          description = "Official launcher for AlterWare Call of Duty mods";
          homepage = "https://alterware.dev";
          downloadPage = "https://git.alterware.dev/alterware/alterware-launcher";
          license = lib.licenses.gpl3Only;
          mainProgram = "alterware-launcher";
          platforms = lib.platforms.linux;
        };
      })
    ) { };
  };
}
