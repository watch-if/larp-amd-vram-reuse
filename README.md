# LARP-AMD 4.7.3 显存长玩测试补丁 B1

这是源码补丁和应用工具，不是显卡驱动、游戏安装器或现成 EXE。仅适用于你已持有的 `amd-4.7.3` 源码，基准提交 `3b762b79156dc5cef91aef785ef18b902bef998b`。未验证 4.7.4 或其他分支。不要向其他版本强套。包内没有游戏、着色器、存档、原始日志或编译产物。

## 检查、应用、回退

从解压目录用 PowerShell 运行（Git 已加入 PATH；建议在单独的干净 checkout 使用）：

```powershell
.\Patch-Larp.ps1 -Repo 'D:\your\larp-amd-4.7.3-source'
.\Patch-Larp.ps1 -Repo 'D:\your\larp-amd-4.7.3-source' -Mode Apply
# 源码回退。如果打过补丁后又编辑或暂存了相关文件，工具会拒绝覆盖：
.\Patch-Larp.ps1 -Repo 'D:\your\larp-amd-4.7.3-source' -Mode Revert
```

默认只检查（不改文件）；应用检查版本和相关文件状态。不联网、不安装依赖、不碰游戏目录。请先查看脚本；不要为它改变全局 PowerShell 执行策略。可选择在干净 checkout 内自行运行 `git apply --check <patch>` 和 `git apply <patch>`。

## 编译与使用

延用你已有的 4.7.3 构建环境（项目锁定 Rust 1.98.1 x64 MSVC；测试环境使用 Windows SDK 10.0.26100.0、MSVC 与 dxc），从源码目录运行：

```text
cargo build --locked --release -p larp
```

若依赖已缓存且你要求完全离线，添加 `--offline`。用独立测试目录启动你自己编译的产物，保留原运行目录、EXE、画质、存档及硬件兼容修复；不要把源码包解压覆盖游戏。启用 B 测试路径前在同一启动终端设置：

```powershell
$env:LARP_PLACE_DEMOTE = '1'
$env:LARP_UPLOAD_ZEROED_REUSE = '1'
```

随后在该终端从独立测试目录使用你已有的启动入口。启动脚本若覆盖变量，需要在该入口确认最终值。单独对照小上传复用时，保留 `LARP_PLACE_DEMOTE=1`，将 `LARP_UPLOAD_ZEROED_REUSE` 设为 `0` 后重开。回退已编译版本需改回旧启动入口或恢复备份 EXE，源码回退不会改变现有二进制。

## 改了什么 / 已验证到哪

- ≤512 KiB 的上传对象优先使用已有的 GPU upload heap 清零池。旧位置在资源结束后归还，清零后供新缓冲使用；条件不满足或分配失败走旧路径。不扩展 GPU 独占缓冲的回收资格。不改画质或游戏设置。
- 包含 B 版原有的保守冷副本检查及显存分类日志。日志搜 `copy memory breakdown` 和 `upload_zeroed_reused_bytes_total`；这个数是累计复用字节，不是节省的驻留显存。
- 只在 RX 9070 GRE 12GB、Ryzen 7 7700、16GB RAM、1440p 的单机环境实测。一次 2 小时 50 分钟的实玩中，相近绘制量下两小时后原生中位帧率约 32.1→31.4 FPS，未复现此前的持续掉帧；仍有预算超出和慢帧。不是严格同路线 A/B，也不保证同款卡或其他卡一定复现。
- 首次建议短玩 15 分钟并切换场景，确认正常再日常使用。若花屏、崩溃或变慢，返回原版；不必专门挂两小时。测试反馈可附显卡/驱动/版本、预算、帧率及日志摘录，不要上传存档或未经脱敏的原始日志。

源项目工作区声明 GPL-3.0-or-later，随包保留原许可证。新增工具和补丁以同一许可证提供。本包不授予对游戏、着色器、资源或第三方文件的再分发权。
