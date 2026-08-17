# OpenHarmony 输入法

面向 HarmonyOS/OpenHarmony API 24 的 Stage 模型输入法示例。项目包含可注册的输入法扩展、设置页、软键盘面板和纯本地候选引擎，当前声明支持手机与平板。

## 当前能力

| 能力 | 状态 |
| --- | --- |
| 26 键拼音、9 键拼音、五笔画、英文前缀候选 | 已实现，本地内存查表 |
| 拼音声调/大小写/`ü` 归一化、相邻字母纠错、`z/zh`、`c/ch`、`s/sh` 模糊音 | 已实现 |
| 短语候选、末音节候选、输入后联想 | 已实现，使用内置静态词表 |
| 简繁转换 | 已实现，使用生成的逐字映射 |
| Emoji、符号、颜文字、编辑工具栏 | 已实现 |
| 剪贴板历史、置顶、收藏、清理 | 仅打开剪贴板面板时按需监听，当前会话最多 20 条；离开面板或输入会话停止即清内存 |
| 个人词库 | 已实现手动添加/删除、本地持久化和候选优先展示，最多 500 条 |
| 10 套内置配色、候选字号、键盘高度、振动设置 | 已实现；按键声音只有设置项，尚未接入音频资源 |
| 语音输入 | 已预留可插拔接口；当前安装包没有离线语音模型，默认不可用 |
| 手写输入 | 已有画板和可插拔接口；当前仅按笔画数返回演示候选，不是识别模型 |

输入法扩展标识为 `com.example.inputmethod/ImeExtensionAbility`。详细边界见 [架构说明](docs/ARCHITECTURE.md)，验证范围见 [测试计划](docs/TEST_PLAN.md)。

## 开发环境

- DevEco Studio，且本地安装 HarmonyOS/OpenHarmony `6.1.1(24)` SDK。
- Windows PowerShell；下列命令使用 DevEco Studio 自带 Node.js、Hvigor 和 CodeLinter。
- 项目目标与兼容 SDK 均为 API 24，不能用较低 API 的声明文件替代。
- 首次打开项目后先完成 DevEco Studio 的 Project Sync/依赖同步。

示例路径与本仓库已验证环境一致；若安装目录不同，只需替换 DevEco Studio 和项目根目录。`DEVECO_SDK_HOME` 必须指向包含 API 24 的 SDK 根目录。

## 构建、测试与静态检查

构建 HAP：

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

ArkTS 静态检查：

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

`--no-parallel` 是 Hvigor 的串行执行参数，不适用于 CodeLinter。当前已验证结果为：HAP 构建成功、CodeLinter 无缺陷、本地单测 18/18 通过。测试结果位于 `entry/.test/default/intermediates/test/coverage_data/test_result.txt`。

当前 `build-profile.json5` 未配置签名，构建产物是：

```text
entry/build/default/outputs/default/entry-default-unsigned.hap
```

## 签名、安装与启用

无签名 HAP 不能作为真机交付物。请先在 DevEco Studio 配置自动签名，或使用与目标系统匹配的证书和 profile，再安装签名后的包：

```powershell
hdc install -r <signed-hap-path>
hdc shell aa start ability -a InputMethod -b cn.openharmony.inputmethodchoosedialog
```

第二条是官方示例使用的输入法选择器命令。不同设备镜像的 `ime` shell 子命令并不一致；如需脚本化切换，先查看该设备实际支持的语法：

```powershell
hdc shell ime help
```

部分 HarmonyOS/OpenHarmony 发行版将输入法扩展或剪贴板权限归入 `system_basic`，或通过 ACL 白名单控制。普通第三方签名/profile 即使完成动态授权，也可能无法安装、启用或读取剪贴板；应使用目标发行版认可的系统镜像、系统签名/profile 与 ACL 配置或系统应用集成方式，不要绕过设备安全策略。

## 离线词库生成

运行时不依赖 Python、网络或云端词库。`LexiconData.ets` 由生成器枚举 GB2312 一级、二级区并生成 6,763 个唯一汉字的拼音索引，同时写入项目维护的短语、联想、五笔画和英文词表；`TraditionalData.ets` 由 OpenCC 生成简繁逐字映射。

需要重建生成文件时：

```powershell
Set-Location 'D:\xxss\code\InputMethod'
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r .\tools\requirements.txt
.\.venv\Scripts\python.exe .\tools\generate_lexicon.py
.\.venv\Scripts\python.exe .\tools\generate_traditional.py
```

生成脚本会覆盖 `entry/src/main/ets/data/LexiconData.ets` 和 `TraditionalData.ets`；生成后应重新执行单元测试、静态检查和构建。固定依赖为 `pypinyin==0.55.0` 与 `opencc-python-reimplemented==0.1.7`。

## 隐私原则

- 拼音、英文、联想和简繁转换均在本地完成；模块没有申请网络权限。
- 输入法服务日志只记录生命周期、动作名和错误码，不记录已输入、选中、候选或上下文原文。
- 设置和个人词库保存在本地 Preferences；设置通过 AppStorage 同步给键盘面板。
- 只有用户主动打开剪贴板面板时才读取并监听系统 Pasteboard；离开该面板或输入会话停止时注销监听，并清空剪贴板正文和 UI 副本。
- 剪贴板历史只短暂存在于输入法进程内存中，未持久化、未加密；不会跨面板或输入会话保留。
- 密码框、受保护页面或系统策略可能拒绝剪贴板读写。实现会降级而不阻断普通输入。
- 后续注入语音或手写 Provider 时，仍需遵守本地处理和不记录明文的约束；任何上传行为都必须另行设计权限、提示和明确同意。

## 已知限制

- 安装包没有离线语音或手写 ML 模型，也没有方言模型；当前不声明识别准确率。
- 候选引擎是确定性的静态查表，不是统计语言模型；未实现云端热词、云同步或长句语言模型。
- 剪贴板历史是会话级临时数据；离开面板或输入会话停止后，收藏/置顶一并清除。读取能力还受系统版本、签名/ACL 和当前输入场景限制。
- 个人词库尚无导入导出、自动词频学习或备份恢复；备份扩展目前只有生命周期骨架。
- 自定义图片皮肤和按键音资源尚未实现。
- 当前只有 unsigned HAP；真机 `ohosTest`、长期稳定性、性能、内存和准确率基准尚未完成，不能据此宣称达到需求文档中的目标值。
