"""Bounds and malformed-input counterexamples for the Mach-O fileset readers."""
import struct
import unittest

from check_fileset import entries
from check_loader_header import member_info

MH_MAGIC_64 = 0xFEEDFACF
CPU_ARM64E = 0x0100000C
MH_EXECUTE = 2
MH_FILESET = 12
LC_SEGMENT_64 = 0x19
LC_UNIXTHREAD = 5
LC_FILESET_ENTRY = 0x80000035
MEMBER_OFFSET = 0x100
MEMBER_ENTRY = 0xFFFFFFF007004040
SEGMENT_VA = 0xFFFFFFF007004000


def mach_header(ncmds, sizeofcmds, kind):
    return struct.pack("<8I", MH_MAGIC_64, CPU_ARM64E, 0x80000002, kind,
                       ncmds, sizeofcmds, 0, 0)


def fileset_cmd(name_bytes=b"com.apple.kernel\0", fileoff=MEMBER_OFFSET, size=56,
                name_off=32):
    buf = bytearray(max(size, 8))
    struct.pack_into("<II", buf, 0, LC_FILESET_ENTRY, size)
    if size >= 24 and size <= len(buf):
        struct.pack_into("<Q", buf, 16, fileoff)
    if size >= 28 and size <= len(buf):
        struct.pack_into("<I", buf, 24, name_off)
    if size >= 32 and size <= len(buf):
        struct.pack_into("<I", buf, 28, 0)
        if 0 <= name_off < size:
            take = min(len(name_bytes), size - name_off)
            buf[name_off:name_off + take] = name_bytes[:take]
    return bytes(buf[:size])


def segment_cmd(size=72, initprot=4, filesize=0x100):
    buf = bytearray(max(size, 8))
    struct.pack_into("<II", buf, 0, LC_SEGMENT_64, size)
    if size >= 72:
        buf[8:24] = b"__TEXT\0" + bytes(9)
        struct.pack_into("<4Q", buf, 24, SEGMENT_VA, 0x2000, 0, filesize)
        struct.pack_into("<4I", buf, 56, 7, initprot, 0, 0)
    return bytes(buf[:size])


def unixthread_cmd(size=288, entry=MEMBER_ENTRY):
    buf = bytearray(max(size, 8))
    struct.pack_into("<II", buf, 0, LC_UNIXTHREAD, size)
    if size >= 16:
        struct.pack_into("<II", buf, 8, 6, 68)
    if size >= 280:
        struct.pack_into("<Q", buf, 272, entry)
    return bytes(buf[:size])


def member_image(commands, kind=MH_EXECUTE, count=None):
    body = b"".join(commands)
    return mach_header(len(commands) if count is None else count, len(body), kind) + body


def wrap_root(commands, payload=b"", member_at=MEMBER_OFFSET, count=None, size=None):
    body = b"".join(commands)
    root = mach_header(len(commands) if count is None else count,
                       len(body) if size is None else size, MH_FILESET) + body
    if len(root) > member_at:
        raise ValueError("test fixture root commands overlap member")
    return root + bytes(member_at - len(root)) + payload


