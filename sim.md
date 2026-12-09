# 仿真脚本使用说明（sim.bat）

本仓库用 Vivado Simulator（xsim）做仿真。`sim.bat` 把编译、精化、运行三步和一键清理都包好了，
所有中间产物只写进仓库根目录的 `build\`，不会污染源码目录。

---

## 一、前置条件：设置 `XILINX_VIVADO`

脚本靠环境变量 `XILINX_VIVADO` 找 Vivado，不再写死路径。

> **它是“Vivado 安装根目录”，不是 `bin` 目录，也不是加到 `Path` 里。**
> `Path` 是给系统找可执行文件用的；`XILINX_VIVADO` 是 Xilinx 工具约定的“安装根”，
> 工具靠它去找 `bin\`、`data\`、`include\` 这些目录，两者不是一回事。

推荐设成**用户变量**（不需要管理员）：

```
变量名：XILINX_VIVADO
变量值：E:\Vivado\2025.2\Vivado
```

三种设置方式，任选其一：

1. **图形界面**：`Win+R` → 输入 `sysdm.cpl` → 「高级」→「环境变量」→
   在「用户变量」里点「新建」，填上面两行 → 确定。
2. **PowerShell**：
   ```powershell
   [Environment]::SetEnvironmentVariable('XILINX_VIVADO', 'E:\Vivado\2025.2\Vivado', 'User')
   ```
3. **cmd**：
   ```bat
   setx XILINX_VIVADO "E:\Vivado\2025.2\Vivado"
   ```

设完**必须重开终端**（已打开的窗口不会自动刷新环境变量）。验证：

```bat
echo %XILINX_VIVADO%
```

**可选**：把 `%XILINX_VIVADO%\bin` 也加进 `Path`。脚本在变量缺失时会退一步去 `Path` 里
找 `xvlog.bat`，但变量才是推荐方式。

---

## 二、三条命令

在仓库根目录打开终端（cmd / PowerShell 都行）：

| 命令 | 作用 | 什么时候用 |
| :--- | :--- | :--- |
| `./sim.bat` | 编译 + 跑完 + 退出 | 日常回归、快速看 PASS / FAIL |
| `./sim.bat gui` | 编译 + 打开 xsim 图形界面 | 看波形、单步调试 |
| `./sim.bat clean` | 删除 `build\` | 换 Vivado 版本、改了 RTL 但结果异常、想从零开始 |

退出码（方便以后接 CI）：

| 退出码 | 含义 |
| :---: | :--- |
| 0 | 通过（或 clean / help 正常结束） |
| 1 | 编译或精化失败，或找不到 Vivado |
| 2 | 仿真跑完了，但断言出现 FAIL |

### 跑完后窗口会不会自动关？

不会。脚本结束时会停在一个命令提示符上：

- 看日志：直接往上翻；
- 关闭：输入 `exit` 回车，或点右上角关闭窗口；
- 自动化 / 批处理调用时，设 `SIM_NO_WAIT=1` 可以跳过这一步，脚本直接返回：
  ```bat
  set SIM_NO_WAIT=1
  sim.bat
  ```

---

## 三、输出怎么看

脚本会打印三个阶段：

```
[1/3] xvlog: compiling RTL and testbench ...
[2/3] xelab: building snapshot cpu_sim ...
[3/3] xsim: running ...
```

> 脚本自身的输出都是英文（纯 ASCII）。这不是偷懒：cmd.exe 解析含中文的 UTF-8 批处理时，
> 内部文件位置会漂移，导致后面随机几行被当成命令执行（报 `'xxx' is not recognized`）。
> 所以批处理本体只用 ASCII，中文说明全部放在这份文档里。

### [1/3] 编译

错误形如 `ERROR: [VRFC 10-xxxx]`，最常见的是**语法错、端口名写错、位宽不匹配、模块名拼错**。
这一阶段失败，说明代码根本没编过，先修语法。

### [2/3] 精化（elaborate）

错误形如 `ERROR: [XSIM 43-xxxx]`，常见两类：

- `43-4099 ... doesn't have a timescale`：某个文件缺 `` `timescale ``。
  本仓库的 RTL 已统一为 1ns/1ps，新加文件记得照抄第一行。
- `43-2991 'xxx' is not declared under prefix 'yyy'`：testbench 里的层次引用写错了，
  多半是模块例化名或内部信号名改了。

### [3/3] 运行

屏幕上是 `$monitor` / `$display` 的输出，完整日志在 `build\xsim.log`。

- `PASS: reached dead loop at 0x38, all test cases passed` → 全过；
- `Error: FAIL: x1 != 10, 值=0` → 断言失败，后面会跟当前值；
- `[RESULT] PASS detected` / `[RESULT] FAIL detected` → 脚本对日志的分类汇总。

**注意**：如果看到的是“`x1`、`x2` 一直到 `x7` 全部 FAIL，同时 `beq/bne/jal` 三条黑名单
也全中”，这**基本不是 CPU 坏了**，而是 `test.hex` 没被读到（IMem 里全是 NOP，
PC 一路顺序执行）。先确认 `build\test.hex` 存在。

---

## 四、波形怎么看

