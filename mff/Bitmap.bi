'################################################################################
'#  BitmapType.bi                                                               #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                      #
'#  Based on:                                                                   #
'#   TBitmap.bi                                                                 #
'#   FreeBasic Windows GUI ToolKit                                              #
'#   Copyright (c) 2007-2008 Nastase Eodor                                      #
'#   Version 1.0.0                                                              #
'#  Updated and added cross-platform                                            #
'#  by Xusinboy Bekchanov (2018-2019)                                           #
'################################################################################

#include once "Object.bi"
#include once "Graphics.bi"
#ifdef __USE_WINAPI__
	#ifdef __FB_64BIT__
		#inclib "gdiplus"
		#include once "win/gdiplus-c.bi"
	#else
		#include once "win/ddraw.bi"
		#include once "win/gdiplus.bi"
		Using Gdiplus
	#endif
#elseif defined(__USE_GTK__)
	#ifdef __USE_GTK4__
		#include once "gir_headers/Gir/Gtk-4.0.bi"
	#else
		#include once "gtk/gtk.bi"
		#ifdef __USE_GTK3__
			#include once "glib-object.bi"
		#endif
	#endif
#endif
'SVG image support: .svg files are parsed by NanoSVG (see SvgImage.bi) and
'rasterized into a premultiplied 32bpp DIB inside BitmapType, so GraphicType,
'Picture, ImageBox, ImageList... draw them like any transparent PNG. Enabled
'by default on Windows (libnanosvg.a, built by Build-NanoSVG.bat and shipped
'in lib/win-x64 and lib/win-x86); define __USE_NANOSVG_OFF__ to compile
'without it (e.g. when the library is not on the linker path).
#if defined(__FB_WIN32__) AndAlso Not defined(__USE_NANOSVG_OFF__)
	#ifndef __USE_NANOSVG__
		#define __USE_NANOSVG__
	#endif
	#include once "SvgImage.bi"
#endif

Namespace My.Sys.Drawing
	#define QBitmapType(__Ptr__) (*Cast(BitmapType Ptr,__Ptr__))
	
	'Is an object used to work with images defined by pixel data (Windows, Linux, Android, Web, macOS, iOS).
	Private Type BitmapType Extends My.Sys.Object
	Private:
		FWidth       As ULong
		FHeight      As ULong
		#ifdef __USE_WINAPI__
			FDevice      As HDC
		#endif
		FTransparent As Boolean
		FLoadFlag(2) As Integer
		FResName As WString Ptr
		#ifdef __USE_NANOSVG__
			FSvg As SvgImage Ptr 'parsed SVG of the current load (0 when none)
			Declare Sub WrapSvgPImage(hBmp As HBITMAP, W As Integer, H As Integer)
		#endif
		Declare Sub Create
	Public:
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Graphic      As Any Ptr
		#ifdef __USE_NANOSVG__
			'True while the current image is a rasterized SVG; FSvgW/FSvgH are
			'the size Handle was rendered at (GraphicType re-rasterizes at the
			'destination size through RenderSvgAt when they stop matching)
			FSvgLoaded As Boolean
			FSvgW As Integer
			FSvgH As Integer
		#endif
		#ifdef __USE_GTK__
			Handle 		As GdkPixbuf Ptr
		#elseif defined(__USE_JNI__)
			Handle       As jobject
		#elseif defined(__USE_WINAPI__)
			Handle       As HBITMAP
			pImage As GpImage Ptr
		#elseif defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			Handle       As UString
		#else
			Handle       As Any Ptr
		#endif
		Brush        As My.Sys.Drawing.Brush
		Pen          As My.Sys.Drawing.Pen
		Tag          As Any Ptr
		Declare Property Width As Integer
		Declare Property Width(Value As Integer)
		Declare Property Height As Integer
		Declare Property Height(Value As Integer)
		Declare Property Transparency As Boolean
		Declare Property Transparency(Value As Boolean)
		Declare Function LoadFromFile(ByRef File As WString, cxDesired As Integer = 0, cyDesired As Integer = 0, iMaskColor As Integer = 0) As Boolean
		Declare Function SaveToFile(ByRef File As WString) As Boolean
		#ifdef __USE_NANOSVG__
			'Parses SVG bytes (NanoSVG) and rasterizes them into Handle at the
			'requested size; 0 keeps the aspect for the given side, 0/0 uses the
			'intrinsic size of the svg root element
			Declare Function LoadSvgString(ByRef SvgData As String, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			'Parses SVG bytes and rasterizes them at the intrinsic size
			Declare Function LoadFromString(ByRef SvgData As String) As Boolean
			Declare Function LoadSvgFile(ByRef File As WString, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			Declare Function RenderSvg(cxDesired As Integer, cyDesired As Integer) As Boolean
			'Re-rasterizes the SVG of the current load at a new size (crisp zoom
			'and DPI scaling): Handle/pImage are replaced, Width/Height keep the
			'intrinsic size and no Changed fires. Returns False when the current
			'image is not an SVG or the size is out of range (1..4096).
			Declare Function RenderSvgAt(nWidth As Integer, nHeight As Integer) As Boolean
		#ifdef __USE_WINAPI__
				'Loads an SVG stored as a custom "SVG" resource type (raw XML bytes)
				Declare Function LoadSvgResource(hRsrc As HRSRC, ModuleHandle As Any Ptr, cxDesired As Integer, cyDesired As Integer) As Boolean
		#endif
		#endif
		#ifdef __USE_WINAPI__
			Declare Function LoadFromHICON(IcoHandle As HICON) As Boolean
			Declare Function LoadFromScreen(x As Double, y As Double, iWidth As Double, iHeight As Double, iHandle As HWND = 0) As Boolean
		#endif
		Declare Function LoadFromResourceName(ResName As String, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0, iMaskColor As Integer = 0) As Boolean
		Declare Function LoadFromResourceID(ResID As Integer, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
		Declare Function ToString() ByRef As WString
		Declare Sub Clear
		Declare Sub Free
		Declare Operator Cast As Any Ptr
		Declare Operator Let(ByRef Value As WString)
		#ifdef __USE_GTK__
			Declare Operator Let(Value As GdkPixbuf Ptr)
		#elseif defined(__USE_WINAPI__)
			Declare Operator Let(Value As HBITMAP)
			Declare Operator Let(Value As HICON)
		#endif
		Declare Constructor
		Declare Destructor
		Changed As Sub(ByRef Designer As My.Sys.Object, ByRef Sender As BitmapType)
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "Bitmap.bas"
#endif
