#!/usr/bin/env python3
"""Build the pinned UHD50 1.0 pair from a local, version-matched updater."""

import argparse
import json
import os
import subprocess
import zlib
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from struct import iter_unpack, pack, pack_into, unpack_from
from tempfile import TemporaryDirectory

from elftools.common.exceptions import ELFError
from elftools.elf.elffile import ELFFile

BOOT = Path(__file__).resolve().parent / "boot"
FIRMWARE_HASH = "e45747b0cadeb6acf4765835283507dd3e46e7ceeb2f2e143069667567dc2378"
FILES = ("marble_init.bin", "ffboot.bin")
PLAYBACK_BASE = 0x066BF000
RESET_OFFSET, RESET_LENGTH = 0x40274, 0x20000
CRC_FIELD = 0x27A18


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check_hash(data, expected, label):
    require(sha256(data).hexdigest() == expected, f"{label} SHA-256 mismatch")


def read_feature(path, recipe):
    with path.open("rb") as source:
        elf = ELFFile(source)
        require(
            elf["e_machine"] == "EM_AARCH64" and elf.little_endian,
            "Expected a little-endian AArch64 ELF",
        )
        sections = {}
        for name, (address, size) in recipe["sections"].items():
            section = elf.get_section_by_name(name)
            require(
                section is not None
                and section["sh_addr"] == address
                and section["sh_size"] == size,
                f"Unexpected layout for feature section {name}",
            )
            sections[address] = section.data()
        return sections


def apply_edits(buffer, edits):
    end = 0
    for address, value in edits:
        data = bytes.fromhex(value)
        require(
            end <= address and address + len(data) <= len(buffer),
            "Overlapping or out-of-range edit",
        )
        buffer[address : address + len(data)] = data
        end = address + len(data)


def rolling_sum(data):
    total = 0
    for (word,) in iter_unpack("<I", data):
        total = (((total >> 7) | (total << 25)) + word) & 0xFFFFFFFF
    return total


def create_phase_payloads(recipe, image, playback, sections):
    # Cache the words that an earlier phase will have written before a later check.
    installed = {}

    def expected_word(address, overrides):
        if address in overrides:
            return overrides[address]
        if address in installed:
            return installed[address]
        if PLAYBACK_BASE <= address <= PLAYBACK_BASE + len(playback) - 4:
            return unpack_from("<I", playback, address - PLAYBACK_BASE)[0]
        if address <= len(image) - 4:
            return unpack_from("<I", image, address)[0]
        return 0

    for phase in recipe["phases"]:
        overrides = dict(phase["expected_overrides"])
        writes = []
        for entry in phase["writes"]:
            if len(entry) == 2:
                writes.append(tuple(entry))
            else:
                start, count, source = entry
                require(
                    source == "elf"
                    and start in sections
                    and len(sections[start]) == count * 4,
                    "Feature section does not match the install recipe",
                )
                writes.extend(
                    (start + 4 * index, word)
                    for index, (word,) in enumerate(iter_unpack("<I", sections[start]))
                )
        payload = bytearray()
        for address, value in writes:
            payload += pack("<III", address, expected_word(address, overrides), value)
        for start, count in phase["guards"]:
            for address in range(start, start + 4 * count, 4):
                value = expected_word(address, overrides)
                payload += pack("<III", address, value, value)
        suffix = str(phase["phase"])
        defines = recipe["defines"]
        require(
            len(writes) == defines["WRITE" + suffix]
            and len(payload) // 4 == defines["COUNT" + suffix]
            and rolling_sum(payload) == defines["SUM" + suffix],
            f"Phase {suffix} differs from the UHD50 1.0 release recipe",
        )
        installed.update(writes)
        yield payload


def assemble_installer(clang, defines):
    cmd = [
        clang,
        "--target=aarch64-none-elf",
        "-c",
        str(BOOT / "resident_layout.S"),
        "-o",
        "-",
    ]
    cmd.extend(f"-D{name}={value:#x}" for name, value in defines.items())
    output = subprocess.run(cmd, check=True, stdout=subprocess.PIPE).stdout
    elf = ELFFile(BytesIO(output))
    require(
        elf["e_machine"] == "EM_AARCH64", "Unexpected installer object architecture"
    )
    require(
        all(s["sh_type"] not in ("SHT_REL", "SHT_RELA") for s in elf.iter_sections()),
        "Installer contains unresolved relocations",
    )
    return elf.get_section_by_name(".text").data()


