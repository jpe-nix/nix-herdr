{ lib, ... }:
{
  imports = [
    (lib.mkRemovedOptionModule
      [
        "programs"
        "herdr"
        "nativeUI"
        "enable"
      ]
      "Sheprd has its own flake: import a module from github:jpe-nix/nix-sheprd and set programs.sheprd.enable."
    )
  ];
}
