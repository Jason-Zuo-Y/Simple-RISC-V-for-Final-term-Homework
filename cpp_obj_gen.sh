#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
MODE_FILE="$BUILD_DIR/verilator_mode"

usage() {
    echo "Usage: $0 [--trace | --trace-fst]" >&2
}

if [ "$#" -gt 1 ]; then
    usage
    exit 1
fi

MODE="none"
TRACE_ARG=""
OBJ_DIR="$BUILD_DIR/verilator_obj"

case "${1:-}" in
    "")
        ;;
    --trace)
        MODE="vcd"
        TRACE_ARG="--trace"
        OBJ_DIR="$BUILD_DIR/verilator_obj_vcd"
        ;;
    --trace-fst)
        MODE="fst"
        TRACE_ARG="--trace-fst"
        OBJ_DIR="$BUILD_DIR/verilator_obj_fst"
        ;;
    *)
        usage
        exit 1
        ;;
esac

cd "$SCRIPT_DIR"

if ! command -v verilator >/dev/null 2>&1; then
    echo "Error! Can't find verilator in PATH." >&2
    exit 1
fi

if ! mkdir -p "$OBJ_DIR"; then
    echo "Error! Can't create Verilator object directory: $OBJ_DIR" >&2
    exit 1
fi

# 只生成 C++ 模型和 Makefile，不编译也不链接；
# trace 是 Verilator 的代码生成开关，必须在这里传入。
VERILATOR_ARGS=(
    -f rtl.f
    --exe "$SCRIPT_DIR/tb/src/sim_main.cpp"
)
if [ -n "$TRACE_ARG" ]; then
    VERILATOR_ARGS+=("$TRACE_ARG")
fi
VERILATOR_ARGS+=(--Mdir "$OBJ_DIR")

if ! verilator "${VERILATOR_ARGS[@]}"; then
    echo "Error! Verilator C++ generation failed." >&2
    exit 1
fi

if ! printf '%s\n' "$MODE" > "$MODE_FILE"; then
    echo "Error! Can't record Verilator mode in $MODE_FILE" >&2
    exit 1
fi

echo "Generated Verilator C++ in: $OBJ_DIR"
echo "Mode: $MODE"
if [ ! -f "$SCRIPT_DIR/tb/src/sim_main.cpp" ]; then
    echo "Note: tb/src/sim_main.cpp does not exist yet; create it before running ./sim.sh."
fi
