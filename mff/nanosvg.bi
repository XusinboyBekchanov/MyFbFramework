'###############################################################################
'#  nanosvg.bi                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  FreeBASIC bindings for NanoSVG (https://github.com/memononen/nanosvg,      #
'#  sources vendored in mff/nanosvg, see LICENSE.txt there).                   #
'#                                                                             #
'#  The implementation is linked from the static library libnanosvg.a          #
'#  (lib/win-<arch>), built by Build-NanoSVG.bat in the framework root with    #
'#  the fbc C mixed-compilation backend, so no external DLL is needed.         #
'#                                                                             #
'#  Struct layouts must match the C headers exactly; fields that collide       #
'#  with FreeBASIC keywords are renamed: C "next" -> Next_,                    #
'#  C NSVGpaint "type" -> paintType. NSVGgradient.stops is an inline           #
'#  array in C (NSVGgradientStop stops[1]) and stays one here.                 #
'#  C "int"/"unsigned int" MUST be Long/ULong: FB Integer/UInteger are         #
'#  pointer-sized (8 bytes on x64) and would shift every later field.         #
'###############################################################################

#ifndef __MFF_NANOSVG_BI__
#define __MFF_NANOSVG_BI__

#inclib "nanosvg"

Extern "C"

	Enum NSVGpaintType
		NSVG_PAINT_UNDEF = -1
		NSVG_PAINT_NONE = 0
		NSVG_PAINT_COLOR = 1
		NSVG_PAINT_LINEAR_GRADIENT = 2
		NSVG_PAINT_RADIAL_GRADIENT = 3
	End Enum

	Enum NSVGspreadType
		NSVG_SPREAD_PAD = 0
		NSVG_SPREAD_REFLECT = 1
		NSVG_SPREAD_REPEAT = 2
	End Enum

	Enum NSVGlineJoin
		NSVG_JOIN_MITER = 0
		NSVG_JOIN_ROUND = 1
		NSVG_JOIN_BEVEL = 2
	End Enum

	Enum NSVGlineCap
		NSVG_CAP_BUTT = 0
		NSVG_CAP_ROUND = 1
		NSVG_CAP_SQUARE = 2
	End Enum

	Enum NSVGfillRule
		NSVG_FILLRULE_NONZERO = 0
		NSVG_FILLRULE_EVENODD = 1
	End Enum

	Enum NSVGflags
		NSVG_FLAGS_VISIBLE = &h01
	End Enum

	Type NSVGgradientStop
		color As ULong              'C unsigned int - ULong, NOT UInteger (8 bytes on x64)
		offset As Single
	End Type

	Type NSVGgradient
		xform(0 To 5) As Single
		spread As Byte
		fx As Single
		fy As Single
		nstops As Long              'C int
		stops(0 To 0) As NSVGgradientStop
	End Type

	Type NSVGpaint
		paintType As Byte
		Union
			color As ULong          'C unsigned int
			gradient As NSVGgradient Ptr
		End Union
	End Type

	Type NSVGpath
		pts As Single Ptr           'Cubic bezier points: x0,y0, [cpx1,cpy1, cpx2,cpy2, x1,y1], ...
		npts As Long                'C int - total number of bezier points
		closed As Byte              'Flag indicating if shapes should be treated as closed
		bounds(0 To 3) As Single    'Tight bounding box of the shape [minx,miny,maxx,maxy]
		Next_ As NSVGpath Ptr       'C "next"
	End Type

	Type NSVGshape
		id As ZString * 64          'Optional 'id' attr of the shape or its group
		fill As NSVGpaint           'Fill paint
		stroke As NSVGpaint         'Stroke paint
		opacity As Single           'Opacity of the shape
		strokeWidth As Single       'Stroke width (scaled)
		strokeDashOffset As Single  'Stroke dash offset (scaled)
		strokeDashArray(0 To 7) As Single 'Stroke dash array (scaled)
		strokeDashCount As Byte     'Number of dash values in dash array
		strokeLineJoin As Byte      'Stroke join type
		strokeLineCap As Byte       'Stroke cap type
		miterLimit As Single        'Miter limit
		fillRule As Byte            'Fill rule, see NSVGfillRule
		flags As UByte              'Logical or of NSVG_FLAGS_* flags
		bounds(0 To 3) As Single    'Tight bounding box of the shape [minx,miny,maxx,maxy]
		fillGradient As ZString * 64 'Optional 'id' of fill gradient
		strokeGradient As ZString * 64 'Optional 'id' of stroke gradient
		xform(0 To 5) As Single     'Root transformation for fill/stroke gradient
		paths As NSVGpath Ptr       'Linked list of paths in the image
		Next_ As NSVGshape Ptr      'C "next"
	End Type

	Type NSVGimage
		width As Single
		height As Single
		shapes As NSVGshape Ptr
	End Type

	'Parses SVG file from a file, returns SVG image as paths.
	Declare Function nsvgParseFromFile(ByVal FileName As Const ZString Ptr, ByVal units As Const ZString Ptr, ByVal dpi As Single) As NSVGimage Ptr

	'Parses SVG from a null terminated string, returns SVG image as paths.
	'Important note: changes the string (pass a private mutable copy).
	Declare Function nsvgParse(ByVal input As ZString Ptr, ByVal units As Const ZString Ptr, ByVal dpi As Single) As NSVGimage Ptr

	'Duplicates a path.
	Declare Function nsvgDuplicatePath(ByVal srcPath As NSVGpath Ptr) As NSVGpath Ptr

	'Deletes an image.
	Declare Sub nsvgDelete(ByVal image As NSVGimage Ptr)

	'NSVGrasterizer is opaque in C - handled as Any Ptr here.
	'Allocates a rasterizer context.
	Declare Function nsvgCreateRasterizer() As Any Ptr

	'Rasterizes the image, dst receives RGBA (non-premultiplied) pixels.
	'   tx, ty - image offset (applied after scaling); scale - image scale
	'   dst, w, h, stride - destination buffer, size and row stride in bytes
	Declare Sub nsvgRasterize(ByVal Rasterizer As Any Ptr, ByVal image As NSVGimage Ptr, ByVal tx As Single, ByVal ty As Single, ByVal scale As Single, ByVal dst As UByte Ptr, ByVal nWidth As Long, ByVal nHeight As Long, ByVal nStride As Long)

	'Deletes a rasterizer context.
	Declare Sub nsvgDeleteRasterizer(ByVal Rasterizer As Any Ptr)

End Extern

#endif '__MFF_NANOSVG_BI__
