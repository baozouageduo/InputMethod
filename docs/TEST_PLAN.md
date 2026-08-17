# 测试计划

## 当前验证快照

| 项目 | 结果 | 说明 |
| --- | --- | --- |
| API 24 HAP 构建 | 通过 | 串行构建；输出 unsigned HAP |
| 本地单元测试 | 18/18 通过 | Failure 0、Error 0、Ignore 0 |
| `entry/src/main/ets` CodeLinter | 通过 | `No defects found in your code.` |
| `ohosTest` 真机测试 | 未执行 | 需要设备、签名、安装和可启用的输入法能力 |
| 性能、内存、稳定性、准确率基准 | 未执行 | 不应宣称已达到需求目标 |
| 真实语音/手写识别 | 不可验收 | 当前安装包没有相应离线 ML 模型 |

以上结果是 2026-08-14 在本仓库 API 24 环境中的一次验证快照，不替代目标设备验收。

## 可复现命令

构建：

```powershell
Set-Location 'D:\xxss\code\InputMethod'
$env:DEVECO_SDK_HOME='D:\xxss\DevEco Studio\sdk'
& 'D:\xxss\DevEco Studio\tools\node\node.exe' `
  'D:\xxss\DevEco Studio\tools\hvigor\bin\hvigorw.js' `
  --mode module -p module=entry@default -p product=default `
  assembleHap --no-daemon --no-parallel --no-incremental
```

本地单元测试：

```powershell
Set-Location 'D:\xxss\code\InputMethod'
$env:DEVECO_SDK_HOME='D:\xxss\DevEco Studio\sdk'
& 'D:\xxss\DevEco Studio\tools\node\node.exe' `
  'D:\xxss\DevEco Studio\tools\hvigor\bin\hvigorw.js' `
  --mode module -p module=entry@default -p product=default `
  test --no-daemon --no-parallel
```

静态检查：

```powershell
Set-Location 'D:\xxss\code\InputMethod'
$env:DEVECO_SDK_HOME='D:\xxss\DevEco Studio\sdk'
& 'D:\xxss\DevEco Studio\tools\node\node.exe' `
  'D:\xxss\DevEco Studio\plugins\codelinter\run\index.js' `
  $env:DEVECO_SDK_HOME `
  'D:\xxss\code\InputMethod\entry\src\main\ets' `
  --config 'D:\xxss\code\InputMethod\code-linter.json5' `
  --product default --format default `
  --exit-on error,warn,suggestion
```

结果文件：`entry/.test/default/intermediates/test/coverage_data/test_result.txt`。`--no-parallel` 只用于 Hvigor 构建和单测，CodeLinter 没有该参数。

## 自动化覆盖

当前 18 个本地测试包括 17 个功能相关测试和 1 个测试框架 smoke test。功能测试覆盖：

- 拼音归一化：`Lǚ-E` → `lve`、`Xi'An` → `xian`。
- 相邻字母纠错：`qign` → `qing`。
- 全拼短语和末音节候选：`biaoqing` 包含“表情”并补充 `qing` 字符。
- 模糊音：启用后 `zan/can/san` 可匹配 `zhan/chan/shan`。
- T9：标准映射，`7464` 能命中 `qing` 候选；模糊音同样适用。
- 五笔画：静态笔画数据和代表性字符码/数字别名（当前显式断言 `1`）。
- 英文候选：不区分大小写的前缀建议。
- 联想：输入“你”可返回“好”“们”“的”。
- 词库结构：413 个拼音音节、363 组短语、12 组联想、26 组笔画、191 个英文词；6,763 个唯一 GB2312 汉字及代表性二级字。
- 简繁转换：“汉语输入法” → “漢語輸入法”，未映射内容保持不变，映射表完整性下限。
- RecognitionRegistry 默认降级：语音明确不可用；1–5 笔画的手写演示候选确定且安全。

