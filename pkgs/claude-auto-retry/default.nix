{
  stdenv,
  makeWrapper,
  nodejs,
  lib,
  tmux,
  procps,
  fetchFromGitHub,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "claude-auto-retry";
  version = "0.6.1";

  src = fetchFromGitHub {
    owner = "ushitora-anqou";
    repo = "claude-auto-retry";
    rev = "fc0b6c28826ff645aadc2127773c4af6514c8582";
    hash = "sha256-rnfzMHywPP7dty/B71hZBG1xejS2pmke58fS6YbeTfk=";
  };

  nativeBuildInputs = [makeWrapper];
  buildInputs = [nodejs];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/node_modules/claude-auto-retry
    cp -r bin src systemd launchd package.json LICENSE README.md $out/lib/node_modules/claude-auto-retry/

    mkdir -p $out/bin
    makeWrapper ${nodejs}/bin/node $out/bin/claude-auto-retry \
      --add-flags "$out/lib/node_modules/claude-auto-retry/bin/cli.js" \
      --prefix PATH : ${lib.makeBinPath [nodejs tmux procps]}

    makeWrapper $out/lib/node_modules/claude-auto-retry/bin/tmux-status.sh $out/bin/claude-auto-retry-tmux-status \
      --prefix PATH : ${lib.makeBinPath [tmux]}

    runHook postInstall
  '';

  meta = with lib; {
    description = "Automatically retry Claude Code sessions on subscription rate limits and API overload";
    homepage = "https://github.com/cheapestinference/claude-auto-retry";
    license = licenses.mit;
    mainProgram = "claude-auto-retry";
    platforms = platforms.all;
  };
})
