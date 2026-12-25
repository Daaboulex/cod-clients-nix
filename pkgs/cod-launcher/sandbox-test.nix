{ jail, pkgs }:
let
  standInForTheGame = pkgs.writeShellApplication {
    name = "umu-run";
    runtimeInputs = [
      pkgs.bubblewrap
      pkgs.coreutils
      pkgs.findutils
      pkgs.jq
      pkgs.procps
      pkgs.systemd
    ];
    text = ''
      answer() { if "$@" >/dev/null 2>&1; then echo true; else echo false; fi; }

      case "$1" in
      reg | regedit)
        answer test -e "$HOME/private" >"$(dirname "$WINEPREFIX")/setup-reaches-the-home"
        exit 0
        ;;
      esac

      library="$HOME/.local/share/Steam/steamapps/common/Game"

      home=$(find "$HOME" -mindepth 1 -maxdepth 4 -printf '%P\n' | LC_ALL=C sort)
      touch "$HOME/left-in-the-home" "$(dirname "$WINEPREFIX")/left-in-its-own-folder"

      jq --null-input --compact-output \
        --arg home "$home" \
        --argjson reads_the_library "$(answer grep -qx data "$library/file")" \
        --argjson writes_the_library "$(answer touch "$library/changed")" \
        --argjson sees_the_machines_processes "$(answer pgrep -x systemd)" \
        --argjson asks_the_service_manager "$(answer busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager GetUnit s default.target)" \
        --argjson starts_a_container "$(answer bwrap --unshare-user --ro-bind / / --tmpfs /tmp true)" \
        --argjson finds_the_time_zones "$(answer test -e /etc/zoneinfo/UTC)" \
        '$ARGS.named | .home |= split("\n")'
    '';
  };

  launcherWith = pkgs.callPackage ./default.nix {
    inherit jail;
    umu-launcher = standInForTheGame;
  };
  launcher = launcherWith {
    name = "probe";
    desktopName = "Probe";
    protonPath = "${pkgs.writeTextDir "proton" ""}";
    acquire = ''
      run="$state/probe.exe"
      touch "$run"
    '';
  };
in
{
  inherit pkgs;
  nodes.machine = {
    users.users.alice = {
      isNormalUser = true;
      uid = 1000;
      linger = true;
    };
    environment.systemPackages = [ launcher ];
  };
  testScript = ''
    import json

    HOME = "/home/alice"
    LIBRARY = f"{HOME}/.local/share/Steam/steamapps/common/Game"


    SESSION = "XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"


    def as_alice(command):
        return machine.succeed(f"su - alice -c '{command}'")


    def what_the_game_sees(environment=""):
        return json.loads(as_alice(f"{SESSION} {environment} cod-probe").splitlines()[-1])


    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("default.target", "alice")
    as_alice(f"mkdir -p {LIBRARY} && echo data > {LIBRARY}/file && echo private > private")

    with subtest("the home holds the client's folders and the Steam library, and nothing else"):
        inside = what_the_game_sees()
        assert inside["home"] == [
            ".local",
            ".local/share",
            ".local/share/Steam",
            ".local/share/Steam/steamapps",
            ".local/share/cod-clients",
            ".local/share/cod-clients/probe",
            ".local/share/umu",
        ], inside

    with subtest("the Steam library can be read and not changed"):
        assert inside["reads_the_library"], inside
        assert not inside["writes_the_library"], inside

    with subtest("only what is written to the client's own folder stays"):
        machine.succeed(f"test -e {HOME}/.local/share/cod-clients/probe/left-in-its-own-folder")
        machine.fail(f"test -e {HOME}/left-in-the-home")

    with subtest("the steps that prepare the Windows folder run inside as well"):
        machine.succeed(f"grep -qx false {HOME}/.local/share/cod-clients/probe/setup-reaches-the-home")

    with subtest("the machine's processes are out of sight, and a container starts inside"):
        assert not inside["sees_the_machines_processes"], inside
        assert inside["starts_a_container"], inside

    with subtest("the time zones, without which the Steam Runtime does not start, are inside"):
        assert inside["finds_the_time_zones"], inside

    with subtest("the user's service manager, which could start anything outside, does not answer"):
        assert not inside["asks_the_service_manager"], inside

    with subtest("the same game without the sandbox reaches all of it"):
        outside = what_the_game_sees("COD_SANDBOX=0")
        assert "private" in outside["home"], outside
        assert outside["writes_the_library"], outside
        assert outside["sees_the_machines_processes"], outside
        assert outside["asks_the_service_manager"], outside
  '';
}
