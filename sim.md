# 仿真脚本使用说明（sim.bat）

本仓库用 Vivado Simulator（xsim）做仿真。`sim.bat` 把编译、精化、运行三步和一键清理都包好了，
所有中间产物只写进仓库根目录的 `build\`，不会污染源码目录。

---

## 一、前置条件：设置 `XILINX_VIVADO`

脚本靠环境变量 `XILINX_VIVADO` 找 Vivado。它要填的是 **Vivado 安装根目录**（含 `bin` 的那一层），
不是 `bin` 本身，也不要加进 `Path`——`Path` 是系统找可执行文件用的，两者不是一回事。

推荐设成用户变量（不需要管理员），三种方式任选：

1. **图形界面**：`Win+R` → `sysdm.cpl` →「高级」→「环境变量」→ 用户变量「新建」，
   变量名 `XILINX_VIVADO`，值为安装根目录。
2. **PowerShell**：
   ```powershell
   [Environment]::SetEnvironmentVariable('XILINX_VIVADO', 'E:\Vivado\2025.2\Vivado', 'User')
   ```
3. **cmd**：
   ```bat
   setx XILINX_VIVADO "E:\Vivado\2025.2\Vivado"
   ```

设完**必须重开终端**（已打开的窗口不会刷新环境变量）。验证：`echo %XILINX_VIVADO%`。

脚本在变量缺失时会退一步去 `Path` 里找 `xvlog.bat`，所以把 `%XILINX_VIVADO%\bin` 加进 `Path` 也能用，
但变量才是推荐方式。

---

## 二、三条命令

在仓库根目录打开终端（cmd / PowerShell 都行）：

| 命令 | 作用 | 什么时候用 |
| :--- | :--- | :--- |
| `./sim.bat` | 编译 + 跑完 + 退出 | 日常回归、快速看 PASS / FAIL |
| `./sim.bat gui` | 编译 + 打开 xsim 图形界面 | 看波形、单步调试 |
| `./sim.bat clean` | 删除 `build\` | 换 Vivado 版本、想从零开始 |

退出码：

| 退出码 | 含义 |
| :---: | :--- |
| 0 | 通过（或 clean / help 正常结束） |
| 1 | 编译/精化失败、仿真运行失败（含致命错误），或找不到 Vivado |
| 2 | 仿真跑完了，但断言出现 FAIL |

`clean` 和 `help` 不依赖 Vivado，没配 `XILINX_VIVADO` 也能执行。

跑完窗口不会自动关，会停在命令提示符上让你翻日志。自动化调用时设 `SIM_NO_WAIT=1` 直接返回：

```bat
set SIM_NO_WAIT=1
sim.bat
```

---

## 三、输出怎么看

脚本打印三个阶段：

```
[1/3] xvlog: compiling RTL and testbench ...
[2/3] xelab: building snapshot cpu_sim ...
[3/3] xsim: running ...
```

> 脚本输出全是英文（纯 ASCII）。cmd.exe 解析含中文的 UTF-8 批处理时内部位置会漂移，
> 随机几行会被当成命令执行（报 `'xxx' is not recognized`）。所以批处理本体只用 ASCII，
> 中文说明全部放在这份文档里。

**编译期**错误形如 `ERROR: [VRFC 10-xxxx]`：语法错、端口名写错、位宽不匹配、模块名拼错。

**精化期**错误形如 `ERROR: [XSIM 43-xxxx]`：

- `43-4099 ... doesn't have a timescale`：某文件缺 `` `timescale ``。本仓库统一 1ns/1ps，新文件照抄第一行；
- `43-2991 'xxx' is not declared under prefix 'yyy'`：TB 里的层次引用写错了，多半是例化名或内部信号名改了。

**运行期**屏幕上是 `$monitor` / `$display` 输出，完整日志在 `build\xsim.log`：

- `PASS: reached dead loop at 0x38, all test cases passed` → 全过；
- `FAIL: x1 != 10, 值=0` → 断言失败，后面跟当前值；
- `[RESULT] PASS detected` / `[RESULT] FAIL detected` → 脚本对日志的分类汇总；
- `[RESULT] fatal error ...` / `[RESULT] no PASS/FAIL marker ...` → 仿真未正常完成，退出码 1。

如果 `x1`~`x7` 全部 FAIL **同时** `beq/bne/jal` 三条黑名单全中，基本不是 CPU 坏了，
而是 `test.hex` 没被读到（IMem 全是 NOP，PC 顺序跑）。先确认 `build\test.hex` 存在。

---

## 四、波形怎么看

### 方式 A：`sim.bat gui`（推荐）

1. 执行 `sim.bat gui`，弹出 xsim 图形界面（控制台会挂着，关窗口才结束）；
2. **先别点 Run**。左侧 **Scope** 选 `tb_cpu`（或展开 `u_cpu`）；
3. 中间 **Objects** 里选信号，右键 → **Add to Wave Window**；
4. 确认波形窗口里已经出现这些信号；
5. 最后再点 **Run All**（▶▶）。

> **⚠️ 顺序很重要：先加信号，最后 Run All。** 实测先 Run All 再加信号，GUI 不会在 `$finish`
> 停下，仿真一直跑、日志暴涨。跑飞了就点暂停，或关掉窗口重来。

建议先加这几个信号：

