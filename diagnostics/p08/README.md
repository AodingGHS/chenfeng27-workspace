# Chenfeng 60801 diagnostics

This directory preserves the changes used for the P0-8 device run as a single patch against the first-screen source layout. It includes the ramdisk trace, bounded key drain, per-volume configuration diagnostics, manual menu heartbeat and DarwinBoot progress markers. The 18 hashes in 60801.sha256 cover the resulting files. The tested Mu image SHA-256 was fa1cea749bc8cd3ac772b47aac70d32587bd8be54f24ec9330c2a4706ba953a0.

## Source and host checks

Use a Linux or WSL checkout with LF endings, GCC, Python 3, Git and GNU coreutils. Place a clone of UniXNU/UniXNU containing 0ae5817064e64896e2bdb1b73ec5bbce6d7d68ff at ~/UniXNU. The workspace supplies chenfeng-handoff/DarwinBootPkg. Use the prepared Project-Silicium/Mu-Silicium checkout at ~/mu-silicium with Mu_Basecore initialized. The local Mu revision was f00902f74c0e72fd9ecff3392368e757b3bd5b6e. A complete firmware build also needs the configured chenfeng platform, toolchain, local binary dependencies and Python environment used by the original build.

Run from this directory. The last line of check.sh gives the temporary directory to use as STAGE.

```bash
bash check.sh
```

The script applies the patch in a fresh tree, verifies all changed files and runs the menu, volume, page and formatter harnesses. It leaves the reconstructed tree and host_replay in that directory. To build in a fresh verified stage with the prepared Mu checkout, set STAGE to its absolute path and run the following.

```bash
export UNIXNU_REPO="${STAGE:?set STAGE to the verified tree}"
mkdir "$STAGE/mu"
tar -C "$HOME/mu-silicium" --exclude=.git --exclude=./Build --exclude=./.venv --exclude=./Conf/.cache -cf - . | tar -C "$STAGE/mu" -xf -
source "$HOME/mu-silicium/.venv/bin/activate"
cd "$STAGE/mu"
mkdir -p Build
python3 build_uefi.py -d chenfeng
```

## Offline P0-7 reproduction

The optional replay requires private local inputs. See p07.json for hashes and pack.py for filenames. Supply mtools, dosfstools, TianoCompress and the packaging modules from AodingGHS/UniXNU at 9e4097e4e5b88fae1b818a27cfa5014da3ae4699 in ~/UniXNU-fork. Use a fresh output filename. Generated filesystem metadata may differ between runs. Run these commands from diagnostics/p08.

```bash
python3 -B pack.py "$STAGE/host_replay" "$STOCK_VENDOR_BOOT" "$NEW_OUTPUT"
python3 -B inspect13.py "$STAGE"
```

pack.py reconstructs the 96 MiB FAT32 volume with two sectors per cluster and validates both decoding paths. inspect13.py separately checks the original P0-7 image under out/ against p07.json and the original StaticTrustCache input. It expects the observed incompatibility. No device commands are issued.

## Device result

The corrected FAT32 mounted and UniXNU read 469 bytes of external configuration. The menu received Enter and reached DarwinBoot stage 13 after reading and parsing the kernel and ADT. The loader reported Compromised Data before stage 14. Offline replay shows the ADT memory map lacks a TrustCache slot and the IM4P sidecar fails the loader's bundle validator. The exact runtime rejection branch remains unobserved. No XNU entry was confirmed. The packaging script reproduces this diagnostic baseline and retains the original checks.
