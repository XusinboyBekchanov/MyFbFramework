'###############################################################################
'#  MarkdownRTF.bi - Markdown -> RTF renderer for RichTextBox                  #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Parsing: md4c (C source mff/md4c/md4c.c -> libmd4c.a; hand-written       #
'#           mff/md4c.bi declarations, no C header translation), MIT          #
'#           Copyright (c) 2016-2026 Martin Mitas                              #
'#  Rendering style follows mff/MD2RTF.bi conventions: {\urtf1 UTF-8 RTF,      #
'#  color table, heading size ladder, HYPERLINK fields, code highlighting bg.  #
'#  Output feeds RichTextBox.TextRTF directly.                                 #
'###############################################################################

#include once "UString.bi"
'--- md4c：取消 C 头直译 / C 混编，改用 mff/md4c.bi 的完整手写声明 +
'    预编译静态库 libmd4c.a（#inclib 在 md4c.bi 内；构建脚本 Build-MD4C.bat / build-md4c.sh）
#include once "md4c.bi"
#ifdef __USE_WINAPI__
	#include once "windows.bi"
	#ifdef __FB_64BIT__
		#inclib "gdiplus"
		#include once "win/gdiplus-c.bi"
	#else
		#include once "win/gdiplus.bi"
		Using Gdiplus
	#endif
#endif

Namespace My.Sys.Drawing
	'--- 渲染选项
	Const MDRTF_DEFAULT_FONT     As String = "Segoe UI"
	Const MDRTF_DEFAULT_SIZE     As Long = 10          ' 磅
	Const MDRTF_CODE_FONT        As String = "Consolas"
	Const MDRTF_TABLE_WIDTH      As Long = 9360        ' 表格总宽（twips）
	Const MDRTF_MAX_IMAGE_BYTES  As Long = 2 * 1024 * 1024   ' 单图字节数上限（超过则占位）
	Const MDRTF_IMAGE_MAX_GOAL   As Long = 4500        ' 图片显示边长上限（twips）

	'把 Markdown（WString）渲染为 RTF（{\urtf1 ...}，可直接赋 RichTextBox.TextRTF）
	'成功返回 True，wsRTF 收到完整 RTF；失败原因写入 sError。
	'sImageBase：图片相对路径的基准目录（空 = 相对当前目录）。
	'图片支持 PNG/JPG 直嵌、BMP 经 GDI+ 转 PNG；缺失/超限/未知格式输出占位文本。
	Declare Function MarkdownToRTF(ByRef wsMarkdown As WString, ByRef wsRTF As WString Ptr, ByRef sError As String, _
		ByVal sFontName As String = MDRTF_DEFAULT_FONT, ByVal nFontSizePt As Long = MDRTF_DEFAULT_SIZE, _
		ByVal sImageBase As String = "") As Boolean
End Namespace

#ifndef __USE_MAKE__
	#include once "MarkdownRTF.bas"
#endif
