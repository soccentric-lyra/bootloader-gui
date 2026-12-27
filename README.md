# bootloader-gui

## Overview

BOOT Flasher is a PySide6 desktop GUI for the NUCLEO-F767ZI A/B bootloader. It builds and flashes the bootloader over SWD, and clones, builds, signs and uploads the firmware projects through it.

## How it fits

![How bootloader-gui fits in](docs/diagrams/system.drawio.svg)

It runs the tools in `bootloader`, and builds and uploads the five demo applications, `factory-firmware` and `validation-firmware`; only the `bootloader` link is drawn, to keep the diagram readable.

## Getting started

See [Getting started](docs/getting-started.md).

More detail: [Overview](docs/overview.md).

## License

Dual licensed: AGPL-3.0-only (see [LICENSE](LICENSE)), or a production license for closed-source products (contact info@soccentric.com). Third-party code keeps its own license.
