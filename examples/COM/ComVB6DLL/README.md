# ComVB6DLL — 供 VB6 调用的 Office 自动化 DLL

一个普通的 32 位 Windows DLL（**无需 Regsvr32 注册**），把 MyFBFramework 的
COM 自动化能力（mff/com.bi + mff/tlb.bi）包装成 VB6 `Declare` 可直接调用的
扁平函数：Excel/Word 的打开、读写、公式、格式、图表、表格、查找替换、保存。

## 文件

| 文件 | 说明 |
|---|---|
| `ComVB6DLL.bas` | DLL 源码（FreeBASIC） |
| `ComVB6DLL.dll` | **32 位** DLL —— VB6 用这个（VB6 是 32 位进程） |
| `ComVB6DLL64.dll` | 64 位 DLL —— 供 64 位宿主 / Test_Client (TEST64) 使用 |
| `Test_Client.bas` | FreeBASIC 冒烟测试客户端（动态加载，与 VB6 运行时机制等价） |
| `VB6Sample/ComVB6Demo.vbp` | VB6 示例工程（Excel/Word 两个演示按钮） |
| `VB6Sample/modComVB6.bas` | **全部 Declare 声明 + 两个完整示例过程**（核心参考） |
| `VB6Sample/frmMain.frm` | 示例窗体 |

## VB6 侧使用（三步）

1. 把 `ComVB6DLL.dll` 放到 VB6 工程 EXE 输出目录（或 System32）。
2. 把 `VB6Sample/modComVB6.bas` 加入工程（工程 → 添加模块）。
3. 调用示例（完整可运行的演示过程见 `modComVB6.bas` 里的 `Demo_Excel` / `Demo_Word`，
   在窗体按钮或立即窗口里调用即可；若 `VB6Sample\ComVB6Demo.vbp` 的窗体在你的
   VB6 环境里加载异常，新建一个窗体、把 `Demo_Version/Demo_Excel/Demo_Word`
   挂到按钮上就是全部内容）：

```vb
Dim h As Long
h = XlSessionNew()                                  ' 启动 Excel + 新工作簿
XlSheetAdd h, "成绩"
XlCellSetText h, "成绩", "A1", "姓名"
XlCellSetNum h, "成绩", "B2", 88
XlCellSetFormula h, "成绩", "B4", "=SUM(B2:B3)"
MsgBox XlCellGetNum(h, "成绩", "B4")                ' 读回公式结果 88
XlChartAdd h, "成绩", "A1:B2", "成绩对比图", 51     ' 柱形图
XlSaveBookAs h, App.Path & "\demo.xlsx"             ' 另存 .xlsx
XlSessionClose h, 0                                 ' 关闭并退出 Excel
```

Word 同理：`WdSessionNew → WdParaAddStyle(内置样式 -2=标题1 -3=标题2 -1=正文) →
WdTableAdd/WdTableCellSet/WdTableBorders/WdTableCellColor → WdReplaceAll →
WdSaveDocAs → WdSessionClose`，读用 `WdParaCount/WdParaText`。

出错时调 `VBComLastErrorText()` 取最近一次错误的文字说明。

## API 一览

**通用**：`VBComVersion`、`VBComLastErrorText`

**Excel**（会话 = Excel 进程 + 一个工作簿）：
`XlSessionNew` / `XlSessionOpenFile(path)` / `XlSessionClose(h, bDoSave)` /
`XlVisible(h, bShow)` / `XlSheetAdd(h, name)` / `XlSheetCount(h)` /
`XlCellSetText(h, sheet, addr, s)` / `XlCellSetNum(h, sheet, addr, dbl)` /
`XlCellSetFormula(h, sheet, addr, f)` / `XlCellGetText(h, sheet, addr) As String` /
`XlCellGetNum(h, sheet, addr) As Double` /
`XlRangeFormat(h, sheet, addr, bBold, backColor)`（backColor 传 -1 跳过底色）/
`XlChartAdd(h, sheet, srcRange, title, chartType)`（51=柱形 4=折线）/
`XlSaveBook(h)` / `XlSaveBookAs(h, path)`（.xlsx）

**Word**（会话 = Word 进程 + 一个文档）：
`WdSessionNew` / `WdSessionOpenFile(path)` / `WdSessionClose(h, bDoSave)` /
`WdVisible(h, bShow)` / `WdParaAddStyle(h, text, styleId)` /
`WdParaCount(h)` / `WdParaText(h, idx) As String` /
`WdReplaceAll(h, find, repl)` / `WdTableAdd(h, rows, cols) 返回表号` /
`WdTableCellSet(h, tbl, r, c, s)` / `WdTableCellColor(h, tbl, r, c, backColor)` /
`WdTableBorders(h, tbl, bOn)` / `WdChartAdd(h, chartType, cats, series)` /
`WdSaveDoc(h)` / `WdSaveDocAs(h, path)`

