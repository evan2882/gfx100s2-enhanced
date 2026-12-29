# GFX100S II Enhanced

> [!CAUTION]
> **EXPERIMENTAL CAMERA MODIFICATION · LIMITED HARDWARE TESTING · USE AT YOUR OWN RISK**
>
> This project is unofficial and has had limited testing on a **Fujifilm GFX100S II running body firmware 1.20**. Other firmware versions and camera models are outside the tested scope.
>
> - **Hardware results are preliminary.** An earlier R25 build recorded 4K 50p on one camera, with a longest verified take of 78 seconds. The UHD50 1.0 display changes were tested on a computer and still await on-camera confirmation. Long takes, heat, and reliability across settings and cards remain unverified.
> - **A failed test can leave the camera unresponsive or cost you a recording.** Back up your media, use a spare card, and keep experiments separate from paid work or footage you cannot reshoot. Stop if the camera behaves unexpectedly.
> - **This GitHub repository is source only.** Compiling it produces a feature ELF for development. It cannot create the bootable SD card files on its own. Keep the ELF off the camera's SD card. See [Source and build](#source-and-build) for the exact output.

UHD50 1.0 adds **3840 × 2160 at 50p** to the Movie Mode menu on the **Fujifilm GFX100S II running firmware 1.20**. It is an experimental, unofficial modification for internal recording.

With a version-matched integration already running on the camera, choose **Movie Mode → 4K 16∶9 → 50P** and confirm with **MENU/OK**. The extension uses the camera’s normal 25p standby and requests 50p for recording. It checks the sensor configuration and gain calibration before the transition, then restores live view after recording. Version 1.0 removes routine debug text and keeps the selected rate visible during a normal return.

R25 verified 4K 50p on a physical GFX100S II. The longest take contained 3,900 distinct frames over 78 seconds at 20 ms intervals. The owner confirmed normal shutdown. The additional display changes in 1.0 passed host replay and await on-camera confirmation. [Validation notes](validation/README.md)

## Source and build

`src/control.c` implements mode selection, calibration checks and recovery. `src/dispatch.S` connects those routines to camera firmware. `src/layout.ld` places the feature sections for 1.20. These are the consolidated inputs used by the UHD50 1.0 build from local revision `570c989ab16094b54de1b71ed1dba81cbe9adf51`.

Run `make` with Clang and LLVM’s `ld.lld` to build **`build/uhd50.elf`**, the linked AArch64 feature payload. If needed, select your compiler and linker with `CLANG=/path/to/clang` and `AARCH64_LINKER=/path/to/ld.lld`.

**Can I build the camera’s `marble_init.bin` and `ffboot.bin` from this repository?** No. That requires the separate 1.20 integration project, its version-matched firmware inputs, and its packaging and validation tools. The public release contains the feature source and linker layout only. Renaming or converting the ELF to a flat binary does not produce a working SD boot pair.

## Special thanks

- **hkaase** shared the GFX100S II 1.22 Slot 1 boot recipe and the rear-dial press plus AF-ON combination. That hardware report gave us a same-body reference for getting our 1.20 SD workflow running. [Technical reply](https://github.com/openfugaku/openfugaku-tools/pull/1689#issuecomment-8113144167) · [Published recipe](https://github.com/openfugaku/openfugaku-tools/pull/1820)
- **OpenFugaku and the FujiMod contributors** provided the emulator, SD boot research and firmware catalog that informed the project. [OpenFugaku Tools](https://github.com/openfugaku/openfugaku-tools)
- **Riho-He** documented SD boot and added movie modes on the GFX100 II. His project offered a comparison for how the native recording pipeline accepts a new mode. [open-gfx100ii](https://github.com/Riho-He/open-gfx100ii)
