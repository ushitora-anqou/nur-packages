.PHONY: all
all:
	$(MAKE) fmt
	$(MAKE) build

.PHONY: fmt
fmt:
	nix fmt .

.PHONY: test
test:
	nix-env -f . -qa \* --meta --xml \
		--allowed-uris https://static.rust-lang.org \
		--option restrict-eval true \
		--option allow-import-from-derivation true \
		--drv-path --show-trace \
		-I "nixpkgs=$$(nix-instantiate --find-file nixpkgs)" \
		-I "$$PWD"
	nix-instantiate --eval --strict --show-trace tests/overlay-eval.nix

.PHONY: build
build:
	nix shell -f '<nixpkgs>' nix-build-uncached -c nix-build-uncached ci.nix -A cacheOutputs

.PHONY: update
update:
	attrs="$$(nix-instantiate --eval --json --strict -E 'let np = import <nixpkgs> { }; nurPkgs = import ./. { }; hasUpdateScript = n: v: np.lib.isDerivation v && (v.passthru or { }) ? updateScript; in builtins.attrNames (np.lib.filterAttrs hasUpdateScript nurPkgs)')"; \
	echo "Packages with passthru.updateScript:$$attrs"; \
	failed=""; \
	for attr in $$(echo "$$attrs" | jq -r '.[]'); do \
		echo "::group::Update $$attr"; \
		nix shell -f '<nixpkgs>' nix-update -c nix-update --use-update-script "$$attr" || failed="$$failed $$attr"; \
		echo "::endgroup::"; \
	done; \
	if [ -n "$$failed" ]; then \
		echo "Update failed for:$$failed"; \
		exit 1; \
	fi
