GODOT ?= godot
CXX ?= g++
CXXFLAGS ?= -std=c++17 -Wall -Wextra -pedantic

PROTOTYPE_DIR := prototype/cpp-console
PROTOTYPE := $(PROTOTYPE_DIR)/jewel4d
PROTOTYPE_SOURCES := $(PROTOTYPE_DIR)/main.cpp $(PROTOTYPE_DIR)/game.cpp $(PROTOTYPE_DIR)/level.cpp
PROTOTYPE_HEADERS := $(PROTOTYPE_DIR)/game.h $(PROTOTYPE_DIR)/vec4.h

.PHONY: all help run godot level-one level-two level-three check-godot import art test prototype prototype-run prototype-demo prototype-lab prototype-test learn shots ci reference profile renderer-check hooks venv tools-test docs clean templates release release-check

all: help

help:
	@printf '%s\n' \
		'Vesperglass - development commands' \
		'' \
		'Usage: make [target]' \
		'' \
		'  godot (run)       Launch the graphical game (requires Godot 4)' \
		'  level-one         Launch The Unwritten Ward directly' \
		'  level-two         Launch The Saltbreak Causeway directly' \
		'  level-three       Launch The Drowned Index directly' \
		'  import            Import new art (runs automatically before launching)' \
		'  art               Regenerate procedural art (python3, numpy, scipy, pillow, playwright)' \
		'  test              Validate and smoke-test the Godot project' \
		'  ci                Everything CI runs (the pre-push hook runs this)' \
		'  venv              Create .venv with the Python dev tools' \
		'  tools-test        Python tool unit and Hypothesis property tests' \
		'  docs              Build the MkDocs site into site/ (with the Reference pages)' \
		'  reference         Generate the API and test-coverage pages only' \
		'  hub               Walk the Prologue hub rebuild in progress' \
		'  profile           Frame times and master-bus peak (needs a window)' \
		'  renderer-check    Toggle each renderer feature and check it shows (needs a window)' \
		'  release           Export the Linux and Windows builds into build/release' \
		'  release-check     Export, then boot the Linux build into the title and each chapter' \
		'  templates         Download the Godot export templates (checksum checked)' \
		'  hooks             Install the git hooks: leak scan, CI checks, commit format' \
		'  shots             Capture the viewpoint screenshots and image stats (needs a display)' \
		'  prototype         Compile the original C++ terminal prototype' \
		'  prototype-run     Run the C++ terminal prototype' \
		'  prototype-demo    Run its scripted demo' \
		'  prototype-lab     Run its 4D math lab' \
		'  prototype-test    Run prototype smoke tests' \
		'  learn             Build and run the C++ learning-track lessons (CMake + Catch2)' \
		'  clean             Remove the compiled prototype' \
		'  help              Show this help' \
		'' \
		'Set GODOT if the executable is not named "godot", e.g.:' \
		'  make godot GODOT=godot4' \
		'  make level-one GODOT=/path/to/godot' \
		'  make level-two GODOT=/path/to/godot' \
		'  make level-three GODOT=/path/to/godot'

check-godot:
	@if ! command -v "$(GODOT)" >/dev/null 2>&1; then \
		printf 'Godot 4 was not found (looked for "%s").\n' "$(GODOT)"; \
		printf 'Install Godot 4 or set GODOT, e.g.: make level-one GODOT=/path/to/godot\n'; \
		exit 127; \
	fi
	@version="$$($(GODOT) --version 2>/dev/null)" || { \
		printf 'Could not run Godot executable: %s\n' "$(GODOT)"; \
		exit 1; \
	}; \
	case "$$version" in \
		4.*) ;; \
		*) printf 'Godot 4 is required; found version %s\n' "$$version"; exit 1 ;; \
	esac

# Imports any new or changed art (textures, sky, sprites) so a fresh checkout runs.
import: check-godot
	@# build/ is scratch and output: keep Godot from importing or documenting it.
	@mkdir -p build && touch build/.gdignore
	@$(GODOT) --headless --path . --editor --quit >/dev/null 2>&1 || true

# Regenerate every procedural texture, the sky, window, banner and title art.
art: venv
	@# Each playwright release pins its own Chromium; this is quick when it is there.
	$(PY) -m playwright install --only-shell chromium
	cd tools && $(abspath $(PY)) gen_textures.py && $(abspath $(PY)) gen_sky.py && $(abspath $(PY)) gen_glass_banner.py && $(abspath $(PY)) gen_title.py && $(abspath $(PY)) gen_audio.py && $(abspath $(PY)) write_imports.py

godot: import
	$(GODOT) --path .

run: godot

level-one: import
	$(GODOT) --path . res://level_one.tscn

level-two: import
	$(GODOT) --path . res://level_two.tscn

level-three: import
	$(GODOT) --path . res://level_three.tscn

