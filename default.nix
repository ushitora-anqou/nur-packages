# This file describes your repository contents.
# It should return a set of nix derivations
# and optionally the special attributes `lib`, `overlays`,
# `nixosModules`, `homeModules`, `darwinModules` and `flakeModules`.
# It should NOT import <nixpkgs>. Instead, you should take pkgs as an argument.
# Having pkgs default to <nixpkgs> is fine though, and it lets you use short
# commands such as:
#     nix-build -A mypackage
{pkgs ? import <nixpkgs> {}}: rec {
  # The `lib`, `overlays`, `nixosModules`, `homeModules`,
  # `darwinModules` and `flakeModules` names are special
  lib = import ./lib {inherit pkgs;}; # functions
  nixosModules = import ./nixos-modules; # NixOS modules
  homeModules = import ./hm-modules; # Home Manager modules
  # darwinModules = { }; # nix-darwin modules
  # flakeModules = { }; # flake-parts modules
  overlays = import ./overlays; # nixpkgs overlays

  aqua = pkgs.callPackage ./pkgs/aqua {};
  claude-auto-retry = pkgs.callPackage ./pkgs/claude-auto-retry {};
  grim = pkgs.callPackage ./pkgs/grim {};
  karukan = pkgs.callPackage ./pkgs/karukan {};
  mastodon45 = pkgs.callPackage ./pkgs/mastodon45/package.nix {};
  mastodon46 = pkgs.callPackage ./pkgs/mastodon46/package.nix {};
  mastodon = mastodon46;
  paseo = pkgs.callPackage ./pkgs/paseo/package.nix {};
  siano = pkgs.linuxPackages.callPackage ./pkgs/siano {};
  sidekiq-prometheus-exporter = pkgs.callPackage ./pkgs/sidekiq-prometheus-exporter/package.nix {};
  sudachidict = pkgs.callPackage ./pkgs/sudachidict {};

  inherit (pkgs.callPackage ./pkgs/k3s {}) k3s_1_37;

  elasticsearch = pkgs.callPackage ./pkgs/elasticsearch/package.nix {};
  elasticsearchPlugins = pkgs.lib.recurseIntoAttrs (
    pkgs.callPackage pkgs/elasticsearch/plugins.nix {inherit elasticsearch;}
    // {
      analysis-sudachi = pkgs.callPackage ./pkgs/analysis-sudachi {inherit elasticsearch;};
    }
  );
}
