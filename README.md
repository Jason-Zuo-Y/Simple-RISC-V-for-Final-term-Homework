# 开始之前：

**尽量不要在仓库文件的命名中遗留中文内容！！！很有可能造成编码混乱的问题！！！请仓库的贡献者们知悉！！！**

使用**命令行**提交的同学，一定一定要注意，`push`之前先`fetch`一遍，**以免合并冲突！！！**

仓库**没有**设置`PR`工作流！**合并冲突**会把整个库炸个稀烂！请大家**小心小心再小心**！

请提交的同学注意**编码格式！不要使用 GBK** 编码代码！！！请统一使用 **UTF-8（无 BOM）** 格式编码代码，否则会**造成乱码！！！**

同时，由于`CRLF`和`LF`的问题，请大家在提交时，确保自己的行尾序列类型为`LF`！仓库已设置防范机制，但还请大家注意！！！

端口名称设置以及要求模板详见`legacy/PC_IF.sv`。同时，请大家尽量使用`SystemVerilog`编写代码。

## 仓库设置目的

这个仓库是私有仓库，用来辅助队员完成期末数字电路大实验的工作。为了避免大量人员在群里用各种各样的文件飞来飞去，故初始化该仓库，完成基础设施搭建。

## 关于`ipconfig /flushdns`

由于 Github 在国内节点极易被墙，push 时若发现连不上（出现类似如下警告）：
```txt
Connection reset by xx.xxx.xxx.xxx port xxx
fatal: Could not read from remote repository.

Please make sure you have the correct access rights
and the repository exists.
```
说明 Windows 缓存的 DNS 配置表因为网络波动过时；

开始页搜索`powershell`，并选择使用管理员权限运行，键入如下代码：

```bat
ipconfig /flushdns
```

再次尝试 push 或 fetch 等；

使用`ssh`信道连接至仓库的，可以在终端中键入如下代码来尝试验证连通性：

```bat
ssh -T git@github.com
```

若返回如下代码：
```txt
Hi <你的 Github 用户名>！You've successfully authenticated, but Github does not provide shell access.
```
则证明连通性好。

## 提交前检查（编码 / BOM / 行尾）

仓库里所有文本文件都必须是 **UTF-8（无 BOM） + LF**。这不是洁癖：Vivado 的 `xvlog` 读到 BOM 会直接报

    ERROR: [VRFC 10-9623] unexpected non-printable character with the hex value '0xef'

而且报错信息完全看不出是编码问题，很容易找半天才发现是 BOM。

三道防线：

| 文件 | 作用 |
| :--- | :--- |
| `.gitattributes` | 文本文件进仓库统一转 LF（`.bat` 保持 CRLF）；`.hex` 等数据文件不做任何转换 |
| `.editorconfig` | VS Code / JetBrains / Vim 等按它自动用 UTF-8（无 BOM）+ LF 保存 |
| `.githooks/pre-commit` | 提交前扫描暂存区，发现 BOM 或 CRLF 就**拒绝提交**，并列出文件名和修法 |

启用钩子（**每个克隆只需执行一次**，不启用就只是一条摆设）：

    git config core.hooksPath .githooks

Windows 上也可以直接双击 `tools\setup_hooks.bat`。仓库已记录钩子的可执行位，WSL / Git Bash 下直接可用；若仍提示被忽略，再执行 `chmod +x .githooks/pre-commit`。

实在要绕过：`git commit --no-verify`（不推荐）。

另外提醒：`xvlog` 会在**当前目录**生成 `xvlog.log` / `xvlog.pb` / `xsim.dir/`，`.gitignore` 已经忽略它们；但仿真脚本最好统一在 `build/` 或 `sim/build/` 下跑，别在仓库根目录直接跑。
