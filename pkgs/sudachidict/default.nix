{
  lib,
  stdenvNoCC,
  fetchzip,
  dict-type ? "core",
}: let
  pname = "sudachidict";
  version = "20261015";

  srcs = {
    core = fetchzip {
      url = "https://sudachi.s3.ap-northeast-1.amazonaws.com/sudachidict/sudachi-dictionary-${version}-core.zip";
      hash = "sha256-5iyGbGgBnNoC4nC3jjq6m3fj7CdxkFA/gDiR0K8V0Rw=";
    };
    small = fetchzip {
      url = "https://sudachi.s3.ap-northeast-1.amazonaws.com/sudachidict/sudachi-dictionary-${version}-small.zip";
      hash = "sha256-p0+bTRfwzxse/+vrlCBIfAWxQjDcdLMNLFxYqB3DpjI=";
    };
    full = fetchzip {
      url = "https://sudachi.s3.ap-northeast-1.amazonaws.com/sudachidict/sudachi-dictionary-${version}-full.zip";
      hash = "sha256-BYYGdOt8H3KeF/OV2H9mHpcF7i/pt+HI8baKxARkQPA=";
    };
  };
in
  lib.checkListOfEnum "${pname}: dict-type" ["core" "full" "small"] [dict-type]
  stdenvNoCC.mkDerivation
  {
    inherit pname version;

    src = srcs.${dict-type};

    dontConfigure = true;

    dontBuild = true;

    installPhase = ''
      runHook preInstall

      install -Dm644 system_${dict-type}.dic $out/share/system.dic

      runHook postInstall
    '';

    passthru = {
      dict-type = dict-type;
      updateScript = "pkgs/sudachidict/update.sh";
    };

    meta = {
      description = "Lexicon for Sudachi";
      homepage = "https://github.com/WorksApplications/SudachiDict";
      changelog = "https://github.com/WorksApplications/SudachiDict/releases/tag/v${version}";
      license = lib.licenses.asl20;
      maintainers = with lib.maintainers; [natsukium];
      platforms = lib.platforms.all;
      # it is a waste of space and time to build this package in hydra since it is just data
      hydraPlatforms = [];
    };
  }
