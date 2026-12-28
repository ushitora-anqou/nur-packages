# sidekiq-prometheus-exporter packaged the same way as the official Docker
# image (docker/Dockerfile at v0.5.0): the same gem versions, the same
# config.ru and the same command line. Redis is configured through the same
# environment variables as the Docker image (REDIS_URL, or REDIS_HOST /
# REDIS_PORT / REDIS_PASSWORD / ...).
#
# The listen address and port follow the Docker image too (0.0.0.0:9292) and
# can be changed with LISTEN_ADDRESS and PORT.
{
  lib,
  stdenv,
  writeShellScript,
  bundlerEnv,
  ruby_3_4,
}: let
  version = "0.5.0";
  gems = bundlerEnv {
    name = "sidekiq-prometheus-exporter-gems-${version}";
    inherit version;
    ruby = ruby_3_4;
    gemdir = ./.;
  };
  # Same command line as the CMD of the official Docker image:
  #   rackup -E production -p 9292 -o 0.0.0.0 config.ru
  # The binstub from the gem environment has to run through the wrapped ruby,
  # which is what makes the gems of this environment visible.
  script = writeShellScript "sidekiq-prometheus-exporter" ''
    exec ${gems.wrappedRuby}/bin/ruby ${gems}/bin/rackup -E production \
      -o "''${LISTEN_ADDRESS:-0.0.0.0}" -p "''${PORT:-9292}" ${./config.ru}
  '';
in
  stdenv.mkDerivation {
    pname = "sidekiq-prometheus-exporter";
    inherit version;

    dontUnpack = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin
      install -m755 ${script} $out/bin/sidekiq-prometheus-exporter

      runHook postInstall
    '';

    meta = {
      description = "Prometheus exporter for Sidekiq (reads the metrics Sidekiq stores in Redis)";
      homepage = "https://github.com/Strech/sidekiq-prometheus-exporter";
      license = lib.licenses.mit;
      mainProgram = "sidekiq-prometheus-exporter";
      platforms = lib.platforms.unix;
    };
  }
