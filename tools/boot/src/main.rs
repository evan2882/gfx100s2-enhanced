// SPDX-License-Identifier: GPL-2.0-only
// Prepare the checked, intermediate 1.20 image and local section-6 readback.
use fujimod_recovery::{
    image::{Bss, Compression, Region, Source},
    Recipe, StartupOptions,
};
use std::{env, fs, path::PathBuf};

const DAT_SHA: &str = "e45747b0cadeb6acf4765835283507dd3e46e7ceeb2f2e143069667567dc2378";
const S6_SHA: &str = "03e82a9c83420f06cfb5a6267b8f17942db4259b1769d41d9102968a872a5f76";
const S6_OFFSET: usize = 0x01580274;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args = env::args_os().skip(1).collect::<Vec<_>>();
    let [dat_path, destination] = args.as_slice() else {
        return Err("Usage: gfx100s2-uhd50-baseline GXUP0007.DAT TEMP_DIR".into());
    };
    let destination = PathBuf::from(destination);
    let dat = fs::read(dat_path)?;
    if dat.len() != 103_860_300 || fujimod_firmware::sha256(&dat) != DAT_SHA {
        return Err("Expected the original GFX100S II 1.20 updater".into());
    }
    let mut recipe: Recipe = serde_json::from_str(include_str!("../baseline-120.json"))?;
    let plan = recipe.plan.as_mut().ok_or("Missing RAM plan")?;
    plan.size = 0x66bf000;
    plan.bss.push(Bss {
        name: "section4 cold BSS".into(),
        address: 0x1e03000,
        size: 0x2d14000 - 0x1e03000,
    });
    plan.regions.push(Region {
        name: "section5 initialized data".into(),
        address: 0x2d14000,
        source: Source {
            dat_offset: 0xc20274,
            size: 0x960000,
            compression: Compression::Method4,
            decoded_size: 0x1590000,
            sha256: "fccfa3e5f0306866539292ec930231c464e3ce8ec356b10c0162a44b096cfd5c".into(),
            initialized_prefix: None,
        },
    });
    plan.bss.push(Bss {
        name: "section5 cold BSS".into(),
        address: 0x42a4000,
        size: 0x66bf000 - 0x42a4000,
    });
    recipe
        .xp5
        .as_mut()
        .and_then(|xp5| xp5.stock_selector.as_mut())
        .ok_or("Missing stock-selector config")?
        .transfer_clock_divider = Some(4);
    let files = recipe.build_boot_files(&dat, StartupOptions::default())?;
    if files.len() != 2 || files[0].name != "marble_init.bin" || files[1].name != "ffboot.bin" {
        return Err("Unexpected intermediate files".into());
    }

    // Playback is decoded solely to supply comparison words in the live checks.
    let header = fujimod_firmware::invert(&dat[S6_OFFSET + 4..S6_OFFSET + 8]);
    let size = u32::from_le_bytes(header.try_into().map_err(|_| "Playback header")?) as usize;
    let bytes = dat
        .get(S6_OFFSET..S6_OFFSET + size)
        .ok_or("Playback extent")?;
    let (section6, _) = fujimod_firmware::decompress(&fujimod_firmware::invert(bytes))?;
    if fujimod_firmware::sha256(&section6) != S6_SHA {
        return Err("Unexpected playback section".into());
    }

    fs::create_dir(&destination)?;
    for file in files {
        fs::write(destination.join(file.name), file.bytes)?;
    }
    fs::write(destination.join("section6.bin"), section6)?;
    Ok(())
}