# Runs Godot with the given arguments; fails on a non-zero exit or any error/warning.
define godot_clean
	@set -eu; \
	log=$$(mktemp); \
	if ! $(GODOT) --audio-driver Dummy $(1) > "$$log" 2>&1; then \
		cat "$$log"; rm -f "$$log"; exit 1; \
	fi; \
	if grep -qE 'SCRIPT ERROR:|Parse Error:|ERROR:|WARNING:' "$$log"; then \
		cat "$$log"; rm -f "$$log"; exit 1; \
	fi; \
	grep -E 'passed' "$$log" || true; \
	rm -f "$$log"
endef

# The boots below are real play, which saves (SHIP-1a): user:// goes to a fresh
# folder in build/, so tests never read or write the player's own save.
TEST_USER_DATA := $(CURDIR)/build/test-userdata
test: export XDG_DATA_HOME := $(TEST_USER_DATA)
test: check-godot
	rm -rf $(TEST_USER_DATA) && mkdir -p $(TEST_USER_DATA)
	$(call godot_clean,--headless --path . --editor --quit)
	$(call godot_clean,--headless --path . res://title_screen.tscn --quit-after 300)
	$(call godot_clean,--headless --path . res://main.tscn --quit-after 300)
	$(call godot_clean,--headless --path . res://level_one.tscn --quit-after 300)
	$(call godot_clean,--headless --path . res://level_two.tscn --quit-after 300)
	$(call godot_clean,--headless --path . res://level_three.tscn --quit-after 300)
	$(call godot_clean,--headless --path . res://credits.tscn --quit-after 300)
	$(call godot_clean,--headless --path . --script tools/light_audit.gd -- --strict)
	$(call godot_clean,--headless --path . --script tests/unit_test.gd)
	$(call godot_clean,--headless --path . --script tests/level_graph_test.gd)
	$(call godot_clean,--headless --path . --script tests/property_test.gd)
	$(call godot_clean,--headless --path . --script tests/demo_smoke.gd)
	$(call godot_clean,--headless --fixed-fps 60 --path . --script tests/traversal_test.gd)
	@echo "Godot smoke tests passed."

VENV ?= .venv
PY := $(VENV)/bin/python
# The dev tools need Python 3.12 or newer (`uv python install 3.12` gives one).
PYTHON ?= python3.12

# Local Python dev environment (goldfish: .venv is never committed). A venv
# made by an older Python is made again.
venv: $(VENV)/.installed
$(VENV)/.installed: requirements-dev.txt
	@$(PY) -c 'import sys; sys.exit(sys.version_info < (3, 12))' 2>/dev/null || { \
		command -v $(PYTHON) >/dev/null || { echo "Python 3.12 not found (looked for $(PYTHON)); install it, e.g. uv python install 3.12"; exit 1; }; \
		rm -rf $(VENV) && $(PYTHON) -m venv $(VENV); }
	$(PY) -m pip install -q -r requirements-dev.txt
	touch $@

# Unit and Hypothesis property tests for the Python tools.
tools-test: venv
	$(PY) -m pytest -q tools/tests
	$(PY) tools/audio_check.py

# Build the docs site into site/ (strict: broken links fail).
docs: venv check-godot
	tools/docs_stage.sh
	$(MAKE) --no-print-directory reference
	$(PY) -m mkdocs build --strict
	touch site/.gdignore

REF := .docs-src/reference
COVERAGE_BUILD := build/coverage

# Generated Reference pages (staged by docs): the GDScript and C++ API, and
# test coverage (spec traceability, C++ lessons, Python tools).
reference: venv check-godot
	rm -rf build/doc-xml && mkdir -p build/doc-xml $(REF) $(COVERAGE_BUILD)
	$(GODOT) --headless --path . --doctool build/doc-xml --gdscript-docs res:// >/dev/null 2>&1
	$(PY) tools/gen_reference.py gdscript build/doc-xml $(REF)/gdscript.md
	$(PY) tools/gen_reference.py cpp $(PROTOTYPE_DIR)/vec4.h $(PROTOTYPE_DIR)/game.h $(PROTOTYPE_DIR)/agents.h --out $(REF)/cpp.md
	cmake -S $(PROTOTYPE_DIR) -B $(COVERAGE_BUILD)/cpp -DCMAKE_CXX_FLAGS=--coverage -DCMAKE_EXE_LINKER_FLAGS=--coverage >/dev/null
	cmake --build $(COVERAGE_BUILD)/cpp -j >/dev/null
	find $(COVERAGE_BUILD)/cpp -name '*.gcda' -delete
	ctest --test-dir $(COVERAGE_BUILD)/cpp >/dev/null
	$(PY) -m gcovr --root $(PROTOTYPE_DIR) --object-directory $(COVERAGE_BUILD)/cpp \
		--filter '$(PROTOTYPE_DIR)/[a-z0-9_]+\.(h|cpp)$$' --exclude '$(PROTOTYPE_DIR)/main\.cpp' \
		--json-summary $(COVERAGE_BUILD)/cpp.json \
		$(COVERAGE_BUILD)/cpp/CMakeFiles/jewel4d_core.dir $(COVERAGE_BUILD)/cpp/CMakeFiles/lessons.dir
	COVERAGE_FILE=$(COVERAGE_BUILD)/.coverage $(PY) -m pytest -q -p no:cacheprovider --cov=tools --cov-report=json:$(COVERAGE_BUILD)/python.json tools/tests >/dev/null
	$(PY) tools/gen_reference.py coverage --root . --gcovr $(COVERAGE_BUILD)/cpp.json --pycov $(COVERAGE_BUILD)/python.json --out $(REF)/coverage.md

# Frame times at the gallery and Orrery chamber, and the master-bus peak (needs a window).
profile: import
	vblank_mode=0 $(GODOT) --display-driver x11 --path . --script tools/profile.gd

# REN-1: each environment feature visibly changes the frame (needs a window).
renderer-check: import
	$(GODOT) --path . --script tools/renderer_check.gd

# SHIP-7 (ADR 0023): the release builds. The export templates must match the
# editor's version; the archive is checked against Godot's published SHA-512.
TEMPLATES_VERSION := 4.7.2-stable
TEMPLATES_SHA512 := ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
TEMPLATES_DIR := $(or $(XDG_DATA_HOME),$(HOME)/.local/share)/godot/export_templates/$(subst -,.,$(TEMPLATES_VERSION))
RELEASE_DIR := build/release

templates:
	@if [ -f "$(TEMPLATES_DIR)/linux_release.x86_64" ] && [ -f "$(TEMPLATES_DIR)/windows_release_x86_64.exe" ]; then \
		echo "Export templates present in $(TEMPLATES_DIR)"; \
	else \
		mkdir -p build "$(TEMPLATES_DIR)" && \
		curl -sSfL -o build/templates.tpz "https://github.com/godotengine/godot/releases/download/$(TEMPLATES_VERSION)/Godot_v$(TEMPLATES_VERSION)_export_templates.tpz" && \
		echo "$(TEMPLATES_SHA512)  build/templates.tpz" | sha512sum -c - && \
		unzip -o -j -q build/templates.tpz templates/linux_release.x86_64 templates/windows_release_x86_64.exe templates/version.txt -d "$(TEMPLATES_DIR)" && \
		rm build/templates.tpz; \
	fi

release: import templates
	rm -rf $(RELEASE_DIR) && mkdir -p $(RELEASE_DIR)
	$(GODOT) --headless --path . --export-release Linux $(RELEASE_DIR)/vesperglass.x86_64
	$(GODOT) --headless --path . --export-release Windows $(RELEASE_DIR)/vesperglass.exe

release-check: release
	tools/release_boot_check.sh $(RELEASE_DIR)/vesperglass.x86_64

# Point git at the versioned hooks: pre-commit (leak scan + affected checks),
# commit-msg (conventional one-liner), pre-push (make ci on the pushed commit).
hooks:
	git config core.hooksPath tools/hooks
	@echo "Installed tools/hooks: pre-commit, commit-msg, pre-push."

# Everything the CI and docs workflows run.
ci: test prototype-test learn tools-test docs
	@echo "All CI checks passed."

SHOTS ?= shots/current

# Fixed-viewpoint screenshots at 720p (all) and 1080p (HUD set), then image stats.
shots: import venv
	rm -rf $(SHOTS)
	$(GODOT) --audio-driver Dummy --path . --script tools/capture.gd -- --out=$(SHOTS)
	$(GODOT) --audio-driver Dummy --path . --script tools/capture.gd -- --out=$(SHOTS) --res=1920x1080 --hud-only
	$(PY) tools/shot_stats.py $(SHOTS) --strict

$(PROTOTYPE): $(PROTOTYPE_SOURCES) $(PROTOTYPE_HEADERS)
	$(CXX) $(CXXFLAGS) $(PROTOTYPE_SOURCES) -o $@

prototype: $(PROTOTYPE)

prototype-run: $(PROTOTYPE)
	./$(PROTOTYPE)

prototype-demo: $(PROTOTYPE)
	./$(PROTOTYPE) demo

prototype-lab: $(PROTOTYPE)
	./$(PROTOTYPE) lab

prototype-test: $(PROTOTYPE)
	./$(PROTOTYPE) lab > /dev/null
	printf 'help\nquit\n' | ./$(PROTOTYPE) > /dev/null
	./$(PROTOTYPE) demo > /dev/null
	@echo "C++ prototype smoke tests passed."

LEARN_BUILD := $(PROTOTYPE_DIR)/build

# WERROR=ON (CI) makes any warning fail the build (spec 100 CPP-1).
WERROR ?= OFF

learn:
	cmake -S $(PROTOTYPE_DIR) -B $(LEARN_BUILD) -DJEWEL4D_WERROR=$(WERROR)
	cmake --build $(LEARN_BUILD) -j
	ctest --test-dir $(LEARN_BUILD) --output-on-failure

clean:
	rm -f $(PROTOTYPE)
	rm -rf $(LEARN_BUILD)
