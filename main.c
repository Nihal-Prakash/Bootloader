enum { ATA_ALT_STATUS = 0x3f6 };

static inline unsigned char inb(unsigned short port) {
  unsigned char value;

  // Read 1 byte from port DX into AL
  __asm__ volatile("inb %1, %0" : "=a"(value) : "d"(port));

  return value;
}

static inline void outb(unsigned short port, unsigned char value) {
  // Write 1 byte from AL to port DX
  __asm__ volatile("outb %0, %1" : : "a"(value), "d"(port));
}

unsigned ata_status(void) { return inb(ATA_ALT_STATUS); }

unsigned kernel_body_lba(unsigned first, unsigned setup_sects) {
  return first + 1 + setup_sects;
}
