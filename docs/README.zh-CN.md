# Pitch Guide for REAPER

[English](README.en.md)

用 REAPER 练唱或录音时，Pitch Guide 会显示滚动的参考旋律、话筒音高和实时得分。每个实例可以选一条 MIDI 参考轨，参考轨静音时也可以用来打分。

## 安装

使用 REAPER 7，先启动一次以建立资源目录。可以从 REAPER 的 **Options → Show REAPER resource path in explorer/finder** 查看实际目录。

在仓库根目录运行对应平台的安装脚本，然后重启 REAPER。安装脚本会复制插件文件，并把 Bridge 的启动代码合并到现有启动脚本中。

**Windows**

```powershell
.\install\Install.ps1
# 便携版或自定义资源目录
.\install\Install.ps1 -ResourcePath 'D:\REAPER Portable'
```

**macOS 和 Linux**

```sh
sh install/install.sh
# 便携版或自定义资源目录
sh install/install.sh "/path/to/REAPER resource directory"
```

| 系统 | 默认资源目录 |
| --- | --- |
| Windows | `%APPDATA%\REAPER` |
| macOS | `~/Library/Application Support/REAPER` |
| Linux | `~/.config/REAPER`，设置了 `XDG_CONFIG_HOME` 时用 `$XDG_CONFIG_HOME/REAPER` |

### 手动安装

1. 把仓库里的 [Effects/Pitch Guide](../Effects/Pitch%20Guide) 文件夹复制到 REAPER 资源目录的 `Effects/` 下。
2. 把仓库里的 [Scripts/Pitch Guide](../Scripts/Pitch%20Guide) 文件夹复制到 REAPER 资源目录的 `Scripts/` 下。
3. 把[启动代码](../install/startup.lua)加到 `Scripts/__startup.lua` 开头。更新时替换原先两条 Pitch Guide 标记之间的整段代码。如果没有启动文件，就新建文件并粘贴这段代码。
4. 重启 REAPER。

如果旧工程仍引用以前的插件路径，在 Input FX 中用新版 Pitch Guide 替换原实例，再重新选择 MIDI 参考轨。

## 使用

1. 在话筒轨的 **Input FX** 中加入 **JS: Pitch Guide (microphone)**，选择话筒硬件输入并启用录音预备。
2. 在 **MIDI reference** 下拉菜单中选择包含 MIDI item 的轨道。参考轨可以保持静音，无需 MIDI Send。保存工程时会记住每个实例的选择。
3. 播放或录音时，参考音符从右向左滚动，亮点跟随你的音高并留下轨迹。唱准的部分填成青绿色，唱偏的轨迹显示为橙色，停声时轨迹断开。
4. 暂停停在当前画面。停止时，走带跟随 REAPER 的编辑光标，默认按空格会回到起播点。旧线会留在它原来的时间位置，直到关闭工程。当指针再次经过对应位置时，就会用新一遍的轨迹覆盖，经过时没唱的地方会留出空白。
5. 暂停或停止时，可以在走带上左右拖动，也可以把鼠标放在走带上滚动滚轮。点 **Back to playhead** 可回到 REAPER 指针，恢复播放也会自动跟回指针。

得分按有参考音符的区间计算。用 **Tolerance** 调整音准容差，用 **Mic delay compensation** 校准话筒延迟。

## 工作方式

Lua Bridge 从工程读取 MIDI item，通过共享内存把音符时间和音高交给 JSFX。JSFX 负责话筒音高检测、走带和打分。

如果界面一直显示 **Connecting to REAPER...**，检查 `Scripts/__startup.lua` 中的 Bridge 启动代码，然后重启 REAPER。
