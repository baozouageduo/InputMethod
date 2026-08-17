# 架构说明

## 总览

项目使用一个 `entry` 模块同时承载设置 UIAbility、输入法扩展和备份扩展。运行时主链路如下：

```mermaid
flowchart LR
    Editor["前台编辑器"] --> Framework["系统输入法框架"]
    Framework --> Extension["ImeExtensionAbility"]
    Extension --> Controller["ImeController"]
    Controller --> Panel["固定软键盘面板\npages/Keyboard"]
    Panel --> Engine["PinyinEngine / 本地数据"]
    Panel --> Client["InputClientService"]
    Client --> Framework
    Settings["EntryAbility / pages/Index"] --> Store["SettingsStore"]
    Store --> Panel
    Registry["RecognitionRegistry"] --> Panel
```

候选计算与编辑器写入分离：`PinyinEngine` 只返回字符串候选；`InputClientService` 才调用系统 InputClient。这样纯候选逻辑可在本地单元测试中运行，IME 生命周期与权限相关行为留给设备验证。

## 模块边界

| 目录或文件 | 职责 | 不负责 |
| --- | --- | --- |
| `entry/src/main/ets/entryability` | 初始化本地设置、加载 `pages/Index`、请求剪贴板权限 | 不创建输入法面板 |
| `entry/src/main/ets/ime/ImeExtensionAbility.ets` | 接收输入法扩展生命周期并持有控制器 | 不包含键盘布局和候选算法 |
| `entry/src/main/ets/ime/ImeController.ets` | 注册 `inputStart`/`inputStop` 和显示变化监听；创建、定位、缩放、销毁面板 | 不读取或记录编辑器正文 |
| `entry/src/main/ets/ime/InputClientService.ets` | 单例编辑器桥接：插入、前后删除、Enter、光标移动、全选/复制/剪切/粘贴、隐藏键盘 | 不生成候选，不保存正文 |
| `entry/src/main/ets/pages/Keyboard.ets` | 键盘状态和 UI；组合串、候选分页、模式/面板切换、设置应用 | 不直接持久化设置，不实现系统 IME 生命周期 |
| `entry/src/main/ets/pages/Index.ets` | 输入法启用提示和设置界面 | 不直接切换系统默认输入法 |
| `entry/src/main/ets/model/PinyinEngine.ets` | 纯内存拼音、T9、五笔画、英文、联想查表 | 不访问 ArkUI、网络或输入法框架 |
| `entry/src/main/ets/model/SettingsStore.ets` | Preferences 持久化设置与个人词库、合法范围收敛、AppStorage 发布 | 不保存剪贴板 |
| `entry/src/main/ets/model/ClipboardManager.ets` | 用户打开剪贴板面板时按需监听 Pasteboard，维护最多 20 条会话内历史；离开面板/会话停止时清理 | 不做持久化或加密，不绕过系统权限 |
| `entry/src/main/ets/model/TraditionalConverter.ets` | 简体到繁体的逐字映射 | 不做上下文相关词组转换 |
| `entry/src/main/ets/services/RecognitionProvider.ets` | 定义语音/手写 Provider 协议和注册表 | 默认不提供真实离线识别模型 |
| `entry/src/main/ets/data` | 生成词库、简繁映射、主题和 Emoji 静态数据 | 不包含运行时网络更新 |
| `entry/src/main/ets/entrybackupability` | 系统备份扩展骨架 | 当前不序列化设置、词库或剪贴板 |

## IME 生命周期与面板

`ImeExtensionAbility.onCreate()` 创建并启动 `ImeController`；`onDestroy()` 统一释放。控制器处理：

1. 注册系统 `inputStart`、`inputStop` 监听和显示变化监听。
2. 创建 `SOFT_KEYBOARD`、`FLG_FIXED` 面板，加载 `pages/Keyboard`。
3. `inputStart` 时绑定 KeyboardController/InputClient 并显示面板；`inputStop` 时解绑并隐藏。
4. 按显示宽高把面板放到屏幕底部；高度读取 AppStorage 的 `keyboardHeightRatio`，默认 `0.40`，强制限制在 `0.30` 至 `0.50`。
5. 屏幕尺寸变化时重新计算位置和尺寸；销毁时注销监听并安全销毁面板。

`InputClientService` 是进程级单例。Enter 使用当前编辑器的 `enterKeyType`；编辑动作通过 `ExtendAction` 提交。系统或宿主编辑器不支持某项操作时，服务捕获错误并返回 `false`，键盘仍保持可用。

## 候选与数据流

`Keyboard.ets` 根据输入模式维护组合串：

- 26 键拼音调用 `getPinyinCandidates`。
- 9 键拼音使用标准 T9 2–9 映射调用 `getT9Candidates`。
- 五笔画接受 `h/s/p/n/z`，候选引擎也接受对应的 `1/2/3/4/5` 别名。
- 英文模式调用不区分大小写的前缀建议。
- 候选提交后调用关联词表；繁体模式在提交前经过 `TraditionalConverter`。

