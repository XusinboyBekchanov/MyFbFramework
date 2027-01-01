'###############################################################################
'#  Control.bi                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                     #
'#  Based on:                                                                  #
'#   TControl.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.1                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov(2018-2019)  Liu XiaLin                               #
'###############################################################################

#include once "Menus.bi"
#include once "List.bi"
#include once "Graphics.bi"
#include once "Canvas.bi"
#include once "IntegerList.bi"
#include once "NotifyIcon.bi"
#include once "DarkMode/DarkMode.bi"
#ifdef __USE_WINAPI__
	#include once "win/commctrl.bi"
	#include once "win/shellapi.bi"
	#include once "win/shlobj.bi"
	#include once "win/windowsx.bi"
	#include once "CDropTarget/CDropTarget.bi"
	#include once "CDropSource/CDropSource.bi"
	#include once "CDataObject/CDataObject.bi"
	Const WM_DPICHANGED = &h02E0
	Const WM_DPICHANGED_BEFOREPARENT = &h02E2
	Const WM_DPICHANGED_AFTERPARENT = &h02E3
	Const WM_GETDPISCALEDSIZE = &h02E4
	#if Not _WIN32_WINNT >= &h0601
		Const WM_TOUCH = &h0240
	#endif
	'fbc 1.10.x: winuser.bi declares the pointer messages and functions only when _WIN32_WINNT = &h0602, newer versions when it is >= &h0602
	#ifndef WM_POINTERDOWN
		#define __MFF_DECLARE_POINTER_API__
	#endif
	#ifdef __MFF_DECLARE_POINTER_API__
		Const WM_POINTERDEVICECHANGE = &h238
		Const WM_POINTERDEVICEINRANGE = &h239
		Const WM_POINTERDEVICEOUTOFRANGE = &h23a
		Const WM_NCPOINTERUPDATE = &h0241
		Const WM_NCPOINTERDOWN = &h0242
		Const WM_NCPOINTERUP = &h0243
		Const WM_POINTERUPDATE = &h0245
		Const WM_POINTERDOWN = &h0246
		Const WM_POINTERUP = &h0247
		Const WM_POINTERENTER = &h0249
		Const WM_POINTERLEAVE = &h024a
		Const WM_POINTERACTIVATE = &h024b
		Const WM_POINTERCAPTURECHANGED = &h024c
		Const WM_TOUCHHITTESTING = &h024d
		Const WM_POINTERWHEEL = &h024e
		Const WM_POINTERHWHEEL = &h024f
	#endif
	#if Not _WIN32_WINNT >= &h0601
		Const WM_GESTURE = &h0119
		Const WM_GESTURENOTIFY = &h011A
	#endif
	#ifdef __MFF_DECLARE_POINTER_API__
		Const POINTER_FLAG_NONE = &h00000000
		Const POINTER_FLAG_NEW = &h00000001
		Const POINTER_FLAG_INRANGE = &h00000002
		Const POINTER_FLAG_INCONTACT = &h00000004
		Const POINTER_FLAG_FIRSTBUTTON = &h00000010
		Const POINTER_FLAG_SECONDBUTTON = &h00000020
		Const POINTER_FLAG_THIRDBUTTON = &h00000040
		Const POINTER_FLAG_FOURTHBUTTON = &h00000080
		Const POINTER_FLAG_FIFTHBUTTON = &h00000100
		Const POINTER_FLAG_PRIMARY = &h00002000
		Const POINTER_FLAG_CONFIDENCE = &h00004000
		Const POINTER_FLAG_CANCELED = &h00008000
		Const POINTER_FLAG_DOWN = &h00010000
		Const POINTER_FLAG_UPDATE = &h00020000
		Const POINTER_FLAG_UP = &h00040000
		Const POINTER_FLAG_WHEEL = &h00080000
		Const POINTER_FLAG_HWHEEL = &h00100000
		Const POINTER_FLAG_CAPTURECHANGED = &h00200000
		Const POINTER_MOD_SHIFT = &h0004
		Const POINTER_MOD_CTRL = &h0008
		
		Type POINTER_FLAGS As UINT32
		Type TOUCH_FLAGS As UINT32
		Type TOUCH_MASK As UINT32
		Type PEN_FLAGS As UINT32
		Type PEN_MASK As UINT32
			
		Type POINTER_INPUT_TYPE As Long
		Enum
			PT_POINTER = &h00000001
			PT_TOUCH = &h00000002
			PT_PEN = &h00000003
			PT_MOUSE = &h00000004
		End Enum
		
		Type POINTER_BUTTON_CHANGE_TYPE As Long
		Enum
			POINTER_CHANGE_NONE
			POINTER_CHANGE_FIRSTBUTTON_DOWN
			POINTER_CHANGE_FIRSTBUTTON_UP
			POINTER_CHANGE_SECONDBUTTON_DOWN
			POINTER_CHANGE_SECONDBUTTON_UP
			POINTER_CHANGE_THIRDBUTTON_DOWN
			POINTER_CHANGE_THIRDBUTTON_UP
			POINTER_CHANGE_FOURTHBUTTON_DOWN
			POINTER_CHANGE_FOURTHBUTTON_UP
			POINTER_CHANGE_FIFTHBUTTON_DOWN
			POINTER_CHANGE_FIFTHBUTTON_UP
		End Enum
			
		Type POINTER_INFO
			pointerType As POINTER_INPUT_TYPE
			pointerId As UINT32
			frameId As UINT32
			pointerFlags As POINTER_FLAGS
			sourceDevice As HANDLE
			hwndTarget As HWND
			ptPixelLocation As Point
			ptHimetricLocation As Point
			ptPixelLocationRaw As Point
			ptHimetricLocationRaw As Point
			dwTime As DWORD
			historyCount As UINT32
			InputData As INT32
			dwKeyStates As DWORD
			PerformanceCount As UINT64
			ButtonChangeType As POINTER_BUTTON_CHANGE_TYPE
		End Type
	#endif
	#if Not _WIN32_WINNT >= &h0601
		Type HGESTUREINFO__
			unused As Long
		End Type
		
		Type HGESTUREINFO As HGESTUREINFO__ Ptr
		
		Type tagGESTUREINFO
			cbSize As UINT
			dwFlags As DWORD
			dwID As DWORD
			hwndTarget As HWND
			ptsLocation As POINTS
			dwInstanceID As DWORD
			dwSequenceID As DWORD
			ullArguments As ULONGLONG
			cbExtraArgs As UINT
		End Type
		
		Type GESTUREINFO As tagGESTUREINFO
		Type PGESTUREINFO As tagGESTUREINFO Ptr
		Type PCGESTUREINFO As Const GESTUREINFO Ptr
		
		Const GF_BEGIN = &h00000001
		Const GF_INERTIA = &h00000002
		Const GF_END = &h00000004
		Const GID_BEGIN = 1
		Const GID_END = 2
		Const GID_ZOOM = 3
		Const GID_PAN = 4
		Const GID_ROTATE = 5
		Const GID_TWOFINGERTAP = 6
		Const GID_PRESSANDTAP = 7
		Const GID_ROLLOVER = GID_PRESSANDTAP
	#endif
