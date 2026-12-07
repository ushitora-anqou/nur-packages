let
  flake = builtins.getFlake "path:${toString ./..}";
  system = builtins.currentSystem;
  nixos = import <nixpkgs/nixos> {
    configuration = {
      imports = [flake.modules.nixos.default];
      nixpkgs.hostPlatform = system;
    };
  };
  names = builtins.attrNames flake.packages.${system};
in
  assert builtins.length names > 0;
    map (n: nixos.pkgs.${n}.name) names
