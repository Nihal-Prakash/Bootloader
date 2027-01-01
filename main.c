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

// implemented Polling
enum {
  DATA = 0x1f0,
  COUNT = 0x1f2,
  LBA0 = 0x1f3,
  DRIVE = 0x1f6,
  CMD = 0x1f7,
  BSY = 0x80,
  DRDY = 0x40,
  DF = 0x20,
  DRQ = 8,
  ERR = 1
};

static int wait_ata(unsigned want) {
  for (unsigned n = 0; n < 1000000; n++) {
    unsigned s = ata_status();

    if (s & BSY)
      continue;
    if (s & (DF | ERR))
      return -1;
    if ((s & (DRDY | DRQ)) == want)
      return 0;
  }

  return -2;
}

// Implement Sector reads

static int read_sector(unsigned lba, unsigned short *dst) {
  if (lba >> 28)
    return -3; // outside range
  if (wait_ata(DRDY))
    return -4;

  outb(DRIVE, 0xe0 | (lba >> 24));
  for (int i = 0; i < 4; i++) {
    ata_status();
  }

  if (wait_ata(DRDY))
    return -5;

  outb(COUNT, 1); // exactly one sector

  for (int i = 0; i < 3; i++) {
    outb(LBA0 + i, lba >> (8 * i));
  }

  outb(CMD, 0x20);

  int rc = wait_ata(DRDY | DRQ);
  if (rc)
    return rc;

  for (int i = 0; i < 256; i++) {
    unsigned short word;
    __asm__ volatile("inw %w1, %0" : "=a"(word) : "d"(DATA));

    dst[i] = word;
  }

  return wait_ata(DRDY);
}

unsigned kernel_body_lba(unsigned first, unsigned setup_sects) {
  return first + 1 + setup_sects;
}

enum { KERNEL_BASE = 0x100000, MAX_BODY = 32 * 1024 * 1024 };

int load_kernel(unsigned lba, unsigned paras) {
  // reject large
  if (!paras || paras > MAX_BODY / 16)
    return -6;

  unsigned sectors = (paras + 31) / 32;

  for (unsigned i = 0; i < sectors; i++) {
    unsigned addr = KERNEL_BASE + i * 512;

    int rc = read_sector(lba + i, (unsigned short *)addr);

    if (rc)
      return rc;
  }

  return 0;
}
