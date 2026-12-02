'###############################################################################
'#  MarkdownDemo.bas - Markdown 控件演示：分屏编辑 + 实时预览                   #
'#  本文件是 MyFBFramework 示例                                                #
'#  编译：同目录 Compile.bat（或 VisualFBEditor 打开直接运行）                  #
'###############################################################################
	#if defined(__FB_MAIN__) AndAlso Not defined(__MAIN_FILE__)
		#define __MAIN_FILE__
		#ifdef __FB_WIN32__
			#cmdline "Form1.rc"
		#endif
		Const _MAIN_FILE_ = __FILE__
	#endif
#include once "mff/Form.bi"
#include once "mff/Label.bi"
#include once "mff/Button.bi"
#include once "mff/Markdown.bi"

Using My.Sys.Forms

Dim Shared As WString * 4096 MD_SAMPLE = "# MFF Markdown 控件" & !"\n\n" & _
"左侧编辑，右侧**实时预览**（防抖 300ms）。" & !"\n\n" & _
"## 行内样式" & !"\n\n" & _
"**粗体**、*斜体*、~~删除线~~、`行内代码`、==高亮==、||剧透||、" & !"\n" & _
"[链接](https://github.com/XusinboyBekchanov/MyFbFramework) 与 [[WikiPage]]。" & !"\n\n" & _
"## 列表" & !"\n\n" & _
"- 无序列表项" & !"\n" & "- 嵌套项：" & !"\n" & "  - 子项 A" & !"\n" & "  - 子项 B" & !"\n" & _
"1. 有序列表" & !"\n" & "2. 第二项" & !"\n" & _
"- [x] 已完成任务" & !"\n" & "- [ ] 待办任务" & !"\n\n" & _
"## 表格" & !"\n\n" & _
"| 控件 | 状态 | 数量 |" & !"\n" & "| --- | :---: | ---: |" & !"\n" & _
"| Markdown | 可用 | 1 |" & !"\n" & "| QRCode | 可用 | 1 |" & !"\n\n" & _
"## 代码块" & !"\n\n" & _
"```" & !"\n" & "Function Add(a As Long, b As Long) As Long" & !"\n" & "    Return a + b" & !"\n" & "End Function" & !"\n" & "```" & !"\n\n" & _
"> 引用块：MdParser 负责解析，RTF 视觉风格沿用 MD2RTF。" & !"\n\n" & _
"分隔线" & !"\n\n" & _
"---" & !"\n\n" & _
"## 图片" & !"\n\n" & _
"嵌入图片（PNG/JPG 直嵌，BMP 自动转 PNG）：![示例图](sample.png)" & !"\n\n" & _
"HTML 内联：<b>原样显示</b>。"

'--- 生成演示用样例图（48x24 蓝底 PNG；已存在则跳过）
Sub MakeDemoImage
	If FileExists("sample.png") <> 0 Then Exit Sub
	Dim token As ULONG_PTR = 0
	Dim si As GdiplusStartupInput
	si.GdiplusVersion = 1
	GdiplusStartup(@token, @si, 0)
	Dim pBmp As GpBitmap Ptr = 0
	If GdipCreateBitmapFromScan0(48, 24, 0, PixelFormat24bppRGB, 0, @pBmp) = 0 AndAlso pBmp <> 0 Then
		Dim pGr As GpGraphics Ptr = 0
		If GdipGetImageGraphicsContext(Cast(GpImage Ptr, pBmp), @pGr) = 0 AndAlso pGr <> 0 Then
			GdipGraphicsClear(pGr, &HFF2060C0)
			GdipDeleteGraphics pGr
		End If
		Dim clsidPng As GUID
		CLSIDFromString("{557CF406-1A04-11D3-9A73-0000F81EF32E}", @clsidPng)
		Dim wsFile As WString * 16 = "sample.png"
		GdipSaveImageToFile(Cast(GpImage Ptr, pBmp), StrPtr(wsFile), @clsidPng, 0)
	End If
	GdipDisposeImage Cast(GpImage Ptr, pBmp)
	GdiplusShutdown token
End Sub

Type Form1 Extends Form
	Declare Static Sub MdChange_(ByRef Designer As My.Sys.Object, ByRef Sender As Markdown)
	Declare Sub MdChange(ByRef Sender As Markdown)
	Declare Static Sub BtnSource_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	Declare Sub BtnSource(ByRef Sender As Control)
	Declare Static Sub BtnPreview_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	Declare Sub BtnPreview(ByRef Sender As Control)
	Declare Static Sub BtnSplit_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	Declare Sub BtnSplit(ByRef Sender As Control)
	Declare Constructor

	Dim As Label lblStatus
	Dim As Button btnMdSource, btnMdPreview, btnMdSplit
	Dim As Markdown md
End Type

Constructor Form1
	With This
		.Name = "Form1"
		.Text = "Markdown 控件演示 - 编辑 + 预览"
		.SetBounds 0, 0, 900, 620
	End With
	With btnMdSource
		.Name = "btnMdSource"
		.Text = "仅源码"
		.SetBounds 10, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnSource_
		.Parent = @This
	End With
	With btnMdPreview
		.Name = "btnMdPreview"
		.Text = "仅预览"
		.SetBounds 95, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnPreview_
		.Parent = @This
	End With
	With btnMdSplit
		.Name = "btnMdSplit"
		.Text = "分屏"
		.SetBounds 180, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnSplit_
		.Parent = @This
	End With
	With lblStatus
		.Name = "lblStatus"
		.Text = "分屏模式：左编辑右预览，输入即时刷新"
		.SetBounds 280, 17, 600, 20
		.Parent = @This
	End With
	With md
		.Name = "md"
		.ImageBasePath = CurDir
		.Text = MD_SAMPLE
		.SetBounds 10, 44, 866, 550
		.Designer = @This
		.OnChange = @MdChange_
		.Parent = @This
	End With
End Constructor

Private Sub Form1.MdChange_(ByRef Designer As My.Sys.Object, ByRef Sender As Markdown)
	(*Cast(Form1 Ptr, Sender.Designer)).MdChange(Sender)
End Sub

Private Sub Form1.MdChange(ByRef Sender As Markdown)
	lblStatus.Text = "已编辑，字符数 " & Len(Sender.Text)
End Sub

Private Sub Form1.BtnSource_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnSource(Sender)
End Sub

Private Sub Form1.BtnSource(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Source
	lblStatus.Text = "仅源码模式"
End Sub

Private Sub Form1.BtnPreview_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnPreview(Sender)
End Sub

Private Sub Form1.BtnPreview(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Preview
	lblStatus.Text = "仅预览模式"
End Sub

Private Sub Form1.BtnSplit_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnSplit(Sender)
End Sub

Private Sub Form1.BtnSplit(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Split
	lblStatus.Text = "分屏模式：左编辑右预览"
End Sub

Dim Shared frmMain As Form1

MakeDemoImage()
frmMain.MainForm = True
frmMain.Show
App.Run
