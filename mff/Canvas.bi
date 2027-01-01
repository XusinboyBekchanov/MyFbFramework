'################################################################################
'#  Canvas.bi                                                                   #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                      #
'#  Based on:                                                                   #
'#   TCanvas.bi                                                                 #
'#   FreeBasic Windows GUI ToolKit                                              #
'#   Copyright (c) 2007-2008 Nastase Eodor                                      #
'#   Version 1.0.0                                                              #
'################################################################################

#include once "Graphics.bi"
#include once "Component.bi"
#if defined(__USE_CAIRO__) AndAlso Not defined(__USE_GTK__)
	#include once "cairo/cairo-win32.bi"
	#define G_PI 3.1415926
#endif
#ifdef __USE_WINAPI__
	#include once "D2D1/D2D1_MFF.bi"
	#include once "crt/limits.bi"
	#include once "PointerList.bi"
	#ifndef G_PI
	#define G_PI 3.1415926
	#endif
	'Dim Shared pD2D1Factory As ID2D1Factory Ptr
	'Dim Shared pDWriteFactory As IDWriteFactory Ptr
#endif
#ifndef G_PI
	#define G_PI 3.1415926
#endif

'The old misspelled names, kept for existing programs
#define cmWithness cmWhiteness
#define PolyBeizer PolyBezier
#define PolyBeizerTo PolyBezierTo

