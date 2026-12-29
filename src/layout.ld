ENTRY(stamp)
SECTIONS {
  .entry 0x16eb680 : { *(.text.entry) *(.aux) *(.rodata .rodata.*) . = ALIGN(4); }
  .logic 0x3563380 : { *(.text) *(.rodata .rodata.*) . = ALIGN(4); }
  .display 0x6b07780 : { *(.text.display) *(.panel) . = ALIGN(4); }

  .recorder 0x2d14800 : { *(.recorder) . = ALIGN(4); }
  .journal 0x753c400 : { *(.journal) *(.ui) *(.ui_text) . = ALIGN(4); }
  .queue 0x1e02480 (NOLOAD) : { *(.bss.ring) . = ALIGN(4); }
  .work 0x1e02a00 (NOLOAD) : { *(.bss .bss.*) . = ALIGN(4); }
  /DISCARD/ : { *(.comment .note* .eh_frame*) }
}
dispatch = 0x148b658;
resume_pick = 0x33b99ec;
next_recorder = 0x3154990;
next_preview = 0x34d47c4;
next_callback = 0x34894dc;
resume_disabled = 0x34ba8b8;
resume_released = 0x34ba8c0;
resume_closed = 0x34ba944;
resume_prepared = 0x34ba94c;
resume_started = 0x34ba964;
start_error = 0x34bab20;
resume_copy = 0x34bd85c;
draw = 0x66c2400;
next_stop = 0x320d7b4;
next_selector = 0x34c8e1c;
next_gains = 0x34c43a8;
next_control = 0x34ba750;
next_b0 = 0x3485574;
next_b1 = 0x34855bc;
next_a0 = 0x348557c;
next_a1 = 0x34855c4;
bad_a0 = 0x3485584;
bad_a1 = 0x34855b0;
next_r0 = 0x348544c;
next_r1 = 0x34854f8;

native_primary = 0x13ceba4;
native_mirror = 0x13cec3c;
native_geometry = 0x309150c;
native_history = 0x34bed50;
native_gain = 0x34c8b14;
native_keys = 0x34c8ac8;
after_primary = 0x3412594;
after_secondary = 0x34125ec;
after_query = 0x3413de4;
r17_1445d98 = 0x1445d98;
r17_145a00c = 0x145a00c;
r17_145a07c = 0x145a07c;
r17_145c2b8 = 0x145c2b8;
r17_162b7bc = 0x162b7bc;
r17_162d2d8 = 0x162d2d8;
r17_162d3a8 = 0x162d3a8;
r17_162ece8 = 0x162ece8;
r17_333916c = 0x333916c;
r17_333a9e0 = 0x333a9e0;
r17_333b218 = 0x333b218;
r17_333bb00 = 0x333bb00;
r17_3469a18 = 0x3469a18;
r17_3469a68 = 0x3469a68;
r17_3482638 = 0x3482638;
r17_3485424 = 0x3485424;
r17_3485450 = 0x3485450;
r17_3485558 = 0x3485558;
r17_348558c = 0x348558c;
r17_34894dc = 0x34894dc;
r17_3490914 = 0x3490914;
r17_3490a18 = 0x3490a18;
r17_34b6a14 = 0x34b6a14;
r17_34c4130 = 0x34c4130;
r17_34c41d4 = 0x34c41d4;
r17_34c8ac8 = 0x34c8ac8;
r17_34c8b14 = 0x34c8b14;
r17_34c9fec = 0x34c9fec;
r17_34ca0b8 = 0x34ca0b8;
r17_34ca0c0 = 0x34ca0c0;
r17_34ca0d0 = 0x34ca0d0;
r17_34cdf34 = 0x34cdf34;

next_media = 0x11eae54;
format_lookup = 0x15e0bc8;
native_frame = 0x15d741c;
native_switch = 0x3445b98;

movie_exposure = 0x33b48a0;
native_status = 0x3026544;
read_item = 0x303dcb4;
navigate = 0x300dcd8;
apply_item = 0x3013c6c;
resume_hud = 0x6718268; native_badge = 0x2d628bc;
