#!/usr/bin/env bash
# Add the UFS PHY, Apps SMMU and the ufshc iommus/phys references to the SM8635 hardware
# description, all disabled. Evidence: the merged Android DT (stock FDT + DTBO index 1); form:
# the working UniXNU reference (WaLymT/UniXNU-sm8635-common). Uncommitted working-tree change.
set -eu
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/ufs-dtsi-edit.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
DTSI="$W/device-repos/UniXNU-sm8635-common/dts/sm8635.dtsi"
cp -f "$DTSI" /tmp/sm8635.dtsi.before-ufs

python3 - "$DTSI" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
t = p.read_text()

if 'apps_smmu: iommu@15000000' in t:
    print('already patched')
    raise SystemExit(0)

# 1) ufshc: the merged Android DT wires stream id 0x60 on the Apps SMMU and the QMP v4 cliffs PHY.
old_ufs = '''            interrupts = <0 0x109 4>;
            status = "disabled";
        };'''
new_ufs = '''            interrupts = <0 0x109 4>;
            // Apps SMMU stream 0x60 (same as SM8550) and the QMP v4 cliffs PHY, from the
            // merged Android DT (stock FDT + DTBO index 1); see build-logs/sm8635/ufs-enable/.
            iommus = <&apps_smmu 0x60 0>;
            phys = <&ufsphy>;
            status = "disabled";
        };'''
assert old_ufs in t, 'ufshc anchor'
t = t.replace(old_ufs, new_ufs, 1)

# 2) the PHY and the SMMU nodes (disabled), matching the UniXNU reference form.
old_tail = '''    };
};'''
assert t.count(old_tail) >= 1
addition = '''
        // UFS PHY: QMP v4 "cliffs", 0x1d80000/0x2000, from the merged Android DT.
        ufsphy: phy@1d80000 {
            compatible = "qcom,ufs-phy-qmp-v4-cliffs";
            unixnu,adt-name = "ufsphy";
            reg = <0 0x1d80000 0 0x2000>;
            #phy-cells = <0>;
            lanes-per-direction = <2>;
            status = "disabled";
        };

        // Apps SMMU: 0x15000000. The UFS stream id is 0x60 (same as SM8550). The merged Android
        // DT also carries a second window at 0x151fe000 (tcu-base); the UniXNU reference maps the
        // first 2 MiB only, which the platform driver uses.
        apps_smmu: iommu@15000000 {
            compatible = "qcom,sm8635-smmu-500", "qcom,smmu-500", "arm,mmu-500";
            reg = <0 0x15000000 0 0x200000>;
            #iommu-cells = <2>;
            status = "disabled";
        };
    };
};'''
t = t.rstrip('\n')
# replace the LAST occurrence (the SoC root close) with the addition
idx = t.rfind(old_tail)
t = t[:idx] + addition + '\n'
p.write_text(t)
print('dtsi patched: iommus/phys on ufshc, ufsphy and apps_smmu nodes added (all disabled)')
PY

echo
echo "=== resulting UFS section ==="
awk '/ufs: ufshc@/{f=1} f{print} /apps_smmu: iommu@/{c=1} c&&/^        };/{print; exit}' \
  "$DTSI" | head -50
echo
echo "=== compile check through the devicetree pipeline ==="
cd "$W" || exit 1
python3 -B ios27/check_adt_memory.py 2>&1 | grep -E 'hardware.dtb|dtc|error|exit|"profile"' | head -8
echo "rc=${PIPESTATUS[0]}"
echo
echo "=== gap rerun ==="
python3 -B ios27/ufs_evidence.py 2>&1 | tail -10
echo "rc=${PIPESTATUS[0]}"
echo "UFS_DTSI_EDIT_DONE"