class FilesetEntriesTests(unittest.TestCase):
    def valid(self):
        member = member_image([segment_cmd(), unixthread_cmd()])
        return wrap_root([fileset_cmd(), fileset_cmd(b"com.apple.foo\0")], member)

    def test_valid_fileset_parses(self):
        data = self.valid()
        self.assertEqual(entries(data), {"com.apple.kernel", "com.apple.foo"})

    def test_truncated_header_and_command(self):
        for data in (b"\xcf\xfa\xed\xfe", mach_header(1, 4, MH_FILESET) + b"\0" * 4):
            with self.subTest(data=data[:8]):
                with self.assertRaises(ValueError):
                    entries(data)

    def test_short_fileset_entry_does_not_read_cross_command(self):
        # A 24-byte LC_FILESET_ENTRY followed by a valid command: reading +24 would spill into it.
        short = bytearray(24)
        struct.pack_into("<II", short, 0, LC_FILESET_ENTRY, 24)
        struct.pack_into("<Q", short, 16, MEMBER_OFFSET)
        data = wrap_root([bytes(short), fileset_cmd()], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Truncated fileset entry"):
            entries(data)

    def test_bad_identifier_offset(self):
        data = wrap_root([fileset_cmd(name_off=8)], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Bad identifier offset"):
            entries(data)

    def test_unterminated_identifier(self):
        data = wrap_root([fileset_cmd(b"A" * 24)], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Unterminated identifier"):
            entries(data)

    def test_invalid_utf8_identifier(self):
        data = wrap_root([fileset_cmd(b"\xff\xfe\0")], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Bad identifier encoding"):
            entries(data)

    def test_duplicate_identifier(self):
        data = wrap_root([fileset_cmd(), fileset_cmd()], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Duplicate fileset identifier"):
            entries(data)

    def test_missing_kernel_identifier(self):
        data = wrap_root([fileset_cmd(b"com.apple.foo\0")], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "Incomplete fileset"):
            entries(data)

    def test_unaligned_command_size(self):
        data = mach_header(1, 4, MH_FILESET) + struct.pack("<II", 0x80000035, 12)
        with self.assertRaises(ValueError):
            entries(data)


class MemberInfoTests(unittest.TestCase):
    def valid(self):
        member = member_image([segment_cmd(), unixthread_cmd()])
        return wrap_root([fileset_cmd(), fileset_cmd(b"com.apple.foo\0")], member)

    def test_valid_member_parses(self):
        header, entry, ranges = member_info(self.valid())
        self.assertEqual(header, MEMBER_OFFSET)
        self.assertEqual(entry, MEMBER_ENTRY)
        self.assertEqual(ranges, [(SEGMENT_VA, SEGMENT_VA + 0x100)])

    def test_short_fileset_entry_does_not_crash(self):
        short = bytearray(24)
        struct.pack_into("<II", short, 0, LC_FILESET_ENTRY, 24)
        data = wrap_root([bytes(short)], member_image([unixthread_cmd()]))
        with self.assertRaises(ValueError):
            member_info(data)

    def test_bad_and_unterminated_and_invalid_names(self):
        cases = [
            (fileset_cmd(name_off=8), "offset"),
            (fileset_cmd(b"A" * 24), "unterminated"),
            (fileset_cmd(b"\xff\xfe\0"), "encoding"),
        ]
        for cmd, text in cases:
            with self.subTest(text=text):
                data = wrap_root([cmd], member_image([unixthread_cmd()]))
                with self.assertRaisesRegex(ValueError, text):
                    member_info(data)

    def test_duplicate_and_missing_kernel(self):
        data = wrap_root([fileset_cmd(), fileset_cmd()], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "duplicate fileset identifier"):
            member_info(data)
        data = wrap_root([fileset_cmd(b"com.apple.foo\0")], member_image([unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "missing or duplicate com.apple.kernel"):
            member_info(data)

    def test_wrong_member_offset(self):
        data = wrap_root([fileset_cmd(fileoff=0x10000)], member_image([unixthread_cmd()]))
        with self.assertRaises(ValueError):
            member_info(data)

    def test_truncated_member_commands_do_not_crash(self):
        short_thread = wrap_root([fileset_cmd()],
                                 member_image([unixthread_cmd(size=8)]))
        with self.assertRaisesRegex(ValueError, "LC_UNIXTHREAD"):
            member_info(short_thread)
        short_segment = wrap_root([fileset_cmd()],
                                  member_image([segment_cmd(size=8), unixthread_cmd()]))
        with self.assertRaisesRegex(ValueError, "segment command"):
            member_info(short_segment)

    def test_truncated_header(self):
        with self.assertRaises(ValueError):
            member_info(b"\xcf\xfa\xed\xfe")


if __name__ == "__main__":
    unittest.main()