`WdChartAdd` 的数据格式：类目 `"Q1|Q2|Q3"`；系列用分号分隔、每个系列
`"名称|v1|v2|v3"`，例 `"销售额|10|20|30;成本|5|8|6"`。

## 64 位 Office VBA 调用（Excel/Word 的 VBA）

`VBA64\modVBA64.bas` 是 64 位版本模块：声明全部带 **PtrSafe**、句柄用 **LongPtr**，
Lib 指向 **ComVB6DLL64.dll**（64 位）。使用：

1. 把 `ComVB6DLL64.dll` 放到 `C:\Windows\System32`（64 位）或工作簿/文档同目录。
2. Office 的 VBA 编辑器 → 文件 → 导入文件 → `modVBA64.bas`。
3. 运行宏：
   - **Excel** 的 `Demo_Excel64_MakeWordReport`：读取当前工作簿数据，经 DLL 驱动
     Word 生成报告文档（段落+表格+保存）。
   - **Word** 的 `Demo_Word64_MakeExcelBook`：经 DLL 驱动 Excel 生成工作簿
     （数据+公式+图表+保存）。
   - 32 位 Office 的 VBA 用 32 位 `ComVB6DLL.dll` + VB6Sample 的声明（把
     `PtrSafe` 去掉、`LongPtr` 换 `Long`、DLL 名换 `ComVB6DLL.dll`）。

## 32 位 OCX 示例（VB6 工具箱控件）

`..\ComOcx\` 是用 FreeBASIC 手写的**真正 OCX (ActiveX 控件)**（32 位）：

- **注册**（一次性，管理员或 per-user 均可）：
  `C:\Windows\SysWOW64\regsvr32.exe MffOcX.ocx`
  （32 位 regsvr32；本 OCX 的 DllRegisterServer 写 **HKCU\Software\Classes**
  per-user 注册，不需要管理员权限）
- **VB6 使用**：工程 → 部件(Ctrl+T) → 浏览 → 选 `MffOcX.ocx` → 工具箱出现控件 →
  拖到窗体 → 代码 `MffOcX1.Caption = "hello"` / `MffOcX1.Value = 42` /
  `MsgBox MffOcX1.Value` / `MffOcX1.Refresh` / `MffOcX1.AboutBox`
  （晚绑定经 IDispatch；**属性窗为空是正常的** —— 没有 typelib，
  v2 路线：DllRegisterServer 里用 ICreateTypeLib2 运行时生成并注册）。
- **反注册**：`C:\Windows\SysWOW64\regsvr32.exe /u MffOcX.ocx`
- 源码 `MffOcX.bas`：手写 IUnknown/IDispatch（属性 Caption/Value、方法
  Refresh/AboutBox）+ IOleObject + IOleInPlaceObject + IViewObject2 +
  IPersistPropertyBag + IPersistStreamInit + IClassFactory + 自注册，
  有窗口绘制（VB6 设计视图直接可见）。
- 功能自测：`tests\Com_Ocx_Test.bas`（LoadLibrary 注册 →
  `CreateObject("MffOcX.Control")` 写读断言 → 反注册，32 位 ALL PASS）。

## 重新编译 DLL

```bat
fbc32 -dll ComVB6DLL.bas   &:: 32 位（VB6 用）
fbc64 -dll ComVB6DLL.bas   &:: 64 位
```
（fbc 在 `VisualFBEditor\compiler\`；include 路径指向 MyFbFramework 根目录）

## 冒烟测试

```bat
fbc64 -d TEST64 Test_Client.bas   &:: 64 位（配 ComVB6DLL64.dll）
fbc32 Test_Client.bas             &:: 32 位（配 ComVB6DLL.dll）
Test_Client.exe
```
运行结果同时打印到控制台和 `Test_Client_out.txt`，并在当前目录生成
`ComVB6DLL_demo.xlsx / .docx`。

## 已知限制 / 注意

- **位宽**：VB6 只能加载 32 位 `ComVB6DLL.dll`；OCX/Office 的位宽与自动化无关
  （Office 进程外服务器，32/64 位 Office 都能被 32 位客户端驱动）。
- **Word 图表**（`WdChartAdd`）在 64 位宿主已验证；32 位下 Office 的图表数据
  网格（ChartData.Activate）偶发不稳定，如遇崩溃请改用 64 位宿主或在 Word 中
  手工插图。
- 会话号是 1..32 的池索引；忘记 Close 会在进程退出时随 DLL 卸载收尾，
  但建议总是成对调用。
- 字符串统一走 BSTR：VB6 的 `ByVal s As String` 进来是 BSTR、`As String` 返回
  会由 VB6 运行时自动 SysFreeString —— 两边都无泄漏。
