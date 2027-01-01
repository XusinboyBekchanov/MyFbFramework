'###############################################################################
'#  SvgBox.bi                                                                  #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Authors: based on the ImageBox/Chart painting pattern                      #
'#  `SvgBox` - Displays an SVG file (`.svg`), rendered again at the current    #
'#  size so it always stays crisp (Windows, Linux, Android, Web, macOS, iOS).  #
'#  Rendering goes through My.Sys.Drawing.SvgImage: Direct2D into a            #
'#  premultiplied DIB drawn with Canvas.DrawAlpha on Windows, a GdkPixbuf      #
'#  painted with cairo on GTK; the browser (Web) and the web view of the       #
'#  system (Android WebView, WKWebView on macOS and iOS) draw it elsewhere.    #
'###############################################################################

#include once "Control.bi"
#include once "SvgImage.bi"

Namespace My.Sys.Forms
	#define QSvgBox(__Ptr__) (*Cast(SvgBox Ptr,__Ptr__))

	Private Type SvgBox Extends Control
	Private:
		FFileName As WString Ptr
		FStretch As Boolean          'False: fit + center (SVG "meet"), True: fill + crop ("cover")
		FRenderOnResize As Boolean   're-rasterize when the control size changes
		#ifdef __USE_WINAPI__
			Declare Static Sub WndProc(ByRef Message As Message)
			Declare Static Sub HandleIsAllocated(ByRef Sender As Control)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Declare Static Sub HandleIsAllocated(ByRef Sender As Control)
			'Gives the SVG to the element or web view of the host
			Declare Sub ShowInHost
		#elseif defined(__USE_GTK__)
			Declare Static Function SvgDraw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As Any Ptr) As gboolean
			Declare Static Function SvgExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As Any Ptr) As gboolean
		#endif
		Declare Sub RepaintBox
		Declare Virtual Sub ProcessMessage(ByRef Message As Message)
		Declare Sub LoadFile
	Public:
		'Parser/renderer of the SVG shown in this box (also usable for
		'LoadFromString, Dpi, intrinsic Width/Height, Render...)
		SVG As My.Sys.Drawing.SvgImage
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		Declare Property FileName ByRef As WString
		'Loads and displays an SVG file
		Declare Property FileName(ByRef Value As WString)
		'Loads and displays an SVG from a String holding the raw UTF-8/ASCII XML bytes
		Declare Function LoadFromString(ByRef SvgData As String) As Boolean
		'False (default): keep aspect, fit inside and center; True: fill the box, cropped edges
		Declare Property Stretch As Boolean
		Declare Property Stretch(Value As Boolean)
		'When True (default) the SVG is rasterized again in the new size on resize
		Declare Property RenderOnResize As Boolean
		Declare Property RenderOnResize(Value As Boolean)
		'Custom painting (the SVG and the background); override to draw on top
		Declare Virtual Sub Paint
		Declare Operator Cast As Control Ptr
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "SvgBox.bas"
#endif
