# ATA Register Status:

Bit    7     6     5     4     3     2     1     0
     ┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┐
     │ BSY │ DRDY│ DF  │ DSC │ DRQ │ CORR│ IDX │ ERR │
     └─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┘


* Hence if the ATA_Status returns `0x48` => 01001000 so we can say that flags ``DRDY`` and ``DRQ`` are set 

1. BSY  ==> Device busy 
2. DRDY ==> Device ready 
3. DF   ==> Device fault 
4. DRQ  ==> Data transfer request 
5. ERR  ==> Error 

---
# LBA28 addressing 

| LBA bits | Port | C exp |
|--- | --- | ---|
|0-7 | `0x1F3` |lba truncated to a byte |
|8-15|`0x1F4`|lba >> 8 truncated |
|16-23| `0x1F5`|lba >> 16 truncated|
| 24-27 |`0x1F6`|lba >> 24|