| 信号 | 看什么 |
| :--- | :--- |
| `clk_i`, `rst_ni` | 时钟 10ns 周期；复位释放后 PC 才动 |
| `u_cpu.Current_PC_w` | PC 轨迹：`0x00→04→08→…→20→28→30→38` |
| `u_cpu.instruction_w` | 当前指令机器码，配 `tb\test_disassembly.md` 对照 |
| `u_cpu.Result_Sel_w` | 写回选路，判断 MUX 选得对不对 |
| `u_cpu.WriteData_w` | 实际写回寄存器的值 |
| `u_cpu.RegFile_inst.regs[1]` 等 | 各寄存器最终值 |
| `u_cpu.DMem_inst.mem[0]` | `sw` 写进去的 30 |

时间轴精度 1ps（`` `timescale 1ns/1ps ``），10ns 周期会显示成 10000ps。

### 方式 B：看 VCD

`build\wave.vcd` 是标准 VCD，GTKWave / Surfer 都能打开；WSL 下可以
`wsl gtkwave "/mnt/e/数据/.../build/wave.vcd"`（需要 WSLg）。
里面是 `$dumpvars(0, tb_cpu)` 记录的全部层次信号，比 GUI 手动加的更全。

### 几个小技巧

- **确认跳转**：`0x20` 之后应直接到 `0x28`，不能出现 `0x24`；同理 `0x28→0x30`、`0x30→0x38`。
- **确认死循环**：到 `0x38` 后 PC 应一直保持 `0x38`。
- **确认写回**：每条指令的下降沿后，`WriteData_w` 应等于该指令的期望值。
- 复位后头两拍 PC 停在 0 是**正常的**（同步器要两拍释放），不是卡死。

---

## 五、逐拍比对（tools/Auto_Check.py）

TB 会把每一拍的关键状态写成 CSV，配套脚本再拿它和手算的标准答案逐拍核对。
这是看波形之外的第二道自检，改完 RTL 跑一遍，能立刻定位是哪一拍先错。需要 Python 3（只用标准库）。

```bat
sim.bat                        :: 生成 build\actual.csv
python tools\Auto_Check.py     :: 逐拍比对，打印 PASS / FAIL
```

### 产物在哪

`build\actual.csv` 是**本次仿真的产物**，TB 每个有效时钟沿写一行，已被 `.gitignore` 忽略。

检查器只认它（或命令行参数指定的文件），**找不到就报错退出，不会退回到任何历史快照**——
比对必须对着本次仿真的数据，宁可失败也不给假 PASS。

每次 `sim.bat` 开始编译前都会清掉上一轮的 `build\actual.csv`、`xsim.log` 和 `test.hex`；
本轮没跑成时，检查器只会报找不到，不会沿用旧结果。

```bat
python tools\Auto_Check.py              :: 默认比 build\actual.csv
python tools\Auto_Check.py 路径\某.csv   :: 指定文件
```

### CSV 列

| 列 | 含义 |
| :--- | :--- |
| `cycle` | 复位释放后的第几拍，从 1 开始 |
| `time_ns` | 该拍的仿真时刻（ns） |
| `pc` | 当前 PC，十六进制 |
| `regwrite` | 寄存器写使能 |
| `rd` | 指令的 `[11:7]` 位 |
| `wdata` | 写回数据 |

`regwrite=0` 时 `rd` / `wdata` 只是当前指令的位域，没有意义，检查器也不会比较
（所以看到 `beq` 那拍 `rd=8` 不用慌）。

### ⚠️ 硬编码耦合（改测试前必读）

`Auto_Check.py` 顶部的 `EXPECTED` 是**手算的逐拍标准答案**，写死了两样东西：

1. **拍号**：从 1 开始数，起点是复位同步释放后的第一拍。它不比较时间戳，
   但**记录起点一变**（复位同步器多一拍 / 少一拍、TB 改了记录条件），整张表的拍号就会错位，全判 FAIL；
2. **每一拍的 PC、写使能、rd、wdata**，以及末尾必须一直停在 `0x38`。

所以只要改了 `test.hex` / `test.S`、改了 TB 的记录时机、或动了复位时序，这张表必须同步改。
反过来说，它也是个报警器：程序行为只要被改动过，比对立刻失败。

退出码：`0` 全部通过 / `1` 读到第一处不一致（含缺拍、自循环段异常）。

---

## 六、xsim 一启动就崩？先查目录完整性标签

症状是 `Could not open file mapping object (2)` 或 `Abnormal program termination (EXCEPTION_ACCESS_VIOLATION)`。
这几乎总是**工作目录被打了 Low 完整性级别**（某些沙箱/安全工具会留下），与仓库路径、磁盘无关。

探测：

```powershell
icacls "<REPO_ROOT>" | findstr Mandatory
```

看到 `Low Mandatory Level` 就是它。修复需要**管理员** PowerShell（注意参数要加引号，
否则 PowerShell 会把 `(OI)` 当表达式）：

```powershell
icacls "<REPO_ROOT>" /setintegritylevel "(OI)(CI)Medium" /T
```

若标签打在仓库的**上级课程目录**上，就从那一层开始改（`/T` 会递归）。
改完删掉 `build\` 重新生成——旧文件仍是低完整性；如果 `build\` 里的旧文件干脆删不掉，
也是同一个原因，先改标签再 `sim.bat clean`。

---

## 七、约定

- `build\` 已在 `.gitignore` 里，不会误提交；
- 仿真工作目录固定为 `build\`：`test.hex`、`actual.csv`、`wave.vcd` 都在那儿；
- `actual.csv` 是**产物不是源码**，仓库里不保留快照；检查器找不到就报错，不会静默用旧数据；
- 脚本只读 `rtl\`、`tb\src\`，不修改任何源码；
- **`sim.bat` 本体只用 ASCII**（原因见第三节），改动时请勿往里面写中文。

---

*注：Windows 下 `.\sim.bat` 和 `./sim.bat` 等价。*
