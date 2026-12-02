# Pitch Guide for REAPER

[English](README.md)

用 REAPER 练唱或录音时，Pitch Guide 会显示滚动的参考旋律、话筒音高和实时得分。每个实例可以选一条 MIDI 参考轨，参考轨静音时也可以用来打分。

![Pitch Guide 的参考旋律与实时音高走带](Pitch%20Guide%20-%20Live%20trace.jpg)

## 安装

使用 REAPER 7。Windows 下，在仓库目录运行安装脚本，然后重启 REAPER。脚本会把 JSFX 和 ReaScript 复制到资源目录，并让 Bridge 随 REAPER 自动启动。

```powershell
.\Install.ps1
```

便携版 REAPER 可以用 `-ResourcePath` 指定资源目录。在 REAPER 中选择 **Options → Show REAPER resource path in explorer/finder** 可以找到该目录。

### 手动安装

1. 把 `Pitch Guide.jsfx` 复制到资源目录的 `Effects/Pitch Guide/`。
2. 把三个 `.lua` 文件复制到 `Scripts/Pitch Guide/`。
3. 在 `Scripts/__startup.lua` 的开头加入以下代码，并保留已有的其他启动代码。保存后重启 REAPER。

```lua
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/Pitch Guide/Pitch Guide bridge.lua")
  if start then start() end
end
```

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
