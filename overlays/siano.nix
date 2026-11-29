# Adds `siano` to every linuxPackages set, so it builds against the kernel
# actually in use.
final: prev: {
  kernelPackagesExtensions =
    prev.kernelPackagesExtensions
    ++ [
      (kfinal: _kprev: {
        siano = kfinal.callPackage ../pkgs/siano {};
      })
    ];
}
