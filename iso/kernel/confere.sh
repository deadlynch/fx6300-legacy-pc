#!/bin/bash
# So deixa compilar se os ajustes do FX estiverem mesmo na configuracao final
c=$1 r=0
for x in EXPERT=y HZ_1000=y LTO_CLANG_THIN=y CPU_FREQ_DEFAULT_GOV_ONDEMAND=y NR_CPUS=8 CPU_SUP_AMD=y CGROUP_DMEM=y \
    NET_SCH_FQ_CODEL=y NTSYNC=y SENSORS_K10TEMP=m DRM_AMDGPU=m R8169=m E1000E= USB_STORAGE=m SATA_AHCI= BLK_DEV_NVME= SQUASHFS= EXT4_FS=; do
    grep -q "^CONFIG_$x" "$c" || { echo "FALTA CONFIG_$x (tem: $(grep -E "CONFIG_${x%%=*}[ =]" "$c"))"; r=1; }
done
for x in CPU_SUP_INTEL X86_INTEL_PSTATE INTEL_IOMMU SLUB_DEBUG SCHEDSTATS X86_DEBUG_FPU DEBUG_INFO_BTF KFENCE; do
    ! grep -q "^CONFIG_$x=" "$c" || { echo "SOBRA CONFIG_$x"; r=1; }
done
m=${2:-}; [ -z "$m" ] || grep -q "^KBUILD_CFLAGS += -march=bdver2" "$m" || { echo "FALTA -march=bdver2"; r=1; }
n=$(grep -c '=m$' "$c"); echo "modulos: $n"; [ "$n" -gt 4000 ] || r=1; exit $r
