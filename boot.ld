ENTRY(_start)

SECTIONS {
    .boot 0x7c00 : {
        boot.o(.text)
    }

    .stage2 0x7e00 : {
        main.o(.text* .rodata*)
    }

    .bss : {
        *(.data*) *(.bss*) *(COMMON)
    }

    ASSERT(SIZEOF(.boot) == 512, "Bad boot sector")
    ASSERT(SIZEOF(.stage2) <= 512, "Stage 2 exceeds LBA 1")
    ASSERT(SIZEOF(.bss) == 0, "No writable static storage yet")
}
