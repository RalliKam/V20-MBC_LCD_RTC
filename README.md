# V20-MBC | LCD and RTC for MS-DOS 2.11

Set the DOS clock from a DS3231 at startup and show the computer name, installed RAM and DOS version on a 16 × 2 LCD. The PCF8574T serial interface stays on the display. The programs use the existing V20-MBC IOS firmware.

[Illustrated installation guide (PDF)](docs/V20-MBC_LCD_RTC.pdf) · [LCD source](SRC/LCDI2C.ASM) · [Clock source](SRC/RTC.ASM)

~~~text
RTC: DOS date and time set.       Terminal

V20-MBC   512 KB                  LCD line 1
MS-DOS 2.11                       LCD line 2
~~~

The display shows a static startup message. DOS keeps time after the one-time sync. Run `RTC` again to resync. The utility only reads the hardware clock.

## What you need

- V20-MBC A250220 with an NEC V20, 512 or 1024 KB installed RAM, a working MS-DOS 2.11 boot disk and a writable A: drive. The reference setup uses IOS S260320-R241023.
- MCP23017 fitted at U10 and a DS3231 RTC module at J5. At startup, look for `IOS: Found GPE Option` and `IOS: Found RTC DS3231 Module`. Check the date and time that IOS prints. If necessary, hold USER during reset and choose **Set RTC time/date** in the IOS menu.
- A 5 V HD44780-compatible LCD 1602 with a PCF8574T I²C backpack, four short leads and pull-ups on the module. The program tries 7-bit addresses `0x27` and `0x3F`. Leave A0, A1 and A2 open on the standard PCF8574T board.
- For serial installation, use Tera Term 5 on the PC. On the V20-MBC, use either the V20-MBC XMODEM utility or DOS DEBUG. DOS, IOS, DEBUG and XMODEM.COM are supplied separately.

## Connect the LCD

Disconnect all power, including power from the USB serial adapter. Locate J7 above U10. With RESET and USER at the bottom, pin 1 is the square pad at the lower left of J7. All four wires use the even-numbered row nearest the board edge.

![J7 viewed from the component side, with the four connections to the LCD backpack](docs/J7.png)

| Backpack label | V20-MBC J7 pin | Signal |
| --- | ---: | --- |
| GND | 20 | Ground |
| VCC | 2 | +5 V |
| SDA | 18 | GPA0, data |
| SCL | 16 | GPA1, clock |

Follow the labels on the module. Leave J3 free. Keep port A dedicated to the display and disconnect any printer adapter before powering on. The program uses U10 to generate a separate I²C bus by pulling SDA and SCL low or releasing them. The DS3231 stays on the original IOS bus.

## Install with Tera Term 5

Extract the ZIP on the PC. Connect at the configured speed (normally 115200 baud), 8 data bits, no parity, 1 stop bit, no flow control, local echo off and transmit newline CR. Enter these commands on the V20-MBC to select the installation directory.

~~~dos
A:
CD \DOS
~~~

