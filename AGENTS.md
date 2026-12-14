# AGENTS.md —— 仓库交接说明

> 面向后续接手这个仓库的 Agent（以及人）。
> 记录：项目现状、已踩过的坑、必须遵守的约定、还没做完的事。
> 最后更新：2026-12-14（压测加固：只改 sim.bat 与文档，RTL/TB 未动）

> **关于路径**：文中用尖括号表示“按你机器上的实际情况替换”：
> `<VIVADO_ROOT>`（Vivado 安装根目录）、`<REPO_ROOT>`（本仓库根目录）、
> `<PATH_TO_REPO>`（WSL 里的仓库路径，如 `/mnt/d/work/repo`）。
> 不要把下面出现的示例路径当成固定值。

---

## 1. 这是什么

数字电路实验课程大作业：**32 位 RISC-V 单周期 CPU**，SystemVerilog 编写，Vivado xsim 仿真。

必做 10 条指令：`add / sub / and / or / addi / lw / sw / beq / bne / jal`。
作业要求见 `doc/期末大作业_RISC-V单周期CPU设计.pdf`（`doc/` 未纳入版本管理）。

提交物（作业 PDF 原文要求，组长统一交一个 ZIP）：

- 实验报告 PDF；
- 课堂汇报 PPT；
- **完整工程**（作业未限定 EDA 工具，本仓库的 RTL + TB + 仿真脚本即构成完整工程）；
- 仿真所需的程序及其他必要数据（如有）。

报告与 PPT 须列出**全体成员及实际分工**；汇报内容为整体架构、实现的指令、主要模块与
控制逻辑、成员分工（代码正文可只展示关键部分）；课堂汇报总时长 15 分钟，
建议 11~12 分钟演示 + 3~4 分钟问答。扩展指令**不是**必需项，可在汇报中作为加分项展示。

目录结构：

```
rtl/        18 个模块（17 个功能模块 + CPU_Top 顶层集成）
tb/src/     tb_cpu.sv（自检测试平台）、test.S、test.hex
tb/         Read.md（预期结果）、test_disassembly.md（反汇编对照）
sim.bat     一键仿真脚本（ASCII-only）
sim.md      仿真脚本使用说明（中文）
tools/      setup_hooks.bat（启用提交前检查）、Auto_Check.py（逐拍比对 build/actual.csv）
legacy/     早期模板（ALU.sv、PC_IF.sv），不参与编译
.githooks/  pre-commit（拦 BOM / CRLF）
```

---

## 2. 一分钟上手

```bat
:: 只需一次：设置 Vivado 安装根目录（是含 bin 的那一层，不是 bin 本身，也不是加到 Path）
setx XILINX_VIVADO "<VIVADO_ROOT>"

:: 重开终端后
cd /d <REPO_ROOT>
sim.bat
```

- 全部产物在 `build\`（已 gitignore）：`wave.vcd`、`xsim.log`、快照等；
- 看到 `PASS: reached dead loop at 0x38` + `[RESULT] PASS detected` 即通过；
- 退出码：`0` 通过 / `1` 编译、环境或仿真运行失败 / `2` 断言 FAIL；
- 每次运行会先清掉旧的 `build\actual.csv` / `xsim.log`，失败的一轮不会拿上一轮结果冒充通过；
- 详细说明（波形怎么看、常见报错）在 **`sim.md`**，改脚本前请先读它。

---

## 3. 当前状态（均已实测）

| 项目 | 状态 |
| :--- | :--- |
| 顶层集成 | `rtl/CPU_Top.sv` 已例化全部 17 个模块，xelab 通过 |
| 仿真结果 | `sim.bat` 全绿：x1~x7、DMem[0]、x10 全部符合预期，PC 轨迹正确 |
| 测试平台 | `tb/src/tb_cpu.sv`，自检测，含黑名单（0x24/0x2C/0x34 绝不能执行） |
| 复位 | PC / RegFile 采用**异步复位、同步释放**（模块内二级同步器） |
| 仿真精度 | 全部 RTL + TB 均带 `` `timescale 1ns/1ps `` |
| 编码 | UTF-8（无 BOM）+ LF；`.githooks/pre-commit` 会拦截 BOM/CRLF |
| Verilator | 5.x lint 干净；4.x 只能 lint，不能仿真带 `#delay` 的 TB |

---

## 4. 必须遵守的约定（改动前先看）

1. **`sim.bat` 里只能写 ASCII**，一个中文都不行。
   cmd.exe 解析含非 ASCII 的 UTF-8 批处理时文件位置会漂移，导致随机行被当命令执行
   （表现为 `'xxx' is not recognized`，双击则弹窗即关）。中文说明一律写 `sim.md`。
2. **不要给单个文件加/删 timescale**。现在所有参与编译的文件（`rtl/`、`tb/src/`）都有 `1ns/1ps`；
   新增 RTL 文件也必须照抄第一行，否则 xelab 报 `43-4099`。
3. **复位不要改回纯异步**。现结构是：二级同步器（`rst_n_sync1/2`）产生
   `rst_n_sync2`，再作为下游触发器的异步复位。改动前想清楚复位释放时机。
