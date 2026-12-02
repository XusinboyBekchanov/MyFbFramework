'###############################################################################
'#  SvgWriter.bas                                                              #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of SvgWriter (see SvgWriter.bi) - port of ezySVG v0.92.2.   #
'#  Fixes over the original: instance state instead of globals, UTF-8 with     #
'#  BOM output, WString text, UByte positions became Integer (long strings),   #
'#  the skewY transform lost "(" in the original and StyleRet2 overran its     #
'#  array - both corrected here.                                              #
'###############################################################################

#include once "SvgWriter.bi"

Namespace My.Sys.Drawing

	Private Property SvgWriter.FileName As WString
		If FFileName Then Return *FFileName
		Return ""
	End Property

	Private Property SvgWriter.IsOpen As Boolean
		Return FFileNo <> 0
	End Property

	Private Sub SvgWriter.Start(ByRef OutFile As WString, SizeX As Long, SizeY As Long, OffsetX As Integer = 0, OffsetY As Integer = 0, ByVal HtmlOn As String = "", ByVal SvgAttrs As String = "")
		If FFileNo <> 0 Then Close #FFileNo
		FFileNo = FreeFile
		FHtmlMode = (UCase(Trim(HtmlOn)) = "HTML")
		WLet(FFileName, OutFile)
		If Open(OutFile For Output Encoding "utf8" As #FFileNo) Then
			FFileNo = 0
			Exit Sub
		End If
		'UTF-8 BOM (U+FEFF converts to EF BB BF under the "utf8" encoding)
		Print #FFileNo, WChr(&hFEFF);
		Print #FFileNo, "<?xml version=" & SVGW_DQ & "1.0" & SVGW_DQ & " encoding=" & SVGW_DQ & "UTF-8" & SVGW_DQ & "?>"
		If FHtmlMode Then
			Print #FFileNo, "<!DOCTYPE html>" & SVGW_CRLF & "<html>" & SVGW_CRLF & "<body>"
		End If
		'SVG header: width, height and viewbox (with offset)
		Print #FFileNo, "<svg";
		Print #FFileNo, " width=" & SVGW_DQ & Str(SizeX) & SVGW_DQ;
		Print #FFileNo, " height=" & SVGW_DQ & Str(SizeY) & SVGW_DQ;
		Print #FFileNo, " viewbox=" & SVGW_DQ & Str(OffsetX) & "," & Str(OffsetY) & "," & Str(SizeX) & "," & Str(SizeY) & SVGW_DQ & " " & SvgAttrs;
		Print #FFileNo, ">"
	End Sub

	Private Sub SvgWriter.Finish(ByVal HtmlOn As String = "")
		If FFileNo = 0 Then Exit Sub
		Print #FFileNo, "</svg>"
		If FHtmlMode OrElse UCase(Trim(HtmlOn)) = "HTML" Then
			Print #FFileNo, SVGW_CRLF & "</body>" & SVGW_CRLF & "</html>"
		End If
		Close #FFileNo
		FFileNo = 0
	End Sub

	'Style group: a style string starts the group, an empty one ends it
	Private Sub SvgWriter.Group(ByVal Style As String = "")
		If Len(Trim(Style)) < 6 Then Style = ""
		If Style <> "" Then
			Print #FFileNo, "<g" & SVGW_CRLF & FormatStyle(Style, 0, 0, 0) & SVGW_CRLF & ">"
		Else
			Print #FFileNo, "</g>" & SVGW_CRLF
		End If
	End Sub

	Private Sub SvgWriter.GroupEnd()
		Print #FFileNo, "</g>" & SVGW_CRLF
	End Sub

	Private Sub SvgWriter.Rect(x As Long, y As Long, w As Long, h As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<rect"
		ElemAttr1 = " x=" & SVGW_DQ & Str(x) & SVGW_DQ & " y=" & SVGW_DQ & Str(y) & SVGW_DQ & " width=" & SVGW_DQ & Str(w) & SVGW_DQ & " height=" & SVGW_DQ & Str(h) & SVGW_DQ
		If RotateVal <> 0 Then ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(x + w / 2) & "," & Str(y + h / 2) & ")" & SVGW_DQ
		ElementStr1 &= ElemAttr1 & ElemAttr2
		If StyleSVG <> "" Then TmpStr = FormatStyle(StyleSVG, x, y, StyleFmt)
		Print #FFileNo, ElementStr1; TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.PolyLine(SVGPoints As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As Long PolyBBox(1 To 10) 'polygon bounding box (min/max & center)
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<polyline points= "
		ElemAttr1 = SVGW_DQ & SVGPoints & SVGW_DQ
		GetPolyMid(SVGPoints, PolyBBox()) 'find the center
		If RotateVal <> 0 Then
			ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(PolyBBox(1)) & "," & Str(PolyBBox(2)) & ")" & SVGW_DQ
		End If
		Print #FFileNo, ElementStr1 & ElemAttr1;
		TmpStr = FormatStyle(StyleSVG, PolyBBox(1), PolyBBox(2), StyleFmt)
		Print #FFileNo, ElemAttr2 & TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Polygon(SVGPoints As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As Long PolyBBox(1 To 10) 'polygon bounding box (min/max & center)
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<polygon points= "
		ElemAttr1 = SVGW_DQ & SVGPoints & SVGW_DQ
		GetPolyMid(SVGPoints, PolyBBox()) 'find the center
		If RotateVal <> 0 Then
			ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(PolyBBox(1)) & "," & Str(PolyBBox(2)) & ")" & SVGW_DQ
		End If
		Print #FFileNo, ElementStr1 & ElemAttr1;
		TmpStr = FormatStyle(StyleSVG, PolyBBox(1), PolyBBox(2), StyleFmt)
		Print #FFileNo, ElemAttr2 & TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Line(x1 As Long, y1 As Long, x2 As Long, y2 As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   " : StyleFmt = 2
		ElementStr1 = Indent1 & "<line"
		ElemAttr1 = " x1=" & SVGW_DQ & Str(x1) & SVGW_DQ & " y1=" & SVGW_DQ & Str(y1) & SVGW_DQ & " x2=" & SVGW_DQ & Str(x2) & SVGW_DQ & " y2=" & SVGW_DQ & Str(y2) & SVGW_DQ
		If RotateVal <> 0 Then ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(x1) & "," & Str(y1) & ")" & SVGW_DQ
		ElementStr1 &= ElemAttr1 & ElemAttr2
		If StyleSVG <> "" Then TmpStr = FormatStyle(StyleSVG, x1, y1, StyleFmt)
		Print #FFileNo, ElementStr1; TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Circle(cx As Long, cy As Long, rad As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<circle"
		ElemAttr1 = " cx=" & SVGW_DQ & Str(cx) & SVGW_DQ & " cy=" & SVGW_DQ & Str(cy) & SVGW_DQ & " r=" & SVGW_DQ & Str(rad) & SVGW_DQ
		ElementStr1 &= ElemAttr1 & ElemAttr2
		TmpStr = FormatStyle(StyleSVG, cx, cy, StyleFmt)
		Print #FFileNo, ElementStr1; TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Ellipse(cx As Long, cy As Long, rx As Long, ry As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<ellipse"
		ElemAttr1 = " cx=" & SVGW_DQ & Str(cx) & SVGW_DQ & " cy=" & SVGW_DQ & Str(cy) & SVGW_DQ & " rx=" & SVGW_DQ & Str(rx) & SVGW_DQ & " ry=" & SVGW_DQ & Str(ry) & SVGW_DQ
		If RotateVal <> 0 Then ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(cx) & "," & Str(cy) & ")" & SVGW_DQ
		ElementStr1 &= ElemAttr1 & ElemAttr2
		If StyleSVG <> "" Then TmpStr = FormatStyle(StyleSVG, cx, cy, StyleFmt)
		Print #FFileNo, ElementStr1; TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Text(x As Long, y As Long, TXTStr As WString, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As Integer Pos1
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		TXTStr = FindAndChr(TXTStr)
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<text"
		ElemAttr1 = " x=" & SVGW_DQ & Str(x) & SVGW_DQ & " y=" & SVGW_DQ & Str(y) & SVGW_DQ
		If RotateVal <> 0 Then ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(x) & "," & Str(y) & ")" & SVGW_DQ
		ElementStr1 &= ElemAttr1 & ElemAttr2
		TmpStr = FormatStyle(StyleSVG, x, y, StyleFmt)
		Print #FFileNo, ElementStr1; " "; TmpStr; ">"; TXTStr; "</text>"
	End Sub

	Private Sub SvgWriter.TextPath(Path_ID As String, PathPoints As String, Path_Style As String, TXTStr As WString, Text_Style As String, Strt_Pos As UByte = 10, ShowPath As Integer = 1)
		Dim As String Def_Str, Text_Str
		Dim As String Indent1 = "  "
		TXTStr = FindAndChr(TXTStr)
		Def_Str = "<defs>" & SVGW_CRLF & "  <path id=" & SVGW_DQ & Path_ID & SVGW_DQ & " d=" & SVGW_DQ & PathPoints & SVGW_DQ & " "
		Def_Str &= FormatStyle(Path_Style, 0, 0, 1) & "></path>" & SVGW_CRLF & "</defs>" & SVGW_CRLF
		If ShowPath = 1 Then Def_Str &= "  <use href=" & SVGW_DQ & "#" & Path_ID & SVGW_DQ & "></use>"
		Text_Str = "<text " & FormatStyle(Text_Style, 0, 0, 1) & ">" & SVGW_CRLF
		Text_Str &= Indent1 & "<textPath  href=" & SVGW_DQ & "#" & Path_ID & SVGW_DQ & " startOffset=" & SVGW_DQ & Str(Strt_Pos) & "%""" & ">" & SVGW_CRLF
		Text_Str &= Indent1 & Indent1 & TXTStr & SVGW_CRLF
		Text_Str &= Indent1 & "</textPath>" & SVGW_CRLF
		Text_Str &= "</text>" & SVGW_CRLF
		Print #FFileNo, Def_Str
		Print #FFileNo, Text_Str
	End Sub

	'Quadratic bezier curve (one control point), written as a path
	Private Sub SvgWriter.Qbezier(x1 As Long, y1 As Long, x2 As Long, y2 As Long, QX As Long, QY As Long, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As String ElemAttr1, TmpStr = ""
		ElemAttr1 = "M " & Str(x1) & "," & Str(y1) & " Q " & Str(QX) & "," & Str(QY) & " " & Str(x2) & "," & Str(y2)
		If RotateVal <> 0 AndAlso InStr(LCase(StyleSVG), "rotate") = 0 Then
			TmpStr = "Rotate=(" & Str(RotateVal) & "," & Str(x1) & "," & Str(y1) & ")"
			If InStr(StyleSVG, "__") = 0 Then TmpStr &= "__" Else TmpStr &= " "
		End If
		StyleSVG = TmpStr & StyleSVG
		Path(ElemAttr1, StyleSVG, RotateVal, StyleFmt)
	End Sub

	Private Sub SvgWriter.Path(ByVal SVGPathStr As String, ByVal StyleSVG As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As String Indent1 = "", ElemAttr1 = "", ElemAttr2, ElementStr1, TmpStr
		Dim As Integer Pos1 = 0
		ElementStr1 = Indent1 & "<path d=" & SVGW_DQ
		TmpStr = SVGPathStr
		Pos1 = InStr(TmpStr, SVGW_CRLF)
		Do While Pos1 <> 0          'indent path points if CRLF in the path string
			ElemAttr1 &= Indent1 & Mid(TmpStr, 1, Pos1 - 1)
			TmpStr = Mid(TmpStr, Pos1 + 2)
			Pos1 = InStr(TmpStr, SVGW_CRLF)
			Indent1 = SVGW_CRLF & Space(9)
			If Pos1 = 0 AndAlso Len(TmpStr) > 1 Then ElemAttr1 &= Indent1 & TmpStr
		Loop
		If TmpStr = SVGPathStr Then ElemAttr1 = SVGPathStr 'no CRLF inside
		ElementStr1 &= ElemAttr1 & SVGW_DQ
		ElemAttr2 = FormatStyle(StyleSVG, 0, 0, StyleFmt)
		Print #FFileNo, ElementStr1; SVGW_CRLF; ElemAttr2 & "/>"
	End Sub

	Private Sub SvgWriter.GradientL(Grad_ID As String, Color_1 As String, Color_2 As String, Stop1 As Integer, Stop2 As Integer, x1pc As Integer, x2pc As Integer, y1pc As Integer, y2pc As Integer)
		Dim As String Def_Str
		Dim As String Indent1 = "   "
		Def_Str = " <defs>" & SVGW_CRLF
		Def_Str &= Indent1 & "<linearGradient id=" & SVGW_DQ & Grad_ID & SVGW_DQ
		Def_Str &= " x1=" & SVGW_DQ & Str(x1pc) & "%" & SVGW_DQ
		Def_Str &= " x2=" & SVGW_DQ & Str(x2pc) & "%" & SVGW_DQ
		Def_Str &= " y1=" & SVGW_DQ & Str(y1pc) & "%" & SVGW_DQ
		Def_Str &= " y2=" & SVGW_DQ & Str(y2pc) & "%" & SVGW_DQ & ">" & SVGW_CRLF
		Def_Str &= Indent1 & Indent1 & "<stop offset=" & SVGW_DQ & Str(Stop1) & "%" & SVGW_DQ & " stop-color=" & SVGW_DQ & Color_1 & SVGW_DQ & " />" & SVGW_CRLF
		Def_Str &= Indent1 & Indent1 & "<stop offset=" & SVGW_DQ & Str(Stop2) & "%" & SVGW_DQ & " stop-color=" & SVGW_DQ & Color_2 & SVGW_DQ & " />" & SVGW_CRLF
		Def_Str &= Indent1 & "</linearGradient>" & SVGW_CRLF
		Def_Str &= " </defs>" & SVGW_CRLF
		Print #FFileNo, Def_Str
	End Sub

	Private Sub SvgWriter.DropShadow(DS_ID As String, Color_1 As String, dx As Integer = 10, dy As Integer = 10, Blur As Single = 2, feOffset As Integer = -20, feSize As Integer = 180)
		Dim As String Def_Str
		Dim As String Indent1 = "   "
		Def_Str = " <defs>" & SVGW_CRLF
		Def_Str &= Indent1 & "<filter id=" & SVGW_DQ & DS_ID & SVGW_DQ
		Def_Str &= " x=" & SVGW_DQ & Str(feOffset) & "%" & SVGW_DQ
		Def_Str &= " y=" & SVGW_DQ & Str(feOffset) & "%" & SVGW_DQ
		Def_Str &= " width=" & SVGW_DQ & Str(feSize) & "%" & SVGW_DQ
		Def_Str &= " height=" & SVGW_DQ & Str(feSize) & "%" & SVGW_DQ & ">" & SVGW_CRLF
		Def_Str &= Indent1 & Indent1 & "<feDropShadow" & " dx=" & SVGW_DQ & Str(dx) & SVGW_DQ & " dy=" & SVGW_DQ & Str(dy) & SVGW_DQ _
		& " stdDeviation=" & SVGW_DQ & Str(Blur) & SVGW_DQ & " flood-color=" & SVGW_DQ & Str(Color_1) & SVGW_DQ & " />" & SVGW_CRLF
		Def_Str &= Indent1 & "</filter>" & SVGW_CRLF
		Def_Str &= " </defs>" & SVGW_CRLF
		Print #FFileNo, Def_Str
	End Sub

	Private Sub SvgWriter.GaussianBlur(DS_ID As String, dx As Integer = 0, dy As Integer = 0, Blur As Single = 2, feOffset As Integer = -20, feSize As Integer = 150)
		Dim As String Def_Str
		Dim As String Indent1 = "   "
		Def_Str = " <defs>" & SVGW_CRLF
		Def_Str &= Indent1 & "<filter id=" & SVGW_DQ & DS_ID & SVGW_DQ
		Def_Str &= " x=" & SVGW_DQ & Str(feOffset) & "%" & SVGW_DQ
		Def_Str &= " y=" & SVGW_DQ & Str(feOffset) & "%" & SVGW_DQ
		Def_Str &= " width=" & SVGW_DQ & Str(feSize) & "%" & SVGW_DQ
		Def_Str &= " height=" & SVGW_DQ & Str(feSize) & "%" & SVGW_DQ & ">" & SVGW_CRLF
		Def_Str &= Indent1 & Indent1 & "<feGaussianBlur" & " stdDeviation=" & SVGW_DQ & Str(Blur) & SVGW_DQ & " result=" & SVGW_DQ & DS_ID & SVGW_DQ & " />" & SVGW_CRLF
		Def_Str &= Indent1 & Indent1 & "<feOffset " & "dx=" & SVGW_DQ & Str(dx) & SVGW_DQ & " dy=" & SVGW_DQ & Str(dy) & SVGW_DQ & " />" & SVGW_CRLF
		Def_Str &= Indent1 & "</filter>" & SVGW_CRLF
		Def_Str &= " </defs>" & SVGW_CRLF
		Print #FFileNo, Def_Str
	End Sub

	Private Sub SvgWriter.Image(x As Long, y As Long, w As Long, h As Long, ByVal KeepAspect As String = "", ByVal ImgPathFile As String = "", RotateVal As Integer = 0, StyleFmt As UByte = 1)
		Dim As String Indent1, ElemAttr1, ElementStr1, ElemAttr2, TmpStr
		Indent1 = "" : If StyleFmt = 0 Then Indent1 = "   "
		ElementStr1 = Indent1 & "<image href=" & SVGW_DQ
		If InStr(ImgPathFile, "http") = 0 Then 'local file
			ElementStr1 &= "file:"
			If InStr(ImgPathFile, ":") <> 0 OrElse InStr(ImgPathFile, "\") <> 0 Then ElementStr1 &= "//" 'full path
		End If
		ElementStr1 &= ImgPathFile & SVGW_DQ
		ElemAttr1 = " x=" & SVGW_DQ & Str(x) & SVGW_DQ & " y=" & SVGW_DQ & Str(y) & SVGW_DQ & " width=" & SVGW_DQ & Str(w) & SVGW_DQ & " height=" & SVGW_DQ & Str(h) & SVGW_DQ
		If RotateVal <> 0 Then ElemAttr2 = " transform=" & SVGW_DQ & "rotate(" & Str(RotateVal) & "," & Str(x + w / 2) & "," & Str(y + h / 2) & ")" & SVGW_DQ
		ElementStr1 &= ElemAttr1
		If KeepAspect <> "" Then ElemAttr2 &= " preserveAspectRatio=" & SVGW_DQ & Trim(KeepAspect) & SVGW_DQ
		Print #FFileNo, ElementStr1; ElemAttr2; TmpStr; "/>"
	End Sub

	Private Sub SvgWriter.Comment(TXTStr As WString, LFCR As UByte = 0)
		If LFCR > 0 Then Print #FFileNo, ""
		Print #FFileNo, "<!-- "; TXTStr; " -->"
	End Sub

	Private Sub SvgWriter.NewLine(nCount As UByte = 1)
		For lp As UByte = 1 To nCount
			Print #FFileNo, ""
		Next
	End Sub

	Private Sub SvgWriter.Raw(TextIn As String)
		Print #FFileNo, TextIn
	End Sub

	'Finds an unescaped "&" and escapes it
	Private Function SvgWriter.FindAndChr(ByRef TextIn As WString) As WString
		Dim As Integer Pos1 = 0
		Dim As WString TempStr = "", EscAnd = "&#38;"
		Pos1 = InStr(TextIn, "&")
		If Pos1 = 0 OrElse Mid(TextIn, Pos1, Len(EscAnd)) = EscAnd Then 'no "&" or it is escaped already
			TempStr = TextIn
		Else
			TempStr = Mid(TextIn, 1, Pos1 - 1) & EscAnd & Mid(TextIn, Pos1 + 1)
		End If
		Return TempStr
	End Function

	'Returns a style string from "name=value" strings: "stroke=red, fill=blue"
	Private Function SvgWriter.StyleRet1(ByVal AttVal_1 As String = "", ByVal AttVal_2 As String = "", ByVal AttVal_3 As String = "", ByVal AttVal_4 As String = "", ByVal AttVal_5 As String = "") As String
		Dim As String AttributeVal(1 To 6) = {AttVal_1, AttVal_2, AttVal_3, AttVal_4, AttVal_5, ""}
		Dim As String StyleSVG = ""
		For lp As Integer = 1 To 5
			If lp <> 1 AndAlso AttributeVal(lp) <> "" Then StyleSVG &= ", "
			If AttributeVal(lp) <> "" Then StyleSVG &= AttributeVal(lp)
		Next
		Return StyleSVG
	End Function

	'Returns a style string from "name",value pairs
	Private Function SvgWriter.StyleRet2(ByVal AttName_1 As String = "", ByVal AttValu_1 As Single = 0, ByVal AttName_2 As String = "", ByVal AttValu_2 As Single = 0, ByVal AttName_3 As String = "", ByVal AttValu_3 As Single = 0, ByVal AttName_4 As String = "", ByVal AttValu_4 As Single = 0) As String
		Dim As String AttributeName(1 To 4) = {AttName_1, AttName_2, AttName_3, AttName_4}
		Dim As Single AttributeValu(1 To 4) = {AttValu_1, AttValu_2, AttValu_3, AttValu_4}
		Dim As String StyleSVG = ""
		For lp As Integer = 1 To 4 'the original looped to 5 and overran the arrays
			If lp <> 1 AndAlso AttributeName(lp) <> "" Then StyleSVG &= ", "
			If AttributeName(lp) <> "" Then StyleSVG &= AttributeName(lp) & Str(AttributeValu(lp))
		Next
		Return StyleSVG
	End Function

	'Computes the center and the bounding box of "x,y x,y ..." points
	'Returns them in PolyBBox(): 1 midX, 2 midY, 3 minX, 4 maxX, 5 minY, 6 maxY
	Private Function SvgWriter.GetPolyMid(ByVal PolyPts As String, PolyBBox() As Long) As Integer
		Dim As Integer lp1
		Dim As Long MaxVal_X, MaxVal_Y, MinVal_X = &hFFFFFF, MinVal_Y = &hFFFFFF
		Dim As String Chr1, ValStr, XVal, YVal
		XVal = "" : YVal = ""

		For lp1 = 1 To Len(PolyPts)
			Chr1 = Mid(PolyPts, lp1, 1)
			If (Chr1 <> " " AndAlso Chr1 <> ",") Then ValStr &= Chr1   'collect the number characters
			If lp1 = Len(PolyPts) AndAlso ValStr <> "" Then Chr1 = " "
			'Get the X value
			If Chr1 = "," AndAlso Len(ValStr) > 0 Then
				XVal = ValStr : ValStr = ""
				If MaxVal_X < Val(XVal) Then MaxVal_X = Val(XVal)
				If MinVal_X > Val(XVal) Then MinVal_X = Val(XVal)
				YVal = ""
			End If
			'Get the Y value
			If Chr1 = " " AndAlso Len(ValStr) > 0 AndAlso Len(XVal) Then
				YVal = ValStr : ValStr = ""
				If MaxVal_Y < Val(YVal) Then MaxVal_Y = Val(YVal)
				If MinVal_Y > Val(YVal) Then MinVal_Y = Val(YVal)
				XVal = ""
			End If
		Next
		'Return by reference - the bounding box
		PolyBBox(1) = MinVal_X + ((MaxVal_X - MinVal_X) / 2) 'mid X
		PolyBBox(2) = MinVal_Y + ((MaxVal_Y - MinVal_Y) / 2) 'mid Y
		PolyBBox(3) = MinVal_X : PolyBBox(4) = MaxVal_X      'min/max X
		PolyBBox(5) = MinVal_Y : PolyBBox(6) = MaxVal_Y      'min/max Y
		Return 0
	End Function

	'Separates the transform part (left of "__") from the style part and
	'formats both
	Private Function SvgWriter.FormatStyle(ByVal Style As String, ByVal Xs As Integer = 0, ByVal Ys As Integer = 0, ByVal StyleFmt As UByte = 0) As String
		Dim As Integer Pos1
		Dim As UByte Part
		Dim As String TransF, Style1, TmpStr
		Pos1 = InStr(Style, "__")
		If Pos1 > 0 Then
			TransF = Mid(Style, 1, Pos1 - 1)          'transform part
			Style1 = Mid(Style, Pos1 + 2)             'style part
			Part = 1 : TmpStr = FormatStyle2(TransF, Xs, Ys, 1, Part)
		Else
			Style1 = Style
		End If
		Part = 2 : TmpStr &= FormatStyle2(Style1, Xs, Ys, StyleFmt, Part)
		Return TmpStr
	End Function

	'Formats the style (or the element attributes)
	Private Function SvgWriter.FormatStyle2(ByVal StyleSVG As String, ByVal Xs As Integer = 0, ByVal Ys As Integer = 0, ByVal StyleFmt As UByte = 1, ByVal Part As UByte = 0) As String
		Dim As String Chr1, TmpStr, Attr_Add, TranslateOriginPart
		Dim As Integer BrktL, StrLen, lp1, lp2, Pos1, PartCnt1
		Dim As String StylePart(20, 3), RotatePart, SkewXpart, SkewYpart, ScalePart, TranslatePart, MatrixPart
		If StyleSVG = "" Then Exit Function
		BrktL = 0 : PartCnt1 = 1
		Dim As Integer CSF1 = 1, CSF2 = 1
		'Find the comma separated values (ignoring commas inside brackets)
		StrLen = Len(StyleSVG)
		For lp1 = 1 To StrLen
			Chr1 = Mid(StyleSVG, lp1, 1)
			If Chr1 = "(" Then BrktL = lp1
			If Chr1 = ")" AndAlso BrktL > 0 Then BrktL = 0
			If (Chr1 = "," AndAlso BrktL = 0) Then CSF2 = lp1
			If lp1 = StrLen AndAlso Mid(StyleSVG, StrLen, 1) <> "," Then CSF2 = lp1 + 1

			If CSF2 > CSF1 Then
				TmpStr = Trim(Mid(StyleSVG, CSF1, CSF2 - CSF1))
				Pos1 = InStr(TmpStr, "=")
				If Pos1 > 0 Then
					StylePart(PartCnt1, 1) = LCase(Mid(TmpStr, 1, Pos1 - 1)) 'attribute name (lowercase)
					StylePart(PartCnt1, 2) = Mid(TmpStr, Pos1 + 1)           'value part
					TmpStr = ""
					PartCnt1 += 1
					CSF1 = CSF2 + 1
				End If
			End If
		Next

		If Part = 1 Then 'format the transform part
			If PartCnt1 < 1 Then Exit Function
			Attr_Add = ""
			For lp1 = 1 To PartCnt1 - 1
				'Remove value brackets
				Pos1 = InStr(StylePart(lp1, 2), "(")
				If Pos1 > 0 Then StylePart(lp1, 2) = Mid(StylePart(lp1, 2), 1, Pos1 - 1) & " " & Mid(StylePart(lp1, 2), Pos1 + 1)
				Pos1 = InStr(StylePart(lp1, 2), ")")
				If Pos1 > 0 Then StylePart(lp1, 2) = Mid(StylePart(lp1, 2), 1, Pos1 - 1) & " " & Mid(StylePart(lp1, 2), Pos1 + 1)
				StylePart(lp1, 2) = Trim(StylePart(lp1, 2))

				TmpStr = LCase(StylePart(lp1, 1))
				Select Case TmpStr
				Case Is = "scale"
					ScalePart = "translate(" & Str(Xs) & "," & Str(Ys) & ") " _
					& "scale(" & StylePart(lp1, 2) & ") " _
					& "translate(" & Str(-Xs) & "," & Str(-Ys) & ") "
				Case Is = "rotate"
					RotatePart = "rotate(" & StylePart(lp1, 2) & "," & Str(Xs) & "," & Str(Ys) & ") "
					If InStr(StylePart(lp1, 2), " ") OrElse InStr(StylePart(lp1, 2), ",") Then 'the rotate point is in the rotate value
						RotatePart = "rotate(" & StylePart(lp1, 2) & ") "
					End If
				Case Is = "skewx"
					SkewXpart = "skewX(" & StylePart(lp1, 2) & ") " 'must stay uppercase "X"
				Case Is = "skewy"
					SkewYpart = "skewY(" & StylePart(lp1, 2) & ") " 'must stay uppercase "Y" (the "(" was lost in the original)
				Case Is = "matrix"
					MatrixPart = "matrix(" & StylePart(lp1, 2) & ") "
				Case Is = "translate"
					TranslatePart = "translate(" & StylePart(lp1, 2) & ") "
				Case Is = "transform-origin"
					TranslateOriginPart = "transform-origin" & StylePart(lp1, 2) 'not working yet (kept from the original)
				Case Else 'non style attributes
					If StylePart(lp1, 1) = "rx" Then Attr_Add &= " rx=" & SVGW_DQ & Str(StylePart(lp1, 2)) & SVGW_DQ
					If StylePart(lp1, 1) = "ry" Then Attr_Add &= " ry=" & SVGW_DQ & Str(StylePart(lp1, 2)) & SVGW_DQ
				End Select
			Next
			'Concatenate in order [SVG transforms evaluate left <- right]
			TmpStr = ""
			TmpStr = TranslatePart & RotatePart & TranslateOriginPart & SkewXpart & SkewYpart & ScalePart & MatrixPart
			If TmpStr <> "" Then TmpStr = " transform=" & SVGW_DQ & Trim(TmpStr) & SVGW_DQ

			Return Attr_Add & TmpStr
		End If

		'Build the style string
		StyleSVG = "" : PartCnt1 -= 1
		For lp1 = 1 To PartCnt1
			'Allow brackets or "," in a dasharray value: (3,5) or (3 5) or 3 5
			Chr1 = "" : TmpStr = ""
			If InStr(StylePart(lp1, 1), "stroke-dasharray") AndAlso InStr(StylePart(lp1, 2), "(") Then
				For lp2 = 1 To Len(StylePart(lp1, 2))
					Chr1 = Mid(StylePart(lp1, 2), lp2, 1)
					If Chr1 = "," Then Chr1 = " "
					If Chr1 = ")" Then Exit For
					If Chr1 <> "(" Then TmpStr &= Chr1
				Next
				StylePart(lp1, 2) = TmpStr
			End If

			'Format the style
			Select Case StyleFmt
			Case 0 '[<g  >] group style format (each attribute on a newline)
				StyleSVG &= "   " & StylePart(lp1, 1) & "=""" & StylePart(lp1, 2) & """"
				If lp1 <> PartCnt1 Then StyleSVG &= SVGW_CRLF
			Case 1 '[: ;] style format
				If lp1 = 1 Then StyleSVG = " style="""
				StyleSVG &= StylePart(lp1, 1) & ":" & StylePart(lp1, 2)
				If lp1 <> PartCnt1 Then StyleSVG &= ";" Else StyleSVG &= """"
			Case 2 '[=" "] attribute format
				StyleSVG &= " " & StylePart(lp1, 1) & "=""" & StylePart(lp1, 2) & """"
			End Select
		Next
		Return StyleSVG
	End Function

	Private Constructor SvgWriter
	End Constructor

	Private Destructor SvgWriter
		If FFileNo <> 0 Then
			Close #FFileNo
			FFileNo = 0
		End If
		WDeAllocate(FFileName)
	End Destructor

End Namespace

#undef SVGW_CRLF
#undef SVGW_DQ
