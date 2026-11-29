{
  lib,
  stdenv,
  kernel,
}:
# The in-tree Siano driver rebuilt with the patches below.
# The modules keep the stock names, so boot.extraModulePackages replaces them.
stdenv.mkDerivation {
  pname = "siano";
  version = "${kernel.version}-patched";

  # Same tree the kernel was built from, so the modules match it.
  inherit (kernel) src postPatch;
  patches =
    kernel.patches
    ++ [
      ./media-siano-fix-oops-in-smsdvb_hotplug-due-to-race-condition.patch
      ./media-siano-validate-family2-firmware-extents.patch
      ./v2-media-siano-initialise-the-urb-work-once-not-on-every-completion.patch
      ./v3-media-usb-siano-don-t-set-URB_FREE_BUFFER-flag.patch
    ];

  nativeBuildInputs = kernel.nativeBuildInputs ++ kernel.moduleBuildDependencies;

  hardeningDisable = [
    "pic"
    "format"
  ];

  enableParallelBuilding = true;

  kernelDev = kernel.dev;
  kernelVersion = kernel.modDirVersion;

  # Toolchain, ARCH= and kmodigest flags; no KBUILD_OUTPUT since we build in
  # our own tree. Also exported to the custom phases below.
  makeFlags = kernel.commonMakeFlags;

  buildPhase = ''
    runHook preBuild

    buildKernel=$kernelDev/lib/modules/$kernelVersion/build

    cp "$buildKernel/Module.symvers" .
    cp "$buildKernel/.config" .
    cp "$kernelDev/vmlinux" . # needed for module BTF

    if ! grep -q '^CONFIG_SMS_USB_DRV=m' .config; then
      echo 'ERROR: this kernel does not build the Siano driver as a module' >&2
      echo '       (.config lacks CONFIG_SMS_USB_DRV=m); there is nothing to package.' >&2
      exit 1
    fi

    # shellcheck disable=SC2086
    make $makeFlags -j"$NIX_BUILD_CORES" modules_prepare
    # shellcheck disable=SC2086
    make $makeFlags -j"$NIX_BUILD_CORES" M=drivers/media/common/siano modules
    # shellcheck disable=SC2086
    make $makeFlags -j"$NIX_BUILD_CORES" M=drivers/media/usb/siano modules

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    # shellcheck disable=SC2086
    make $makeFlags M=drivers/media/common/siano modules_install INSTALL_MOD_PATH="$out"
    # shellcheck disable=SC2086
    make $makeFlags M=drivers/media/usb/siano modules_install INSTALL_MOD_PATH="$out"

    # find rather than a glob: stdenv sets nullglob, so an unmatched glob
    # would disappear silently.
    for mod in smsmdtv smsdvb smsusb; do
      if ! find "$out/lib/modules/$kernelVersion" -name "$mod.ko*" -print -quit | grep -q .; then
        echo "ERROR: $mod.ko was not built or installed" >&2
        exit 1
      fi
    done

    runHook postInstall
  '';

  meta = {
    description = "Siano SMS1xxx DVB driver (smsmdtv, smsdvb, smsusb) with fixes not yet merged upstream";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