Choose **one** transfer method. If both programs are already installed, skip to [the tests](#test-before-changing-startup). To copy files directly, place both [DOS files](DOS/) in `A:\DOS` inside the boot disk image. Files placed beside the image in the SD card root are outside the DOS filesystem.

### Method A — XMODEM

At `A:\DOS>`, type `XMODEM`. These commands assume the **V20-MBC XMODEM 128 / DOS 2.11** utility with the syntax `XMODEM R NAME.EXT [bytes]`. If it is installed only in `A:\`, enter `PATH A:\DOS;A:\` and try again. This replaces the search path for this session. Keep any custom entries you need. If the receiver is unavailable, use Method B.

**Start each transfer on the V20-MBC.** Use the two rows in order. Complete one transfer before typing the next command. Preserve any existing destination file first.

| DOS receive command at `A:\DOS>` | PC file to send | Expected size |
| --- | --- | ---: |
| `XMODEM R RTC.COM 324` | [DOS/RTC.COM](DOS/RTC.COM) | 324 bytes |
| `XMODEM R LCDI2C.COM 704` | [DOS/LCDI2C.COM](DOS/LCDI2C.COM) | 704 bytes |

1. Enter the receive command in the first column and press **Enter**. Repeated `C` characters mean the receiver is requesting CRC.
2. On the PC, choose **File > Transfer > XMODEM > Send...** in Tera Term. Select the matching file from the extracted package. Leave **1K unchecked** for 128-byte blocks and start the transfer.
3. Wait for `OK` and the DOS prompt. Check the file size with `DIR RTC.COM` or `DIR LCDI2C.COM`. Repeat for the second file, then go to [the tests](#test-before-changing-startup).

The decimal byte counts remove padding from the last block. They apply to the supplied files. If you rebuild or edit a file, use its actual size in bytes.

### Method B — DEBUG macros

> **Installation using the Tera Term macros has not been tested.**

1. At `A:\DOS>`, type `DIR DEBUG.COM` and confirm that DEBUG is present.
2. In **Control > Macro**, run [RTC.TTL](TERATERM/RTC.TTL) and wait for confirmation. Then run [I2C.TTL](TERATERM/I2C.TTL) from the same directory. Leave the keyboard idle. Each macro reads back the bytes in DEBUG before writing the file. It stops if the target or its temporary file already exists.
3. Check `DIR RTC.COM` (324 bytes) and `DIR LCDI2C.COM` (704 bytes).

### Test before changing startup

~~~dos
RTC
TIME
DATE
LCDI2C 512
~~~

Press **Enter** at each new time or date prompt to keep the value. For two 512 KB banks use `LCDI2C 1024` instead. This argument describes fitted RAM. DOS supplies its own version. Allow several seconds for the LCD. Adjust the blue contrast trimmer if needed.

## Enable automatic startup

Choose **one** [512 KB](BOOT/512KB/) or [1024 KB](BOOT/1024KB/) folder. Each folder contains AUTOEXEC.BAT and STAGE.TTL. Either transfer method creates NEWBOOT.BAT so you can test it before replacing AUTOEXEC.BAT.

From drive A, first inspect the current startup file.

~~~dos
CD \
TYPE AUTOEXEC.BAT
DIR BOOTOLD.BAT
~~~

If BOOTOLD.BAT already exists, use a different unused backup name throughout. If AUTOEXEC.BAT exists, back it up and verify the copy.

~~~dos
COPY AUTOEXEC.BAT BOOTOLD.BAT
TYPE BOOTOLD.BAT
~~~

### Transfer the startup file to A:\

**XMODEM** — At `A:\>`, use **only the row for your RAM size**. Start the DOS command, then choose **File > Transfer > XMODEM > Send...** and send the indicated PC file with **1K unchecked**. If XMODEM.COM is in the DOS directory, make sure `A:\DOS` is on the search path.

| RAM | DOS receive command | PC file to send |
| --- | --- | --- |
| 512 KB | `XMODEM R NEWBOOT.BAT 66` | [BOOT/512KB/AUTOEXEC.BAT](BOOT/512KB/AUTOEXEC.BAT) |
| 1024 KB | `XMODEM R NEWBOOT.BAT 67` | [BOOT/1024KB/AUTOEXEC.BAT](BOOT/1024KB/AUTOEXEC.BAT) |

Wait for `OK`. Check `DIR NEWBOOT.BAT` for 66 or 67 bytes. DOS uses the destination name from the receive command, so the existing AUTOEXEC.BAT remains in place.

**DEBUG macro** — Alternatively, at `A:\>` make sure DEBUG is on the search path and run **STAGE.TTL** from the chosen folder through **Control > Macro**.

### Check the candidate and run it once

~~~dos
TYPE NEWBOOT.BAT
NEWBOOT
~~~

The 512 KB version contains these commands.

~~~dos
PATH A:\DOS
PROMPT $p$g
CD \DOS
RTC.COM
LCDI2C.COM 512
CD \
~~~

The commands switch into the DOS directory because the tested command interpreter skipped a direct program call with a full path. The last line returns to the root prompt.

**If you have custom startup commands**, merge the two program calls into the existing file from the DOS directory. Keep your original PATH entries. The supplied template replaces the entire file.

When the candidate works and the complete template is appropriate, install it and verify its contents before resetting the board.

~~~dos
COPY NEWBOOT.BAT AUTOEXEC.BAT
TYPE AUTOEXEC.BAT
~~~

To restore the saved startup file, use `COPY BOOTOLD.BAT AUTOEXEC.BAT` from `A:\`. If you had no original file, rename the new AUTOEXEC.BAT to an unused name to disable it.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| RTC missing or invalid | Check J5, the IOS boot message and RTC backup battery. Set a valid date and 24-hour time through IOS. RTC.COM accepts years 2000–2099. |
| Correct IOS time but DOS starts in 1980 | Run RTC.COM and check TIME and DATE. The tested DOS image can skip its native RTC read when CP/M Autoexec is enabled. RTC.COM checks the RTC flag independently. |
| Check U10 and J7 | Check for the GPE boot message. Verify ground and that both bus lines are high at idle. |
| LCD I2C error | Check power, SDA/SCL, address pads and module pull-ups. The display must acknowledge one of the two supported addresses. |
| Backlight on but no text | Adjust contrast. The expected PCF8574 wiring is P0 = RS, P1 = R/W, P2 = E, P3 = backlight active high, P4–P7 = D4–D7. An I²C acknowledgement alone cannot verify this mapping. |
| SPP active | Power down, disconnect the printer adapter and restart without the printer driver. |
| XMODEM does not start | Start the receiver on DOS first. Choose Send in Tera Term and disable 1K and software flow control. Press Esc while waiting for the sender or cancel an active transfer in Tera Term. |
| XMODEM reports an existing file | Inspect the destination and `XM$RX.$$$` in the current DOS directory. Preserve files you need before retrying. |
| Macro stops | If DEBUG is at its dash prompt, press Esc, then Q and Enter. Inspect the target and RTCSETUP.BIN, I2CSETUP.BIN or BOOTSET.BIN in the current directory. Preserve existing files before retrying. STAGE.TTL also checks for NEWBOOT.BAT. |

## Build

From the repository root, use NASM to create fresh binaries in the current directory.

~~~text
nasm -f bin -o RTC.COM SRC/RTC.ASM
nasm -f bin -o LCDI2C.COM SRC/LCDI2C.ASM
~~~

## References

- [Tera Term 5 XMODEM Send](https://teratermproject.github.io/manual/5/en/menu/file-transfer-xmodem-send.html) · [Block sizes and padding](https://teratermproject.github.io/manual/5/en/usage/tips/xmodem.html)
- [V20-MBC hardware, IOS and SD releases](https://hackaday.io/project/170924-v20-mbc-a-v20-8088-8080-cpu-homebrew-computer)
- [MS-DOS port for the V20-MBC](https://github.com/keyvin/v20mbc-msdos)
- [Microchip MCP23017](https://www.microchip.com/en-us/product/MCP23017) · [NXP PCF8574 and PCF8574A](https://www.nxp.com/docs/en/data-sheet/PCF8574_PCF8574A.pdf) · [LCD backpack pin mapping](https://docs.wokwi.com/parts/wokwi-lcd1602)