#endif

Using My.Sys.ComponentModel

'The four corner radii of a control, clockwise from the top-left corner.
'Every value is a LOGICAL-pixel RADIUS; -1 on a corner means "leave that
'corner alone", i.e. keep the single radius the control would normally
'use. With nothing set all four corners therefore stay IDENTICAL.
'GLOBAL scope on purpose: Control.bi is included before Application.bi, and
'every unit (Control, Application, TooltipEx, the examples) must see the
'same type and the same shared default values.
Type CornerRadiusSet
	TopLeft     As Long = -1
	TopRight    As Long = -1
	BottomRight As Long = -1
	BottomLeft  As Long = -1
End Type

'The framework-wide default corner radius (a LOGICAL-pixel RADIUS) that
'every owner-drawn chrome follows when the control's own value is the
'-1 sentinel; -1 itself means "every control keeps its built-in default".
Dim Shared As Long g_DefaultCornerRadius = -1
'Per-corner counterpart of g_DefaultCornerRadius. All four -1 = follow
'the single-radius default above, so by default every corner is equal.
Dim Shared As CornerRadiusSet g_DefaultCornerRadii

Namespace My.Sys.Forms
	#ifndef Control_Off
		#define QControl(__Ptr__) (*Cast(Control Ptr,__Ptr__))
		
		'Resolves the four radii a control must paint: explicit per-corner
		'values win, then the control's own single radius, then the global
		'per-corner defaults, then the global single radius / built-in default.
		Declare Function ResolveCornerRadii(ByVal nCtrl As CornerRadiusSet, ByVal nOwn As Long, ByVal nBuiltIn As Long) As CornerRadiusSet
		'One call for a control's rounded chrome: LOGICAL-pixel radii scaled by
		'nScale (DPI), with nExtra device pixels added to every corner (used by
		'focus rings). -1 corners have already been resolved by GetCornerRadii.
		Declare Sub DrawCornerRadiiPath Overload(ByRef TargetCanvas As My.Sys.Drawing.Canvas, ByVal nX As Double, ByVal nY As Double, ByVal nWidth As Double, ByVal nHeight As Double, ByRef Radii As CornerRadiusSet, ByVal nScale As Double = 1, ByVal nExtra As Double = 0)
		'Pointer variant for painters that hold their Canvas in a paint-info struct.
		Declare Sub DrawCornerRadiiPath(ByVal pCanvas As My.Sys.Drawing.Canvas Ptr, ByVal nX As Double, ByVal nY As Double, ByVal nWidth As Double, ByVal nHeight As Double, ByRef Radii As CornerRadiusSet, ByVal nScale As Double = 1, ByVal nExtra As Double = 0)
		'The raw modifier mask the base's OnMouse* hooks hand over is the
		'platform's own: Windows the WM_*BUTTONDOWN wParam (the MK_* flags:
		'MK_SHIFT = 4, MK_CONTROL = 8, MK_LBUTTON = 1 - so the GDK layout's
		'bits 4/1 read the SHIFT key and the held LEFT button there, never
		'the Ctrl/Shift pair), GTK the GDK state (GDK_SHIFT_MASK = 1,
		'GDK_CONTROL_MASK = 4), Web/Android/Apple the host's 1 = Shift,
		'2 = Ctrl/Command, 4 = Alt (mff.shift of mff_lib.js, mffApple.h).
		'Every control that applies Ctrl/Shift mouse gestures (the extended
		'selection of ListTreeEx, ...) decodes through this one shared helper.
		Declare Sub DecodeMods(ByVal ShiftValue As Integer, ByRef isCtrl As Boolean, ByRef isShiftKey As Boolean)
		'The OnKeyDown hook's mask: Windows (the Keys enum masks the base
		'builds with ShiftMask/CtrlMask/AltMask: 1/4/8) and GTK (the GDK
		'state: 1/4) agree on 1 = Shift, 4 = Ctrl; the Web/Android/Apple
		'hosts send their CM_KEY* state (1 = Shift, 2 = Ctrl, 4 = Alt).
		Declare Sub DecodeKeyMods(ByVal ShiftValue As Integer, ByRef isCtrl As Boolean, ByRef isShiftKey As Boolean)
		#ifdef __USE_WINAPI__
			'Windows-only: SetWindowRgn needs a real HRGN, and CreateRoundRectRgn
			'can only take ONE ellipse size. This builds a region whose four
			'corners may each have a different radius (device pixels).
			Declare Function CreateCornerRadiiRegion(ByVal nLeft As Long, ByVal nTop As Long, ByVal nRight As Long, ByVal nBottom As Long, ByRef Radii As CornerRadiusSet) As HRGN
		#endif
		
		Private Enum BorderStyles
			bsNone, bsClient
		End Enum
		
		Private Enum DockStyle
			alNone, alLeft, alRight, alTop, alBottom, alClient
		End Enum
		
		Private Enum AnchorStyle
			asNone
			asAnchor
			asAnchorProportional
		End Enum
		
		Private Enum AlignmentConstants
			taLeft, taCenter, taRight
		End Enum
		
		Private Enum CheckAlignmentConstants
			chLeft, chRight
		End Enum
		
		Const LVCFMT_FILL = &h200000
		
		Private Enum SortStyle
			ssNone
			ssSortAscending
			ssSortDescending
		End Enum
		
		Private Enum CompareType
			stText
			stNumeric
			stDateTime
		End Enum
		
		Private Type CompareParaType
			Parent        As Any Ptr
			SortIndex     As Integer
			SortOrder     As SortStyle
			SortOrderLast As SortStyle
			SortNatural   As Boolean
			MatchCase     As Boolean
		End Type
		
		Enum DataFormats
			dfText = 1
			dfBitmap = 2
			dfMetaFilePict = 3
			dfSylk = 4
			dfDif = 5
			dfTIFF = 6
			dfOEMText = 7
			dfDIB = 8
			dfPalette = 9
			dfPenData = 10
			dfRIFF = 11
			dfWave = 12
			dfUnicodeText = 13
			dfENHMetaFile = 14
			dfHDrop = 15
			dfLocale = 16
			dfDIBV5 = 17
			dfMax = 18
		End Enum
		
		Enum DragDropEffects
			deScroll = -2147483648
			deAll = -2147483648
			deNone = 0
			deCopy = 1
			deMove = 2
			deLink = 4
		End Enum
		
		Enum DragAction
			daContinue = 0
			daDrop = 1
			daCancel = 2
		End Enum
		
		Enum PointerType
			ptMouse,
			ptTouch,
			ptPen
			ptUnknown
		End Enum
		
		Enum PointerPhase
			ppBegin,
			ppMove,
			ppHover,
			ppEnd
		End Enum
		
		Type PointerEventArgs
			pointerType As PointerType
			phase       As PointerPhase
			id          As Integer      ' 0 = mouse, >0 = touch
			x           As Double
			y           As Double
			buttons     As UInteger
			modifiers   As UInteger
			primary     As Integer
			handled     As Boolean
		End Type
		
		Enum GestureType
			gtDirectionalPan
			gtPan
			gtPressAndTap
			gtRotate
			gtTwoFingerTap
			gtLongPress
			gtSwipe
			gtZoom
		End Enum
		
		Enum GesturePhase
			gpBegin,
			gpUpdate,
			gpEnd
		End Enum
		
		Enum Orientation
			orHorizontal, orVertical
		End Enum
		
		Type GestureEventArgs
			As GestureType gestureType
			As GesturePhase phase
			As Orientation orientation
			As Double x, y
			As Double dx, dy
			As Double scale
			As Double rotation
			As Boolean handled
		End Type

		Type DataObject
			#ifdef __USE_WINAPI__
				Dim As IDataObject Ptr pDataObject
			#else
				Dim As Any Ptr pDataObject
			#endif
			Declare Function GetDataPresent(DataType As DataFormats) As Boolean
			Declare Function GetData(DataType As DataFormats) As Any Ptr
			Declare Sub GetFileDropList(filePaths() As UString)
			Declare Sub SetData(DataType As DataFormats, pData As Any Ptr, Bytes As Integer = 0)
			Declare Sub SetFileDropList(filePaths() As UString)
		End Type
		
		Private Enum StretchMode
			smNone, smStretch, smStretchProportional
		End Enum
		
		#ifdef __USE_WINAPI__
			Private Enum ViewStyle
				vsIcon = LV_VIEW_ICON
				vsDetails = LV_VIEW_DETAILS
				vsSmallIcon = LV_VIEW_SMALLICON
				vsList = LV_VIEW_LIST
				vsTile = LV_VIEW_TILE
				vsMax = LV_VIEW_MAX
			End Enum
			
			Private Enum ColumnFormat
				cfLeft = LVCFMT_LEFT
				cfRight = LVCFMT_RIGHT
				cfCenter = LVCFMT_CENTER
				cfJustifyMask = LVCFMT_JUSTIFYMASK
				cfImage = LVCFMT_IMAGE
				cfBitmapOnRight = LVCFMT_BITMAP_ON_RIGHT
				cfColHasImages = LVCFMT_COL_HAS_IMAGES
				'cfFixedWidth = LVCFMT_FIXED_WIDTH
				'cfNoDpiScale = LVCFMT_NO_DPI_SCALE
				'cfFixedRatio = LVCFMT_FIXED_RATIO
				'cfLineBreak = LVCFMT_LINE_BREAK
				cfFill = LVCFMT_FILL
				'cfWrap = LVCFMT_WRAP
				'cfNoTitle = LVCFMT_NO_TITLE
				'cfSplitButton = LVCFMT_SPLITBUTTON
				'cfTilePlacementMask = LVCFMT_TILE_PLACEMENTMASK
			End Enum
		#else
			Private Enum ViewStyle
				vsIcon
				vsDetails
				vsSmallIcon
				vsList
				vsTile
				vsMax
			End Enum
			
			Private Enum ColumnFormat
				cfLeft
				cfRight
				cfCenter
				cfJustifyMask
				cfImage
				cfBitmapOnRight
				cfColHasImages
				'cfFixedWidth
				'cfNoDpiScale
				'cfFixedRatio
				'cfLineBreak
				cfFill
				'cfWrap
				'cfNoTitle
				'cfSplitButton
				'cfTilePlacementMask
			End Enum
		#endif
		
		Private Type SizeConstraints Extends My.Sys.Object
			Declare Function ToString ByRef As WString
			Left  As Integer
			Top    As Integer
			Width As Integer
			Height As Integer
		End Type
		
		Private Type ControlProperty
			Name As String * 50
			Type As String * 50
			Comment As WString Ptr
		End Type
		
		Private Type PControl As Control Ptr
		
		Private Type AnchorType Extends My.Sys.Object
			Declare Function ToString ByRef As WString
			Left         As AnchorStyle
			Top          As AnchorStyle
			Right        As AnchorStyle
			Bottom       As AnchorStyle
		End Type
		
		Private Type ControlCollection Extends My.Sys.Object
			
		End Type
		
		#ifdef __USE_GTK__
			Private Type MouseHoverMessageType
				Sender As PControl
				X As Double
				Y As Double
				State As Integer
				pBoolean As Boolean Ptr
				Widget As GtkWidget Ptr
			End Type
			Dim Shared MouseHoverMessage As MouseHoverMessageType
			Dim Shared hover_timer_id As UInteger
		#endif
		
		#ifdef __USE_GTK__
			' Widget watched by Control.SetWeakWidgetPointers and the field that holds it
			Type WeakWidgetRef
				Obj As GObject Ptr
				WidgetField As GtkWidget Ptr Ptr
			End Type
			' Sets the field (holding a GObject, e.g. an extra widget of a control) to 0 when GTK destroys
			' the object, e.g. together with its window before the destructors of global forms run.
			' The field must not be assigned another object while it is watched
			Declare Sub WatchWeakPointer(pField As Any Ptr Ptr)
			' Must be called in the destructor of the field's owner
			Declare Sub UnwatchWeakPointer(pField As Any Ptr Ptr)
		#endif

		'Defines the base class for controls, which are components with visual representation (Windows, Linux, Android, Web, macOS, iOS)
		Private Type Control Extends Component
		Private:
			Tracked As Boolean
			FAnchoredLeft     As Integer
			FAnchoredTop     As Integer
			FAnchoredRight     As Integer
			FAnchoredBottom As Integer
			FAnchoredParentWidth As Integer
			FAnchoredParentHeight As Integer
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				FPainting As Boolean
			#endif
			#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
				'The size which the element got the last time (Move): FWidth and FHeight are new already in Move
				FElementWidth As Integer = -1
				FElementHeight As Integer = -1
			#endif
		Protected:
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'The control gets the CM_MOUSE* messages (and CM_MOUSEWHEEL) also without OnMouse* events (Chart)
				FMouseEvents As Boolean
				'The control gets the CM_KEYDOWN, CM_KEYUP, CM_CHAR, CM_SETFOCUS and CM_KILLFOCUS messages also without
				'OnKey* / focus events and takes the keyboard input (EditControl); on Android it shows the soft keyboard
				FKeyEvents As Boolean
			#endif
			FAutoSize As Boolean
			FMainForm      As Boolean
			FMouseInClient As Boolean
			FOwner             As Control Ptr
			FDisposed As Boolean
			FHorizontalSpacing As Integer
			FVerticalSpacing As Integer
			FLastNotifyIcon As NotifyIcon Ptr
			#ifdef __USE_GTK__
				FParentWidget As GtkWidget Ptr
				FClient As GtkWidget Ptr
				AllocatedHeight As Integer
				AllocatedWidth As Integer
				#ifndef __USE_GTK2__
					GestureDrag As GtkGesture Ptr
					GestureLongPress As GtkGesture Ptr
					GestureMultiPress As GtkGesture Ptr
					GesturePanHorizontal As GtkGesture Ptr
					GesturePanVertical As GtkGesture Ptr
					GestureRotate As GtkGesture Ptr
					GestureSwipe As GtkGesture Ptr
					GestureZoom As GtkGesture Ptr
					Declare Static Sub Gesture(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, phase As GesturePhase, user_data As Any Ptr)
					Declare Static Sub GestureBegin Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
					Declare Static Sub GestureUpdate Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
					Declare Static Sub GestureEnd Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
				#endif
				Declare Static Sub Control_SizeAllocate Cdecl(widget As GtkWidget Ptr, allocation As GdkRectangle Ptr, user_data As Any Ptr)
				Declare Static Function Control_Draw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As Any Ptr) As gboolean
				Declare Static Function Control_ExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As Any Ptr) As gboolean
				Declare Static Sub DragDataReceived Cdecl(self As GtkWidget Ptr, CONTEXT As GdkDragContext Ptr, x As gint, y As gint, Data As GtkSelectionData Ptr, info As guint, Time As guint, user_data As Any Ptr)
				Declare Static Function ConfigureEventProc Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				#ifdef __USE_GTK4__
					FLastPressTime As guint32
					FLastPressButton As guint
					FLastPressX As Double
					FLastPressY As Double
					Declare Sub UpdateDropTarget(Value As Boolean)
					Declare Sub DoMap()
					Declare Function IsEventForThis(e As GdkEvent Ptr) As Boolean
					Declare Function IsDoubleClick(e As GdkEvent Ptr) As Boolean
					Declare Static Sub SendPseudoEvent(widget As GtkWidget Ptr, Ctrl As Control Ptr, EventType As Integer)
					Declare Static Function DropTarget_Drop Cdecl(target As GtkDropTarget Ptr, value As Const GValue Ptr, x As gdouble, y As gdouble, user_data As Any Ptr) As gboolean
					Declare Static Function LegacyEventProc Cdecl(controller As GtkEventController Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
					Declare Static Sub Control_Map Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Declare Static Sub Control_Unmap Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Declare Static Sub Control_Destroy Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Declare Static Sub Control_FocusEnter Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
					Declare Static Sub Control_FocusLeave Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
					Declare Static Sub Control_PointerEnter Cdecl(controller As GtkEventController Ptr, x As gdouble, y As gdouble, user_data As Any Ptr)
					Declare Static Sub Control_PointerLeave Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
				#endif
			#elseif defined(__USE_WASM__)
				FType As String
				FElementStyle As String
				FClass As String
				Declare Virtual Function GetContent() As UString
			#elseif defined(__USE_WINAPI__)
				FParentHandle As HWND
				FClient As HWND
				As Integer FClientX, FClientY, FClientW, FClientH
				FToolInfo          As TOOLINFO
				FDropTarget        As CDropTarget
				FDropSource        As CDropSource
				'Cached four-corner window region: rebuilt only when the radii
				'or the window size actually change (SetWindowRgn repaints).
				FRegionApplied As Boolean
				FRegionW       As Long
				FRegionH       As Long
				FRegionRadii   As CornerRadiusSet
			#endif
			'Per-corner overrides, inherited by EVERY control. -1 on a corner
			'leaves it on the control's single radius (all four equal by default).
			FCornerRadii       As CornerRadiusSet
			
			FDarkMode          As Boolean
			FBorderStyle       As Integer
			FExStyle           As Integer
			FAllowDrop         As Boolean
			FAllowDropFiles    As Boolean
			FControlIndex      As Integer
			FControlParent     As Integer
			FStartPosition     As Integer
			FStyle             As Integer
			FText              As WString Ptr
			FHint              As WString Ptr
			FProgID             As WString Ptr
			'Registered window class used to realize the handle. Empty = FClassName.
			'Only controls whose ClassName is a Win32 PREDEFINED class name
			'(Button, Edit, Static...) need it: RegisterClassEx refuses that name and
			'CreateWindowEx then silently builds the system control instead
			FWindowClassName    As WString Ptr
			FShowCaption       As Boolean
			FShowHint          As Boolean
			FAlign             As DockStyle
			FClientWidth       As Integer
			FClientHeight      As Integer
			FCurrent           As My.Sys.Drawing.Point
			FDefaultBackColor  As Integer
			FBackColor         As Integer
			FBackColorRed      As Double
			FBackColorGreen    As Double
			FBackColorBlue     As Double
			FDefaultForeColor  As Integer
			FForeColor         As Integer
			FForeColorRed      As Double
			FForeColorGreen    As Double
			FForeColorBlue     As Double
			FHoverTime         As Integer
			FStoredFont        As My.Sys.Drawing.Font
			FMenu              As MainMenu Ptr
			FContextMenu       As PopupMenu Ptr
			FGrouped           As Boolean
			FTabStop           As Boolean
			FTabIndex          As Integer
			FTabIndexList      As IntegerList
			FIsChild           As Boolean
			FEnabled           As Boolean
			FVisible           As Boolean
			DownButton         As Integer = -1
			FDefaultButton     As Control Ptr
			FCancelButton      As Control Ptr
			FActiveControl     As Control Ptr
			FPopupMenuItems    As List
			FControls          As List
			FControlCount      As Integer
			PrevProc           As Any Ptr
			Child              As Any Ptr
			ChildProc          As Any Ptr 'Function(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
			Brush              As My.Sys.Drawing.Brush
			CreateParam        As Any Ptr
			Declare Function EnumPopupMenuItems(ByRef Item As MenuItem) As Boolean
			Declare Function EnumControls(Item As Control Ptr) As Boolean
			Declare Sub GetPopupMenuItems
			Declare Sub GetControls
			Declare Sub ChangeExStyle(iStyle As Integer, Value As Boolean)
			Declare Sub ChangeStyle(iStyle As Integer, Value As Boolean)
			Declare Sub ChangeControlIndex(Ctrl As Control Ptr, Index As Integer)
			Declare Sub ChangeTabIndex(Value As Integer)
			Declare Sub ChangeTabStop(Value As Boolean)
			Declare Sub AddProperty(Name As String, Type As String, ByRef Comment As WString)
			Declare Function ExStyleExists(iStyle As Integer) As Boolean
			Declare Function StyleExists(iStyle As Integer) As Boolean
			Declare Property Style As Integer
			Declare Property Style(Value As Integer)
			Declare Property ExStyle As Integer
			Declare Property ExStyle(Value As Integer)
			Declare Virtual Sub Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
			Declare Virtual Function IsReportBand() As Boolean
			OnActiveControlChanged As Sub(ByRef Sender As Control)
			OnHandleIsAllocated As Sub(ByRef Sender As Control)
			OnHandleIsDestroyed As Sub(ByRef Sender As Control)
			#ifdef __USE_GTK__
				Declare Function RegisterClass(ByRef wClassName As WString, Obj As Any Ptr, WndProcAddr As Any Ptr = 0) As Boolean
				' Resets the widget fields to 0 when GTK destroys their widgets
				FWeakWidgetRefs(7) As WeakWidgetRef
				Declare Sub SetWeakWidgetPointers(bAdd As Boolean)
				Declare Static Sub WeakWidget_Notify Cdecl(data_ As gpointer, where_the_object_was As GObject Ptr)
				Declare Static Function EventProc Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				Declare Static Function EventAfterProc Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				Declare Static Function hover_cb Cdecl(ByVal user_data As gpointer) As gboolean
				Declare Static Function Control_Scroll Cdecl(self As GtkScrolledWindow Ptr, scroll As GtkScrollType Ptr, Horizontal As Boolean, user_data As Any Ptr) As gboolean
			#elseif defined(__USE_WINAPI__)
				Declare Static Function RegisterClass(ByRef wClassName As WString, ByRef wClassAncestor As WString = "", WndProcAddr As Any Ptr = 0) As Integer
				Declare Static Function WindowProc(FWindow As HWND, MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT
				Declare Static Function DefWndProc(FWindow As HWND, MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT
				Declare Static Function CallWndProc(FWindow As HWND, MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT
				Declare Static Function SuperWndProc(FWindow As HWND, MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT
				Declare Function Perform(MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT
				Declare Virtual Sub SetDark(Value As Boolean)
				Declare Sub AllocateHint
			#endif
			#ifdef __USE_GTK__
				Declare Property ParentWidget As GtkWidget Ptr
				Declare Property ParentWidget(Value As GtkWidget Ptr)
			#elseif defined(__USE_WINAPI__)
				Declare Property ParentHandle As HWND
				Declare Property ParentHandle(Value As HWND)
				ToolTipHandle       As HWND
			#endif
			Declare Sub GetMax(ByRef MaxWidth As Integer, ByRef MaxHeight As Integer, bAutoSize As Boolean = False)
			#if defined(__USE_GTK__) AndAlso Not defined(__USE_GTK2__)
				Declare Sub UpdateBoxChildMargins()
			#endif
			Declare Virtual Sub ProcessMessageAfter(ByRef message As Message)
		Public:
			#ifdef __USE_GTK__
				'Returns the own minimum size of the control (without the size given by SetBounds) (Linux only).
				Declare Sub GetMinimumSize(ByRef MinWidth As Integer, ByRef MinHeight As Integer)
			#endif
			Declare Virtual Sub ProcessMessage(ByRef message As Message)
			'Canvas is all about drawing in a container (Windows, Linux, Android, Web, macOS, iOS).
			Canvas        As My.Sys.Drawing.Canvas
			'Activates the next control (Windows only).
			Declare Function SelectNextControl(Prev As Boolean = False) As Control Ptr
			#ifndef ReadProperty_Off
				'Reads value from the name of property (Windows, Linux, Android, Web, macOS, iOS).
				Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
			#endif
			#ifndef WriteProperty_Off
				'Writes value to the name of property (Windows, Linux, Android, Web, macOS, iOS).
				Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			#endif
			'Returs/sets a value indicating type is subclass or not (Windows only).
			SubClass            As Boolean
			'Returns a Font object (Windows, Linux, Android, Web, macOS, iOS).
			Font               As My.Sys.Drawing.Font
			'Returns/sets the type of mouse pointer displayed when over part of an object (Windows, Linux, Web, macOS).
			Cursor             As My.Sys.Drawing.Cursor
			'Specifies the default Help file context ID for an object (Windows only).
			HelpContext        As Integer
			'Specifies the size constraints for the control (Windows, Linux, Android, Web, macOS, iOS).
			Constraints        As SizeConstraints
			'Gets or sets a value indicating whether this control should redraw its surface using a secondary buffer to reduce or prevent flicker (Windows only)
			DoubleBuffered     As Boolean
			'Gets the collection of controls contained within the control (Windows, Linux, Android, Web, macOS, iOS).
			Controls           As Control Ptr Ptr
			'Returns/sets the edges of the container to which a control is bound and determines how a control is resized with its parent (Windows, Linux, Android, Web, macOS, iOS).
			Anchor             As AnchorType
			'Gets or sets a value indicating whether the control can accept data that the user drags onto it (Windows, Linux).
			Declare Property AllowDrop As Boolean
			Declare Property AllowDrop(Value As Boolean)
			'Gets or sets a value indicating whether the control can accept files that the user drags onto it (Windows, Linux).
			Declare Property AllowDropFiles As Boolean
			Declare Property AllowDropFiles(Value As Boolean)
			'Gets or sets the programmatic identifier assigned to the control (Windows, Android).
			Declare Property ID As Integer
			Declare Property ID(Value As Integer)
			'Returns/sets the border style for an object (Windows, Linux).
			Declare Property BorderStyle As BorderStyles
			Declare Property BorderStyle(Value As BorderStyles)
			'Returns/sets the PopupMenu associated with this control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property ContextMenu As PopupMenu Ptr
			Declare Property ContextMenu(Value As PopupMenu Ptr)
			'Returns/sets the object's index within the parent object's children collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property ControlIndex As Integer
			Declare Property ControlIndex(Value As Integer)
			'Returns/sets the text contained in the control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Property Text ByRef As WString
			Declare Virtual Property Text(ByRef Value As WString)
			'Returns/sets the text displayed when the mouse is paused over the control (Windows, Linux, macOS).
			Declare Property Hint ByRef As WString
			Declare Property Hint(ByRef Value As WString)
			'Returns/sets the value indicating show Caption. (Windows only).
			Declare Property ShowCaption As Boolean
			Declare Property ShowCaption(Value As Boolean)
			'Returns/sets the value indicating show hint (Windows, Linux, macOS).
			Declare Property ShowHint As Boolean
			Declare Property ShowHint(Value As Boolean)
			'Returns/sets the coordinates of the upper-left corner of the text layout relative to the upper-left corner of its container (Windows only).
			Declare Property Current As My.Sys.Drawing.Point
			Declare Property Current(Value As My.Sys.Drawing.Point)
			'Returns/sets the coordinates of the upper-left corner of the control relative to the upper-left corner of its container (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property Location As My.Sys.Drawing.Point
			Declare Property Location(Value As My.Sys.Drawing.Point)
			'Returns/sets the height and width of the control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property Size As My.Sys.Drawing.Size
			Declare Property Size(Value As My.Sys.Drawing.Size)
			'Returns/sets the background color used to display text and graphics in an object (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property BackColor As Integer
			Declare Property BackColor(Value As Integer)
			'Returns/sets the foreground color used to display text and graphics in an object (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property ForeColor As Integer
			Declare Property ForeColor(Value As Integer)
			'Determines the time interval, after which the element, over which the mouse cursor hovers, is highlighted (Windows, Linux).
			Declare Property HoverTime As Integer
			Declare Property HoverTime(Value As Integer)
			'Returns/sets the parent container of the control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Property Parent As Control Ptr
			Declare Property Parent(Value As Control Ptr)
			'The colour the parent shows behind us: the parent's BackColor when
			'it set one, otherwise the theme's form background. The corner band
			'of every rounded owner-drawn chrome fills with this so the rounding
			'reads against the container (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function EffectiveParentBack() As ULong
			'Resolve this control's corner radius (a LOGICAL-pixel RADIUS): an
			'explicit own value (>= 0) wins, then the framework default
			'(g_DefaultCornerRadius), then the control's built-in default.
			'nOwn = -1 means "follow the framework default" (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function ResolveCornerRadius(ByVal nOwn As Long, ByVal nBuiltIn As Long) As Long
			'The FOUR corner radii of this control, clockwise from top-left. Each
			'value is a LOGICAL-pixel RADIUS; -1 on a corner keeps the single
			'radius that control uses by default, so with nothing set all four
			'corners are identical (Windows, Linux, Android, Web).
			Declare Property CornerRadii As CornerRadiusSet
			Declare Property CornerRadii(Value As CornerRadiusSet)
			
			#ifdef __USE_WINAPI__
				'Clip the real HWND to the same four corners. Old controls (Panel,
				'GroupBox, ...) only paint a square GDI FillRect, so the window
				'region is what makes their corners round. A no-op while all four
				'radii are 0 (the default), so their original look is unchanged.
				Declare Sub ApplyCornerRadiiRegion(ByVal bForce As Boolean = False)
			#endif
			
			'Sets all four corners at once (each independently), or one radius for
			'all four; -1 clears the override and restores the default look.
			Declare Sub SetCornerRadii(ByVal nTopLeft As Long, ByVal nTopRight As Long, ByVal nBottomRight As Long, ByVal nBottomLeft As Long)
			Declare Sub SetCornerRadius(ByVal nRadius As Long)
			'The radii this control must actually paint: per-corner overrides
			'applied on top of its single radius (nOwn) / built-in default.
			Declare Function GetCornerRadii(ByVal nOwn As Long = -1, ByVal nBuiltIn As Long = 0) As CornerRadiusSet
			'Returns/sets which control borders are docked to its parent control and determines how a control is resized with its parent (Windows, Linux, Android, Web, macOS, iOS).

			Declare Property Align As DockStyle
			Declare Property Align(Value As DockStyle)
			'Returns/sets the width of the client area of the control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function ClientWidth As Integer
			'Returns/sets the height of the client area of the control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function ClientHeight As Integer
			'Returns/sets the value indicating the first control of a group of controls (Windows only).
			Declare Property Grouped As Boolean
			Declare Property Grouped(Value As Boolean)
			'Determines whether a window is a child window or descendant window of a specified parent window (Windows, Linux).
			Declare Property IsChild As Boolean
			Declare Property IsChild(Value As Boolean)
			'Returns/sets a value that determines whether an object can respond to user-generated events (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Property Enabled As Boolean
			Declare Virtual Property Enabled(Value As Boolean)
			'Returns/sets a value that determines whether an object is visible or hidden (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Property Visible As Boolean
			Declare Virtual Property Visible(Value As Boolean)
			'Gets the number of controls in the Control collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function ControlCount() As Integer
			'Determines the length, in characters, of the text associated with a window (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function GetTextLength() As Integer
			'Retrieves the form that the control is on (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function GetForm() As Control Ptr
			#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'The control which got the focus is the active control of its form (Android, macOS, iOS).
				Declare Sub SetActiveInForm()
			#endif
			'Begins a drag operation (Windows only)
			Declare Function DoDragDrop(ByRef DataObject As DataObject, AllowedEffects As DragDropEffects) As DragDropEffects
			'Returns the parent control that is not parented by another Forms control. Typically, this is the outermost Form that the control is contained in (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function TopLevelControl() As Control Ptr
			'Returns a value indicating whether the control has input focus (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function Focused As Boolean
			'Retrieves the index of a specified Control object in the collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function IndexOf(Ctrl As Control Ptr) As Integer
			Declare Function IndexOf(CtrlName As String) As Integer
			'Retrieves the Control object from Control name in the collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Function ControlByName(CtrlName As String) As Control Ptr
			#ifdef __USE_JNI__
				'Gives the back color to the view (Android)
				Declare Sub ApplyBackColor
			#endif
			'Creates the window (Windows, Android, Web, macOS, iOS)
			Declare Virtual Sub CreateWnd
			'Recreates the window (Windows only)
			Declare Sub RecreateWnd
			'Destroys the specified window handle (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub FreeWnd
			'Converts the client-area coordinates of a specified point to screen coordinates (Windows only).
			Declare Sub ClientToScreen(ByRef P As My.Sys.Drawing.Point)
			'Converts the screen coordinates of a specified point on the screen to client coordinates (Windows only).
			Declare Sub ScreenToClient(ByRef P As My.Sys.Drawing.Point)
			'Invalidates the rect surface of the control and causes the control to be redrawn (Windows only).
			Declare Sub Invalidate(ByVal iRect As Any Ptr = 0, ByVal bErase As Boolean = True)
			'Forces the control to invalidate its client area and immediately redraw itself and any child controls (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub Repaint
			'The control AND every descendant repaints: the one call a host needs
			'after a global theme flip (App.DarkMode) so no child is left in the
			'old look (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub RefreshAll
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'Paints the canvas of the control now (Web, Android, macOS, iOS): sends CM_PAINT and raises OnPaint
				Declare Sub PaintCanvas()
			#endif
			'Causes the control to redraw the invalidated regions within its client area (Windows, Linux).
			Declare Sub Update
			'Disables drawing in the specified window (Windows only).
			Declare Sub UpdateLock
			'Enables drawing in the specified window (Windows only).
			Declare Sub UpdateUnLock
			'Moves the focus to the specified form or the specified control on the active form (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub SetFocus
			'Brings the control to the front of the z-order (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub BringToFront
			'Sends the control to the back of the z-order (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub SendToBack
			'Instructs the parent of a control to reposition the control, enforcing its Align property (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub RequestAlign(iClientWidth As Integer = -1, iClientHeight As Integer = -1, bInDraw As Boolean = False, bWithoutControl As Control Ptr = 0)
			'The layout pass itself, without the paint batching of RequestAlign
			Declare Sub RequestAlignCore(iClientWidth As Integer = -1, iClientHeight As Integer = -1, bInDraw As Boolean = False, bWithoutControl As Control Ptr = 0)
			#ifdef __USE_WINAPI__
				'Adopts the DPI of the monitor the window sits on and rescales it from its
				'design bounds (a window shown again can be on another monitor than its scale)
				Declare Sub SyncWindowDpi
			#endif
			'Displays the control to the user (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Sub Show
			'Conceals the control from the user (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Sub Hide
			'Sets the left, top, right, bottom margins for a container control (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub SetMargins(mLeft As Integer, mTop As Integer, mRight As Integer, mBottom As Integer)
			'Adds the specified control to the control collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Virtual Sub Add(Ctrl As Control Ptr, Index As Integer = -1)
			'Adds the specified controls range to the control collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub AddRange cdecl(CountArgs As Integer, ...)
			'Removes the specified control from the control collection (Windows, Linux, Android, Web, macOS, iOS).
			Declare Sub Remove(Ctrl As Control Ptr)
			Declare Operator Cast As Any Ptr
			Declare Operator Let(ByRef Value As Control Ptr)
			Declare Constructor
			Declare Destructor
			'Occurs when the control is clicked (Windows, Linux, Android, Web, macOS, iOS).
			OnClick      As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the control is created (Windows, Linux, Android, Web, macOS, iOS).
			OnCreate     As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the control is double-clicked (Windows, Linux, Web, macOS, iOS).
			OnDblClick   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the control's handle is in the process of being destroyed (Windows, Linux, Web).
			OnDestroy    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when a drag-and-drop operation is completed (Windows only).
			OnDragDrop   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef DataObject As DataObject, AllowedEffect As DragDropEffects, Effect As DragDropEffects, KeyState As ULong, X As Integer, Y As Integer)
			'Occurs when an object is dragged into the control's bounds (Windows only).
			OnDragEnter  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef DataObject As DataObject, AllowedEffect As DragDropEffects, Effect As DragDropEffects, KeyState As ULong, X As Integer, Y As Integer)
			'Occurs when an object is dragged out of the control's bounds (Windows only).
			OnDragLeave  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when an object is dragged while the mouse pointer is within the control's bounds (Windows only).
			OnDragOver   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef DataObject As DataObject, AllowedEffect As DragDropEffects, Effect As DragDropEffects, KeyState As ULong, X As Integer, Y As Integer)
			'Occurs when the user drops a file on the window of an application that has registered itself as a recipient of dropped files (Windows, Linux).
			OnDropFile   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef Filename As WString)
			'Occurs when a gesture is detected on the control (e.g., pan, zoom, rotate, two-finger tap).
			OnGesture    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef e As GestureEventArgs)
			'Occurs during a drag operation (Windows only).
			OnGiveFeedback As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef Effect As DragDropEffects, UseDefaultCursors As Boolean)
			'Occurs when the control receives focus (Windows, Linux, Android, Web, macOS, iOS).
			OnGotFocus   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the Visible property value changes to false (Windows, Linux).
			OnHide       As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when a character. space or backspace key is pressed while the control has focus (Windows, Linux, Android, Web, macOS, iOS).
			OnKeyPress   As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, Key As Integer)
			'Occurs when a key is pressed while the control has focus (Windows, Linux, Android, Web, macOS, iOS).
			OnKeyDown    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, Key As Integer, Shift As Integer)
			'Occurs when a key is released while the control has focus (Windows, Linux, Android, Web, macOS, iOS).
			OnKeyUp      As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, Key As Integer, Shift As Integer)
			'Occurs when the control loses focus (Windows, Linux, Android, Web, macOS, iOS).
			OnLostFocus  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the window receives a message (Windows, Linux, Android, Web, macOS, iOS).
			OnMessage    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef Msg As Message)
			'Occurs when the mouse pointer is moved over the control (Windows, Linux, Android, Web, macOS, iOS).
			OnMouseMove  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, MouseButton As Integer, x As Integer, y As Integer, Shift As Integer)
			'Occurs when the mouse pointer is over the control and a mouse button is pressed (Windows, Linux, Android, Web, macOS, iOS).
			OnMouseDown  As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, MouseButton As Integer, x As Integer, y As Integer, Shift As Integer)
			'Occurs when the mouse pointer is over the control and a mouse button is released (Windows, Linux, Android, Web, macOS, iOS).
			OnMouseUp    As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, MouseButton As Integer, x As Integer, y As Integer, Shift As Integer)
			'Occurs when the mouse wheel moves while the control has focus (Windows, Linux, Android, Web, macOS, iOS).
			OnMouseWheel As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, Direction As Integer, x As Integer, y As Integer, Shift As Integer)
			'Occurs when the mouse pointer rests on the control (Windows only).
			OnMouseHover As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, MouseButton As Integer, x As Integer, y As Integer, Shift As Integer)
			'Occurs when the mouse pointer enters the control (Windows, Linux, Web).
			OnMouseEnter As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the mouse pointer leaves the control (Windows, Linux, Android, Web, macOS, iOS).
			OnMouseLeave As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the control is moved (Windows, Linux).
			OnMove       As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the control is redrawn (Windows, Linux, Android, Web, macOS, iOS).
			OnPaint      As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef Canvas As My.Sys.Drawing.Canvas)
			' Occurs when a pointer (mouse, touch, or pen) is pressed down on the control.
			OnPointerDown As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef e As PointerEventArgs)
			' Occurs when a pointer moves while pressed or in contact with the control.
			OnPointerUpdate As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef e As PointerEventArgs)
			' Occurs when a pointer is released or contact ends on the control.
			OnPointerUp As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, ByRef e As PointerEventArgs)
			'Occurs during a drag-and-drop operation and enables the drag source to determine whether the drag-and-drop operation should be canceled (Windows only).
			OnQueryContinueDrag As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, Action As DragAction, EscapePressed As Boolean, KeyState As ULong)
			'Occurs when the control is resized (Windows, Linux, Android, Web, macOS, iOS).
			OnResize     As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control, NewWidth As Integer, NewHeight As Integer)
			'Occurs when the scroll box has been moved by either a mouse or keyboard action (Windows, Linux).
			OnScroll     As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
			'Occurs when the Visible property value changes to true (Windows, Linux).
			OnShow       As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As Control)
		End Type
		
		Dim Shared CreationControl As Control Ptr
		#ifdef __USE_WINAPI__
			'Lays out the containers noted by RequestAlign during a rescale (WM_DPICHANGED)
			Declare Sub DpiAlignFlush
		#endif
	#endif
	#ifdef __USE_JNI__
		Dim Shared AppMainForm As Control Ptr
	#endif
