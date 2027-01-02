#
# Makefile - Run, check, test and package the BOOT Flasher GUI
#
# Author:  Sandesh Ghimire <sandesh@soccentric.com>
#
#   make gui      launch the GUI (flash_gui.py)
#   make deps     install the dependencies (PySide6, pyserial, cryptography)
#   make check    byte-compile the GUI
#   make test     run the Python tests
#   make build    build the package for this OS (alias for package)
#   make package  build the package for this OS (see packaging/README.md)
#   make clean    remove build and packaging artifacts
#
# Python: PYTHON overrides the interpreter (make PYTHON=/opt/py/bin/python gui).
# Without it the project virtualenv wins when it exists (VENV, default .venv),
# then the interpreter on PATH: python on Windows, python3 elsewhere.  Windows
# puts the virtualenv interpreter in Scripts/ and ships "python" only - the
# python3 name is usually the Microsoft Store stub, which refuses to run.
#
# On a machine without a display (a Linux build host) run the tests headless:
#   QT_QPA_PLATFORM=offscreen make test
#
# The GUI drives the bootloader repository, found next to this one
# (../bootloader) or in the workspace's bootloader/ group folder;
# BOOTLOADER_DIR points at another checkout.
#

# Windows: run every recipe under Git's POSIX sh, also from cmd.exe or
# PowerShell with only Git\cmd on PATH. Otherwise native make falls back to
# cmd.exe, which cannot run the recipes (quotes, pipes, find, rm -rf), and
# `sh scripts/...` is not found. Git's usr\bin goes first on PATH so find,
# sort and friends are the POSIX tools, not the Windows ones of the same name.
ifeq ($(OS),Windows_NT)
ifneq ($(origin SHELL),command line)
GIT_USR_BIN := $(firstword \
  $(if $(wildcard C:/Program?Files/Git/usr/bin/sh.exe),C:/Program?Files/Git/usr/bin) \
  $(if $(wildcard $(subst \,/,$(LOCALAPPDATA))/Programs/Git/usr/bin/sh.exe),$(subst \,/,$(LOCALAPPDATA))/Programs/Git/usr/bin) \
  $(if $(wildcard C:/msys64/usr/bin/sh.exe),C:/msys64/usr/bin))
ifneq ($(GIT_USR_BIN),)
SHELL := $(subst ?, ,$(GIT_USR_BIN))/sh.exe
export PATH := $(subst /,\,$(subst ?, ,$(GIT_USR_BIN)));$(PATH)
endif
endif
endif

VENV ?= .venv

ifeq ($(OS),Windows_NT)
  VENV_PYTHON := $(VENV)/Scripts/python.exe
  DEFAULT_PYTHON := python
  PACKAGER := powershell -NoProfile -ExecutionPolicy Bypass -File packaging/build-windows.ps1
else
  VENV_PYTHON := $(VENV)/bin/python
  DEFAULT_PYTHON := python3
  ifeq ($(shell uname -s),Darwin)
    PACKAGER := bash packaging/build-macos.sh
  else
    PACKAGER := bash packaging/build-linux.sh
  endif
endif

# An explicit PYTHON, from the command line or the environment, always wins.
ifeq ($(origin PYTHON),undefined)
  ifneq ($(wildcard $(VENV_PYTHON)),)
    PYTHON := $(VENV_PYTHON)
  else
    PYTHON := $(DEFAULT_PYTHON)
  endif
endif

.PHONY: all rebuild gui deps check test build package clean help

gui: check
	$(PYTHON) flash_gui.py

deps:
	$(PYTHON) -m pip install -r requirements.txt

