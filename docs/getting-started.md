# Getting started

## Prerequisites

- Python 3.10+ (`make deps` installs PySide6, pyserial and cryptography)
- A checkout of `bootloader` at `../bootloader`, or set `BOOTLOADER_DIR`
- For flashing: the `stm32-dev` Docker image or OpenOCD

## Build

```bash
make deps
make package   # desktop package for this OS
```

## Run

```bash
make gui
```

## Test

```bash
make test
```

## Troubleshooting

- If the STM32CubeF7 SDK (`STM32CUBE_F7`) is missing, host builds fall back to Docker.
- If the running application does not answer HWLINK, use "Recover Board into BOOT".
