// Verilator 最小测试：
// 通过显式 /* verilator public */ 注解生成的子模块指针链访问 RegFile / DMem / PC。
// 编译（无波形）：verilator -f rtl.f --exe tb/src/sim_main.cpp --build --Mdir build/verilator_obj
// 编译（VCD） ：verilator -f rtl.f --trace --exe tb/src/sim_main.cpp --build --Mdir build/verilator_obj_vcd
// 编译（FST） ：verilator -f rtl.f --trace-fst --exe tb/src/sim_main.cpp --build --Mdir build/verilator_obj_fst
// 运行（cwd 里要有 test.hex）：./verilator_obj/VCPU_Top > verilator_sim.log 2>&1

#include "VCPU_Top.h"
#include "VCPU_Top_CPU_Top.h"
#include "VCPU_Top_RegFile.h"
#include "VCPU_Top_DMem.h"
#include "verilated.h"
#include <cstdio>
#include <cstdint>

#if VM_TRACE
# if VM_TRACE_FST
#  include "verilated_fst_c.h"
using VerilatedTraceC = VerilatedFstC;
static constexpr const char* WAVE_FILE = "wave.fst";
# else
#  include "verilated_vcd_c.h"
using VerilatedTraceC = VerilatedVcdC;
static constexpr const char* WAVE_FILE = "wave.vcd";
# endif
#endif

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);

#if VM_TRACE
    Verilated::traceEverOn(true);
#endif

    VCPU_Top* cpu_top = new VCPU_Top;

#if VM_TRACE
    VerilatedTraceC* trace = new VerilatedTraceC;
    cpu_top->trace(trace, 99);
    trace->open(WAVE_FILE);
    std::printf("waveform=%s\n", WAVE_FILE);
#endif

    uint32_t cycles = 0;
#if VM_TRACE
    // tb_cpu.sv 的时钟半周期是 5ns；Verilator 的时间精度是 1ps，
    // 因此这里每次加 5000，让波形时间轴与 xsim TB 的 10ns 周期一致。
    uint64_t sim_time = 0;
    constexpr uint64_t HALF_PERIOD_PS = 5000;
#endif
    auto tick = [&]() {
        cpu_top->clk_i = 1;   // posedge：PC 更新
        cpu_top->eval();
#if VM_TRACE
        sim_time += HALF_PERIOD_PS;
        trace->dump(sim_time);
#endif
        cpu_top->clk_i = 0;   // negedge：RegFile / DMem 写入
        cpu_top->eval();
#if VM_TRACE
        sim_time += HALF_PERIOD_PS;
        trace->dump(sim_time);
#endif
        ++cycles;
    };

    cpu_top->clk_i = 0;
    cpu_top->rst_ni = 0;
    cpu_top->eval();
#if VM_TRACE
    trace->dump(0);
#endif

    // 保持复位两个周期；释放后同步器还需要两个上升沿才解除内部复位。
    tick();
    tick();
    cpu_top->rst_ni = 1;
    cpu_top->eval();

    constexpr uint32_t MAX_CYCLES = 200;
    bool reached_end = false;
    while (cycles < MAX_CYCLES) {
        tick();
        if (cpu_top->CPU_Top->Current_PC_w == 0x38u) {
            reached_end = true;
            break;
        }
    }

    const uint32_t pc      = cpu_top->CPU_Top->Current_PC_w;
    const uint32_t instr   = cpu_top->CPU_Top->instruction_w;
    const uint32_t dmem0   = cpu_top->CPU_Top->DMem_inst->mem[0];

    uint32_t regs[12];
    for (int i = 0; i < 12; ++i)
        regs[i] = cpu_top->CPU_Top->RegFile_inst->regs[i];

    const bool values_ok =
        regs[1] == 10u && regs[2] == 20u && regs[3] == 30u &&
        regs[4] == 10u && regs[5] == 0u && regs[6] == 30u &&
        regs[7] == 30u && regs[10] == 0x34u && dmem0 == 30u;
    const bool pass = reached_end && values_ok;

    std::printf("[Verilator public-annotation minimal test]\n");
    std::printf("cycles=%u reached_end=%s\n", cycles, reached_end ? "yes" : "no");
    std::printf("PC=0x%08x instr=0x%08x\n", pc, instr);
    std::printf("x1=%u x2=%u x3=%u x4=%u x5=%u x6=%u x7=%u\n",
                regs[1], regs[2], regs[3], regs[4], regs[5], regs[6], regs[7]);
    std::printf("x8=%u x9=%u x11=%u (2-state, expected 0)\n",
                regs[8], regs[9], regs[11]);
    std::printf("x10=0x%08x DMem[0]=%u\n", regs[10], dmem0);
    std::printf("RESULT=%s\n", pass ? "PASS" : "FAIL");

#if VM_TRACE
    trace->close();
    delete trace;
#endif
    delete cpu_top;
    return pass ? 0 : 1;
}
