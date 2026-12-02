'###############################################################################
'#  MarkdownRTF.bi - Markdown -> RTF renderer for RichTextBox                  #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Parsing: MdParser.bas (FreeBASIC, md4c compatible interface, no C     #
'#           library to link)                                                  #
'#  Rendering style follows mff/MD2RTF.bi conventions: {\urtf1 UTF-8 RTF,      #
'#  color table, heading size ladder, HYPERLINK fields, code highlighting bg.  #
'#  Output feeds RichTextBox.TextRTF directly.                                 #
'###############################################################################

#include once "UString.bi"
#include once "MdParser.bi"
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
