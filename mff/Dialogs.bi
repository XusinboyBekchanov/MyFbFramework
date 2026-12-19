'###############################################################################
'#  Dialogs.bi                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov                                 #
'#  Based on:                                                                  #
'#   Dialogs.bi                                                                #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov (2018-2019)                                          #
'###############################################################################

#include once "Application.bi"
#ifdef __USE_WINAPI__
	#include once "Win/ShlObj.bi"
#else
	#include once "Graphics.bi"
#endif

Const OFN_ENABLEINCLUDENOTIFY = &H400000

#ifndef __USE_WINAPI__
	Private Enum OpenOption
		ofReadOnly
		ofOverwritePrompt
		ofHideReadOnly
		ofNoChangeDir
		ofShowHelp
		ofNoValidate
		ofAllowMultiSelect
		ofExtensionDifferent
		ofPathMustExist
		ofFileMustExist
		ofCreatePrompt
		ofShareAware
		ofNoReadOnlyReturn
		ofNoTestFileCreate
		ofNoNetworkButton
		ofNoLongNames
		ofOldStyleDialog
		ofNoDereferenceLinks
		ofEnableIncludeNotify
		ofEnableSizing
	End Enum
#else
	Private Enum OpenOption
		ofReadOnly            = OFN_READONLY
		ofOverwritePrompt     = OFN_OVERWRITEPROMPT
		ofHideReadOnly        = OFN_HIDEREADONLY
		ofNoChangeDir         = OFN_NOCHANGEDIR
		ofShowHelp            = OFN_SHOWHELP
		ofNoValidate          = OFN_NOVALIDATE
		ofAllowMultiSelect    = OFN_ALLOWMULTISELECT
		ofExtensionDifferent  = OFN_EXTENSIONDIFFERENT
		ofPathMustExist       = OFN_PATHMUSTEXIST
		ofFileMustExist       = OFN_FILEMUSTEXIST
		ofCreatePrompt        = OFN_CREATEPROMPT
		ofShareAware          = OFN_SHAREAWARE
		ofNoReadOnlyReturn    = OFN_NOREADONLYRETURN
		ofNoTestFileCreate    = OFN_NOTESTFILECREATE
		ofNoNetworkButton     = OFN_NONETWORKBUTTON
		ofNoLongNames         = OFN_NOLONGNAMES
		ofOldStyleDialog      = OFN_EXPLORER
		ofNoDereferenceLinks  = OFN_NODEREFERENCELINKS
		ofEnableIncludeNotify = OFN_ENABLEINCLUDENOTIFY
		ofEnableSizing        = OFN_ENABLESIZING
	End Enum
#endif

Private Type OpenFileOptions
	Count   As Integer
	Options As Integer Ptr
	Declare Sub Include(Value As Integer)
	Declare Sub Exclude(Value As Integer)
	Declare Operator Cast As Integer
	Declare Destructor
End Type

Private Type Dialog Extends Component
Public:
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	Declare Abstract Function Execute As Boolean
End Type

'Displays a standard dialog box that prompts the user to open a file.
Private Type OpenFileDialog Extends Dialog
Private:
	#ifdef __USE_WINAPI__
		Declare Static Function Hook(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As UInteger
	#endif
	Control     As My.Sys.Forms.Control
	FInitialDir   As WString Ptr
	FCaption      As WString Ptr
	FMultiSelect  As Boolean
	FDefaultExt   As WString Ptr
	FFileName     As WString Ptr
	FFileTitle    As WString Ptr
	FFilter       As WString Ptr
Public:
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	FileNames 	As WStringList
	#ifdef __USE_WINAPI__
		
	#endif
	FilterIndex  As Integer
	Declare Property MultiSelect As Boolean
	Declare Property MultiSelect(Value As Boolean)
	Declare Property InitialDir ByRef As WString
	Declare Property InitialDir(ByRef Value As WString)
	Declare Property Caption ByRef As WString
	Declare Property Caption(ByRef Value As WString)
	Declare Property DefaultExt ByRef As WString
	Declare Property DefaultExt(ByRef Value As WString)
	Declare Property FileName ByRef As WString
	Declare Property FileName(ByRef Value As WString)
	Declare Property FileTitle ByRef As WString
	Declare Property FileTitle(ByRef Value As WString)
	Declare Property Filter ByRef As WString
	Declare Property Filter(ByRef Value As WString)
	Options      As OpenFileOptions
	Center       As Boolean
	Declare Function Execute As Boolean
	Declare Constructor
	Declare Destructor
	OnFolderChange    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As OpenFileDialog)
	OnSelectionChange As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As OpenFileDialog)
	OnTypeChange      As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As OpenFileDialog, Index As Integer)
