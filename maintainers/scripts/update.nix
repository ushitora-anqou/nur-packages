# Minimal counterpart of nixpkgs' maintainers/scripts/update.nix, for this
# NUR repository. `nix-update --use-update-script <attr>` drives it with
#     nix-shell maintainers/scripts/update.nix --argstr package <attr>
#     --argstr skip-prompt true
# so it must accept those two arguments and then exec the package's
# passthru.updateScript with the standard UPDATE_NIX_* environment set.
{
  package,
  skip-prompt ? false,
  pkgs ? import <nixpkgs> {},
}: let
  inherit (pkgs) lib;

  nurPkgs = import ../.. {inherit pkgs;};
  pkg = nurPkgs.${package};
  updateScript = map toString (lib.toList pkg.passthru.updateScript);
in
  pkgs.mkShell {
    # The update scripts provide their own dependencies via their nix-shell
    # shebangs; git and nix-update are listed as a safety net so that the
    # scripts can also be run from within this shell.
    packages = [pkgs.git pkgs.nix-update];

    shellHook = ''
      unset shellHook # do not contaminate nested shells

      export UPDATE_NIX_NAME=${lib.escapeShellArg pkg.name}
      export UPDATE_NIX_PNAME=${lib.escapeShellArg (pkg.pname or package)}
      export UPDATE_NIX_OLD_VERSION=${lib.escapeShellArg (pkg.version or (builtins.parseDrvName pkg.name).version)}
      export UPDATE_NIX_ATTR_PATH=${lib.escapeShellArg package}

      exec ${lib.escapeShellArgs updateScript}
    '';
  }
