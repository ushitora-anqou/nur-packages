{config, ...}: {
  imports = [];

  # The modules shadow the stock ones in the system's module tree.
  nixpkgs.overlays = [(import ../overlays/siano.nix)];
  boot.extraModulePackages = [config.boot.kernelPackages.siano];
}