def build_pair(args, recipe, working):
    feature = read_feature(args.elf, recipe)
    baseline = working / "baseline"
    subprocess.run(
        [
            args.cargo,
            "run",
            "--locked",
            "--release",
            "--manifest-path",
            str(BOOT / "Cargo.toml"),
            "--",
            str(args.firmware),
            str(baseline),
        ],
        check=True,
    )
    loader, image = (bytearray((baseline / name).read_bytes()) for name in FILES)
    for name, data in zip(FILES, (loader, image), strict=True):
        check_hash(data, recipe["baseline"][name], f"Intermediate {name}")

    playback = (baseline / "section6.bin").read_bytes()
    payload = b"".join(create_phase_payloads(recipe, image, playback, feature))

    with args.firmware.open("rb") as firmware:
        firmware.seek(RESET_OFFSET)
        reset = bytearray(
            firmware.read(RESET_LENGTH).translate(bytes(reversed(range(256))))
        )
    require(len(reset) == RESET_LENGTH, "Incomplete stock reset")
    apply_edits(reset, recipe["reset_edits"])
    image[:RESET_LENGTH] = reset

    program = assemble_installer(args.clang, recipe["defines"])
    copier = recipe["reset_copier"]
    entry, start, end = (copier[key] for key in ("entry", "text_start", "text_end"))
    image[entry : entry + 4] = program[entry : entry + 4]
    image[start:end] = program[start:end]
    cursor = end
    for start, end in copier["relocated_spans"]:
        size = end - start
        image[start:end] = program[cursor : cursor + size]
        cursor += size
    require(cursor == len(program), "Installer spans do not cover the compiled program")

    cursor = 0
    for start, size in recipe["staging"]:
        require(
            start + size <= len(image) and not any(image[start : start + size]),
            "Staging is occupied",
        )
        image[start : start + size] = payload[cursor : cursor + size]
        cursor += size
    require(cursor == len(payload), "Incomplete staging plan")
    apply_edits(loader, recipe["loader_edits"])
    pack_into("<Q", loader, CRC_FIELD, zlib.crc32(image))

    for name, data in zip(FILES, (loader, image), strict=True):
        check_hash(data, recipe["output"][name], f"UHD50 1.0 {name}")
    return loader, image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--firmware",
        required=True,
        type=Path,
        help="Fujifilm GFX100S II 1.20 GXUP0007.DAT",
    )
    parser.add_argument(
        "--elf",
        type=Path,
        default=Path("build/uhd50.elf"),
        help="Linked 1.0 payload from make",
    )
    parser.add_argument(
        "--out", required=True, type=Path, help="A new local output directory"
    )
    parser.add_argument("--clang", default=os.environ.get("CLANG", "clang"))
    parser.add_argument("--cargo", default=os.environ.get("CARGO", "cargo"))
    args = parser.parse_args()

    try:
        require(
            not args.out.exists() and not args.out.is_symlink(),
            "Choose a new output directory",
        )
        require(args.out.parent.is_dir(), "Create the output directory's parent first")
        check_hash(args.firmware.read_bytes(), FIRMWARE_HASH, "GFX100S II 1.20 updater")
        require(args.elf.is_file(), "Build the feature with make first")
        recipe = json.loads((BOOT / "uhd50-1.0.json").read_text(encoding="utf-8"))
        with TemporaryDirectory(prefix="uhd50-") as temp:
            data = build_pair(args, recipe, Path(temp))
        with TemporaryDirectory(prefix=".uhd50-output-", dir=args.out.parent) as temp:
            staged = Path(temp) / "pair"
            staged.mkdir()
            for name, blob in zip(FILES, data, strict=True):
                (staged / name).write_bytes(blob)
            args.out.mkdir()
            try:
                staged.replace(args.out)
            except OSError:
                args.out.rmdir()
                raise
        for name in FILES:
            print(f"{name}  {recipe['output'][name]}")
        print(f"UHD50 1.0 pair written to {args.out}")
    except (OSError, ValueError, ELFError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"Build failed: {exc}\n")


if __name__ == "__main__":
    main()
