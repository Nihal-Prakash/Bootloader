.code16
.text 
.global _start

.equ SETUP_SEG, 0x1000
.equ KERNEL_LBA, 2
.equ SECTOR_BYTES, 512
.equ MAX_SETUP, 63

.equ BIOS_DISK, 0x13
.equ CHECK_EDD, 0x41
.equ READ_LBA, 0x42

#boot header offset 
.equ HDR_TYPE_OF_LOADER, 0x210
.equ HDR_LOADFLAGS, 0x211
.equ HDR_HEAP_END_PTR, 0x224  

#boot protocol constants
.equ LOADER_ID, 0xff 
.equ CAN_USE_HEAP, (1 << 7)
.equ HEAP_PTR_BIAS, 0x200

#runtime mem layout 
.equ SETUP_STACK_TOP, 0xe000 

.equ HDR_CMD_LINE_PTR, 0x228
.equ CMDLINE_OFFSET, SETUP_STACK_TOP
.equ CMDLINE_ADDR, (SETUP_SEG << 4) + CMDLINE_OFFSET
.equ STAGE2_SEG, 0x07e0
 
_start:
  cli 
  jmp $0, $entry

entry:
  xorw %ax, %ax
  movw %ax, %ds 
  movw %ax, %ss 
  movw $0x7c00, %sp 

  movb %dl, boot_drive 
  sti 

  movb $CHECK_EDD, %ah
  movw $0x55aa, %bx
    stc
    int $BIOS_DISK
    jc no_edd

    cmpw $0xaa55, %bx
    jne no_edd

    testw $1, %cx
    jz no_edd

    # Load first two Linux sectors
    call read_next #Load compiled C code from LBA 1 into 0x7e00
    
    movw $0, dap_offset
    movw $SETUP_SEG, dap_segment

    call read_next
    call read_next


    movw $SETUP_SEG, %ax
    movw %ax, %es

    # Linux boot_flag
    cmpw $0xaa55, %es:0x1fe
    jne bad_header

    # Linux HdrS signature
    cmpl $0x53726448, %es:0x202
    jne bad_header

    # Minimum boot protocol 2.02
    cmpw $0x0202, %es:0x206
    jb bad_header

    # LOAD_HIGH
    testb $1, %es:0x211
    jz bad_header

    # Read setup_sects
    movzbw %es:0x1f1, %ax

    testw %ax, %ax
    jnz save_count

    movw $4, %ax

save_count:
    cmpw $MAX_SETUP, %ax
    ja bad_header

    movw %ax, setup_sector_count
    decw %ax
    movw %ax, remaining

load_more:
    cmpw $0, remaining
    je setup_done

    call read_next

    decw remaining
    jmp load_more

# Read one sector and advance the packet
read_next:
    movw $1, dap_count
    movw $dap, %si

    movb boot_drive, %dl
    movb $READ_LBA, %ah

    stc
    int $BIOS_DISK
    jc disk_error

    incw dap_lba
    addw $SECTOR_BYTES, dap_offset

    ret

setup_done:
    movw $SETUP_SEG, %ax 
    movw %ax, %es 

    movb $LOADER_ID, %es:HDR_TYPE_OF_LOADER 

    movw $(SETUP_STACK_TOP - HEAP_PTR_BIAS), %es:HDR_HEAP_END_PTR

    orb $CAN_USE_HEAP, %es:HDR_LOADFLAGS 

    cld                              # Copy towards higher addresses
    movw $cmdline, %si                # Source: DS:SI
    movw $CMDLINE_OFFSET, %di         # Destination: ES:DI
    movw $(cmdline_end - cmdline), %cx # Bytes, including null
    rep movsb                        # Copy CX bytes
    movl $CMDLINE_ADDR, %es:HDR_CMD_LINE_PTR

    #lgdtl gdt_descriptor #cpu needs to know where gdt resides and how large it is
    cli                       # Disable maskable interrupts
    inb $0x92, %al            # Read System Control Port A
    orb $0x02, %al            # Enable A20 (bit 1)
    andb $0xfe, %al           # Keep fast reset disabled (bit 0)
    outb %al, $0x92

    lgdtl gdt_descriptor
    movl %cr0, %eax
    orl $1, %eax              # Set PE, preserve remaining bits
    movl %eax, %cr0
    ljmpl $CODE_SEL, $pm_entry # Reload CS using our GDT

.code32
pm_entry:
    movw $DATA_SEL, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %fs
    movw %ax, %gs
    movw %ax, %ss
    movl $_start, %esp # Reuse stack below boot sector

    subl $8, %esp                    # Alignment padding

    movzwl setup_sector_count, %eax  # Convert 16-bit count to 32-bit
    pushl %eax                       # Second argument
    pushl $KERNEL_LBA                # First argument

    call kernel_body_lba             # Execute our C function

    addl $16, %esp                   # Restore stack; result in EAX
    movl %eax, %ebx                  # preserve previous kernel LBA result
    call ata_probe                   # temp TEST [[IMPORTANT]]

pm_halt:
    hlt
pm_resume:
    jmp pm_halt
.code16   

no_edd:
    movw $unsupported, %si
    jmp print

bad_header:
    movw $invalid, %si
    jmp print

disk_error:
    movw $failed, %si

print:
    cld
    lodsb
    testb %al, %al
    jz halt

    movb $0x0e, %ah
    movw $7, %bx
    int $0x10

    jmp print

halt:
    cli
    hlt
    jmp halt

# Disk Address Packet
.balign 4

dap:
    .byte 16, 0

dap_count:
    .word 1

dap_offset:
    .word 0

dap_segment:
  .word STAGE2_SEG

dap_lba:
    .quad KERNEL_LBA - 1

# Bootloader variables
boot_drive:         .byte 0
setup_sector_count: .word 0
remaining:          .word 0

# Diagnostic messages
unsupported: .asciz "No BIOS LBA support"
invalid:     .asciz "Unsupported Linux image"
failed:      .asciz "Disk read failed"

cmdline: .asciz "console=tty0"
cmdline_end:

.balign 8 
gdt_start:
  .quad 0 

gdt_code: 
  .word 0xffff, 0x0000 #Limit low, base low 
  .byte 0x00, 0x9a, 0xcf, 0x00 #Base, access, flags, base 

gdt_data: 
  .word 0xffff, 0x0000
  .byte 0x00, 0x92, 0xcf, 0x00 #Writable data segment 

gdt_end: 
  
.equ CODE_SEL, gdt_code - gdt_start 
.equ DATA_SEL, gdt_data - gdt_start

gdt_descriptor:
    .word gdt_end - gdt_start - 1    # Last valid byte offset
    .long gdt_start                 # GDT linear address

.org 510, 0
.word 0xaa55