单元测试没有覆盖系统 InputMethod、ArkUI 触摸、Pasteboard 权限、振动硬件、面板窗口或真实编辑器交互；这些必须在设备上测试。

## 真机前置条件

1. 使用目标设备对应的 API 24 SDK 和系统镜像。
2. 为应用和测试包配置 DevEco 自动签名或匹配目标系统的证书/profile；当前产物是 unsigned HAP。
3. 确认目标发行版允许该签名使用输入法扩展和 `READ_PASTEBOARD`。部分发行版按 `system_basic` 或 ACL 白名单控制；普通签名/profile 即使弹出并通过动态授权，也可能仍被拒绝。
4. 安装签名 HAP 后打开官方输入法选择器：

```powershell
hdc install -r <signed-hap-path>
hdc shell aa start ability -a InputMethod -b cn.openharmony.inputmethodchoosedialog
```

输入法扩展标识：`com.example.inputmethod/ImeExtensionAbility`。若设备提供 `ime` shell 工具，只依据以下命令显示的本机帮助操作，不预设 `enable`/`switch` 语法：

```powershell
hdc shell ime help
```

## 功能验收矩阵

### 生命周期与面板

- 首次选择输入法后，普通文本框聚焦触发 `inputStart`，键盘面板显示并绑定当前编辑器。
- 失焦、切换输入法或宿主退出触发 `inputStop`，面板隐藏且后续按键不能写入旧编辑器。
- 重复聚焦/失焦、扩展销毁和重建不产生重复监听、残留面板或崩溃。
- 手机/平板、横/竖屏和窗口尺寸变化后面板仍贴底、宽度正确。
- 键盘高度默认 40%；设置到 30% 和 50% 生效；异常存储值被收敛到该范围。
- 收起按钮能隐藏键盘，重新聚焦可再次显示。

### 输入和编辑

- 26 键逐字组合、候选分页、候选提交、空格提交、标点和退格符合预期。
- 9 键使用标准 2–9 映射；五笔画按横竖撇捺折顺序输入；模式切换不提交脏组合串。
- 英文大小写、前缀候选、空格、逗号、句号和 Enter 正确。
- Enter 遵循宿主编辑器 `enterKeyType`，分别验证换行、搜索、发送/完成等字段。
- 向前/向后删除、上下左右移动、全选、复制、剪切、粘贴均在宿主支持时生效；不支持时无崩溃。
- 简/繁模式切换影响中文提交结果，不修改英文、数字和未映射字符。
- 联想候选在提交后出现；选择后写入正确且不泄漏到日志。

### 面板与设置

- Emoji、符号和颜文字分类可切换并插入；编辑、剪贴板、手写、语音面板能往返键盘。
- 10 个主题可切换，浅色/深色文字对比可读；设置重启后仍保留。
- 候选字号 16–28、振动开关和强度 10–100 的边界值正确；无振动器或权限失败不影响输入。
- 个人词库可手动添加和删除；重启后仍保留，完全匹配的自定义词排在内置候选前，超过 500 条时按实现规则收敛。
- 声音开关目前不作为“有按键音”的通过条件，因为尚无音频实现。

### 剪贴板与隐私

- 普通键盘、Emoji、手写、语音和编辑面板均不读取、不监听 Pasteboard；只有用户主动打开剪贴板面板后才注册监听并读取。
- 授权后可捕获纯文本、去重、按时间排序，最多 20 条；置顶优先，手动清理保留置顶项，收藏状态只在本次剪贴板面板会话内有效。
- 离开剪贴板面板时立即注销监听并清空 ClipboardManager 内存和 ArkUI 列表；再次打开时从空历史开始，仅按需捕获当前系统剪贴板。
- 宿主失焦、切换输入法或 `inputStop` 后同样注销监听并清内存；下一输入会话不得看到上一会话正文。
- 当前没有剪贴板持久化或加密，进程内临时文本也不得被备份。
- 拒绝 `READ_PASTEBOARD`、密码框、受保护页面和宿主限制场景中，面板给出可用降级且普通输入不受阻。
- 检查 `usedScene.abilities` 同时包含 `EntryAbility` 和 `ImeExtensionAbility`，权限提示明确“仅在用户主动打开剪贴板面板时读取”。分别验证普通签名、目标系统签名/profile 和 ACL 配置，记录安装、授权、启用和读取各阶段结果。
- 用包含唯一标记的输入、选区、剪贴板和识别结果执行完整流程，再检查 hilog：不得出现这些原文；只允许生命周期、动作名和错误码。
- 检查 `module.json5` 不存在网络权限，并在抓包环境确认当前实现无网络请求。

