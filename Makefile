.PHONY: all
all:
	$(MAKE) fmt
	$(MAKE) build

.PHONY: fmt
fmt:
	nix fmt .

.PHONY: build
build:
	nix shell -f '<nixpkgs>' nix-build-uncached -c nix-build-uncached ci.nix -A cacheOutputs
