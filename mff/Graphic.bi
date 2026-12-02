'###############################################################################
'#  Graphic.bi                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov                                 #
'#  Based on:                                                                  #
'#   TGraphic.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.0                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov (2018-2019)                                          #
'###############################################################################

#include once "Control.bi"

Namespace My.Sys.Drawing
	'Type of the image currently held in GraphicType.Image. The values match
	'the ones the change handlers (BitmapChanged/IconChanged/CursorChanged)
	'assign and the consumers (Picture, ImageBox) select on: 0 bitmap, 1 icon,
	'2 cursor. SVG files (.svg) are parsed by NanoSVG and rasterized into a
	'pixel DIB inside BitmapType (see Bitmap.bi), so they load and draw like
	'transparent PNGs: ImageType stays Bitmap for them, there is no separate
	'GDI handle type.
	Private Enum ImageTypes
		Bitmap = 0
		Icon = 1
		Cursor = 2
	End Enum
	
	Private Enum StretchMode
		smNone, smStretch, smStretchProportional
	End Enum
	
	#define QGraphic(__Ptr__) (*Cast(GraphicType Ptr,__Ptr__))
	
	'A class that provides functionality for the Bitmap, Icon and Cursor descended classes (Windows, Linux, Web).
	Private Type GraphicType Extends My.Sys.Object
	Private:
		FResName As WString Ptr
		#ifdef __USE_WINAPI__
			'Display cache: the image pre-scaled once to the destination size, so a
			'WM_PAINT of a big image is a plain BitBlt instead of a full rescale.
			'Rebuilt only when the source image, the stretch mode or the destination
			'size changes; freed by InvalidateDisplayCache / the destructor.
			FCacheBmp    As HBITMAP    ' scaled result (32bpp DIB section, opaque)
			FCacheDC     As HDC        ' memory DC with FCacheBmp selected
			FCacheOldBmp As HBITMAP    ' original bitmap of FCacheDC
			FCacheBits   As Any Ptr    ' DIB bits of FCacheBmp
			FCacheW      As Integer    ' cache size in pixels
			FCacheH      As Integer
			FCacheSrc    As HBITMAP    ' source bitmap handle the cache was built from
			FCacheMode   As Integer    ' StretchImage the cache was built with
			FAlphaCheckedSrc As HBITMAP ' the source the alpha scan below was made on
			FSrcHasAlpha As Boolean    ' true: the source really uses its alpha channel
		#endif
		#ifdef __USE_GTK__
			FCachePixbuf As GdkPixbuf Ptr ' scaled result (same lifetime rules as Windows)
			FCacheW      As Integer
			FCacheH      As Integer
			FCacheSrc    As GdkPixbuf Ptr
			FCacheMode   As Integer
		#endif
		Declare Static Sub BitmapChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.BitmapType)
		Declare Static Sub IconChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Icon)
		Declare Static Sub CursorChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Cursor)
		#ifdef __USE_WINAPI__
			Declare Function SourceHasAlpha(hBmp As HBITMAP) As Boolean
			Declare Sub UpdateDisplayCache(W As Integer, H As Integer)
		#endif
		#ifdef __USE_GTK__
			Declare Sub UpdateDisplayCache(W As Integer, H As Integer)
		#endif
		Declare Sub InvalidateDisplayCache()
	Public:
		Ctrl         As My.Sys.Forms.Control Ptr
		Bitmap       As My.Sys.Drawing.BitmapType
		Icon         As My.Sys.Drawing.Icon
		Cursor       As My.Sys.Drawing.Cursor
		Image        As Any Ptr
		ImageType    As ImageTypes
		StretchImage As StretchMode
		CenterImage  As Boolean
		Visible      As Boolean = True
		ScaleFactor  As Double  = 1
		StartX       As Integer
		StartY       As Integer
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Declare Function ToString() ByRef As WString
		Declare Function LoadFromFile(ByRef File As WString, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
		#ifdef __USE_NANOSVG__
			'Parses SVG bytes (raw UTF-8/ASCII XML, NanoSVG) and rasterizes them
			'into the bitmap at the requested size; 0 keeps the aspect for the
			'given side, 0/0 uses the intrinsic size (Windows)
			Declare Function LoadSvgString(ByRef SvgData As String, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
		#endif
		Declare Function SaveToFile(ByRef File As WString) As Boolean
		Declare Function LoadFromResourceID(ResID As Integer, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
		Declare Function LoadFromResourceName(ResName As String, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean 'David Change
		'Draws the image on the canvas of the Ctrl, at the place the
		'StretchImage/CenterImage/ScaleFactor/StartX/StartY properties define.
		'Windows/GTK: draws through a pre-scaled display cache (fast repaints of big
		'images); the other platforms draw directly like the controls did before.
		'ClipX/Y/W/H (optional, in control pixels) limit the drawing to the dirty
		'rectangle (all platforms).
		Declare Sub Draw(ClipX As Integer = 0, ClipY As Integer = 0, ClipW As Integer = 0, ClipH As Integer = 0)
		Declare Constructor
		Declare Destructor
		Declare Operator Let(ByRef Value As WString)
		Declare Operator Let(ByRef Value As My.Sys.Drawing.BitmapType)
		Declare Operator Let(ByRef Value As My.Sys.Drawing.Icon)
		Declare Operator Let(ByRef Value As My.Sys.Drawing.Cursor)
		OnChange As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As GraphicType, Image As Any Ptr, ImageType As Integer)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "Graphic.bas"
#endif
