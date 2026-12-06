{
  lib,
  callPackage,
  buildGoModule,
  go_1_27,
  ...
} @ args: let
  k3s_builder = import ./builder.nix lib;
  forVersions = versions: let
    versioned = import versions;
    minor = lib.versions.minor versioned.k3sVersion;
  in
    callPackage
    (k3s_builder (versioned // {updateScript = ["pkgs/k3s/update-script.sh" minor];}))
    extraArgs;
  extraArgs =
    (removeAttrs args ["callPackage" "buildGoModule" "go_1_27"])
    // {
      go = go_1_27;
      buildGoModule = buildGoModule.override {go = go_1_27;};
    };
in {
  k3s_1_37 = forVersions ./1_37/versions.nix;
}