4. **`unused_signal` 的写法不要动**：
   ```systemverilog
   assign unused_signal = &{1'b0, addr_i};
   ```
   这是为了"使用"未用到的地址位（给某些综合器消警告），同时保证常量折叠、零逻辑。
   不要改回 `addr_i[31- :(...)]` 这类索引切片——Verilator 解析不了（零宽选择），
   而且信号名必须含 `unused`，否则 Verilator 会报 `UNUSEDSIGNAL`。
5. 端口命名 `_i` / `_o`，内部连线 `_w`；组合逻辑用 `always_comb`，时序用 `always_ff`。
6. **提交前**：`git config core.hooksPath .githooks`（新克隆需执行一次，
   或双击 `tools\setup_hooks.bat`）。钩子会拦 BOM / CRLF；
   仓库已记录可执行位，Linux / WSL 若仍提示被忽略，再 `chmod +x .githooks/pre-commit`。
7. `build/` 只放仿真产物，源码目录不要出现 `xvlog.pb`、`xsim.dir` 之类的东西。

---

## 5. 踩过的坑（都有实测依据，别再踩）

### 5.1 cmd.exe × UTF-8 批处理
`sim.bat` 里只要出现中文，cmd 的文件读取位置就会漂移，随机行被当命令执行。
中途 `chcp` 也救不了（只是把问题挪个位置）。
**结论：脚本本体纯 ASCII，中文全放 sim.md。**

### 5.2 Windows 目录的 Low 完整性标签（沙箱遗留）
症状：xsim 一启动就崩

```
Could not open file mapping object (2).
Abnormal program termination (EXCEPTION_ACCESS_VIOLATION)
```

原因：工作目录被打了 `Low Mandatory Level`（某些沙箱/安全工具会留下），
xsim 的 `xsimk.exe` 与命名共享内存在低完整性环境下起不来。
这类问题与仓库路径、磁盘无关，只跟目录的权限标签有关。

探测：

```powershell
icacls "<REPO_ROOT>" | findstr Mandatory
```

看到 `Low Mandatory Level` 就是它。修复（需**管理员** PowerShell；
参数必须加引号，否则 PowerShell 会把 `(OI)` 当表达式）：

```powershell
icacls "<REPO_ROOT>" /setintegritylevel "(OI)(CI)Medium" /T
```

若标签打在仓库的**上级课程目录**上，就从那一层开始改（`/T` 会递归）。
改完删掉 `build\` 重新生成（旧文件仍是低完整性）。

### 5.3 xsim 的 timescale 混用
只要设计里"有的模块有 timescale、有的没有"，xelab 就报一堆 `43-4099`。
同一次 `xvlog` 命令里，`` `timescale `` 会向后传播（所以 TB 排在最后时能侥幸通过），
但分两次编译或顺序一变就炸。脚本里已加 `-timescale 1ns/1ps` 兜底。

### 5.4 xsim GUI：先 Run All 再加信号 → 仿真停不下来
实测：GUI 里如果先点 Run All、再往波形窗口加信号，xsim 不会在 `$finish` 停下，
PC 停在 0x38 死循环，`$monitor` 每拍打印，日志疯涨。
**正确顺序：先加信号 → 最后 Run All。** 详见 `sim.md` 第四节。

