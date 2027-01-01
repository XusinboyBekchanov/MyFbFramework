'###############################################################################
'#  ToolPalette.bi                                                             #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov                                 #
'#  Based on:                                                                  #
'#   TToolBar.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.0                                                             #
'#  Adapted to ToolPalette and added cross-platform                            #
'#  by Xusinboy Bekchanov (2018-2019)                                          #
'###############################################################################

#include once "ToolBar.bi"

Namespace My.Sys.Forms
	#define QToolGroup(__Ptr__) (*Cast(ToolGroup Ptr,__Ptr__))
	#define QToolPalette(__Ptr__) (*Cast(ToolPalette Ptr,__Ptr__))
	
	Private Enum ToolPaletteStyle
		tpsIcons
		tpsText
		tpsBoth
		tpsBothHorizontal
	End Enum
	
	Private Type ToolGroupButtons Extends Object
	Private:
		FButtons As List
		#ifdef __USE_GTK__
			Declare Static Sub ToolButtonClicked Cdecl(gtoolbutton As GtkToolButton Ptr, user_data As Any Ptr)
		#endif
	Public:
		Parent   As My.Sys.Object Ptr
		Declare Property Count As Integer
		Declare Property Count(Value As Integer)
		Declare Property Item(Index As Integer) As ToolButton Ptr
		Declare Property Item(ByRef Key As WString) As ToolButton Ptr
		Declare Property Item(Index As Integer, Value As ToolButton Ptr)
		Declare Function Add(FStyle As ToolButtonStyle = tbsAutosize, FImageIndex As Integer = -1, Index As Integer = -1, FClick As NotifyEvent = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As ToolButtonState = tstEnabled) As ToolButton Ptr
		Declare Function Add(FStyle As ToolButtonStyle = tbsAutosize, ByRef ImageKey As WString, Index As Integer = -1, FClick As NotifyEvent = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As ToolButtonState = tstEnabled) As ToolButton Ptr
		Declare Sub Remove(Index As Integer)
		Declare Function IndexOf(ByRef FButton As ToolButton Ptr) As Integer
		Declare Function IndexOf(ByRef Key As WString) As Integer
		Declare Sub Clear
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
	End Type
	
	Private Type ToolGroup Extends My.Sys.Object
	Private:
		FCaption      As WString Ptr
		FExpanded     As Boolean
		FCommandID    As Integer
	Protected:
		FName           As WString Ptr
	Public:
		#ifdef __USE_GTK__
			Widget As GtkWidget Ptr
		#endif
		Tag           As Any Ptr
		Ctrl       As Control Ptr
		Buttons		As ToolGroupButtons
		Declare Function Index As Integer
		Declare Property Caption ByRef As WString
		Declare Property Caption(ByRef Value As WString)
		Declare Property CommandID As Integer
		Declare Property CommandID(Value As Integer)
		Declare Property Name ByRef As WString
		Declare Property Name(ByRef Value As WString)
		Declare Property Expanded As Boolean
		Declare Property Expanded(Value As Boolean)
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
	End Type
	
	Private Type ToolGroups
	Private:
		FGroups As List
	Public:
		Parent   As Control Ptr
		Declare Property Count As Integer
		Declare Property Count(Value As Integer)
		Declare Property Item(Index As Integer) As ToolGroup Ptr
		Declare Property Item(ByRef Key As WString) As ToolGroup Ptr
		Declare Property Item(Index As Integer, Value As ToolGroup Ptr)
		Declare Function Add(ByRef Caption As WString, ByRef Key As WString = "") As ToolGroup Ptr
		Declare Sub Remove(Index As Integer)
		Declare Function IndexOf(ByRef FToolGroup As ToolGroup Ptr) As Integer
		Declare Function IndexOf(ByRef Key As WString) As Integer
		Declare Sub Clear
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
	End Type
	
	'`ToolPalette` is a Control within the MyFbFramework, part of the freeBasic framework.
	'`ToolPalette` - A tool palette with categories (Windows, Linux, Android, Web, macOS, iOS).
	Private Type ToolPalette Extends Control
	Private:
		FBitmapWidth    As Integer
		FBitmapHeight   As Integer
		FButtonWidth    As Integer
		FButtonHeight   As Integer
		FColor          As Integer
		FAutosize       As Boolean
		FFlat           As Boolean
		FList           As Boolean
		FDivider        As Boolean
		FVisible        As Boolean
		FEnabled        As Boolean
		FTransparent    As Boolean
		FStyle          As Integer
		FWrapable       As Integer
		ATransparent(2) As Integer
		AFlat(2)        As Integer
		ADivider(2)     As Integer
		AAutosize(2)    As Integer
		AList(2)        As Integer
		AState(6)       As Integer
		AWrap(2)        As Integer
		FButtons        As List
		FButtonsCount   As Integer
		FImagesList      As ImageList Ptr
		FHotImagesList   As ImageList Ptr
		FDisabledImagesList As ImageList Ptr
		Declare Static Sub WndProc(ByRef Message As Message)
		Declare Static Sub HandleIsAllocated(ByRef Sender As Control)
		Declare Static Sub HandleIsDestroyed(ByRef Sender As Control)
		Declare Virtual Sub ProcessMessage(ByRef Message As Message)
		Declare Sub GetDropDownMenuItems
		#ifdef __USE_WINAPI__
			Declare Virtual Sub SetDark(Value As Boolean)
		#endif
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'Web, Android: a row of buttons: the groups (they open and close) and the buttons of the open groups
			FItemGroups(Any) As ToolGroup Ptr
			FItemButtons(Any) As ToolButton Ptr
			Declare Sub UpdateItems()
		#endif
	Public:
		'Collection of tool category groups
		Groups          As ToolGroups
		#ifndef ReadProperty_Off
			'Loads properties from stream
			Declare Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			'Saves properties to stream
			Declare Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Declare Property ImagesList As ImageList Ptr
		'Default ImageList for tool button images
		Declare Property ImagesList(Value As ImageList Ptr)
		Declare Property HotImagesList As ImageList Ptr
		'ImageList for hover state tool images
		Declare Property HotImagesList(Value As ImageList Ptr)
		Declare Property DisabledImagesList As ImageList Ptr
		'ImageList for disabled state tool images
		Declare Property DisabledImagesList(Value As ImageList Ptr)
		Declare Property AutoSize As Boolean
		'Automatically adjusts size to fit contained groups
		Declare Property AutoSize(Value As Boolean)
		Declare Property Flat As Boolean
		'Enables flat borderless appearance
		Declare Property Flat(Value As Boolean)
		Declare Property List As Boolean
		'Displays text labels alongside images
		Declare Property List(Value As Boolean)
		Declare Property Wrapable As Boolean
		'Enables multi-line tool group layouts
		Declare Property Wrapable(Value As Boolean)
		Declare Property Transparency As Boolean
		'Opacity level (0=transparent, 255=opaque)
		Declare Property Transparency(Value As Boolean)
		Declare Property Divider As Boolean
		'Shows/hides category separator lines
		Declare Property Divider(Value As Boolean)
		Declare Property Style As Integer
		'Visual style (Office/Classic/Modern)
		Declare Property Style(Value As Integer)
		Declare Property BitmapWidth As Integer
		'Width of tool button images in pixels
		Declare Property BitmapWidth(Value As Integer)
		Declare Property BitmapHeight As Integer
		'Height of tool button images in pixels
		Declare Property BitmapHeight(Value As Integer)
		Declare Property ButtonWidth As Integer
		'Width of individual tool buttons
		Declare Property ButtonWidth(Value As Integer)
		Declare Property ButtonHeight As Integer
		'Height of individual tool buttons
		Declare Property ButtonHeight(Value As Integer)
		Declare Operator Cast As Control Ptr
		Declare Constructor
		Declare Destructor
		'Triggered when tool becomes active (selected)
		OnButtonActivate As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ToolPalette, ByRef Button As ToolButton)
		'Fired when tool button is pressed
		OnButtonClick As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As ToolPalette, ByRef Button As ToolButton)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "ToolPalette.bas"
#endif
