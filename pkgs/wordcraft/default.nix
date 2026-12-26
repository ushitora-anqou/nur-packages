{pkgs}:
pkgs.wordcraft.overrideAttrs (old: {
  # NixOS has no /usr/share/fonts: font packages live in their own store
  # paths, registered as <dir> entries in the fontconfig configuration
  # (/etc/fonts). Make WordCraft's system-font scan follow that configuration
  # so the fonts installed through fonts.packages (or a user profile) are
  # found.
  #
  # Upstream report (unresolved):
  # https://github.com/storytold/wordcraft/issues/2499. The patch follows
  # EffectCraft's crates/text/src/font_dirs.rs, which the "craft" app family
  # is converging on: https://github.com/storytold/craft-libs/issues/125.
  patches =
    (old.patches or [])
    ++ [./fontconfig-dirs.patch];
  passthru = removeAttrs (old.passthru or {}) ["updateScript"];
})