### 方式 A：`sim.bat gui`（推荐）

1. 执行 `sim.bat gui`，会弹出 Vivado Simulator 图形界面（控制台会一直挂着，关掉窗口才结束）；
2. **先别点 Run**。在左侧 **Scope** 面板选中 `tb_cpu`（或展开 `u_cpu`）；
3. 在中间 **Objects** 面板里选中要看的信号，右键 → **Add to Wave Window**；
4. 确认下方波形窗口里已经出现这些信号；
5. 最后再点工具栏的 **Run All**（▶▶）；
6. 波形出来后拖动、缩放查看。

> **⚠️ 顺序很重要：先加信号，最后 Run All。**
> 实测如果先 Run All 再去加信号，xsim 的 GUI 不会在 `$finish` 处停下来，
> 仿真会一直跑、日志越滚越大（Vivado 自己的 GUI 行为，不是 TB 的问题）。
> 真跑飞了：点工具栏的暂停/中断按钮，或者直接关掉窗口重来。
> 拿不准的话，用固定时长的运行方式（而不是 Run All）也能保证会停。

建议先加这几个信号（按顺序看最直观）：

| 信号 | 看什么 |
| :--- | :--- |
| `clk_i`, `rst_ni` | 时钟 10ns 周期；复位释放后 PC 才动 |
| `u_cpu.Current_PC_w` | PC 轨迹：`0x00→04→08→…→20→28→30→38` |
| `u_cpu.instruction_w` | 当前指令机器码，配合 `tb\test_disassembly.md` 对照 |
| `u_cpu.Result_Sel_w` | 写回选路，判断 MUX 选得对不对 |
| `u_cpu.WriteData_w` | 实际写回寄存器的值 |
| `u_cpu.RegFile_inst.regs[1]` 等 | 各寄存器最终值 |
| `u_cpu.DMem_inst.mem[0]` | `sw` 写进去的 30 |

时间轴精度是 **1ps**（`` `timescale 1ns/1ps ``），所以 10ns 周期会显示成 10000ps，别被数字吓到。

### 方式 B：看 VCD

`build\wave.vcd` 是标准 VCD，可以用任何波形查看器打开，例如：

- Windows：GTKWave、Surfer；
- 装了 WSL 的话：`wsl gtkwave "/mnt/e/数据/.../build/wave.vcd"`（需要 WSLg 支持图形界面）。

VCD 里是 TB 里 `$dumpvars(0, tb_cpu)` 记录的全部层次信号，信号比 GUI 里手动加的更全。

### 看波形的几个小技巧

- **确认跳转**：在 `0x20`（beq）之后，PC 应该直接跳到 `0x28`，不能出现 `0x24`；
  同理 `0x28 → 0x30`、`0x30 → 0x38`。
- **确认死循环**：跑到 `0x38` 后 PC 应该一直保持 `0x38`（`beq x0,x0,0`）。
- **确认写回**：每条指令的下降沿后，`WriteData_w` 应该等于该指令的期望结果。
- 复位后头两拍 PC 停在 0 是**正常的**（复位同步器要两拍释放），不是卡死。

---

## 五、常见问题

| 现象 | 原因 | 处理 |
| :--- | :--- | :--- |
| `[ERROR] Cannot find the Vivado simulator: xvlog.bat` | 没设 `XILINX_VIVADO` | 见第一节 |
| `XILINX_VIVADO is "..." but there is no bin\xvlog.bat in it` | 变量指到了 `bin` 目录 | 改成安装根目录（含 `bin` 的那一层） |
| xsim 崩溃：`Could not open file mapping object` / `EXCEPTION_ACCESS_VIOLATION` | 工作目录被打了 **Low 完整性级别**（沙箱遗留） | 管理员执行 `icacls "路径" /setintegritylevel "(OI)(CI)Medium" /T` |
| 全部寄存器 FAIL + 黑名单全中 | 没找到 `test.hex` | 确认 `build\test.hex`；或把 TB 里 `HEX_PATH` 改成 `"test.hex"` |
| `43-4099 ... timescale` | 有文件缺 `` `timescale `` | 在文件第一行加 `` `timescale 1ns/1ps `` |
| `'xxx' is not recognized` 之类乱报 | 批处理里混入了中文 | 脚本本体保持纯 ASCII；中文只写在 `sim.md` |
| GUI 里仿真停不下来、日志暴涨 | 先点了 Run All 再加信号（Vivado GUI 行为） | 先加信号再 Run All；已跑飞就暂停或关窗口重来 |
| `build\` 里的东西删不掉 | 旧文件还是 Low 完整性 | 先按上一条改标签，再 `sim.bat clean` |

---

## 六、约定

- `build\` 已在 `.gitignore` 里，不会误提交；
- 脚本只读 `rtl\`、`tb\src\`，不修改任何源码；
- 仿真工作目录固定为 `build\`，`test.hex` 会被复制进去——TB 里用相对路径 `"test.hex"` 就能读到；
- **`sim.bat` 本体只用 ASCII**（原因见第三节），改动时请勿往里面写中文。

---

*注：在 Windows 环境下，`.\sim.bat`和`./sim.bat`是等价的。*