check:
	$(PYTHON) -m py_compile flash_gui.py $(wildcard gui/*.py)

test: check
	$(PYTHON) -m pytest -q tests

package: check
	$(PACKAGER)

build: package

all: build

rebuild: clean
	@"$(MAKE)" --no-print-directory build

clean:
	rm -rf build dist packaging/boot-flasher.ico packaging/boot-flasher.icns

.DEFAULT_GOAL := help

help:
	@sed -n "/^#   make/p" Makefile | sed "s/^#//"

# Host prerequisites. Docker is installed if missing; buildx and toolchains
# are fetched through Docker into $$HOME.
.PHONY: setup docker-install
setup: docker-install ## Prepare host: Docker (installed if missing), buildx, emulation
	@docker buildx version >/dev/null 2>&1 || { \
		echo "Installing docker buildx plugin into $$HOME/.docker/cli-plugins..."; \
		mkdir -p "$$HOME/.docker/cli-plugins" && \
		c=$$(docker create docker/buildx-bin /buildx) && \
		docker cp "$$c:/buildx" "$$HOME/.docker/cli-plugins/docker-buildx" && \
		docker rm "$$c" >/dev/null; }
	@[ -d ../bootloader ] || { echo "Fetching soccentric-lyra/bootloader into ../bootloader..."; \
		if command -v git >/dev/null 2>&1; then git clone --depth 1 https://github.com/soccentric-lyra/bootloader.git ../bootloader; \
		else mkdir -p ../bootloader && { curl -fsSL https://github.com/soccentric-lyra/bootloader/archive/HEAD.tar.gz 2>/dev/null || \
		     wget -qO- https://github.com/soccentric-lyra/bootloader/archive/HEAD.tar.gz; } | tar xz --strip-components=1 -C ../bootloader; fi; }
	@echo "Host is ready."

docker-install: ## Install Docker if missing, add the user to docker group, verify access
	@bash scripts/docker-install.sh

# Containerised build/test/lint (no host Python packages, no sudo).
.PHONY: ci-image docker-image docker-build docker-test docker-lint
ci-image: docker-install ## Build the CI container if missing (docker/ci.Dockerfile)
	@docker image inspect bootloader-gui-ci >/dev/null 2>&1 || docker build -t bootloader-gui-ci -f docker/ci.Dockerfile docker

docker-image: ci-image ## Alias: build the CI Docker image only if missing

docker-build: ci-image ## Run make build inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -v $(abspath $(CURDIR)/../bootloader):$(abspath $(CURDIR)/../bootloader) -w $(CURDIR) bootloader-gui-ci make build

docker-test: ci-image ## Run make test inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -v $(abspath $(CURDIR)/../bootloader):$(abspath $(CURDIR)/../bootloader) -w $(CURDIR) bootloader-gui-ci make test

docker-lint: ci-image ## Run make lint inside the CI container
	docker run --rm -u $$(id -u):$$(id -g) -e HOME=/tmp -e QT_QPA_PLATFORM=offscreen -v $(CURDIR):$(CURDIR) -v $(abspath $(CURDIR)/../bootloader):$(abspath $(CURDIR)/../bootloader) -w $(CURDIR) bootloader-gui-ci make lint

# Standard fleet targets: every repository exposes setup/build/test/lint.
.PHONY: lint
lint:
	@echo "bootloader-gui: not applicable: this repository has no lint step."

# Standard fleet target: run the same stages as .basecamp.yml locally.
.PHONY: ci
ci: ## Run the Basecamp pipeline stages locally (setup, build, test, lint)
	@./bootstrap.sh

# Release targets (moved here from the old .gitlab-ci.yml so .basecamp.yml is the single CI definition).
.PHONY: package release
package: build
	@mkdir -p dist
	files="flash_gui.py gui requirements.txt README.md LICENSE"; if [ -n "$$(ls -A dist 2>/dev/null)" ]; then files="$$files dist"; fi; python3 ci/package.py --name bootloader-gui --version "$$(ci/version.sh)" $$files

release: package
	@[ -n "$$GITHUB_RELEASE_TOKEN" ] || { echo "release: GITHUB_RELEASE_TOKEN is not set"; exit 1; }
	GITHUB_TOKEN="$$GITHUB_RELEASE_TOKEN" python3 ci/github_release.py --tag "$$(git describe --tags --abbrev=0 2>/dev/null || echo v$$(ci/version.sh))" --version "$$(ci/version.sh)" dist/*
