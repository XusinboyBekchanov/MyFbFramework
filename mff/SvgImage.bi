'###############################################################################
'#  SvgImage.bi                                                                #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  SVG image object: keeps an SVG document and renders it at any requested    #
'#  size with the SVG renderer of the system, no library is linked:            #
'#  - Windows: Direct2D (ID2D1DeviceContext5, Windows 10 1703 and later),      #
'#    loaded at run time; earlier Windows versions report Loaded = True but    #
'#    render nothing.                                                          #
'#  - Linux (GTK): GdkPixbuf with the SVG loader of librsvg.                   #
'#  - Web, Android, macOS, iOS: the web engine of the system shows the SVG     #
'#    (SvgBox with DataURL); Render returns 0 there.                           #
'#  The intrinsic size comes from the width, height and viewBox of the root    #
'#  element.                                                                   #
'###############################################################################

#include once "Object.bi"
#include once "Graphics.bi"

Namespace My.Sys.Drawing
	#define QSvgImage(__Ptr__) (*Cast(SvgImage Ptr,__Ptr__))

	'`SvgImage` - SVG document rendered by the system (Windows, Linux; Web, Android, macOS, iOS through DataURL).
	Private Type SvgImage Extends My.Sys.Object
	Private:
		FData As String              'the SVG document (UTF-8 bytes), empty when none
		FDpi As Single               'unit conversion DPI, default 96
		FWidth As Single             'intrinsic size (0 when the root gives none)
		FHeight As Single
		'Cache of the last Render: raw RGBA buffer (non-premultiplied),
		'w * h * 4 bytes, owned by this object
		FImgRGBA As UByte Ptr
		FImgWidth As Long
		FImgHeight As Long
		FImgStretch As Boolean
		#ifdef __USE_WINAPI__
			'Cache of the last RenderToHBitmap: premultiplied 32bpp top-down DIB
			FHBitmap As HBITMAP
			FHBBits As UByte Ptr
			FHBWidth As Long
			FHBHeight As Long
			FHBStretch As Boolean
			Declare Sub FreeHBitmapCache
		#elseif defined(__USE_GTK__)
			'Cache of the last RenderToPixbuf
			FPixbuf As GdkPixbuf Ptr
			FPBWidth As Long
			FPBHeight As Long
			FPBStretch As Boolean
			Declare Sub FreePixbufCache
		#endif
		Declare Sub FreeImgCache
		Declare Sub ReadIntrinsicSize
		'Size and offset of the picture inside nWidth x nHeight
		Declare Sub GetPlacement(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean, ByRef sScale As Single, ByRef dx As Single, ByRef dy As Single)
	Public:
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
		'Intrinsic size of the SVG root element (width/height, else the viewBox; 0 when none)
		Declare Property Width As Single
		Declare Property Height As Single
		'DPI used for the units of width and height (default 96)
		Declare Property Dpi As Single
		Declare Property Dpi(Value As Single)
		'True when an SVG document is loaded
		Declare Property Loaded As Boolean
		'Loads an SVG file (any unicode path). Recreates the caches.
		Declare Function LoadFromFile(ByRef FileName As WString) As Boolean
		'Loads an SVG from a String holding the raw UTF-8/ASCII XML bytes.
		Declare Function LoadFromString(ByRef SvgData As String) As Boolean
		'The document as a "data:image/svg+xml" URL (percent-encoded UTF-8) for a
		'web engine (<img src>, CSS url()); empty when nothing is loaded
		Declare Function DataURL() As String
		'Renders into the cached RGBA buffer (r,g,b,a per pixel, w * h * 4
		'bytes). The buffer stays owned by this object and is replaced with
		'the next render of another size. Stretch = False (default): keep
		'aspect, fit inside and center ("meet"); Stretch = True: fill the
		'whole area, cropped edges ("slice"). Returns 0 when it cannot render.
		Declare Function Render(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As UByte Ptr
		#ifdef __USE_WINAPI__
			'Renders into a cached premultiplied 32bpp DIB HBITMAP, ready for
			'Canvas.DrawAlpha(x, y, w, h, bitmap). Same stretch semantics.
			Declare Function RenderToHBitmap(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As HBITMAP
			'Releases ownership of the cached RenderToHBitmap result: the caller
			'took the HBITMAP and will free it with DeleteObject.
			Declare Sub DetachHBitmap
		#elseif defined(__USE_GTK__)
			'Renders into a cached GdkPixbuf (owned by this object). Same stretch semantics.
			Declare Function RenderToPixbuf(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As GdkPixbuf Ptr
		#endif
		'Drops the rendered caches but keeps the document
		Declare Sub FreeCaches
		'Drops the document and the caches
		Declare Sub Free
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "SvgImage.bas"
#endif