Namespace My.Sys.Drawing
	#define QCanvas(__Ptr__) (*Cast(Canvas Ptr, __Ptr__))
	
	Private Type Rect
		Left As Long
		Top As Long
		Right As Long
		Bottom As Long
	End Type
	
	Private Type Point
		X As Long
		Y As Long
	End Type
	
	Private Type PointF
		X As Single
		Y As Single
	End Type
	
	Private Type Size
		Width As Long
		Height As Long
	End Type
	
	#ifdef __USE_WINAPI__
		Private Type GpLineGradientParameter
			PointFrom  As GpPointF
			PointTo    As GpPointF
			ColorStart As Long
			ColorEnd   As Long
			WrapModes  As WrapMode
		End Type
		
		Private Enum FillStyle
			fsSurface = FLOODFILLSURFACE
			fsBorder  = FLOODFILLBORDER
		End Enum
		
		Private Enum CopyMode
			cmBlackness   = BLACKNESS
			cmDestInvert  = DSTINVERT
			cmMergeCopy   = MERGECOPY
			cmMergePaint  = MERGEPAINT
			cmNotSrcCopy  = NOTSRCCOPY
			cmNotSrcErase = NOTSRCERASE
			cmPatCopy     = PATCOPY
			cmPatInvert   = PATINVERT
			cmPatPaint    = PATPAINT
			cmSecAnd      = SRCAND
			cmSrcCopy     = SRCCOPY
			cmSrcErase    = SRCERASE
			cmSrcInvert   = SRCINVERT
			cmSrcPaint    = SRCPAINT
			cmWhiteness   = WHITENESS
		End Enum
		
		Private Enum BrushFillMode
			bmOpaque        = OPAQUE
			bmTransparent   = TRANSPARENT
		End Enum
	#else
		Private Enum FillStyle
			fsSurface
			fsBorder
		End Enum
		
		Private Enum CopyMode
			cmBlackness
			cmDestInvert
			cmMergeCopy
			cmMergePaint
			cmNotSrcCopy
			cmNotSrcErase
			cmPatCopy
			cmPatInvert
			cmPatPaint
			cmSecAnd
			cmSrcCopy
			cmSrcErase
			cmSrcInvert
			cmSrcPaint
			cmWhiteness
		End Enum
		
		Private Enum BrushFillMode
			bmOpaque
			bmTransparent
		End Enum
	#endif
	
	'Canvas is a class that allows you to create and draw graphics (Windows, Linux, Android, Web, macOS, iOS).
	Private Type Canvas Extends My.Sys.Object
		Private:
		ParentControl As My.Sys.ComponentModel.Component Ptr
		Declare Static Sub Font_Create(ByRef Designer As My.Sys.Object, ByRef Sender As Font)
		Declare Static Sub Pen_Create(ByRef Designer As My.Sys.Object, ByRef Sender As Pen)
		Declare Static Sub Brush_Create(ByRef Designer As My.Sys.Object, ByRef Sender As Brush)
		iTemp           As Integer
		FBackColor      As Integer
		FFillColor      As Integer
		FFillMode       As BrushFillMode
		FHatchStyle     As HatchStyles
		FFillStyles     As BrushStyles
		FDrawColor      As Integer
		FDrawStyle      As PenStyle
		FDrawWidth      As Integer
		FScaleWidth     As Long
		FScaleHeight    As Long
		FBmpWidth       As Long
		FBmpHeight      As Long
		FDoubleBuffer   As Boolean
		FUsingGdip      As Boolean
		imgScaleX       As Double
		imgScaleY       As Double
		imgOffsetX      As Double
		imgOffsetY      As Double
		FMoveToX        As Double
		FMoveToY        As Double
		FUseDirect2D    As Boolean
		dwCharX         As Single
		dwCharY         As Single
	Protected:
		#ifdef __USE_GTK__
			Dim As PangoContext Ptr pcontext
		#elseif defined(__USE_CAIRO__)
			Dim As cairo_surface_t Ptr cairoSurface
			Dim As HDC DeviceContextHandle
		#elseif defined(__USE_WINAPI__)
			#ifdef __FB_64BIT__
				Dim FGdipStartupInput As GdiplusStartupInput  'GDI+ startup info
			#else
				Dim FGdipStartupInput As Gdiplus.GdiplusStartupInput  'GDI+ startup info
			#endif
			Dim PrevWidth As Integer = 0
			Dim PrevHeight As Integer = 0
			pID2D1BitmapList As PointerList
			tm              As TEXTMETRIC
			Declare Sub ReleaseDirect2D
		#endif
	Public:
		HandleSetted As Boolean
		FillGradient As Boolean
		FillOpacity As Long
		BackColorOpacity As Long
		#ifdef __USE_CAIRO__
			Handle  As cairo_t Ptr
			#ifdef __USE_GTK__
				Dim As PangoLayout Ptr layout
			#endif
		#elseif defined(__USE_WINAPI__)
			Declare Function CreateD2DBitmapFromHBITMAP Overload(ByVal pRT As ID2D1DCRenderTarget Ptr, ByVal hBmp As HBITMAP, ByRef pOut As ID2D1Bitmap Ptr) As HRESULT
			Declare Function CreateD2DBitmapFromHBITMAP Overload(ByVal pRT As ID2D1DeviceContext Ptr, ByVal hBmp As HBITMAP, ByRef pOut As ID2D1Bitmap Ptr) As HRESULT
			'Dim pRenderTarget As ID2D1DeviceContext Ptr = 0
			Dim pTargetBitmap As ID2D1Bitmap Ptr = 0
			'Dim pRenderTarget As ID2D1HwndRenderTarget Ptr
			Dim pRenderTarget As ID2D1DCRenderTarget Ptr
			Dim pStrokeStyle As ID2D1StrokeStyle Ptr
			Dim pTextLayout As IDWriteTextLayout Ptr
			'Dim pSwapChain As IDXGISwapChain1 Ptr = 0
			'Dim pSurface As IDXGISurface Ptr = 0
			'Dim pTexture As ID3D11Texture2D Ptr = 0
			Dim pTextFormat As IDWriteTextFormat Ptr = 0
			Dim pBrushBorder As ID2D1SolidColorBrush Ptr = 0
			Dim pBrushFill As ID2D1SolidColorBrush Ptr = 0
			Dim pBrushOpacity As ID2D1Brush Ptr
			Dim hGdipPath As GpPath Ptr = 0            'Current accumulated path for the Path* methods
			Handle  As HDC
			GdipToken As ULONG_PTR
			GdipGraphics As GpGraphics Ptr
			GdipBrush As GpBrush Ptr
			GdipPen As GpPen Ptr
			GdipFont As GpFont Ptr
			GdipHatchStyles As GpHatchStyle = HatchStyleCross
			GpLineGradientPara As GpLineGradientParameter
		#elseif defined(__USE_JNI__)
			Handle  As jobject
		#else
			Handle  As Any Ptr
		#endif
		Pen         As My.Sys.Drawing.Pen
		Brush       As My.Sys.Drawing.Brush
		Font        As My.Sys.Drawing.Font
		Clip        As Boolean
		CopyMode    As CopyMode
		UsingGdip As Boolean
		Declare Function GetDevice As Any Ptr
		Declare Sub ReleaseDevice(Handle As Any Ptr = 0)
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Declare Property Width As Integer
		Declare Property Height As Integer
		Declare Property Ctrl As My.Sys.ComponentModel.Component Ptr
		Declare Property Ctrl (Value As My.Sys.ComponentModel.Component Ptr)
		Declare Property BackColor As Integer
		Declare Property BackColor(Value As Integer)
		Declare Property Pixel(xy As Point) As Integer
		Declare Property Pixel(xy As Point, Value As Integer)
		Declare Sub Scale(x As Double, y As Double, x1 As Double, y1 As Double)
		Declare Property ScaleWidth As Integer
		Declare Property ScaleHeight As Integer
		Declare Property DrawWidth As Integer
		Declare Property DrawWidth(Value As Integer)
		Declare Property DrawColor As Integer
		Declare Property DrawColor(Value As Integer)
		Declare Property DrawStyle As PenStyle
		Declare Property DrawStyle(Value As PenStyle)
		Declare Property FillColor As Integer
		Declare Property FillColor(Value As Integer)
		Declare Property FillMode As BrushFillMode
		Declare Property FillMode(Value As BrushFillMode)
		Declare Property HatchStyle As HatchStyles
		Declare Property HatchStyle(Value As HatchStyles)
		Declare Property FillStyles As BrushStyles
		Declare Property FillStyles(Value As BrushStyles)
		Declare Property UseDirect2D As Boolean
		Declare Property UseDirect2D(Value As Boolean)
		Declare Sub Cls(x As Double = 0, y As Double = 0, x1 As Double = 0, y1 As Double = 0)
		Declare Sub MoveTo(x As Double,y As Double)
		Declare Sub LineTo(x As Double,y As Double)
		Declare Sub Line(x As Double, y As Double, x1 As Double, y1 As Double, FillColorBK As Integer = -1, BF As String = "" )
		Declare Sub Rectangle Overload(x As Double, y As Double, x1 As Double, y1 As Double)
		Declare Sub Rectangle(R As Rect)
		Declare Sub Ellipse Overload(x As Double, y As Double, x1 As Double, y1 As Double)
		Declare Sub Ellipse(R As Rect)
		Declare Sub Circle(x As Double, y As Double, Radial As Double, FillColorBK As Integer = -1)
		Declare Sub RoundRect Overload(x As Double, y As Double, x1 As Double, y1 As Double, nWidth As Integer, nHeight As Integer)
		Declare Sub RoundRect(R As Rect, nWidth As Integer, nHeight As Integer)
		Declare Sub Polygon(Points() As Point, Count As Long)
		Declare Sub Pie(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Declare Sub Arc(x As Double, y As Double, x1 As Double, y1 As Double, xStart As Double, yStart As Double, xEnd As Double = 0, yEnd As Double = 0)
		Declare Sub ArcTo(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Declare Sub AngleArc(x As Double, y As Double, Radius As Double, StartAngle As Double, SweepAngle As Double)
		Declare Sub Chord(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Declare Sub Polyline(Points() As Point, Count As Long)
		Declare Sub PolylineTo(Points() As Point, Count As Long)
		Declare Sub PolyBezier(Points() As Point, Count As Long)
		Declare Sub PolyBezierTo(Points() As Point, Count As Long)
		'Path-based drawing for complex shapes. All Path* methods work in device (physical)
		'pixels without applying the Canvas scale transform, so a control that already
		'scales its geometry (like Chart) can feed its coordinates in directly.
		'Windows is backed by GDI+, GTK by cairo, WASM/JNI by mcairo.
		Declare Sub PathStart()
		Declare Sub PathMoveTo(x As Double, y As Double)
		Declare Sub PathLineTo(x As Double, y As Double)
		Declare Sub PathArc(x As Double, y As Double, W As Double, H As Double, StartAngle As Double, SweepAngle As Double)
		Declare Sub PathPie(x As Double, y As Double, W As Double, H As Double, StartAngle As Double, SweepAngle As Double)
		Declare Sub PathRoundRect Overload(x As Double, y As Double, W As Double, H As Double, Radius As Double)
		'One radius per corner, clockwise from top-left. The single-radius
		'overload above simply passes the same value four times, so by default
		'every corner is identical.
		Declare Sub PathRoundRect(x As Double, y As Double, W As Double, H As Double, RadiusTopLeft As Double, RadiusTopRight As Double, RadiusBottomRight As Double, RadiusBottomLeft As Double)
		Declare Sub PathCurveTo(x1 As Double, y1 As Double, x2 As Double, y2 As Double, x3 As Double, y3 As Double)
		Declare Sub PathAddPolyline(ByVal Points As Any Ptr, ByVal Count As Long)
		Declare Sub PathAddCurve(ByVal Points As Any Ptr, ByVal Count As Long)
		Declare Sub PathClose()
		Declare Sub PathDiscard()
		Declare Sub FillPath(PathColor As ULong, Opacity As Long = 100)
		Declare Sub FillPathGradient(PathColor As ULong, GradientColor As ULong, Opacity As Long = 100, GradientOpacity As Long = 10, RLeft As Double = 0, RTop As Double = 0, RWidth As Double = 0, RHeight As Double = 0, Angle As Single = 90)
		'RoundCap: rounded stroke ends (GDI+ LineCapRound / cairo LINE_CAP_ROUND);
		'the WASM/Android shim keeps flat ends
		Declare Sub StrokePath(PathColor As ULong, PenWidth As Single = 1, Opacity As Long = 100, ByVal RoundCap As Boolean = False)
		'Strokes a flat polyline in one call (Windows: GdipDrawLinesI) - much
		'faster than building a path for line charts with many points
		Declare Sub StrokePolyline(ByVal Points As Any Ptr, ByVal Count As Long, PathColor As ULong, PenWidth As Single = 1, Opacity As Long = 100)
		Declare Function PathCopy() As Any Ptr
		Declare Sub SetPixel(x As Double, y As Double, PixelColor As Integer)
		Declare Function GetPixel(x As Double, y As Double) As Integer
		Declare Function Get(x As Double, y As Double, nWidth As Integer, nHeight As Integer, ByRef ImageSource As My.Sys.Drawing.BitmapType) As Any Ptr
		Declare Function Get(x As Double, y As Double, nWidth As Integer, nHeight As Integer, ByVal ImageSource As Any Ptr) As Any Ptr
		#ifdef __USE_CAIRO__
			Declare Sub SetHandle(CanvasHandle As cairo_t Ptr)
		#endif
		#ifdef __USE_WINAPI__
			Declare Sub SetHandle(CanvasHandle As HDC)
		#elseif defined(__USE_JNI__)
			Declare Sub SetHandle(CanvasHandle As jobject)
		#elseif Not defined(__USE_CAIRO__)
			Declare Sub SetHandle(CanvasHandle As Any Ptr)
		#endif
		Declare Sub UnSetHandle()
		Declare Sub TextOut(x As Double, y As Double, ByRef s As WString, FG As Integer = -1, BK As Integer = -1)
		Declare Sub DrawTransparent(x As Double, y As Double, Image As Any Ptr, cTransparentColor As UInteger = 0)
		Declare Sub DrawTransparent(x As Double, y As Double, ByRef Image As My.Sys.Drawing.BitmapType, cTransparentColor As UInteger = 0)
		Declare Sub DrawAlpha(x As Double, y As Double, nWidth As Double = -1, nHeight As Double = -1, ByVal Image As Any Ptr, iSourceAlpha As Integer = 255)
		Declare Sub DrawAlpha(x As Double, y As Double, nWidth As Double = -1, nHeight As Double = -1, ByRef Image As My.Sys.Drawing.BitmapType, iSourceAlpha As Integer = 255)
		Declare Sub Draw(x As Double, y As Double, Image As Any Ptr)
		Declare Sub Draw(x As Double, y As Double, ByRef Image As My.Sys.Drawing.BitmapType)
		Declare Sub Draw(x As Double, y As Double, ByRef Image As My.Sys.Drawing.Icon)
		Declare Sub DrawStretch(x As Double, y As Double, nWidth As Integer, nHeight As Integer, Image As Any Ptr)
		Declare Sub CopyRect(Dest As Rect, SrcCvs As Canvas, Source As Rect)
		Declare Sub FloodFill(x As Double, y As Double, FillColorBK As Integer = -1, FillStyleBK As FillStyle)
		Declare Sub FillRect(R As Rect, FillColorBK As Integer = -1)
		Declare Sub DrawFocusRect(R As Rect)
		Declare Function TextWidth(ByRef FText As WString) As Integer
		Declare Function TextHeight(ByRef FText As WString) As Integer
		Declare Operator Cast As Any Ptr
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "Canvas.bas"
#endif