.PHONY: build debug test run install uninstall dist package screenshots strings clean

build:          ## Build build/Slova.app (release)
	./scripts/build.sh

debug:          ## Debug build
	CONFIG=debug ./scripts/build.sh

test:           ## Run the unit tests
	swift test

run: build      ## Build and run from the build/ folder
	-pkill -x Slova; sleep 0.3
	open build/Slova.app

install:        ## Build, install into ~/Applications and launch
	./scripts/install.sh

uninstall:      ## Remove the app (the dictionary is kept)
	./scripts/uninstall.sh

dist: package   ## Alias for `make package`

package:        ## Build release packages (ZIP + DMG) into build/dist/
	./scripts/package.sh

screenshots:    ## Render README images into docs/images/ (demo data)
	./scripts/screenshots.sh

strings:        ## Regenerate the English strings template and check every translation
	python3 scripts/strings.py

clean:
	rm -rf .build build
