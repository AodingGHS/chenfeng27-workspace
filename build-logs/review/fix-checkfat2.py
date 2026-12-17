import pathlib
p = pathlib.Path('/mnt/e/新建文件夹 (2)/build-logs/review/check-fat.py')
t = p.read_text()
# FAT type from SectorsPerFat16; use the matching FAT size field (the FAT16 boot-code
# area at 0x24/0x28 must not be read as FAT32 fields).
t = t.replace("    total = tot32 or tot16\n    spf = spf32 or spf16\n    fat32 = (spf16 == 0)\n",
              "    total = tot32 or tot16\n    fat32 = (spf16 == 0)\n    spf = spf32 if fat32 else spf16\n")
p.write_text(t)
print('parser fixed:', 'spf = spf32 if fat32 else spf16' in t)
