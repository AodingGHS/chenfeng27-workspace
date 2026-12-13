// SPDX-License-Identifier: BSD-2-Clause-Patent
// Wire values are little-endian. ADT properties may be only four-byte aligned.
struct CfRange { uint64_t start, bytes; uint32_t type, reserved; };
static_assert (sizeof (CfRange) == 24, "firmware map ABI");
static const char *cfLookup (const void *map, unsigned length, uint64_t address, CfRange &out)
{
  if (!map || length != 16 + 512 * 24) return "bad size";
  const uint8_t *p = static_cast<const uint8_t *> (map);
  uint32_t header[4];
  __builtin_memcpy (header, p, 16);
  if (header[0] != 0x4d554643 || header[1] != 1 || !header[2] ||
      header[2] > 512 || header[3] != 24) return "invalid snapshot";
  if (!address || address >= 0x100000000ULL || (address & 4095)) return "list outside scope";
  bool found = false;
  for (unsigned i = 0; i < header[2]; ++i) {
    CfRange r;
    __builtin_memcpy (&r, p + 16 + 24 * i, 24);
    if (r.reserved || r.start >= 0x100000000ULL || !r.bytes || ((r.start | r.bytes) & 4095) ||
        r.start > ~0ULL - r.bytes) return "invalid descriptor";
    if (address < r.start || address - r.start >= r.bytes) continue;
    if (found) return "ambiguous descriptor";
    found = true;
    out = r;
  }
  return found ? nullptr : "no descriptor";
}
