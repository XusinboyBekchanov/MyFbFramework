'###############################################################################
'#  MarkdownDemo.bas - Markdown control demo: split editing + live preview      #
'#  This file is a MyFBFramework example                                       #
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

Const MD_SAMPLE As String = "# MFF Markdown Control" & !"\n\n" & _
"Edit on the left, **live preview** on the right (debounced 300ms)." & !"\n\n" & _
"## Inline Styles" & !"\n\n" & _
"**Bold**, *italic*, ~~strikethrough~~, `inline code`, ==highlight==, ||spoiler||, " & !"\n" & _
"[Link](https://github.com/mity/md4c) and [[WikiPage]]." & !"\n\n" & _
"## Lists" & !"\n\n" & _
"- Unordered list item" & !"\n" & "- Nested item:" & !"\n" & "  - Child A" & !"\n" & "  - Child B" & !"\n" & _
"1. Ordered list" & !"\n" & "2. Second item" & !"\n" & _
"- [x] Completed task" & !"\n" & "- [ ] Todo task" & !"\n\n" & _
"## Table" & !"\n\n" & _
"| Control | Status | Count |" & !"\n" & "| --- | :---: | ---: |" & !"\n" & _
"| Markdown | Available | 1 |" & !"\n" & "| QRCode | Available | 1 |" & !"\n\n" & _
"## Code Block" & !"\n\n" & _
"```" & !"\n" & "Function Add(a As Long, b As Long) As Long" & !"\n" & "    Return a + b" & !"\n" & "End Function" & !"\n" & "```" & !"\n\n" & _
"> Blockquote: md4c (MIT) handles parsing; RTF visual style follows MD2RTF." & !"\n\n" & _
"Horizontal rule" & !"\n\n" & _
"---" & !"\n\n" & _
"## Images" & !"\n\n" & _
"Embedded image (PNG/JPG embedded directly, BMP auto-converted to PNG): ![Sample](sample.png)" & !"\n\n" & _
"Inline HTML: <b>displayed as-is</b>."

'--- Generate demo sample image (48x24 blue PNG; skip if already exists)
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
		Dim wsFile As WString * 260 = "sample.png"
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
		.Text = "Markdown Control Demo - Edit + Preview"
		.SetBounds 0, 0, 900, 620
	End With
	With btnMdSource
		.Name = "btnMdSource"
		.Text = "Source Only"
		.SetBounds 10, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnSource_
		.Parent = @This
	End With
	With btnMdPreview
		.Name = "btnMdPreview"
		.Text = "Preview Only"
		.SetBounds 95, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnPreview_
		.Parent = @This
	End With
	With btnMdSplit
		.Name = "btnMdSplit"
		.Text = "Split"
		.SetBounds 180, 12, 80, 26
		.Designer = @This
		.OnClick = @BtnSplit_
		.Parent = @This
	End With
	With lblStatus
		.Name = "lblStatus"
		.Text = "Split mode: edit on left, preview on right, refresh on input"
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
	lblStatus.Text = "Edited, character count " & Len(Sender.Text)
End Sub

Private Sub Form1.BtnSource_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnSource(Sender)
End Sub

Private Sub Form1.BtnSource(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Source
	lblStatus.Text = "Source only mode"
End Sub

Private Sub Form1.BtnPreview_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnPreview(Sender)
End Sub

Private Sub Form1.BtnPreview(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Preview
	lblStatus.Text = "Preview only mode"
End Sub

Private Sub Form1.BtnSplit_(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
	(*Cast(Form1 Ptr, Sender.Designer)).BtnSplit(Sender)
End Sub

Private Sub Form1.BtnSplit(ByRef Sender As Control)
	md.ViewMode = MarkdownView_Split
	lblStatus.Text = "Split mode: edit on left, preview on right"
End Sub

Dim Shared frmMain As Form1

MakeDemoImage()
frmMain.MainForm = True
frmMain.Show
App.Run