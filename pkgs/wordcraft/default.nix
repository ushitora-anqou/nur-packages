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

  # IME (fcitx5) on Hyprland dies after refocusing a wordcraft window
  # (WORDCRAFT_WAYLAND=1): focus comes back, but neither preedit nor the
  # candidate window ever show again and keys fall through as raw Latin,
  # until wordcraft happens to send one of its own IME resets
  # (disable->commit->enable->commit), which alone revives fcitx5.
  #
  # Wordcraft's vendored storytold/winit fork follows text-input-v3's
  # "after leave, compositor must ignore requests" and sends no `disable`
  # when the window loses focus (upstream winit always issues one: "Always
  # issue a disable"). Hyprland (v0.57.2, and current main) keeps the
  # client's enabled state across that leave, so the `enable`+`commit` the
  # fork resends on the next `enter` -- which the spec demands ("must be
  # issued every time the focused text input changes") -- is classified by
  # Hyprland's CTextInputV3 commit handler as a plain commit, not an enable
  # transition; the relay then never calls activateIME, and fcitx5,
  # deactivated on leave, never re-grabs the keyboard. Routing the resend
  # through the fork's existing `reset_with_state` (disable->commit, then
  # enable->state->commit) makes Hyprland see a real enable transition and
  # reactivate fcitx5; compositors that reset enabled state on leave only
  # see a spec-valid reset, the same sequence GTK goes through on every
  # focus change. Patched inside cargoDepsCopy because the change belongs
  # to winit's enter handling, not wordcraft's sources.
  postPatch =
    (old.postPatch or "")
    + ''
      substituteInPlace "$cargoDepsCopy"/source-git-*/winit-*/src/platform_impl/linux/wayland/seat/text_input/mod.rs \
        --replace-fail \
        'let (_, sequence) = text_input.enable_with_state(&ime_state);' \
        'let (_, _, sequence) = text_input.reset_with_state(&ime_state);'
    '';

  passthru = removeAttrs (old.passthru or {}) ["updateScript"];
})
