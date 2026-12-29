# GFX100S II Enhanced

> [!CAUTION]
> **EXPERIMENTAL CAMERA MODIFICATION · LIMITED HARDWARE TESTING · USE AT YOUR OWN RISK**
>
> This project is unofficial and has had limited testing on a **Fujifilm GFX100S II running body firmware 1.20**. Other firmware versions and camera models are outside the tested scope.
>
> - **Hardware results are preliminary.** An earlier R25 build recorded 4K 50p on one camera, with a longest verified take of 78 seconds. The UHD50 1.0 display changes were tested on a computer and still await on-camera confirmation. Long takes, heat, and reliability across settings and cards remain unverified.
> - **A failed test can leave the camera unresponsive or cost you a recording.** Back up your media, use a spare card, and keep experiments separate from paid work or footage you cannot reshoot. Stop if the camera behaves unexpectedly.
> - **Firmware inputs and boot files are kept local.** The builder requires your own matching 1.20 updater. Use only its two verified SD boot files on a spare card. Keep the updater and the feature ELF off that card.

UHD50 1.0 adds **3840 × 2160 at 50p** to the Movie Mode menu on the **Fujifilm GFX100S II running firmware 1.20**. It is an experimental, unofficial modification for internal recording.

With a version-matched integration already running on the camera, choose **Movie Mode → 4K 16∶9 → 50P** and confirm with **MENU/OK**. The extension uses the camera’s normal 25p standby and requests 50p for recording. It checks the sensor configuration and gain calibration before the transition, then restores live view after recording. Version 1.0 removes routine debug text and keeps the selected rate visible during a normal return.

R25 verified 4K 50p on a physical GFX100S II. The longest take contained 3,900 distinct frames over 78 seconds at 20 ms intervals. The owner confirmed normal shutdown. The additional display changes in 1.0 passed host replay and await on-camera confirmation. [Validation notes](validation/README.md)

## Video research

These are experiments for the GFX100S II on firmware 1.20. The current release provides UHD 50p.

- **4∶3 Open Gate at 24p** would give more vertical coverage for reframing, stabilization, and anamorphic shooting. We have seen a moving 4∶3 preview with extra vertical coverage on the camera. The target is a **3840 × 2880, 10-bit H.265 MOV** recorded to SD. Starting and saving a usable Open Gate clip, then returning reliably to live view, still need verification.
- **8K UHD recording** is a candidate for more detail and room to crop. In host tests the firmware selected a **7680 × 4320** sensor window at **23.98, 24, 25, and 29.97p**. **24p** is the first candidate because the timing model shows more margin than 29.97p. The camera has yet to capture or encode an 8K frame in our tests. The next checks are gain calibration, image processing, and buffer capacity. Downsampling an 8K readout to 4K is a separate possibility that would also need a working scaling path.

The research notes list the observed sensor modes and recording checkpoints, explain where the tests stopped, and give contributors a starting experiment for each feature. [Technical notes and how to contribute](research/README.md)

## Source and build

`src/control.c` implements mode selection, calibration checks and recovery. `src/dispatch.S` connects those routines to camera firmware. `src/layout.ld` places the feature sections for 1.20. These are the consolidated inputs used by the UHD50 1.0 build from local revision `570c989ab16094b54de1b71ed1dba81cbe9adf51`.

Run `make` to compile the feature as `build/uhd50.elf`. The separate boot builder combines that ELF with a matching local updater and verifies the resulting release pair. This follows the source and recipe distribution model used by Riho-He's GFX100 II project. [open-gfx100ii](https://github.com/Riho-He/open-gfx100ii#readme)

### Build the SD boot files

You need Git, Make, Python 3.10 or later, Clang with AArch64 target support, LLVM's `ld.lld`, and a current stable Rust toolchain with Cargo. The first build fetches pinned OpenFugaku source and Cargo dependencies. The build was verified on an Apple Silicon Mac.

Provide your own original Fujifilm **GFX100S II 1.20** `GXUP0007.DAT`. Newer firmware can use the same filename. The tool checks the content against SHA-256 `e45747b0cadeb6acf4765835283507dd3e46e7ceeb2f2e143069667567dc2378` before building. Fujifilm retains rights to its firmware. Review its terms and any local requirements before using the builder. [Fujifilm firmware page and terms](https://www.fujifilm-x.com/global/support/download/firmware/cameras/gfx100s-ii/)

From the repository root, use these commands on macOS or Linux. Replace the firmware path with the path to your copy.

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
make
python tools/build_boot.py --firmware /path/to/1.20/GXUP0007.DAT --out sd-boot
```

If Clang or LLVM's linker is installed elsewhere, use `make CLANG=/path/to/clang AARCH64_LINKER=/path/to/ld.lld` and pass the same Clang path with `--clang` to the boot builder. Choose a new output directory for each build.

The builder writes `sd-boot/marble_init.bin` and `sd-boot/ffboot.bin` only after both contents match the pinned UHD50 1.0 hashes. It stages its intermediates in a temporary directory on your computer. [Build recipe and output checksums](tools/boot/uhd50-1.0.json)

### Use a spare SD card

1. Back up the card. Copy both verified files to the root of the spare SD card and eject it normally. Use **Slot 1** on a **GFX100S II already running 1.20**.
2. With the camera off, hold **AF-ON** and press the **rear command dial inward** while switching the camera on. Release the controls after about two seconds. Decline any prompt to update firmware or format the card.
3. In Movie Mode, choose **4K 16∶9 → 50P** and confirm with **MENU/OK**. Test with a short, expendable clip and wait for saving to finish before recording again.
4. For ordinary startup, switch off, wait for card activity to finish, remove the spare card, and restart normally.

## Special thanks

- **hkaase** shared the GFX100S II 1.22 Slot 1 boot recipe and the rear-dial press plus AF-ON combination. That hardware report gave us a same-body reference for getting our 1.20 SD workflow running. [Technical reply](https://github.com/openfugaku/openfugaku-tools/pull/1689#issuecomment-8113144167) · [Published recipe](https://github.com/openfugaku/openfugaku-tools/pull/1820)
- **OpenFugaku and the FujiMod contributors** provided the emulator, SD boot research and firmware catalog that informed the project. [OpenFugaku Tools](https://github.com/openfugaku/openfugaku-tools)
- **Riho-He** documented SD boot and added movie modes on the GFX100 II. His project offered a comparison for how the native recording pipeline accepts a new mode. [open-gfx100ii](https://github.com/Riho-He/open-gfx100ii)