End Namespace

#ifdef __USE_WINAPI__
	#include once "CDropTarget/CDropTarget.bas"
	#include once "CDropSource/CDropSource.bas"
	#ifdef __MFF_DECLARE_POINTER_API__
		Dim Shared GetPointerInfo As Function(ByVal pointerId As UINT32, ByVal pointerInfo As POINTER_INFO Ptr) As WINBOOL
	#endif
	#if Not _WIN32_WINNT >= &h0601
		Dim Shared GetGestureInfo As Function(ByVal HGESTUREINFO As HGESTUREINFO, ByVal PGESTUREINFO As PGESTUREINFO) As WINBOOL
		Dim Shared CloseGestureInfoHandle As Function(ByVal HGESTUREINFO As HGESTUREINFO) As WINBOOL
	#endif
#endif

#ifdef __EXPORT_PROCS__
	Declare Sub RemoveControl Alias "RemoveControl"(Parent As My.Sys.Forms.Control Ptr, Ctrl As My.Sys.Forms.Control Ptr)
	
	Declare Function ControlByIndex Alias "ControlByIndex"(Parent As My.Sys.Forms.Control Ptr, Index As Integer) As My.Sys.Forms.Control Ptr
	
	Declare Function ControlByName Alias "ControlByName"(Parent As My.Sys.Forms.Control Ptr, CtrlName As String) As My.Sys.Forms.Control Ptr
	
	Declare Function IsControl Alias "IsControl"(Cpnt As My.Sys.ComponentModel.Component Ptr) As Boolean
	
	Declare Sub ControlSetFocus Alias "ControlSetFocus"(Ctrl As My.Sys.Forms.Control Ptr)
	
	Declare Sub ControlFreeWnd Alias "ControlFreeWnd"(Ctrl As My.Sys.Forms.Control Ptr)
#endif

#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
	'All the messages of the Web/Android side go to the controls through DispatchControlMessage. A program can watch
	'them before the control (VisualFBEditor: the designer): ControlMessageHook returns True if it handled the message
	Dim Shared ControlMessageHook As Function(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByRef msg As Message) As Boolean
	'A control loses its handle (FreeWnd): the program forgets what it keeps for the handle
	Dim Shared ControlFreeHook As Sub(ByVal Ctrl As My.Sys.Forms.Control Ptr)
	Declare Sub DispatchControlMessage(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByRef msg As Message)
#endif

#ifndef __USE_MAKE__
	#include once "Control.bas"
#endif