拼音归一化会移除分隔符和声调、归一化大小写，并将 `ü`/`u:` 归为 `v`。引擎可纠正一次相邻字母交换，例如 `qign` 到 `qing`；模糊音只覆盖 `z/zh`、`c/ch`、`s/sh`。这些都是确定性规则，不代表统计纠错或自然语言理解。

## 设置与状态

`SettingsStore` 使用本地 Preferences 保存：输入模式、简繁、模糊音、主题、键盘高度、候选字号、按键声音开关、振动开关和强度。它还保存最多 500 条个人词库，支持手动添加/删除，并按频次把完全匹配的自定义词放到内置候选前。读取时对数值进行收敛：

- 键盘高度：`0.30`–`0.50`。
- 候选字号：`16`–`28`。
- 振动强度：`10`–`100`。

设置同时发布到 AppStorage，供设置页和输入法面板读取。AppStorage 只是进程内状态总线，Preferences 才是当前设置的持久化来源。按键振动使用系统 vibrator，并在权限或硬件不可用时静默降级；声音开关尚未连接实际音频播放。

## 离线词库构建

```mermaid
flowchart LR
    GB["GB2312 一级、二级区\n6,763 个汉字"] --> Py["pypinyin 0.55.0"]
    Py --> Lex["LexiconData.ets"]
    Curated["项目维护的短语/联想/笔画/英文"] --> Lex
    GB --> CC["OpenCC s2t"]
    CC --> Trad["TraditionalData.ets"]
    Lex --> Runtime["安装包内离线运行"]
    Trad --> Runtime
```

`tools/generate_lexicon.py` 枚举所有有效 GB2312 一级、二级汉字，生成多音字拼音索引，并合并静态辅助数据。`tools/generate_traditional.py` 为同一字符范围生成可用的一对一简繁映射。Python 和第三方库只参与构建期生成，设备运行时不需要 Python，也不会下载词库。

生成数据与个人词库分开：个人词库支持设置页手动添加/删除，但没有基于实际选词的自动学习、导入导出、在线热词或云同步。调整生成器后必须把生成文件和测试作为同一次变更提交。

## 可插拔识别

`RecognitionRegistry` 分别持有 `VoiceRecognitionProvider` 和 `HandwritingRecognitionProvider`：

- 语音 Provider 提供可用性、开始、暂停、恢复、停止、取消及 partial/final/error 回调。
- 手写 Provider 接收带坐标和时间戳的笔画数组，异步返回候选字符串。
- `registerVoiceProvider` 与 `registerHandwritingProvider` 可在初始化阶段注入本地实现；键盘只依赖接口。

默认语音 Provider 明确报告“当前安装包未包含离线语音模型”。默认手写 Provider 的 `isAvailable()` 也为 `false`，仅按笔画条数返回确定性的演示候选，以保证画板流程可操作；它不是手写识别算法，不能用于准确率验收。

接入真实模型时应在注册前完成模型加载，并明确线程、内存、取消、错误和生命周期策略。Provider 不应记录或上传音频、识别文本、笔迹坐标；如果产品将来需要联网，必须另行完成权限、用户告知和同意设计。

## 隐私与安全边界

- `module.json5` 只声明振动和读取剪贴板权限，没有网络权限。
- `READ_PASTEBOARD` 的 `usedScene` 同时声明 `EntryAbility` 与实际读取发生的 `ImeExtensionAbility`：前者用于设置页动态授权，后者限定输入法扩展的在用场景。权限理由明确为仅在用户主动打开剪贴板面板时读取。
- IME 层日志只允许生命周期、动作名和错误码；禁止输出输入、选中、周边文本、候选、剪贴板正文、语音结果或笔迹数据。
- 键盘不会在普通输入面板持续监听 Pasteboard。只有用户打开剪贴板面板时才注册监听并读取；离开面板或输入会话停止时注销监听，清空 ClipboardManager 内存和 ArkUI 列表副本。
- ClipboardManager 中的文本不持久化、不加密，最多 20 条，且不会跨剪贴板面板或输入会话保留。
- 密码字段、受保护场景或系统策略拒绝剪贴板时，读取、写入和 ExtendAction 都按能力失败处理。
- 设置和个人词库保存在应用沙箱 Preferences；备份扩展当前为空，不应假定这些数据已被备份。

## 平台与交付边界

模块声明 `phone` 和 `tablet`，但布局、横竖屏和不同窗口尺寸仍需真机矩阵验证。项目当前没有签名配置，只能生成 unsigned HAP。部分系统镜像会把输入法扩展或剪贴板权限判定为 `system_basic`，或要求权限 ACL 白名单；普通应用签名/profile 即使完成动态授权，也可能在安装、启用或调用 Pasteboard 时被系统拒绝。必须使用目标发行版认可的系统签名/profile 与 ACL 配置，源码构建成功不等于任意零售设备都能安装和启用。
