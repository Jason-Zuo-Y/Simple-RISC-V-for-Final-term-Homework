#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
MODE_FILE="$BUILD_DIR/verilator_mode"
LOG_FILE="$BUILD_DIR/verilator_sim.log"

usage() {
    echo "Usage: $0 [--trace | --trace-fst]" >&2
    echo "  No argument uses the mode of the last ./cpp_obj_gen.sh run." >&2
}

if [ "$#" -gt 1 ]; then
    usage
    exit 1
fi

MODE=""
case "${1:-}" in
    "")
        ;;
    --trace)
        MODE="vcd"
        ;;
    --trace-fst)
        MODE="fst"
        ;;
    *)
        usage
        exit 1
        ;;
esac

if [ -z "$MODE" ]; then
    if [ ! -f "$MODE_FILE" ]; then
        echo "Error! No generated Verilator model found." >&2
        echo "       Run ./cpp_obj_gen.sh [--trace | --trace-fst] first." >&2
        exit 1
    fi
    MODE="$(cat "$MODE_FILE")"
fi

case "$MODE" in
    none)
        OBJ_DIR="$BUILD_DIR/verilator_obj"
        WAVE_NAME=""
        ;;
    vcd)
        OBJ_DIR="$BUILD_DIR/verilator_obj_vcd"
        WAVE_NAME="wave.vcd"
        ;;
    fst)
        OBJ_DIR="$BUILD_DIR/verilator_obj_fst"
        WAVE_NAME="wave.fst"
        ;;
    *)
        echo "Error! Unknown Verilator mode: $MODE" >&2
        exit 1
        ;;
esac

cd "$SCRIPT_DIR"

if [ ! -f "$OBJ_DIR/VCPU_Top.mk" ]; then
    echo "Error! Verilator model is not generated: $OBJ_DIR" >&2
    echo "       Run ./cpp_obj_gen.sh with the matching option first." >&2
    exit 1
fi

if ! mkdir -p "$BUILD_DIR"; then
    echo "Error! Can't create build directory: $BUILD_DIR" >&2
    exit 1
fi

if ! cp "$SCRIPT_DIR/tb/src/test.hex" "$BUILD_DIR/test.hex"; then
    echo "Error when copying tb/src/test.hex to build/test.hex!" >&2
    exit 1
fi

if ! command -v make >/dev/null 2>&1; then
    echo "Error! Can't find make in PATH." >&2
    exit 1
fi

if ! make -C "$OBJ_DIR" -f VCPU_Top.mk -j "$(nproc)"; then
    echo "Error! Verilator compile failed." >&2
    exit 1
fi

if [ -n "$WAVE_NAME" ] && ! rm -f "$BUILD_DIR/$WAVE_NAME"; then
    echo "Error! Can't remove old waveform: $BUILD_DIR/$WAVE_NAME" >&2
    exit 1
fi

if ! (cd "$BUILD_DIR" && "$OBJ_DIR/VCPU_Top" > "$LOG_FILE" 2>&1); then
    echo "Error! Simulation failed. See $LOG_FILE" >&2
    exit 1
fi

if [ -n "$WAVE_NAME" ] && [ ! -s "$BUILD_DIR/$WAVE_NAME" ]; then
    echo "Error! Waveform was not created: $BUILD_DIR/$WAVE_NAME" >&2
    exit 1
fi

echo "Compile and simulation finished (exit 0). Log: $LOG_FILE"
if [ -n "$WAVE_NAME" ]; then
    echo "Waveform: $BUILD_DIR/$WAVE_NAME"
fi
