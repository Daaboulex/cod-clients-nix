lib:
lib.composeManyExtensions (
  map (name: (import (./overlays + "/${name}")).overlay) (
    builtins.filter (lib.hasSuffix ".nix") (
      builtins.attrNames (if builtins.pathExists ./overlays then builtins.readDir ./overlays else { })
    )
  )
)
