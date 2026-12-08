@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0.."

if not exist ".githooks\pre-commit" (
    echo [ERROR] 找不到 .githooks\pre-commit，请在仓库根目录运行本脚本。
    pause
    exit /b 1
)

git config core.hooksPath .githooks
if errorlevel 1 (
    echo [ERROR] git config 失败，请确认已安装 Git 且当前目录是仓库根目录。
    pause
    exit /b 1
)

echo.
echo 已启用提交前检查（UTF-8 BOM / CRLF）。
echo 以后每次 git commit 都会自动扫描暂存区。
echo 关闭方法：git config --unset core.hooksPath
echo.
pause
exit /b 0