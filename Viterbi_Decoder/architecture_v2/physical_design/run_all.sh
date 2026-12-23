#!/usr/bin/env bash
set -e
pd="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(dirname -- "$pd")"
if ! command -v innovus >/dev/null && [[ -r "$HOME/PDK/pdk130/setup.sh" ]]; then
    source "$HOME/PDK/pdk130/setup.sh"
fi
command -v innovus >/dev/null || { echo "Chưa nạp môi trường Innovus." >&2; exit 127; }
if [[ -n "${VITERBI_PDK:-}" ]]; then export VITERBI_PDK="$(cd -- "$VITERBI_PDK" && pwd)"; fi

# Mỗi lần chạy dùng một thư mục mới. Giữ nguyên kết quả đã nộp.
run=${1:-}
[[ "$run" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]] || { echo "Cách dùng: bash physical_design/run_all.sh TEN_RUN [THU_MUC_NETLIST]" >&2; exit 2; }
inputs="${2:-$root/synthesis/outputs}"
BLOCKS="viterbi_controller frame_survivor_bank path_metric_bank add_compare_select_unit traceback_unit"
for b in $BLOCKS viterbi_top; do
    [[ -s "$inputs/$b.v" ]] || { echo "Thiếu $inputs/$b.v" >&2; exit 1; }
done
export PD_MACRO_PROJ="$pd/runs/$run"
mkdir -p -- "$pd/runs"
mkdir -- "$PD_MACRO_PROJ"
for b in $BLOCKS viterbi_top; do
    mkdir -- "$PD_MACRO_PROJ/$b"
    cp -- "$inputs/$b.v" "$pd/$b/restore.tcl" "$PD_MACRO_PROJ/$b/"
done

echo "=== STEP 1: 5 HARD MACROS ==="
for b in $BLOCKS; do
  echo "--- Macro: $b ---"
  cd "$PD_MACRO_PROJ/$b"
  BLOCK=$b innovus -no_gui -files "$pd/scripts/pnr_block.tcl" -log innovus_${b}.log < /dev/null > /dev/null 2>&1
  echo "Done $b:"
  grep -E "SIZE " "${b}.lef" | head -n 1 || true
  grep -E "No DRC violations|Total Violations" reports/report_drc.rpt | head -n 2 || true
  grep -E "Found no problems|Problem\(s\)" reports/report_connectivity.rpt | head -n 2 || true
  grep -E "No Violations Found|Total number of violations" reports/report_antenna.rpt | head -n 2 || true
done

echo "=== STEP 2: VITERBI_TOP ==="
cd "$PD_MACRO_PROJ/viterbi_top"
innovus -no_gui -files "$pd/scripts/pnr_top.tcl" -log innovus_top.log < /dev/null > /dev/null 2>&1

echo "=== TOP SUMMARY ==="
grep -E "^DIEAREA" viterbi_top.def | head -n 1 || true
grep -E "Total area of Chip:|Total area of Core:" reports/summary.rpt || true
grep -E "No DRC violations|Total Violations" reports/report_drc.rpt | head -n 3 || true
grep -E "Found no problems|Problem\(s\)" reports/report_connectivity.rpt | head -n 3 || true
grep -E "No Violations Found|Total number of violations" reports/report_antenna.rpt | head -n 2 || true
grep -E "Total Power:" reports/report_power.rpt | head -n 1 || true
zcat reports/time_setup/setup.summary.gz | grep -E "WNS|TNS|Violating" | head -n 3 || true
zcat reports/time_hold/hold_hold.summary.gz | grep -E "WNS|TNS|Violating" | head -n 3 || true

echo "RUN_ALL_COMPLETE $PD_MACRO_PROJ"
