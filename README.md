# Pitch Guide for REAPER

用 REAPER 练唱和录音时，显示参考旋律、话筒音高和当前得分。每个 Pitch Guide 实例可以选择一条参考 MIDI 轨，轨道静音时也可以用来打分。

![Pitch Guide 的实时音高走带](Pitch%20Guide%20-%20Live%20trace.jpg)

## 安装

使用 REAPER 7。Windows 下，在仓库目录运行下面的命令，再重启 REAPER。安装脚本会把 JSFX 和 ReaScript 复制到资源目录，并在已有的启动脚本中加入 Pitch Guide 的启动代码。

```powershell
.\Install.ps1
```

便携版 REAPER 可以用 `-ResourcePath` 指定资源目录。在 REAPER 中选择 **Options → Show REAPER resource path in explorer/finder** 可以找到当前目录。

### 手动安装

1. 把 `Pitch Guide.jsfx` 复制到资源目录的 `Effects/City Blue/`。
2. 把三个 `.lua` 文件复制到资源目录的 `Scripts/City Blue/`。
3. 在 `Scripts/__startup.lua` 文件开头加入下面的代码。有现成的启动脚本时，保留原有内容。保存后重启 REAPER。

```lua
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/City Blue/Pitch Guide bridge.lua")
  if start then start() end
end
```

## 使用

1. 在话筒轨的 **Input FX** 中加入 **JS: Pitch Guide (microphone)**，选择话筒硬件输入并给轨道启用录音预备。
2. 打开插件，在 **MIDI reference** 下拉菜单里选一条包含 MIDI item 的轨道。参考轨可以保持静音，无需设置 MIDI Send。保存工程时会记住每个实例选中的轨道。
3. 播放或录音时，参考音符从右向左滚动。亮点随你唱出的音高上下移动，并在时间线左侧留下轨迹。唱准的部分填成青绿色，唱偏的轨迹显示为橙色，停声时轨迹断开。
4. 暂停或停止后，轨迹会留在工程时间轴上。停止后可移动 REAPER 的编辑光标来回看其他位置。重唱时，指针经过的位置会被新一遍覆盖，经过时没唱的位置会留出空白。旧轨迹以较淡的颜色显示，并在本次打开工程期间保留。

插件按有参考音符的区间计算得分。用 **Tolerance** 调整音准容差，用 **Mic delay compensation** 校准话筒延迟。

## 工作方式

Bridge 是一个随 REAPER 启动的 Lua ReaScript。它从工程读取轨道、MIDI item 和音符，将音符的工程时间和音高经共享内存交给 JSFX。JSFX 处理话筒音高检测、走带和打分。

如果界面一直显示 **Connecting to REAPER...**，检查 `Scripts/__startup.lua` 里的启动代码，然后重启 REAPER。
