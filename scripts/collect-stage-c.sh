#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/collect-stage-c.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== copy stage C artifacts into out/ =="
cp "$HOME/UniXNU/out/chenfeng/payload/payload.img"            "$W/out/chenfeng-payload-xnu.img"
cp "$HOME/UniXNU/out/chenfeng/payload/payload.json"           "$W/out/chenfeng-payload-xnu.json" 2>/dev/null
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"            "$W/out/kernel.macho"
cp "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt" "$W/out/kernel.macho.adt" 2>/dev/null
cp "$HOME/UniXNU/out/chenfeng/kernel/kernel.json"             "$W/out/kernel.json" 2>/dev/null

echo "== payload stage tree (what is inside the volume) =="
find "$HOME/UniXNU/out/chenfeng/payload/stage" -maxdepth 4 -type f | sed "s|$HOME/UniXNU/out/chenfeng/payload/stage/||" | head -20
ls -l "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/" 2>/dev/null

echo "== out/ now =="
ls -l "$W/out"

echo "== sha256 of the stage C deliverables =="
cd "$W/out" && sha256sum Mu-chenfeng-diag.img vendor_boot-chenfeng-xnu.img kernel.macho chenfeng-payload-xnu.img 2>/dev/null
echo "COLLECT_STAGE_C_DONE"
