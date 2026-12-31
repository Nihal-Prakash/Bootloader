unsigned kernel_body_lba(unsigned first, unsigned setup_sects) {
  return first + 1 + setup_sects;
}
