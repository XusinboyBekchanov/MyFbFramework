'###############################################################################
'#  SvgWriter.bi                                                               #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  SvgWriter builds SVG documents from FreeBASIC code.                        #
'#  Class-based port of the ezySVG library by ToniG                            #
'#  (https://www.freebasic.net/forum/viewtopic.php?p=302177, v0.92.2),         #
'#  adapted to the framework: instance based (no globals), writes UTF-8        #
'#  (with BOM) and takes the visible text as WString.                          #
'#                                                                             #
'#  Supported elements: Line, Polyline, Polygon, Text, Rectangle, Circle,      #
'#  Ellipse, Path, Image, TextOnPath, plus Group, Linear gradient,             #
'#  DropShadow, GaussianBlur, Comment and Raw output.                          #
'#                                                                             #
'#  Style string conventions (kept from ezySVG):                               #
'#    "fill=silver, stroke=black, stroke-width=2"                              #
'#    Transform part left of a "__" separator: "rotate=15, scale=1.5__fill=red"#
'#  The generated files render in browsers / Inkscape / any SVG viewer.        #
'###############################################################################

Namespace My.Sys.Drawing
	#define SVGW_CRLF Chr(13, 10)
	#define SVGW_DQ Chr(34)

	'SvgWriter is a plain object (no window): writes an SVG document file.
	Private Type SvgWriter
	Private:
		FFileNo As Integer           'file number of the open output file (0 = closed)
		FFileName As WString Ptr
		FHtmlMode As Boolean         'wrap the SVG into a minimal HTML page
		Declare Function FormatStyle(ByVal Style As String, ByVal Xs As Integer = 0, ByVal Ys As Integer = 0, ByVal StyleFmt As UByte = 0) As String
		Declare Function FormatStyle2(ByVal StyleSVG As String, ByVal Xs As Integer = 0, ByVal Ys As Integer = 0, ByVal StyleFmt As UByte = 1, ByVal Part As UByte = 0) As String
		Declare Function FindAndChr(ByRef TextIn As WString) As WString
	Public:
		Declare Property FileName As WString
		'True while a document is open for writing
		Declare Property IsOpen As Boolean
		'Opens the output file (UTF-8 with BOM) and writes the <svg> header
		'HtmlOn: "html" wraps the SVG into a minimal HTML page (easy preview)
		'SvgAttrs: extra attributes for the <svg> tag
		Declare Sub Start(ByRef OutFile As WString, SizeX As Long, SizeY As Long, OffsetX As Integer = 0, OffsetY As Integer = 0, ByVal HtmlOn As String = "", ByVal SvgAttrs As String = "")
		'Writes the closing </svg> and closes the file
		Declare Sub Finish(ByVal HtmlOn As String = "")
		'Style group: with a style string the group starts, without it ends
		Declare Sub Group(ByVal Style As String = "")
		Declare Sub GroupEnd()
		Declare Sub Rect(x As Long, y As Long, w As Long, h As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub PolyLine(SVGPoints As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Polygon(SVGPoints As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Line(x1 As Long, y1 As Long, x2 As Long, y2 As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Circle(cx As Long, cy As Long, r As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Ellipse(cx As Long, cy As Long, rx As Long, ry As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Text(x As Long, y As Long, TXTStr As WString, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub TextPath(Path_ID As String, PathPoints As String, Path_Style As String, TXTStr As WString, Text_Style As String, Strt_Pos As UByte = 10, ShowPath As Integer = 1)
		'Quadratic bezier curve (one control point) written as a path
		Declare Sub Qbezier(x1 As Long, y1 As Long, x2 As Long, y2 As Long, QX As Long, QY As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Path(ByVal SVGPathStr As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub GradientL(Grad_ID As String, Color_1 As String, Color_2 As String, Stop1 As Integer, Stop2 As Integer, x1pc As Integer, x2pc As Integer, y1pc As Integer, y2pc As Integer)
		Declare Sub DropShadow(DS_ID As String, Color_1 As String, dx As Integer = 10, dy As Integer = 10, Blur As Single = 2, feOffset As Integer = -20, feSize As Integer = 180)
		Declare Sub GaussianBlur(DS_ID As String, dx As Integer = 0, dy As Integer = 0, Blur As Single = 2, feOffset As Integer = -20, feSize As Integer = 150)
		Declare Sub Image(x As Long, y As Long, w As Long, h As Long, ByVal KeepAspect As String = "", ByVal ImgPathFile As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Declare Sub Comment(TXTStr As WString, LFCR As UByte = 0)
		'Named NewLine - Printer.bi defines a CRLF macro that would otherwise
		'rewrite this declaration into a broken member
		Declare Sub NewLine(nCount As UByte = 1)
		'Writes one raw line (must be valid SVG syntax)
		Declare Sub Raw(TextIn As String)
		'Returns a style string from "name=value" strings (handy for variables)
		Declare Function StyleRet1(ByVal AttVal_1 As String = "", ByVal AttVal_2 As String = "", ByVal AttVal_3 As String = "", ByVal AttVal_4 As String = "", ByVal AttVal_5 As String = "") As String
		'Returns a style string from "name",value pairs
		Declare Function StyleRet2(ByVal AttName_1 As String = "", ByVal AttValu_1 As Single = 0, ByVal AttName_2 As String = "", ByVal AttValu_2 As Single = 0, ByVal AttName_3 As String = "", ByVal AttValu_3 As Single = 0, ByVal AttName_4 As String = "", ByVal AttValu_4 As Single = 0) As String
		'Computes the center and the bounding box of "x,y x,y ..." points
		'Returns them in PolyBBox(): 1 midX, 2 midY, 3 minX, 4 maxX, 5 minY, 6 maxY
		Declare Function GetPolyMid(ByVal PolyPts As String, PolyBBox() As Long) As Integer
		Declare Constructor
		Declare Destructor
	End Type
End Namespace

#ifndef __USE_MAKE__
	#include once "SvgWriter.bas"
#endif
