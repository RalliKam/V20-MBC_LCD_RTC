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
- For serial installation, use Tera Term 5 and DOS DEBUG. The macros contain the file bytes. You do not need an existing transfer utility. DOS, DEBUG and IOS are supplied separately.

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

## Install from Tera Term

If both COM files are already in `A:\DOS`, skip to the tests. If you have direct access to the DOS filesystem, copy the two files from [DOS](DOS/) into that directory. The boot drive lives inside a disk image. Placing files beside the image in the SD card root will not install them.

1. Extract the package on the PC. Connect at the configured speed (normally 115200 baud), 8 data bits, no parity, 1 stop bit, no flow control, local echo off and transmit newline CR.
2. At the DOS prompt, enter each line separately.

~~~dos
A:
CD \DOS
DIR DEBUG.COM
~~~

3. In **Control > Macro**, run [RTC.TTL](TERATERM/RTC.TTL) and wait for confirmation. Then run [I2C.TTL](TERATERM/I2C.TTL) from the same directory. Leave the keyboard idle. Each macro reads back the bytes in DEBUG before writing the file. It stops if the target or its temporary file already exists.
4. Check `DIR RTC.COM` (324 bytes) and `DIR LCDI2C.COM` (704 bytes).

### Test before changing startup

~~~dos
RTC
TIME
DATE
LCDI2C 512
~~~

Press **Enter** at each new time or date prompt to keep the value. For two 512 KB banks use `LCDI2C 1024` instead. This argument describes fitted RAM. DOS supplies its own version. Allow several seconds for the LCD. Adjust the blue contrast trimmer if needed.

## Enable automatic startup

Choose **one** [512 KB](BOOT/512KB/) or [1024 KB](BOOT/1024KB/) folder. Each contains a complete AUTOEXEC.BAT and a Tera Term macro that transfers it under the temporary name NEWBOOT.BAT.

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

At the root prompt, make sure DEBUG is on the search path and run the selected **STAGE.TTL** through Control > Macro. The macro leaves AUTOEXEC.BAT unchanged. Check the candidate and run it once.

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
| Macro stops | If DEBUG is at its dash prompt, press Esc, then Q and Enter. Inspect the target and RTCSETUP.BIN, I2CSETUP.BIN or BOOTSET.BIN in the current directory. Preserve existing files before retrying. STAGE.TTL also checks for NEWBOOT.BAT. |

## Build and verification

From the repository root, use NASM to create fresh binaries in the current directory.

~~~text
nasm -f bin -o RTC.COM SRC/RTC.ASM
nasm -f bin -o LCDI2C.COM SRC/LCDI2C.ASM
~~~

The bundled macros embed the distributed binaries and batch files. After source changes, transfer your rebuilt files separately or update the macros.

The DOS commands, DEBUG byte checks, startup and backup restoration were tested with an emulated MS-DOS 2.11 boot image and simulated peripherals. Both RAM options, both LCD addresses, a missing RTC and leap-day handling were checked. Physical hardware and live Tera Term timing still need verification.

## References

- [V20-MBC hardware, IOS and SD releases](https://hackaday.io/project/170924-v20-mbc-a-v20-8088-8080-cpu-homebrew-computer)
- [MS-DOS port for the V20-MBC](https://github.com/keyvin/v20mbc-msdos)
- [Microchip MCP23017](https://www.microchip.com/en-us/product/MCP23017) · [NXP PCF8574 and PCF8574A](https://www.nxp.com/docs/en/data-sheet/PCF8574_PCF8574A.pdf) · [LCD backpack pin mapping](https://docs.wokwi.com/parts/wokwi-lcd1602)

