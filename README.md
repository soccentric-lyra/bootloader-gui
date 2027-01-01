# bootloader-gui

BOOT Flasher, a desktop application to build and install Lyra firmware on the NUCLEO-F767ZI.

It writes the A/B bootloader over SWD, then builds, signs and uploads the firmware projects through it. It drives the tools in the [bootloader](https://github.com/soccentric-lyra/bootloader) repository, so it needs a checkout of that repository.

## Features

- Build, write, reset, provision and erase the bootloader, in the container or with host tools
- Clone, build, sign and upload five demo applications, `factory-firmware` and `validation-firmware`
- Board panel with the bootloader version, both slots, trusted key and security floor
- Debug terminal for the firmware log on a second serial port
- Recovery when the running application does not answer
- Runs on Linux, macOS and Windows

## Status

The Python tests pass on Linux without a display or a board. No flashing result on real hardware is recorded in this repository.

Known gap:

- **The built-in clone address does not work.** It names the old `soccentric-stm32` organization. Clone the firmware repositories yourself next to this one, or use a workspace with a `repos.yaml`, whose addresses take priority.

## Requirements

- Python 3.10 or newer, and GNU Make
- A checkout of `bootloader` next to this repository
- For firmware builds: Docker
- For flashing: the `stm32-dev` container image or OpenOCD on the host
- A NUCLEO-F767ZI board

## Quick start

```bash
git clone https://github.com/soccentric-lyra/bootloader.git
git clone https://github.com/soccentric-lyra/bootloader-gui.git
cd bootloader-gui
python3 -m venv .venv
make deps     # install PySide6, pyserial and cryptography
make gui
```

`make` uses `.venv` when it exists, otherwise the system Python.

## Usage

1. Open **Bootloader**, build it, and write it to the board. Provision a new board first; this erases its flash.
2. Choose an application. The main button builds, signs and uploads it.
3. Read the log in the debug terminal. It needs a USB serial adapter on PG14 (Arduino pin D1), 115200 8N1. The ST-LINK port carries the update protocol, not the log.

If the board does not respond, use **Recover Board into BOOT**.

| Variable | Default | Purpose |
|---|---|---|
| `BOOTLOADER_DIR` | nearest `bootloader` checkout | Bootloader repository to use |
| `FIRMWARE_WORKSPACE` | nearest parent with `repos.yaml`, else the parent folder | Where the firmware repositories are |
| `BOOT_SIGNING_KEY` | the bootloader's development key | Key that signs images |
| `STM32CUBE_F7` | `/opt/st/STM32CubeF7` | STM32CubeF7 SDK for host builds of the bootloader |

The development key is public. Use your own key for anything that leaves the bench.

## Commands

| Command | Purpose |
|---|---|
| `make gui` | Start the application |
| `make deps` | Install the Python packages |
| `make check` | Check that the Python files compile |
| `make test` | Run the tests; needs `pytest` |
| `make package` | Build a package for this operating system; needs PyInstaller. `make build` is the same |
| `make docker-build` | Build the package in a container |
| `make docker-test` | Run the tests in a container |
| `make setup` | Check Docker and clone `bootloader` if it is missing |
| `make clean` | Remove build output |
| `make help` | List the main targets |

There is no lint step: `make lint` only prints a message. Packages contain the application only, so a packaged copy still needs the `bootloader` checkout. See [packaging/README.md](packaging/README.md).

## Testing

```bash
python3 -m pip install pytest
make test
```

Or run `make docker-test`, which has everything installed. The tests cover project paths and commands, running scripts, error messages and the debug terminal.

## Repository layout

| Path | Contents |
|---|---|
| `flash_gui.py` | Entry point |
| `gui/window.py`, `gui/pages.py` | Main window and pages |
| `gui/projects.py` | List of firmware projects and how to find them |
| `gui/runner.py`, `gui/device.py` | Running tools, and ports and board state |
| `gui/soc_*.py` | Look and debug terminal shared with the other desktop tools |
| `packaging/` | Package scripts for Linux, macOS and Windows |
| `tests/` | Python tests |

## How it fits

![How bootloader-gui fits in](docs/diagrams/system.drawio.svg)

It runs the tools in `bootloader`, and builds and uploads the five demo applications, `factory-firmware` and `validation-firmware`; only the `bootloader` link is drawn, to keep the diagram readable.

## Documentation

- [Getting started](docs/getting-started.md)
- [Overview](docs/overview.md)
- [Packaging](packaging/README.md)
- [Changelog](CHANGELOG.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems as described in [SECURITY.md](SECURITY.md), not in a public issue.

## License

Dual licensed: AGPL-3.0-only ([LICENSE](LICENSE)) or a [proprietary license](LICENSE-PROPRIETARY.md). Third-party code keeps its own license.
