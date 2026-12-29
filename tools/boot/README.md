# UHD50 1.0 SD boot integration

`src/main.rs` builds the intermediate 1.20 pair from the original locally supplied updater using the pinned OpenFugaku Tools library. Its linked wrapper uses GPL-2.0-only. The upstream source revision is recorded in Cargo.toml and Cargo.lock. [GPL-2.0 text](COPYING) · [OpenFugaku Tools](https://github.com/openfugaku/openfugaku-tools/tree/98e18fef3ba438b17f2c9bde06bc032f284059a9)

`baseline-120.json` describes the version-specific input and memory layout. `uhd50-1.0.json` records the validated local release's SD reader and reset edits, section ranges, and runtime installation recipe. The feature instructions come from the locally linked ELF, the installer comes from the assembly in this directory, and comparison words come from the caller's stock image or the preceding install phase. The recipe pins both intermediate and final SHA-256 hashes.

The supported output is the fixed UHD50 1.0 release. A feature change or a compiler that generates different machine code can produce a mismatch. The builder exits without publishing a pair in either case. The standalone build does not include the internal lab's hardware replay suite.