### RecognitionRegistry

- 默认语音 Provider 显示“未包含离线语音模型”，开始/停止不会崩溃，也不能伪造识别成功。
- 默认手写按笔画数量返回演示候选，并明确显示为基础候选；不得作为手写准确率结果。
- 注入测试 Provider 后验证 partial/final/error、暂停/恢复/停止/取消；final 文本只提交一次。
- 手写 Provider 验证空笔画、长笔画、多笔画、取消、超时、异常和重复回调。
- 真实模型的准确率、时延和内存测试必须在模型、语料和测试方法确定后单独执行。

## 非功能与兼容性验收

需求文档给出的目标值如下。当前没有对应 benchmark 报告，表中全部是“待验证”，不是本项目已达到的结果：

| 指标 | 需求目标 | 当前状态 |
| --- | --- | --- |
| 按键输入响应延迟 | ≤100 ms | 待真机测量 |
| 联想词展示延迟 | ≤200 ms | 待真机测量 |
| 中文全拼准确率 | ≥98% | 待独立语料验证 |
| 9 键准确率 | ≥95% | 待独立语料验证 |
| 手写识别准确率 | ≥90% | 无真实模型，当前不可验收 |
| 语音识别准确率 | ≥95% | 无真实模型，当前不可验收 |
| 后台/前台内存 | ≤50 MB / ≤100 MB | 待目标设备测量 |
| 连续输入稳定性 | 2 小时无闪退、崩溃、卡死 | 待耐久测试 |
| 异常崩溃率 | ≤0.1% | 待定义样本量并统计 |

执行时还需遵守以下口径：

- 在需求指定的响应时延、候选展示时延、内存上限和连续运行时长下进行可重复 benchmark，记录设备、系统版本、构建类型、采样工具和原始数据。
- 使用固定、可追溯、去重的拼音/短句语料计算候选命中率；分别报告 Top-1、Top-N 和模糊音开关结果。
- 只有接入真实离线手写和语音模型后，才能使用独立笔迹/音频语料验证相应准确率；当前占位实现不得参与统计。
- 在低内存、快速切换应用、旋转、锁屏/解锁、来电或系统弹窗、长时间连续输入下验证无崩溃、无面板泄漏、无旧 InputClient 写入。
- 覆盖至少一台手机和一台平板；记录分辨率、DPI、横竖屏、系统输入法框架版本及签名策略。

任何准确率、性能、内存、稳定性或崩溃率目标，只有在测试报告包含语料/负载、设备、统计口径和原始结果后才能标记为通过。

## 回归通过条件

- 串行 HAP 构建、18 个本地单元测试和全量 ArkTS CodeLinter 均通过。
- 无输入正文、选区、上下文、候选、剪贴板、语音结果或笔迹数据进入日志。
- 已实现功能在目标设备矩阵通过；权限/ACL、硬件或 Provider 不可用时均可降级，不阻断基本输入。
- 签名 HAP 可由目标系统安装并在官方选择器中启用；若受 `system_basic` 策略阻止，记录为环境/交付阻塞，不能用源码构建成功替代。
- 未提供模型或未执行 benchmark 的项目保持“未验证”，不作准确率或性能达标声明。
