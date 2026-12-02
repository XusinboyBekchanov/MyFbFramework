'###############################################################################
'#  SvgImage.bas                                                               #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of SvgImage (see SvgImage.bi).                              #
'###############################################################################

#include once "SvgImage.bi"

Namespace My.Sys.Drawing
	'=========================================================================
	' Intrinsic size: width, height and viewBox of the root <svg> element
	'=========================================================================
	Private Function SvgRootTag(ByRef SvgData As String) As String
		Dim As Long p = 1, e
		Do
			p = InStr(p, SvgData, "<svg")
			If p = 0 Then Return ""
			Dim As Long c = SvgData[p + 3]
			If c = 32 OrElse c = 9 OrElse c = 10 OrElse c = 13 OrElse c = 62 OrElse c = 47 Then Exit Do
			p += 4
		Loop
		e = InStr(p, SvgData, ">")
		If e = 0 Then e = Len(SvgData)
		Return Mid(SvgData, p, e - p + 1)
	End Function

	Private Function SvgAttr(ByRef Tag As String, ByRef AttrName As String) As String
		Dim As Long p = 1, k, q
		Do
			p = InStr(p, Tag, AttrName)
			If p = 0 Then Return ""
			Dim As Long c = IIf(p > 1, Tag[p - 2], 0)
			If (c = 32 OrElse c = 9 OrElse c = 10 OrElse c = 13) Then
				k = p + Len(AttrName) - 1
				Do While k < Len(Tag) AndAlso (Tag[k] = 32 OrElse Tag[k] = 9 OrElse Tag[k] = 10 OrElse Tag[k] = 13)
					k += 1
				Loop
				If k < Len(Tag) AndAlso Tag[k] = 61 Then
					k += 1
					Do While k < Len(Tag) AndAlso (Tag[k] = 32 OrElse Tag[k] = 9 OrElse Tag[k] = 10 OrElse Tag[k] = 13)
						k += 1
					Loop
					If k < Len(Tag) AndAlso (Tag[k] = 34 OrElse Tag[k] = 39) Then
						q = InStr(k + 2, Tag, Chr(Tag[k]))
						If q > 0 Then Return Trim(Mid(Tag, k + 2, q - k - 2))
					End If
				End If
			End If
			p += Len(AttrName)
		Loop
	End Function

	'A length in pixels, 0 for a percentage or a missing value
	Private Function SvgLength(ByRef Value As String, ByVal Dpi As Single) As Single
		If Len(Value) = 0 OrElse InStr(Value, "%") > 0 Then Return 0
		Dim As Single n = Val(Value)
		Dim As String sUnit = LCase(Right(Value, 2))
		Select Case sUnit
		Case "pt": n = n * Dpi / 72
		Case "pc": n = n * Dpi / 6
		Case "mm": n = n * Dpi / 25.4
		Case "cm": n = n * Dpi / 2.54
		Case "in": n = n * Dpi
		Case "em": n = n * 16
		Case "ex": n = n * 8
		End Select
		If n < 0 Then n = 0
		Return n
	End Function

	Private Sub SvgImage.ReadIntrinsicSize
		FWidth = 0
		FHeight = 0
		Dim As String sTag = SvgRootTag(FData)
		If Len(sTag) = 0 Then Exit Sub
		Dim As Single w = SvgLength(SvgAttr(sTag, "width"), FDpi), h = SvgLength(SvgAttr(sTag, "height"), FDpi)
		Dim As Single vbW, vbH
		Dim As String sVb = SvgAttr(sTag, "viewBox")
		If Len(sVb) Then
			For k As Long = 0 To Len(sVb) - 1
				If sVb[k] = 44 OrElse sVb[k] = 9 OrElse sVb[k] = 10 OrElse sVb[k] = 13 Then sVb[k] = 32
			Next
			Dim As Single nums(3)
			Dim As Long nCount = 0, p = 1, q
			sVb = Trim(sVb)
			Do While nCount < 4 AndAlso p <= Len(sVb)
				q = InStr(p, sVb, " ")
				If q = 0 Then q = Len(sVb) + 1
				If q > p Then
					nums(nCount) = Val(Mid(sVb, p, q - p))
					nCount += 1
				End If
				p = q + 1
			Loop
			If nCount = 4 AndAlso nums(2) > 0 AndAlso nums(3) > 0 Then
				vbW = nums(2)
				vbH = nums(3)
			End If
		End If
		If w > 0 AndAlso h > 0 Then
		ElseIf w > 0 AndAlso vbW > 0 Then
			h = w * vbH / vbW
		ElseIf h > 0 AndAlso vbH > 0 Then
			w = h * vbW / vbH
		Else
			w = vbW
			h = vbH
		End If
		FWidth = w
		FHeight = h
	End Sub

	Private Sub SvgImage.GetPlacement(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean, ByRef sScale As Single, ByRef dx As Single, ByRef dy As Single)
		If FWidth <= 0 OrElse FHeight <= 0 Then
			sScale = 1
			dx = 0
			dy = 0
			Exit Sub
		End If
		Dim As Single sx = nWidth / FWidth, sy = nHeight / FHeight
		If Stretch Then
			sScale = IIf(sx > sy, sx, sy)
		Else
			sScale = IIf(sx < sy, sx, sy)
		End If
		dx = (nWidth - FWidth * sScale) / 2
		dy = (nHeight - FHeight * sScale) / 2
	End Sub

	'=========================================================================
	' Windows: Direct2D SVG (loaded at run time)
	'=========================================================================
	#ifdef __USE_WINAPI__
		Type SvgFnCreateFactory As Function(ByVal FactoryType As Long, ByVal riid As Const GUID Ptr, ByVal pOptions As Any Ptr, ByVal ppFactory As Any Ptr Ptr) As HRESULT
		Type SvgFnCreateMemStream As Function(ByVal pInit As Const UByte Ptr, ByVal cbInit As ULong) As Any Ptr
		Type SvgFnQueryInterface As Function(ByVal pThis As Any Ptr, ByVal riid As Const GUID Ptr, ByVal ppv As Any Ptr Ptr) As HRESULT
		Type SvgFnRelease As Function(ByVal pThis As Any Ptr) As ULong
		Type SvgFnCreateDCRenderTarget As Function(ByVal pThis As Any Ptr, ByVal pProps As Any Ptr, ByVal ppTarget As Any Ptr Ptr) As HRESULT
		Type SvgFnBindDC As Function(ByVal pThis As Any Ptr, ByVal hDC As HDC, ByVal pRect As Const RECT Ptr) As HRESULT
		Type SvgFnSetTransform As Sub(ByVal pThis As Any Ptr, ByVal pMatrix As Const Single Ptr)
		Type SvgFnClear As Sub(ByVal pThis As Any Ptr, ByVal pColor As Const Single Ptr)
		Type SvgFnBeginDraw As Sub(ByVal pThis As Any Ptr)
		Type SvgFnEndDraw As Function(ByVal pThis As Any Ptr, ByVal pTag1 As Any Ptr, ByVal pTag2 As Any Ptr) As HRESULT
		'D2D1_SIZE_F by value: two floats in 8 bytes
		Type SvgFnCreateSvgDocument As Function(ByVal pThis As Any Ptr, ByVal pStream As Any Ptr, ByVal ViewportSize As ULongInt, ByVal ppDoc As Any Ptr Ptr) As HRESULT
		Type SvgFnDrawSvgDocument As Sub(ByVal pThis As Any Ptr, ByVal pDoc As Any Ptr)

		'Vtable slots: IUnknown 0-2, ID2D1Resource 3, ID2D1RenderTarget 4-56,
		'ID2D1DCRenderTarget 57, ID2D1DeviceContext 57-91, ...1 92-94,
		'...2 95-105, ...3 106-107, ...4 108-114, ...5 115-118
		Const SvgVtQueryInterface = 0
		Const SvgVtRelease = 2
		Const SvgVtCreateDCRenderTarget = 16
		Const SvgVtSetTransform = 30
		Const SvgVtClear = 47
		Const SvgVtBeginDraw = 48
		Const SvgVtEndDraw = 49
		Const SvgVtBindDC = 57
		Const SvgVtCreateSvgDocument = 115
		Const SvgVtDrawSvgDocument = 116

		#define SvgVt(pObj, nSlot) (CPtr(Any Ptr Ptr Ptr, pObj)[0][nSlot])

		Type SvgD2DRenderTargetProperties
			nType As Long
			nFormat As Long
			nAlphaMode As Long
			DpiX As Single
			DpiY As Single
			nUsage As Long
			nMinLevel As Long
		End Type

		Dim Shared As Any Ptr SvgD2DLib, SvgShlwapiLib, SvgD2DFactory
		Dim Shared As SvgFnCreateMemStream SvgCreateMemStream
		Dim Shared As Boolean SvgD2DTried

		Private Sub SvgReleaseCom(ByRef pObj As Any Ptr)
			If pObj <> 0 Then
				Cast(SvgFnRelease, SvgVt(pObj, SvgVtRelease))(pObj)
				pObj = 0
			End If
		End Sub

		Private Function SvgD2DReady() As Boolean
			If SvgD2DTried Then Return SvgD2DFactory <> 0 AndAlso SvgCreateMemStream <> 0
			SvgD2DTried = True
			SvgD2DLib = DyLibLoad("d2d1.dll")
			SvgShlwapiLib = DyLibLoad("shlwapi.dll")
			If SvgD2DLib = 0 OrElse SvgShlwapiLib = 0 Then Return False
			Dim As SvgFnCreateFactory pCreateFactory = Cast(SvgFnCreateFactory, DyLibSymbol(SvgD2DLib, "D2D1CreateFactory"))
			SvgCreateMemStream = Cast(SvgFnCreateMemStream, DyLibSymbol(SvgShlwapiLib, "SHCreateMemStream"))
			If pCreateFactory = 0 OrElse SvgCreateMemStream = 0 Then Return False
			'IID_ID2D1Factory {06152247-6F50-465A-9245-118BFD3B6007}, single threaded
			Static As GUID IID_Factory = Type(&H06152247, &H6F50, &H465A, {&H92, &H45, &H11, &H8B, &HFD, &H3B, &H60, &H07})
			If pCreateFactory(0, @IID_Factory, 0, @SvgD2DFactory) <> S_OK Then SvgD2DFactory = 0
			Return SvgD2DFactory <> 0
		End Function

		'Draws the document into the premultiplied 32bpp DIB selected in hMemDC
		Private Function SvgD2DDraw(ByRef SvgData As String, ByVal hMemDC As HDC, ByVal nWidth As Long, ByVal nHeight As Long, ByVal ViewW As Single, ByVal ViewH As Single, ByVal sScale As Single, ByVal dx As Single, ByVal dy As Single) As Boolean
			If Not SvgD2DReady() Then Return False
			'IID_ID2D1DeviceContext5 {7836D248-68CC-4DF6-B9E8-DE991BF62EB7}
			Static As GUID IID_DC5 = Type(&H7836D248, &H68CC, &H4DF6, {&HB9, &HE8, &HDE, &H99, &H1B, &HF6, &H2E, &HB7})
			Dim As SvgD2DRenderTargetProperties Props
			Props.nFormat = 87      'DXGI_FORMAT_B8G8R8A8_UNORM
			Props.nAlphaMode = 1    'D2D1_ALPHA_MODE_PREMULTIPLIED
			Props.DpiX = 96         'one DIP = one pixel
			Props.DpiY = 96
			Dim As Any Ptr pTarget, pDC5, pStream, pDoc
			Dim As Boolean bOk
			If Cast(SvgFnCreateDCRenderTarget, SvgVt(SvgD2DFactory, SvgVtCreateDCRenderTarget))(SvgD2DFactory, @Props, @pTarget) = S_OK Then
				Dim As RECT rc = Type(0, 0, nWidth, nHeight)
				If Cast(SvgFnBindDC, SvgVt(pTarget, SvgVtBindDC))(pTarget, hMemDC, @rc) = S_OK AndAlso _
					Cast(SvgFnQueryInterface, SvgVt(pTarget, SvgVtQueryInterface))(pTarget, @IID_DC5, @pDC5) = S_OK Then
					pStream = SvgCreateMemStream(Cast(Const UByte Ptr, StrPtr(SvgData)), Len(SvgData))
					If pStream <> 0 Then
						Dim As Single Viewport(1) = {ViewW, ViewH}
						If Cast(SvgFnCreateSvgDocument, SvgVt(pDC5, SvgVtCreateSvgDocument))(pDC5, pStream, *Cast(ULongInt Ptr, @Viewport(0)), @pDoc) = S_OK Then
							Dim As Single Transparent(3) = {0, 0, 0, 0}
							Dim As Single Matrix(5) = {sScale, 0, 0, sScale, dx, dy}
							Cast(SvgFnBeginDraw, SvgVt(pDC5, SvgVtBeginDraw))(pDC5)
							Cast(SvgFnClear, SvgVt(pDC5, SvgVtClear))(pDC5, @Transparent(0))
							Cast(SvgFnSetTransform, SvgVt(pDC5, SvgVtSetTransform))(pDC5, @Matrix(0))
							Cast(SvgFnDrawSvgDocument, SvgVt(pDC5, SvgVtDrawSvgDocument))(pDC5, pDoc)
							bOk = Cast(SvgFnEndDraw, SvgVt(pDC5, SvgVtEndDraw))(pDC5, 0, 0) = S_OK
						End If
					End If
				End If
			End If
			SvgReleaseCom pDoc
			SvgReleaseCom pStream
			SvgReleaseCom pDC5
			SvgReleaseCom pTarget
			Return bOk
		End Function

		Private Sub SvgImage.FreeHBitmapCache
			If FHBitmap Then DeleteObject(FHBitmap)
			FHBitmap = 0
			FHBBits = 0
			FHBWidth = 0
			FHBHeight = 0
		End Sub

		Private Sub SvgImage.DetachHBitmap
			FHBitmap = 0
			FHBBits = 0
			FHBWidth = 0
			FHBHeight = 0
		End Sub

		Private Function SvgImage.RenderToHBitmap(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As HBITMAP
			If Len(FData) = 0 OrElse nWidth < 1 OrElse nHeight < 1 Then Return 0
			If FHBitmap <> 0 AndAlso FHBWidth = nWidth AndAlso FHBHeight = nHeight AndAlso CLng(FHBStretch) = CLng(Stretch) Then Return FHBitmap
			FreeHBitmapCache
			Dim As BITMAPINFO bmi
			bmi.bmiHeader.biSize = SizeOf(BITMAPINFOHEADER)
			bmi.bmiHeader.biWidth = nWidth
			bmi.bmiHeader.biHeight = -nHeight   'top-down
			bmi.bmiHeader.biPlanes = 1
			bmi.bmiHeader.biBitCount = 32
			bmi.bmiHeader.biCompression = BI_RGB
			Dim As Any Ptr pBits
			Dim As HBITMAP hbm = CreateDIBSection(0, @bmi, DIB_RGB_COLORS, @pBits, 0, 0)
			If hbm = 0 OrElse pBits = 0 Then Return 0
			Dim As HDC hMemDC = CreateCompatibleDC(0)
			Dim As HGDIOBJ hOld = SelectObject(hMemDC, hbm)
			Dim As Single sScale, dx, dy
			GetPlacement nWidth, nHeight, Stretch, sScale, dx, dy
			Dim As Single ViewW = FWidth, ViewH = FHeight
			If ViewW <= 0 OrElse ViewH <= 0 Then
				ViewW = nWidth
				ViewH = nHeight
			End If
			Dim As Boolean bOk = SvgD2DDraw(FData, hMemDC, nWidth, nHeight, ViewW, ViewH, sScale, dx, dy)
			SelectObject(hMemDC, hOld)
			DeleteDC(hMemDC)
			If Not bOk Then
				DeleteObject(hbm)
				Return 0
			End If
			GdiFlush
			FHBitmap = hbm
			FHBBits = pBits
			FHBWidth = nWidth
			FHBHeight = nHeight
			FHBStretch = Stretch
			Return FHBitmap
		End Function
	#endif

	'=========================================================================
	' Linux: GdkPixbuf (the SVG loader of librsvg)
	'=========================================================================
	#ifdef __USE_GTK__
		Private Sub SvgImage.FreePixbufCache
			If FPixbuf Then g_object_unref(FPixbuf)
			FPixbuf = 0
			FPBWidth = 0
			FPBHeight = 0
		End Sub

		'The document rendered at nWidth x nHeight (a new reference, 0 on failure)
		Private Function SvgLoadPixbuf(ByRef SvgData As String, ByVal nWidth As Long, ByVal nHeight As Long) As GdkPixbuf Ptr
			Dim As GError Ptr pError
			Dim As GdkPixbufLoader Ptr pLoader = gdk_pixbuf_loader_new_with_mime_type("image/svg+xml", @pError)
			If pLoader = 0 Then
				If pError Then g_error_free(pError)
				Return 0
			End If
			gdk_pixbuf_loader_set_size(pLoader, nWidth, nHeight)
			Dim As GdkPixbuf Ptr pResult
			If gdk_pixbuf_loader_write(pLoader, Cast(Const guchar Ptr, StrPtr(SvgData)), Len(SvgData), @pError) Then
				If gdk_pixbuf_loader_close(pLoader, @pError) Then
					pResult = gdk_pixbuf_loader_get_pixbuf(pLoader)
					If pResult Then g_object_ref(pResult)
				End If
			Else
				gdk_pixbuf_loader_close(pLoader, NULL)
			End If
			If pError Then g_error_free(pError)
			g_object_unref(pLoader)
			Return pResult
		End Function

		Private Function SvgImage.RenderToPixbuf(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As GdkPixbuf Ptr
			If Len(FData) = 0 OrElse nWidth < 1 OrElse nHeight < 1 Then Return 0
			If FPixbuf <> 0 AndAlso FPBWidth = nWidth AndAlso FPBHeight = nHeight AndAlso CLng(FPBStretch) = CLng(Stretch) Then Return FPixbuf
			FreePixbufCache
			Dim As Single sScale, dx, dy
			GetPlacement nWidth, nHeight, Stretch, sScale, dx, dy
			Dim As Long nImgW = nWidth, nImgH = nHeight
			If FWidth > 0 AndAlso FHeight > 0 Then
				nImgW = CLng(FWidth * sScale)
				nImgH = CLng(FHeight * sScale)
				If nImgW < 1 Then nImgW = 1
				If nImgH < 1 Then nImgH = 1
			End If
			Dim As GdkPixbuf Ptr pImg = SvgLoadPixbuf(FData, nImgW, nImgH)
			If pImg = 0 Then Return 0
			Dim As GdkPixbuf Ptr pOut = gdk_pixbuf_new(GDK_COLORSPACE_RGB, True, 8, nWidth, nHeight)
			If pOut = 0 Then
				g_object_unref(pImg)
				Return 0
			End If
			gdk_pixbuf_fill(pOut, 0)
			'Copy the part of the picture that falls inside the area
			Dim As Long ox = CLng(dx), oy = CLng(dy)
			Dim As Long nSrcX = IIf(ox < 0, -ox, 0), nSrcY = IIf(oy < 0, -oy, 0)
			Dim As Long nDstX = IIf(ox > 0, ox, 0), nDstY = IIf(oy > 0, oy, 0)
			Dim As Long nCopyW = gdk_pixbuf_get_width(pImg) - nSrcX, nCopyH = gdk_pixbuf_get_height(pImg) - nSrcY
			If nCopyW > nWidth - nDstX Then nCopyW = nWidth - nDstX
			If nCopyH > nHeight - nDstY Then nCopyH = nHeight - nDstY
			If gdk_pixbuf_get_has_alpha(pImg) Then
				If nCopyW > 0 AndAlso nCopyH > 0 Then gdk_pixbuf_copy_area(pImg, nSrcX, nSrcY, nCopyW, nCopyH, pOut, nDstX, nDstY)
			ElseIf nCopyW > 0 AndAlso nCopyH > 0 Then
				gdk_pixbuf_composite(pImg, pOut, nDstX, nDstY, nCopyW, nCopyH, nDstX - nSrcX, nDstY - nSrcY, 1, 1, GDK_INTERP_NEAREST, 255)
			End If
			g_object_unref(pImg)
			FPixbuf = pOut
			FPBWidth = nWidth
			FPBHeight = nHeight
			FPBStretch = Stretch
			Return FPixbuf
		End Function
	#endif

	'=========================================================================
	' Common
	'=========================================================================
	#ifndef ReadProperty_Off
		Private Function SvgImage.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "dpi": Return @FDpi
			Case "width": Return @FWidth
			Case "height": Return @FHeight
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
		Return FWidth
	End Property

	Private Property SvgImage.Height As Single
		Return FHeight
	End Property

	Private Property SvgImage.Dpi As Single
		Return FDpi
	End Property

	Private Property SvgImage.Dpi(Value As Single)
		If Value <= 0 Then Value = 96
		If Value <> FDpi Then
			FDpi = Value
			ReadIntrinsicSize
			FreeCaches
		End If
	End Property

	Private Property SvgImage.Loaded As Boolean
		Return Len(FData) > 0
	End Property

	Private Function SvgImage.LoadFromFile(ByRef FileName As WString) As Boolean
		Dim As Long fileNo = FreeFile
		If Open(FileName For Binary Access Read As #fileNo) Then
			Free
			Return False
		End If
		Dim As Long fileSize = LOF(fileNo)
		Dim As String svgData
		If fileSize > 0 Then
			svgData = String(fileSize, 0)
			Get #fileNo, , svgData
		End If
		Close #fileNo
		Return LoadFromString(svgData)
	End Function

	Private Function SvgImage.LoadFromString(ByRef SvgData As String) As Boolean
		Free
		If Len(SvgRootTag(SvgData)) = 0 Then Return False
		FData = SvgData
		ReadIntrinsicSize
		Return True
	End Function

	Private Sub SvgImage.FreeImgCache
		If FImgRGBA Then _Deallocate(FImgRGBA)
		FImgRGBA = 0
		FImgWidth = 0
		FImgHeight = 0
	End Sub

	Private Function SvgImage.DataURL() As String
		If Len(FData) = 0 Then Return ""
		'Only the characters which need no quoting in a URL, in an HTML attribute
		'and in a CSS url('') stay as they are
		Dim As String sOut = "data:image/svg+xml;charset=utf-8,"
		Dim As Long c, nStart = 0, k = 0, nLen = Len(FData)
		Do While k < nLen
			c = FData[k]
			Select Case c
			Case 48 To 57, 65 To 90, 97 To 122, 45, 46, 95, 126, 33, 42, 47, 58, 59, 61, 44, 63, 64
				k += 1
			Case Else
				If k > nStart Then sOut &= Mid(FData, nStart + 1, k - nStart)
				sOut &= "%" & Hex(c, 2)
				k += 1
				nStart = k
			End Select
		Loop
		If k > nStart Then sOut &= Mid(FData, nStart + 1, k - nStart)
		Return sOut
	End Function

	Private Function SvgImage.Render(nWidth As Long, nHeight As Long, ByVal Stretch As Boolean = False) As UByte Ptr
		If Len(FData) = 0 OrElse nWidth < 1 OrElse nHeight < 1 Then Return 0
		If FImgRGBA <> 0 AndAlso FImgWidth = nWidth AndAlso FImgHeight = nHeight AndAlso CLng(FImgStretch) = CLng(Stretch) Then Return FImgRGBA
		FreeImgCache
		#ifdef __USE_WINAPI__
			If RenderToHBitmap(nWidth, nHeight, Stretch) = 0 Then Return 0
			FImgRGBA = _Allocate(nWidth * nHeight * 4)
			If FImgRGBA = 0 Then Return 0
			'Premultiplied BGRA -> straight RGBA
			Dim As UByte Ptr pSrc = FHBBits, pDst = FImgRGBA
			Dim As Long a
			For k As Long = 0 To nWidth * nHeight - 1
				a = pSrc[3]
				If a = 0 Then
					pDst[0] = 0: pDst[1] = 0: pDst[2] = 0
				ElseIf a = 255 Then
					pDst[0] = pSrc[2]: pDst[1] = pSrc[1]: pDst[2] = pSrc[0]
				Else
					pDst[0] = (pSrc[2] * 255 + a \ 2) \ a
					pDst[1] = (pSrc[1] * 255 + a \ 2) \ a
					pDst[2] = (pSrc[0] * 255 + a \ 2) \ a
				End If
				pDst[3] = a
				pSrc += 4
				pDst += 4
			Next
		#elseif defined(__USE_GTK__)
			Dim As GdkPixbuf Ptr pb = RenderToPixbuf(nWidth, nHeight, Stretch)
			If pb = 0 Then Return 0
			FImgRGBA = _Allocate(nWidth * nHeight * 4)
			If FImgRGBA = 0 Then Return 0
			Dim As Long nStride = gdk_pixbuf_get_rowstride(pb)
			Dim As UByte Ptr pPixels = gdk_pixbuf_get_pixels(pb)
			For y As Long = 0 To nHeight - 1
				Fb_MemCopy(FImgRGBA[y * nWidth * 4], pPixels[y * nStride], nWidth * 4)
			Next
		#else
			Return 0
		#endif
		FImgWidth = nWidth
		FImgHeight = nHeight
		FImgStretch = Stretch
		Return FImgRGBA
	End Function

	Private Sub SvgImage.FreeCaches
		FreeImgCache
		#ifdef __USE_WINAPI__
			FreeHBitmapCache
		#elseif defined(__USE_GTK__)
			FreePixbufCache
		#endif
	End Sub

	Private Sub SvgImage.Free
		FreeCaches
		FData = ""
		FWidth = 0
		FHeight = 0
	End Sub

	Private Constructor SvgImage
		WLet(FClassName, "SvgImage")
		FDpi = 96
	End Constructor

	Private Destructor SvgImage
		FreeCaches
	End Destructor
End Namespace
