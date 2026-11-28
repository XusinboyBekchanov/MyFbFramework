'###############################################################################
'#  SvgImage.bi                                                                #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  SVG image object: parses an SVG (NanoSVG, see nanosvg.bi) and rasterizes   #
'#  it at any requested size into a raw RGBA buffer or a premultiplied 32bpp   #
'#  DIB (HBITMAP) ready for Canvas.DrawAlpha. Files without width/height on    #
'#  their root (viewBox-only) use the drawn content extent as the size.        #
'#  Windows x86/x64 (the nanosvg static library is built from the C sources    #
'#  in mff/nanosvg, see Build-NanoSVG.bat in the framework root).              #
'###############################################################################

#include once "Object.bi"
#include once "nanosvg.bi"

Namespace My.Sys.Drawing
	#define QSvgImage(__Ptr__) (*Cast(SvgImage Ptr,__Ptr__))

	Private Type SvgImage Extends My.Sys.Object
	Private:
		FSvg As NSVGimage Ptr        'parsed SVG (NanoSVG), 0 when empty
		FDpi As Single               'unit conversion DPI, default 96
		FRast As Any Ptr             'NanoSVG rasterizer context (lazy)
		'Cache of the last rasterization: raw RGBA buffer (non-premultiplied),
		'w * h * 4 bytes, owned by this object
		FImgRGBA As UByte Ptr
		FImgWidth As Long
		FImgHeight As Long
		FImgStretch As Boolean
		'Content extent for viewBox-only files (no width/height on the root):
		'the union of the visible shapes' bounds, taken at parse time
		FIntrinsicW As Single
		FIntrinsicH As Single
		#ifdef __USE_WINAPI__
			'Cache of the last conversion: premultiplied 32bpp top-down DIB
			FHBitmap As HBITMAP
			FHBWidth As Long
			FHBHeight As Long
			FHBStretch As Boolean
		#endif
		'Union of the visible shapes' tight bounds (False when there is none)
		Declare Function SvgContentBounds(ByRef nMinX As Single, ByRef nMinY As Single, ByRef nW As Single, ByRef nH As Single) As Boolean
		Declare Sub FreeImgCache
		#ifdef __USE_WINAPI__
			Declare Sub FreeHBitmapCache
		#endif
		Declare Sub ClearParsed
		'Rasterizes into the RGBA cache (a matching cache is reused)
		Declare Function FillRasterCache(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean) As Boolean
	Public:
		#ifndef ReadProperty_Off
			Declare Virtual Function ReadProperty(ByRef PropertyName As String) As Any Ptr
		#endif
		#ifndef WriteProperty_Off
			Declare Virtual Function WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
		#endif
	'Intrinsic size of the SVG root element. Files without width/height on
	'the root (viewBox-only, the common icon pattern) report the drawn
	'content extent of the visible shapes instead (0 when empty).
	Declare Property Width As Single
	Declare Property Height As Single
		'DPI used for the unit conversion while parsing (default 96)
		Declare Property Dpi As Single
		Declare Property Dpi(Value As Single)
		'True when an SVG is parsed and ready
		Declare Property Loaded As Boolean
		'Parses an SVG file (the file is read with the FB runtime, so the
		'path may contain any unicode characters). Recreates the caches.
		Declare Function LoadFromFile(ByRef FileName As WString) As Boolean
		'Parses an SVG from a String holding the raw UTF-8/ASCII XML bytes.
		Declare Function LoadFromString(ByRef SvgData As String) As Boolean
		'Renders into the cached RGBA buffer (r,g,b,a per pixel, w * h * 4
		'bytes). The buffer stays owned by this object and is replaced with
		'the next render of another size. Stretch = False (default): keep
		'aspect, fit inside and center ("meet"); Stretch = True: fill the
		'whole area, cropped edges ("cover").
		Declare Function Render(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As UByte Ptr
		#ifdef __USE_WINAPI__
			'Renders into a cached premultiplied 32bpp DIB HBITMAP, ready for
			'Canvas.DrawAlpha(x, y, w, h, bitmap). Same stretch semantics.
			Declare Function RenderToHBitmap(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As HBITMAP
			'Releases ownership of the cached RenderToHBitmap result: the caller
			'took the HBITMAP and will free it with DeleteObject (BitmapType.SVG
			'load). A later RenderToHBitmap builds a fresh bitmap instead of
			'handing out the freed one.
			Declare Sub DetachHBitmap
		#endif
		'Drops both rendered caches (RGBA + HBITMAP) but keeps the parsed SVG,
		'so a later Render of another size re-rasterizes without re-parsing
		Declare Sub FreeCaches
		'Drops the parsed SVG and both caches
		Declare Sub Free
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "SvgImage.bas"
#endif
