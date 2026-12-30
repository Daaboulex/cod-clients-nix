{
  jail,
  pkgs,
  umu-launcher,
}:
let
  inSandbox = jail {
    inherit pkgs;
    basePermissions =
      combinators: with combinators; [
        (unsafe-add-raw-args "--proc /proc --dev /dev --tmpfs /tmp")
        (readonly "/nix/store")
      ];
  };
in
inSandbox "cod-sandbox" umu-launcher (
  combinators:
  with combinators;
  [
    (share-ns "net")
    (share-ns "ipc")
    (add-runtime ''
      ${import ./steam-resolve.nix}
      runtime_dir="''${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set, so there is no session to attach to}"
      state=$(dirname "$WINEPREFIX")

      reads() {
        RUNTIME_ARGS+=(--ro-bind-try "$1" "$1")
      }
      writes() {
        RUNTIME_ARGS+=(--bind-try "$1" "$1")
      }
      uses() {
        RUNTIME_ARGS+=(--dev-bind-try "$1" "$1")
      }

      for node in /dev/dri /dev/ntsync /dev/nvidiactl /dev/nvidia-modeset /dev/nvidia-uvm /dev/nvidia-uvm-tools /dev/nvidia[0-9]*; do
        uses "$node"
      done

      hardware_or_gamepad() {
        local device="/sys/class/input/''${1##*/}" joystick
        if [[ $(readlink -f "$device") != */devices/virtual/* ]]; then
          return 0
        fi
        for joystick in "$device/device"/js*; do
          if [ -e "$joystick" ]; then
            return 0
          fi
        done
        return 1
      }

      RUNTIME_ARGS+=(--tmpfs /dev/input)
      only_virtual=1
      for node in /dev/input/event* /dev/input/js* /dev/input/mouse*; do
        if [ -e "$node" ] && hardware_or_gamepad "$node"; then
          uses "$node"
          only_virtual=0
        fi
      done
      if [ "$only_virtual" = 1 ]; then
        uses /dev/input
      fi
      for node in /dev/hidraw*; do
        for gamepad in "/sys/class/hidraw/''${node##*/}/device"/input/input*/js*; do
          if [ -e "$gamepad" ]; then
            uses "$node"
            break
          fi
        done
      done

      writes "$runtime_dir/pipewire-0"
      writes "$runtime_dir/pulse/native"
      if [ -n "''${WAYLAND_DISPLAY:-}" ]; then
        writes "$runtime_dir/$WAYLAND_DISPLAY"
      fi
      if [ -n "''${DISPLAY:-}" ]; then
        reads /tmp/.X11-unix
      fi
      if [ -n "''${XAUTHORITY:-}" ]; then
        reads "$XAUTHORITY"
      fi

      reads "$PROTONPATH"
      writes "$state"
      writes "''${XDG_DATA_HOME:-$HOME/.local/share}/umu"

      mkdir -p "$state/steam-shadercache"
      while IFS= read -r library; do
        reads "$library/steamapps"
        if [ -d "$library/steamapps/shadercache" ]; then
          RUNTIME_ARGS+=(--bind "$state/steam-shadercache" "$library/steamapps/shadercache")
        fi
      done < <(list_steam_libraries)
      while IFS= read -r root; do
        for folder in linux64 linux32 ubuntu12_64 ubuntu12_32; do
          reads "$root/$folder"
        done
      done < <(_steam_roots)
      reads "$HOME/.steam/sdk64"
      reads "$HOME/.steam/sdk32"

      while IFS= read -r folder; do
        if [ -n "$folder" ]; then
          reads "$folder"
        fi
      done <<<"''${COD_READS:-}"
      while IFS= read -r folder; do
        if [ -n "$folder" ]; then
          writes "$folder"
        fi
      done <<<"''${COD_WRITES:-}"
    '')
    (unsafe-add-raw-args ''--tmpfs "$XDG_RUNTIME_DIR" --chdir "$PWD"'')
    (session-bus {
      call = [
        "org.freedesktop.portal.Desktop=org.freedesktop.portal.OpenURI.OpenURI@/org/freedesktop/portal/desktop"
      ];
    })
  ]
  ++ map try-readonly [
    "/etc/alsa"
    "/etc/asound.conf"
    "/etc/egl"
    "/etc/fonts"
    "/etc/group"
    "/etc/hosts"
    "/etc/localtime"
    "/etc/machine-id"
    "/etc/nsswitch.conf"
    "/etc/os-release"
    "/etc/passwd"
    "/etc/pki"
    "/etc/resolv.conf"
    "/etc/ssl"
    "/etc/static"
    "/etc/zoneinfo"
    "/run/opengl-driver"
    "/run/opengl-driver-32"
    "/run/udev"
    "/sys/dev/char"
    "/sys/devices"
  ]
)
