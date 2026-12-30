{ jail, pkgs }:
let
  program = pkgs.runCommand "windows-program" { nativeBuildInputs = [ pkgs.zig ]; } ''
    mkdir "$out"
    export ZIG_GLOBAL_CACHE_DIR=$TMPDIR/zig
    zig cc -target x86_64-windows-gnu -Wall -Werror -O2 -Wl,--subsystem,windows ${./windows-program.c} -o "$out/program.exe" -ld3d11
  '';

  launcher = pkgs.callPackage ./default.nix { inherit jail; } {
    name = "program";
    desktopName = "Windows program";
    winetricks = [
      "corefonts"
      "vcrun2008"
    ];
    acquire = ''
      run="$state/program.exe"
      install -m755 ${program}/program.exe "$run"
    '';
  };
in
{
  inherit pkgs;
  check = false;
  desktops = [ "sway" ];
  nodes.machine = {
    environment.systemPackages = [ launcher ];
    virtualisation = {
      cores = 4;
      memorySize = 8192;
      diskSize = 12288;
    };
  };
  testScript = ''
    import json
    from datetime import timedelta

    HOME = "/home/alice"
    LIBRARY = f"{HOME}/.local/share/Steam/steamapps/common/Game"
    PROGRAM = r"steam_app|program\.exe"

    desktop.ready()
    desktop.run(f"mkdir -p {LIBRARY} && echo data > {LIBRARY}/file && echo private > {HOME}/private")

    with subtest("umu, Proton and the Steam Runtime start a Windows program inside the sandbox"):
        desktop.start("cod-program")
        desktop.wait_for_window(PROGRAM, timeout=1800)

    with subtest("it has Direct3D, reads the Steam library, and sees nothing of the home"):
        report = json.loads(machine.succeed(f"cat {HOME}/.local/share/cod-clients/program/report.json"))
        assert report == {
            "reads_the_home": False,
            "reads_the_library": True,
            "writes_the_library": False,
            "has_direct3d": True,
        }, report

    with subtest("closing it ends the sandbox and leaves nothing behind"):
        desktop.close(PROGRAM)
        desktop.wait_until_closed(PROGRAM)
        machine.wait_until_fails("pgrep -u alice -f cod-sandbox", timeout=timedelta(minutes=2))
        machine.fail("ls -d /tmp/tmp.*/socket")
  '';
}
