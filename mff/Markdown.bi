'###############################################################################
'#  Markdown.bi - Markdown display & edit control (split source/preview)       #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Hosts two child RichTextBoxes: raw Markdown source editor and a live       #
'#  preview rendered through MarkdownToRTF (MdParser, MD2RTF-style RTF).        #
'#  ViewMode: Split (default) / Source / Preview.                              #
'#  The parser (MdParser.bas) follows the interface of md4c:                 #
'#       https://github.com/mity/md4c                                          #
'###############################################################################

#include once "Control.bi"
#include once "TimerComponent.bi"
#include once "RichTextBox.bi"
#include once "Splitter.bi"
#include once "MarkdownRTF.bi"

Namespace My.Sys.Forms
	#define QMarkdown(__Ptr__) (*Cast(Markdown Ptr,__Ptr__))

	'--- 视图模式（Const 而非 Enum：本机构建 Enum 为 8 字节）
	Const MarkdownView_Split   As Long = 0
	Const MarkdownView_Source  As Long = 1
	Const MarkdownView_Preview As Long = 2

	'`Markdown` is a Control within the MyFbFramework, part of the freeBasic framework.
	'`Markdown` - Markdown editor and live preview (Windows, Linux, Android, Web, macOS, iOS).
	'The preview is RTF: formatted on Windows, Linux, Web and macOS/iOS, the text only on Android.
	Private Type Markdown Extends Control
	Private:
		FSyntax       As WString Ptr      ' Markdown 源码（单一数据源）
		FViewMode     As Long
		FLivePreview  As Boolean
		FImageBase    As WString Ptr      ' 图片相对路径基准目录
		FPreviewFont  As WString Ptr      ' 预览正文字体
		FPreviewSize  As Long             ' 预览正文字号（磅）
		FDirty        As Boolean
		FSplitRatio   As Single           ' the part of the width of the source editor in the Split view
		tmrDebounce   As TimerComponent   ' 防抖定时器
		#ifdef __USE_WINAPI__
			Declare Static Sub WndProc(ByRef Message As Message)
			Declare Static Sub HandleIsAllocated(ByRef Sender As Control)
		#endif
		Declare Static Sub RtxSourceChange_(ByRef Designer As My.Sys.Object, ByRef Sender As TextBox)
		Declare Sub RtxSourceChange(ByRef Sender As TextBox)
		Declare Static Sub tmrDebounce_Timer_(ByRef Designer As My.Sys.Object, ByRef Sender As TimerComponent)
		Declare Sub tmrDebounce_Timer(ByRef Sender As TimerComponent)
		Declare Static Sub spSplit_Moved_(ByRef Designer As My.Sys.Object, ByRef Sender As Splitter)
		Declare Sub LayoutChildren
		Declare Sub ApplyViewMode
		Declare Virtual Sub ProcessMessage(ByRef Message As Message)
	Protected:
		'The new size lays out the editor, the splitter and the preview again (all platforms)
		Declare Virtual Sub Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
	Public:
		'源码变更事件（用户编辑触发）
		OnChange As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Markdown)
		'两个子 RichTextBox（公开便于直接访问：查找替换、字体等）
		rtxSource     As RichTextBox      ' 源码编辑区
		rtxPreview    As RichTextBox      ' 渲染预览区（只读）
		spSplit       As Splitter         ' the splitter between them in the Split view
		'立即用当前源码刷新预览
		Declare Sub Render()
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		'Markdown 源码（读写）
		Declare Property Text ByRef As WString
		Declare Property Text(ByRef Value As WString)
		'视图模式：MarkdownView_Split / Source / Preview
		Declare Property ViewMode As Long
		Declare Property ViewMode(Value As Long)
		'编辑时自动刷新预览（默认 True）
		Declare Property LivePreview As Boolean
		Declare Property LivePreview(Value As Boolean)
		'图片相对路径基准目录（空 = 相对当前目录）
		Declare Property ImageBasePath ByRef As WString
		Declare Property ImageBasePath(ByRef Value As WString)
		'预览正文字体（默认 MDRTF_DEFAULT_FONT）
		Declare Property PreviewFontName ByRef As WString
		Declare Property PreviewFontName(ByRef Value As WString)
		'预览正文字号（磅，默认 MDRTF_DEFAULT_SIZE）
		Declare Property PreviewFontSize As Long
		Declare Property PreviewFontSize(Value As Long)
		Declare Operator Cast As Control Ptr
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "Markdown.bas"
#endif