End Type

'Prompts the user to select a location for saving a file.
Private Type SaveFileDialog Extends Dialog
Private:
	#ifdef __USE_WINAPI__
		Declare Static Function Hook(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As UInteger
	#endif
	Control      As My.Sys.Forms.Control
	FInitialDir   As WString Ptr
	FCaption      As WString Ptr
	FDefaultExt   As WString Ptr
	FFileName     As WString Ptr
	FFilter       As WString Ptr
Public:
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	Options      As OpenFileOptions
	Center       As Boolean
	FilterIndex  As Integer
	Declare Property InitialDir ByRef As WString
	Declare Property InitialDir(ByRef Value As WString)
	Declare Property Caption ByRef As WString
	Declare Property Caption(ByRef Value As WString)
	Declare Property DefaultExt ByRef As WString
	Declare Property DefaultExt(ByRef Value As WString)
	Declare Property FileName ByRef As WString
	Declare Property FileName(ByRef Value As WString)
	Declare Property Filter ByRef As WString
	Declare Property Filter(ByRef Value As WString)
	Declare Property Color As Integer
	Declare Property Color(Value As Integer)
	Declare Function Execute As Boolean
	Declare Constructor
	Declare Destructor
	OnFolderChange    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Forms.Control)
	OnSelectionChange As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Forms.Control)
	OnTypeChange      As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Forms.Control, Index As Integer)
End Type

'Prompts the user to choose a font from among those installed on the local computer.
Private Type FontDialog Extends Dialog
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	Font        As My.Sys.Drawing.Font
	MaxFontSize As Integer
	MinFontSize As Integer
	Declare Function Execute As Boolean
	Declare Constructor
	Declare Destructor
End Type

'Prompts the user to select a folder.
Private Type FolderBrowserDialog Extends Dialog
Private:
	#ifdef __USE_WINAPI__
		Declare Static Function Hook(hWnd As HWND, uMsg As UINT, lParam As LPARAM, lpData As LPARAM) As Long
	#endif
	Control     As My.Sys.Forms.Control
	FCaption    As WString Ptr
	FTitle      As WString Ptr
	FInitialDir As WString Ptr
	FDirectory  As WString Ptr
Public:
	Center      As Boolean
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	Declare Property Caption ByRef As WString
	Declare Property Caption(ByRef Value As WString)
	Declare Property Title ByRef As WString
	Declare Property Title(ByRef Value As WString)
	Declare Property InitialDir ByRef As WString
	Declare Property InitialDir(ByRef Value As WString)
	Declare Property Directory ByRef As WString
	Declare Property Directory(ByRef Value As WString)
	Declare Function Execute As Boolean
	Declare Constructor
	Declare Destructor
End Type

'Represents a common dialog box that displays available colors along with controls that enable the user to define custom colors.
Private Type ColorDialog Extends Dialog
Private:
	#ifdef __USE_WINAPI__
		CC              As CHOOSECOLOR
	#endif
	_Caption        As WString Ptr
	#ifdef __USE_WINAPI__
		Declare Static Function Hook(FWindow As HWND,Msg As UINT,wParam As WPARAM,lParam As LPARAM) As UInteger
	#endif
Public:
	#ifndef ReadProperty_Off
		Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
	#endif
	#ifndef WriteProperty_Off
		Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
	#endif
	Parent          As My.Sys.Forms.Control Ptr
	Center          As Integer
	Color           As Integer
	Style           As Integer
	#ifdef __USE_WINAPI__
		Colors(16)      As COLORREF => {&H0,&H808080,&H000080,&H008080,_
		&H008000,&H808000,&H800000,&H800080,_
		&HFFFFFF,&HC0C0C0,&H0000FF,&H00FFFF,_
		&H00FF00,&HFFFF00,&HFF0000,&HFF00FF _
		}
	#endif
	BackColor       As Integer
	Declare Property Caption ByRef As WString
	Declare Property Caption(ByRef Value As WString)
	Declare Operator Cast As Any Ptr
	Declare Function Execute As Boolean
	Declare Constructor
	Declare Destructor
End Type

#ifdef __USE_GTK__
	Declare Sub AddFileFilterPatterns(ByVal pFilter As GtkFileFilter Ptr, ByRef Patterns As WString)
#endif

#ifndef __USE_MAKE__
	#include once "Dialogs.bas"
#endif
