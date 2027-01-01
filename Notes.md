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

