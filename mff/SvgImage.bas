'###############################################################################
'#  SvgImage.bas                                                               #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of SvgImage (see SvgImage.bi).                              #
'###############################################################################

#include once "SvgImage.bi"

Namespace My.Sys.Drawing
	
	#ifndef ReadProperty_Off
		Private Function SvgImage.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "dpi": Return @FDpi
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function SvgImage.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "dpi": If Value <> 0 Then This.Dpi = *Cast(Single Ptr, Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	Private Property SvgImage.Width As Single
		If FSvg = 0 Then Return 0
		If FSvg->width > 0 Then Return FSvg->width
		Return FIntrinsicW
	End Property
	
	Private Property SvgImage.Height As Single
		If FSvg = 0 Then Return 0
		If FSvg->height > 0 Then Return FSvg->height
		Return FIntrinsicH
	End Property
	
	Private Property SvgImage.Dpi As Single
		Return FDpi
	End Property
	
	Private Property SvgImage.Dpi(Value As Single)
		If Value > 0 Then
			FDpi = Value
			'The DPI is baked into the parsed coordinates: a change takes
			'effect with the next Load*
		End If
	End Property
	
	Private Property SvgImage.Loaded As Boolean
		Return FSvg <> 0
	End Property
	
	Private Sub SvgImage.FreeImgCache
		If FImgRGBA Then
			Deallocate(FImgRGBA)
			FImgRGBA = 0
		End If
		FImgWidth = 0
		FImgHeight = 0
		FImgStretch = False
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub SvgImage.FreeHBitmapCache
			If FHBitmap Then
				DeleteObject(FHBitmap)
				FHBitmap = 0
			End If
			FHBWidth = 0
			FHBHeight = 0
			FHBStretch = False
		End Sub
	#endif
	
	Private Sub SvgImage.ClearParsed
		If FSvg Then
			nsvgDelete(FSvg)
			FSvg = 0
		End If
		FIntrinsicW = 0
		FIntrinsicH = 0
	End Sub
	
	'Union of the visible shapes' tight bounds - the usable extent of
	'viewBox-only files that carry no width/height on their root element
	Private Function SvgImage.SvgContentBounds(ByRef nMinX As Single, ByRef nMinY As Single, ByRef nW As Single, ByRef nH As Single) As Boolean
		nMinX = 0: nMinY = 0: nW = 0: nH = 0
		If FSvg = 0 Then Return False
		Dim As Boolean HasBounds = False
		Dim As Single MaxX = 0, MaxY = 0
		Dim As NSVGshape Ptr pShape = FSvg->shapes
		While pShape
			If (pShape->flags And NSVG_FLAGS_VISIBLE) <> 0 Then
				If HasBounds = False Then
					nMinX = pShape->bounds(0)
					nMinY = pShape->bounds(1)
					MaxX = pShape->bounds(2)
					MaxY = pShape->bounds(3)
					HasBounds = True
				Else
					If pShape->bounds(0) < nMinX Then nMinX = pShape->bounds(0)
					If pShape->bounds(1) < nMinY Then nMinY = pShape->bounds(1)
					If pShape->bounds(2) > MaxX Then MaxX = pShape->bounds(2)
					If pShape->bounds(3) > MaxY Then MaxY = pShape->bounds(3)
				End If
			End If
			pShape = pShape->Next_
		Wend
		If HasBounds = False Then Return False
		nW = MaxX - nMinX
		nH = MaxY - nMinY
		Return nW > 0 AndAlso nH > 0
	End Function
	
	Private Function SvgImage.LoadFromFile(ByRef FileName As WString) As Boolean
		'Read the raw bytes with the FB runtime: the path keeps its unicode
		'characters (nsvgParseFromFile would only take an ANSI path).
		Dim As Long fileNo = FreeFile
		If Open(FileName For Binary Access Read As #fileNo) Then Return False
		Dim As Long fileSize = LOF(fileNo)
		If fileSize <= 0 Then
			Close #fileNo
			Return False
		End If
		Dim As String svgData = String(fileSize, 0)
		Get #fileNo, , svgData
		Close #fileNo
		Return LoadFromString(svgData)
	End Function
	
	Private Function SvgImage.LoadFromString(ByRef SvgData As String) As Boolean
		ClearParsed
		FreeImgCache
		#ifdef __USE_WINAPI__
			FreeHBitmapCache
		#endif
		If Len(SvgData) = 0 Then Return False
		'nsvgParse modifies the buffer - hand it a private NUL terminated copy
		Dim As ZString Ptr buf = CAllocate(Len(SvgData) + 1)
		memcpy(buf, StrPtr(SvgData), Len(SvgData))
		FSvg = nsvgParse(buf, "px", FDpi)
		Deallocate(buf)
		'ViewBox-only file (no width/height on the root): remember the drawn
		'content extent so Width/Height and the rasterizer have a size to work with
		FIntrinsicW = 0
		FIntrinsicH = 0
		If FSvg AndAlso (FSvg->width <= 0 OrElse FSvg->height <= 0) Then
			Dim As Single MinX, MinY
			If SvgContentBounds(MinX, MinY, FIntrinsicW, FIntrinsicH) = False Then
				FIntrinsicW = 0
				FIntrinsicH = 0
			End If
		End If
		Return FSvg <> 0
	End Function
	
	Private Function SvgImage.FillRasterCache(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean) As Boolean
		If FSvg = 0 Then Return False
		If nWidth < 1 OrElse nHeight < 1 Then Return False
		If FImgRGBA Then
			If CBool(FImgWidth = nWidth) AndAlso CBool(FImgHeight = nHeight) AndAlso CBool(FImgStretch = Stretch) Then
				Return True
			End If
		End If
		FreeImgCache
		If FRast = 0 Then FRast = nsvgCreateRasterizer()
		If FRast = 0 Then Return False
		'Rasterize extent: the svg root size, or - for viewBox-only files
		'(no width/height on the root, the common icon pattern) - the drawn
		'content extent, shifted so the shapes land in the buffer
		Dim As Single ImgW = FSvg->width, ImgH = FSvg->height
		Dim As Single ContX = 0, ContY = 0 'content origin (0 for sized files)
		If ImgW <= 0 OrElse ImgH <= 0 Then
			Dim As Single MinX, MinY
			If SvgContentBounds(MinX, MinY, ImgW, ImgH) = False Then Return False
			ContX = MinX
			ContY = MinY
		End If
		'Aspect handling: meet (fit + center) or cover (fill + center crop)
		Dim As Single scale, offX, offY
		Dim As Single scaleX = nWidth / ImgW
		Dim As Single scaleY = nHeight / ImgH
		If Stretch Then
			scale = IIf(scaleX > scaleY, scaleX, scaleY)
		Else
			scale = IIf(scaleX < scaleY, scaleX, scaleY)
		End If
		offX = (nWidth - ImgW * scale) / 2 - ContX * scale
		offY = (nHeight - ImgH * scale) / 2 - ContY * scale
		FImgRGBA = CAllocate(nWidth * nHeight * 4)
		nsvgRasterize(FRast, FSvg, offX, offY, scale, FImgRGBA, nWidth, nHeight, nWidth * 4)
		FImgWidth = nWidth
		FImgHeight = nHeight
		FImgStretch = Stretch
		Return True
	End Function
	
	Private Function SvgImage.Render(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As UByte Ptr
		If FillRasterCache(nWidth, nHeight, Stretch) Then
			Return FImgRGBA
		End If
		Return 0
	End Function
	
	#ifdef __USE_WINAPI__
		Private Function SvgImage.RenderToHBitmap(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As HBITMAP
			If FSvg = 0 Then Return 0
			If nWidth < 1 OrElse nHeight < 1 Then Return 0
			If FHBitmap Then
				If CBool(FHBWidth = nWidth) AndAlso CBool(FHBHeight = nHeight) AndAlso CBool(FHBStretch = Stretch) Then
					Return FHBitmap
				End If
			End If
			FreeHBitmapCache
			If Not FillRasterCache(nWidth, nHeight, Stretch) Then Return 0
			'Build a top-down 32bpp DIB, premultiplying alpha for AlphaBlend
			Dim As BITMAPINFO bi
			bi.bmiHeader.biSize        = SizeOf(BITMAPINFOHEADER)
			bi.bmiHeader.biWidth       = nWidth
			bi.bmiHeader.biHeight      = -nHeight    'top-down
			bi.bmiHeader.biPlanes      = 1
			bi.bmiHeader.biBitCount    = 32
			bi.bmiHeader.biCompression = BI_RGB
			Dim As Any Ptr bits = 0
			Dim As HBITMAP hBmp = CreateDIBSection(0, @bi, DIB_RGB_COLORS, @bits, 0, 0)
			If hBmp = 0 OrElse bits = 0 Then Return 0
			'NanoSVG RGBA -> DIB BGRA premultiplied
			Dim As UByte Ptr srcPx = FImgRGBA
			Dim As UByte Ptr dstPx = Cast(UByte Ptr, bits)
			For py As Long = 0 To nHeight - 1
				For px As Long = 0 To nWidth - 1
					Dim As UInteger alphaValue = srcPx[3]
					dstPx[0] = srcPx[2] * alphaValue \ 255   'B
					dstPx[1] = srcPx[1] * alphaValue \ 255   'G
					dstPx[2] = srcPx[0] * alphaValue \ 255   'R
					dstPx[3] = alphaValue                    'A
					srcPx += 4
					dstPx += 4
				Next
			Next
			FHBitmap = hBmp
			FHBWidth = nWidth
			FHBHeight = nHeight
			FHBStretch = Stretch
			Return FHBitmap
		End Function
		
		Private Sub SvgImage.DetachHBitmap
			'BitmapType took the RenderToHBitmap result into its own Handle and
			'frees it with DeleteObject: forget the cache (without deleting) so
			'the next render creates a new bitmap
			FHBitmap = 0
			FHBWidth = 0
			FHBHeight = 0
			FHBStretch = False
		End Sub
	#endif
	
	Private Sub SvgImage.FreeCaches
		'Rendered caches only: the parsed SVG stays usable for a Render of
		'another size without re-parsing
		FreeImgCache
		#ifdef __USE_WINAPI__
			FreeHBitmapCache
		#endif
	End Sub
	
	Private Sub SvgImage.Free
		ClearParsed
		FreeImgCache
		#ifdef __USE_WINAPI__
			FreeHBitmapCache
		#endif
	End Sub
	
	Private Constructor SvgImage
		FDpi = 96
	End Constructor
	
	Private Destructor SvgImage
		ClearParsed
		FreeImgCache
		#ifdef __USE_WINAPI__
			FreeHBitmapCache
		#endif
		If FRast Then
			nsvgDeleteRasterizer(FRast)
			FRast = 0
		End If
	End Destructor
	
End Namespace