### 5.5 `$readmemh` 的路径回退
`IMem` 的 `INIT_FILE` 若是绝对路径而该文件不存在，xsim 会**退回当前工作目录**找同名文件。
所以 `sim.bat` 把 `tb/src/test.hex` 复制进 `build\` 之后，即使 TB 里写的是绝对路径也能跑。
但别依赖这个行为，TB 里请用 `"test.hex"`。

### 5.6 曾经的真 bug：test.hex 手写错误
`and` / `or` 两条指令的 `rs1` 字段曾被写成 `x0`（源码是 `x1`），导致 x6 算错。
已修正为 `0020f2b3` / `0020e333`。教训：**测试向量要能区分"算错"和"恰好等于默认值"**
（`10 & 20 = 0` 就和默认值 0 撞了）。

### 5.7 未写入的寄存器是 X
x8/x9/x11 对应"跳转失败才执行"的指令，正常运行时从未被写，四态仿真里是 `X`。
`tb/Read.md` 已改成预期 `X`；TB 通过黑名单 PC 检查覆盖这三种失败。
注意 TB 里有一段"软复位"（t=1ns 时层次赋值把所有 regs 清 0），所以**波形里看到 0 而不是 X**。

---

## 6. 还没做完 / 建议后续处理

1. **`sim.bat gui` 没有端到端验证**。命令路径是通的，GUI 里的操作顺序靠人。
   可选改进：改成"先 batch 跑完、再用 GUI 打开结果"，彻底绕开 5.4 的顺序坑
   （需先确认 xsim 能否直接加载已有 wdb）。
2. **TB 的软复位是层次写入**（`u_cpu.RegFile_inst.regs[i] = 0`）。
   xsim 能用，但 Verilator 认不了、也不可综合。若将来要双仿真器，建议去掉或改用
   `initial` + `ifdef SIMULATION` 的方式。
3. **测试向量有三处覆盖空洞**（2026-12-09 复核，按严重程度排序）：
   - **S 型立即数一次都没被测到**：`sw`/`lw` 都是 `0(x0)`，imm=0。
     `ImmGen` 里 S 型的 `{[31:25],[11:7]}` 拼位即使写反，现有测试照样全绿。
   - **符号扩展从未被激励**：所有立即数（10/20/99、分支偏移 8）都是正数且 bit11=0，
     I/B/J 三型的符号位扩展一次也没触发过。
   - **`x5`（and）的 `10 & 20 = 0` 与默认值撞车**，测不出"AND 恒输出 0"。
   - 附带：`sub x4, x2, x1` 的期望值 10 恰好等于 `x1`，减法器"直通 rs2"也测不出。
   最小补强：`sw x3, 4(x0)` + `lw x12, 4(x0)`（S 型 imm）、`addi x13, x0, -1`（负数符号扩展）、
   再换一组 `and` 操作数。注意**会挪 PC**，`tb_cpu.sv` 的断言按 PC 索引，
   `tb/Read.md` 与 `tb/test_disassembly.md` 必须同步改。
4. **Verilator lint 没有进脚本**。目前是手工跑（命令见第 8 节）。
   可以给 `sim.bat` 加一个 `lint` 模式（注意脚本必须保持 ASCII）。
5. **没有 Vivado 工程文件**（`.xpr`）——**这不是缺口**。作业没有限定 EDA 工具，
   本仓库（RTL + TB + `test.hex` + `sim.bat`）本身就是"完整工程"的完整证据，
   不需要为了凑格式去补 `.xpr` 或 TCL。
   唯一要注意的是提交时别把 `.xsim.dir`、`xvlog.pb` 之类仿真产物混进 ZIP。
6. `legacy/ALU.sv`、`legacy/PC_IF.sv` 是早期模板（端口规范示例）；已从 `tmp/` 改名，不参与编译，可考虑移到 `doc/` 或删除。
7. **报告 / PPT 不在仓库里**（作业要求提交 PDF + PPT）。`doc/` 被 gitignore，别往里放会丢的东西。
8. 换机器/新克隆后，记得重做第 4.6 条的钩子启用。

---

## 7. 环境要求（示例，按机器替换）

| 组件 | 要求 | 说明 |
| :--- | :--- | :--- |
| Vivado | 2020.x 及以上，含 xsim | 验证版本 2025.2；`<VIVADO_ROOT>` 指向**含 `bin` 的那层** |
| 环境变量 | `XILINX_VIVADO` | 新建变量，不是加到 `Path`；设完重开终端 |
| Verilator（可选） | 5.x 支持 `--timing`，4.x 只能 lint | 用于静态检查，不是仿真主流程 |
| WSL / Linux（可选） | 用来跑 Verilator | 仓库在 NTFS 上时走 `/mnt/<盘符>/<路径>` |

`XILINX_VIVADO` 实测可能只设在**系统（Machine）级**：普通新开的 cmd 能读到，
但 IDE/GUI 的内嵌终端、以及 agent 拉起的新进程可能继承不到，
表现为 `sim.bat` 报"找不到 xvlog.bat"。临时办法：先 `set XILINX_VIVADO=<VIVADO_ROOT>` 再跑。

注意：仓库路径含中文或空格时——

- `xvlog` / `xelab` 实测正常；
- `xsim` 本身不看路径内容，但会受目录完整性标签影响（见 5.2）；
- 若遇到其他怪问题，先按第 9 节的三类怀疑去排查。

---

## 8. 常用命令速查

```bat
sim.bat                 :: 编译 + 跑 + 留在窗口，看 PASS/FAIL
sim.bat gui             :: 打开 xsim 图形界面看波形（先加信号，最后 Run All）
sim.bat clean           :: 清空 build\（不依赖 Vivado）
sim.bat help            :: 查看用法（不依赖 Vivado）
set SIM_NO_WAIT=1       :: 自动化场景：跑完直接返回，不留窗口
```

```bash
# Verilator 静态检查（WSL / Linux）
cd /mnt/<drive>/<PATH_TO_REPO>
verilator --lint-only -Wall -Wno-fatal --top-module CPU_Top rtl/*.sv
```

---

## 9. 给下一个 Agent 的话

- **先跑 `sim.bat` 再动手**。当前基线是全绿的，任何改动后请重跑确认。
- 改 RTL 前先读 `Design_Guidelines.md` 和 `CPU_Top.sv` 顶部的注释（有数据通路说明）。
- 不要为了让某个工具闭嘴而改语义；本项目已经为可移植性做过取舍（见第 4 节）。
- 遇到 Windows 上的"莫名其妙失败"，先怀疑三类：**编码**（BOM/CRLF）、
  **路径**（中文/空格）、**目录权限/完整性标签**——这三类在本仓库都真实发生过。
- 若在 DSH 这类受管运行时里工作：它自带的 Python 可能**完全无法写文件**
  （连 `%TEMP%` 都报 `PermissionError 13`，`pip install` 直接失败）。
  需要生成文档/转格式时优先用 PowerShell、.NET 或 office 类工具，别跟 pip 死磕。
