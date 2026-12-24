# Thanks to: https://github.com/NixOS/nixpkgs/pull/548781
{
  lib,
  buildNpmPackage,
  fetchzip,
  skipUpdates ? true,
}:
buildNpmPackage (finalAttrs: {
  pname = "command-code";
  version = "1.100.3";

  __structuredAttrs = true;

  src = fetchzip {
    url = "https://registry.npmjs.org/command-code/-/command-code-${finalAttrs.version}.tgz";
    hash = "sha256-W+hwnS6ccvl7wufHid1ZTWIT1M69gTEiDSPFhn0Lf8Q=";
  };

  # required until https://github.com/CommandCodeAI/command-code/issues/621 is fixed
  postPatch = ''
    cp ${./package.json} package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-fo4VFmgGXqjogguZGwsurJnWn8lYYOpxvFkhppk5YH4=";

  dontNpmBuild = true;

  makeWrapperArgs = lib.optionals skipUpdates [
    "--set-default"
    "COMMANDCODE_SKIP_UPDATES"
    "1"
  ];

  # Command string, not a path: the script writes package.json/package-lock.json
  # next to itself and must run from the real checkout, whereas a path would be
  # copied to the store before nix-update --use-update-script executes it.
  passthru.updateScript = "pkgs/command-code/update.sh";

  meta = {
    description = "Coding agent that continuously learns your coding taste";
    homepage = "https://commandcode.ai/";
    downloadPage = "https://www.npmjs.com/package/command-code";
    changelog = "https://commandcode.ai/changelog";
    license = lib.licenses.unfree;
    #maintainers = with lib.maintainers; [ malix ];
    mainProgram = "command-code";
  };
})
