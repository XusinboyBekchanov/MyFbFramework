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

#include once "Graphic.bi"

Namespace My.Sys.Drawing
	#ifndef ReadProperty_Off
		Private Function GraphicType.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "bitmap": Return @Bitmap
			Case "icon": Return @Icon
			Case "cursor": Return @Cursor
			Case "image": Return Image
			Case "imagetype": Return @ImageType
			Case "stretchimage": Return @StretchImage
			Case "centerimage": Return @CenterImage
			Case "visible": Return @Visible
			Case "scalefactor": Return @ScaleFactor
			Case "startx": Return @StartX
			Case "starty": Return @StartY
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function GraphicType.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value <> 0 Then
				Select Case LCase(PropertyName)
				Case "bitmap": This.Bitmap = QWString(Value)
				Case "icon": This.Icon = QWString(Value)
				Case "cursor": This.Cursor = QWString(Value)
				Case "image": This.Image = Value
				Case "imagetype": This.ImageType = *Cast(ImageTypes Ptr, Value)
				Case "stretchimage": This.StretchImage = *Cast(StretchMode Ptr, Value)
				Case "centerimage": This.CenterImage = QBoolean(Value)
				Case "visible": This.Visible = QBoolean(Value)
				Case "scalefactor": This.ScaleFactor = QDouble(Value)
				Case "startx": This.StartX = QInteger(Value)
				Case "starty": This.StartY = QInteger(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif

	#ifdef __USE_WINAPI__
		'Frees the scaled display cache (called when the source image, the stretch
		'mode or the destination size changes, and from the destructor)
		Private Sub GraphicType.InvalidateDisplayCache()
			If FCacheBmp Then
				If FCacheDC Then
					SelectObject FCacheDC, FCacheOldBmp
					DeleteDC FCacheDC
					FCacheDC = 0
				End If
				DeleteObject FCacheBmp
				FCacheBmp = 0
			End If
			FCacheOldBmp = 0
			FCacheBits = 0
			FCacheW = 0
			FCacheH = 0
			FCacheSrc = 0
		End Sub

		'True when the source bitmap really uses its alpha channel (PNG with
		'transparency): such images keep the exact per-pixel-blend drawing path
		'(no cache). The scan result is remembered per source handle: the scan
		'runs once per loaded image, not on every repaint or resize.
		Private Function GraphicType.SourceHasAlpha(hBmp As HBITMAP) As Boolean
			If FAlphaCheckedSrc = hBmp Then Return FSrcHasAlpha
			FAlphaCheckedSrc = hBmp
			FSrcHasAlpha = False
			Dim As ..BITMAP bm '.. : the Win32 type, not the ImageTypes.Bitmap member of this namespace
			If hBmp = 0 Then Return False
			If GetObject(hBmp, SizeOf(..BITMAP), @bm) = 0 Then Return False
			If bm.bmBitsPixel <> 32 Then Return False 'no alpha channel: 24bpp and less
			If Bitmap.pImage <> 0 Then
				Dim As GpRect rc
				rc.X = 0: rc.Y = 0: rc.Width = bm.bmWidth: rc.Height = bm.bmHeight
				Dim As BitmapData bd
				Dim As Integer PF32ARGB = &H26200A 'PixelFormat32bppARGB
				'ImageLockModeRead = 1
				If GdipBitmapLockBits(Cast(GpBitmap Ptr, Bitmap.pImage), @rc, 1 _
					, PF32ARGB, @bd) = 0 Then 'Ok
					Dim As UByte Ptr pRow = bd.Scan0
					For y As Integer = 0 To bm.bmHeight - 1
						Dim As UByte Ptr p = pRow + y * bd.Stride
						For x As Integer = 0 To bm.bmWidth - 1
							If p[x * 4 + 3] <> 255 Then FSrcHasAlpha = True: Exit For
						Next
						If FSrcHasAlpha Then Exit For
					Next
					GdipBitmapUnlockBits(Cast(GpBitmap Ptr, Bitmap.pImage), @bd)
				Else
					FSrcHasAlpha = True 'cannot inspect: assume alpha to stay visually correct
				End If
			Else
				'HBITMAP without a GDI+ image (e.g. a DIB section made in code): GetDIBits
				Dim As HDC ScrDC = GetDC(0)
				Dim As ..BITMAPINFO bi
				bi.bmiHeader.biSize = SizeOf(..BITMAPINFOHEADER)
				bi.bmiHeader.biWidth = bm.bmWidth
				bi.bmiHeader.biHeight = -bm.bmHeight 'top-down: the rows scan in order
				bi.bmiHeader.biPlanes = 1
				bi.bmiHeader.biBitCount = 32
				bi.bmiHeader.biCompression = BI_RGB
				Dim As UByte Ptr bits = CAllocate(bm.bmWidth * bm.bmHeight * 4)
				If bits = 0 Then
					FSrcHasAlpha = True 'not enough memory to inspect: assume alpha
				ElseIf GetDIBits(ScrDC, hBmp, 0, bm.bmHeight, bits, @bi, DIB_RGB_COLORS) <> 0 Then
					Dim As Integer StrideI = bm.bmWidth * 4
					For y As Integer = 0 To bm.bmHeight - 1
						Dim As UByte Ptr p = bits + y * StrideI
						For x As Integer = 0 To bm.bmWidth - 1
							If p[x * 4 + 3] <> 255 Then FSrcHasAlpha = True: Exit For
						Next
						If FSrcHasAlpha Then Exit For
					Next
				Else
					FSrcHasAlpha = True
				End If
				If bits Then DeAllocate(bits)
				ReleaseDC 0, ScrDC
			End If
			Return FSrcHasAlpha
		End Function

		'Builds the cache: the source image scaled ONCE to W x H into a 32bpp DIB
		'section (opaque images only, see SourceHasAlpha). GDI+ gives the same
		'HighQualityBicubic quality the direct drawing path uses; the plain GDI
		'fallback applies when no GDI+ image is available.
		Private Sub GraphicType.UpdateDisplayCache(W As Integer, H As Integer)
			InvalidateDisplayCache()
			If W <= 0 OrElse H <= 0 Then Exit Sub
			Dim As ..BITMAPINFO bi
			bi.bmiHeader.biSize = SizeOf(..BITMAPINFOHEADER)
			bi.bmiHeader.biWidth = W
			bi.bmiHeader.biHeight = -H 'top-down
			bi.bmiHeader.biPlanes = 1
			bi.bmiHeader.biBitCount = 32
			bi.bmiHeader.biCompression = BI_RGB
			FCacheBmp = CreateDIBSection(0, @bi, DIB_RGB_COLORS, @FCacheBits, 0, 0)
			If FCacheBmp = 0 Then Exit Sub
			FCacheDC = CreateCompatibleDC(0)
			If FCacheDC = 0 Then InvalidateDisplayCache(): Exit Sub
			FCacheOldBmp = SelectObject(FCacheDC, FCacheBmp)
			Dim As Boolean Drawn = False
			If Bitmap.pImage <> 0 Then
				Dim As GpGraphics Ptr gp
				If GdipCreateFromHDC(FCacheDC, @gp) = 0 AndAlso gp <> 0 Then 'Ok
					GdipSetInterpolationMode(gp, 7) 'InterpolationModeHighQualityBicubic, like Canvas.SetHandle
					'UnitPixel = 2
					If GdipDrawImageRectRect(gp, Bitmap.pImage _
						, 0.0, 0.0, CSng(W), CSng(H) _
						, 0.0, 0.0, CSng(Bitmap.Width), CSng(Bitmap.Height) _
						, 2 _
						, 0, 0, 0) = 0 Then Drawn = True 'Ok
					GdipDeleteGraphics(gp)
				End If
			End If
			If Drawn = False Then
				Dim As HDC hSrcDC = CreateCompatibleDC(FCacheDC)
				Dim As HBITMAP hOldSrc = SelectObject(hSrcDC, Bitmap.Handle)
				SetStretchBltMode(FCacheDC, HALFTONE)
				StretchBlt(FCacheDC, 0, 0, W, H, hSrcDC, 0, 0, Bitmap.Width, Bitmap.Height, SRCCOPY)
				SelectObject(hSrcDC, hOldSrc)
				DeleteDC(hSrcDC)
			End If
			FCacheW = W
			FCacheH = H
			FCacheSrc = Bitmap.Handle
			FCacheMode = CInt(StretchImage)
		End Sub
	#elseif defined(__USE_GTK__)
		Private Sub GraphicType.InvalidateDisplayCache()
			If FCachePixbuf Then g_object_unref(FCachePixbuf)
			FCachePixbuf = 0
			FCacheW = 0
			FCacheH = 0
			FCacheSrc = 0
		End Sub

		Private Sub GraphicType.UpdateDisplayCache(W As Integer, H As Integer)
			InvalidateDisplayCache()
			If W <= 0 OrElse H <= 0 OrElse Bitmap.Handle = 0 Then Exit Sub
			FCachePixbuf = gdk_pixbuf_scale_simple(Bitmap.Handle, W, H, GDK_INTERP_BILINEAR)
			If FCachePixbuf Then
				FCacheW = W
				FCacheH = H
				FCacheSrc = Bitmap.Handle
				FCacheMode = CInt(StretchImage)
			End If
		End Sub
	#else
		Private Sub GraphicType.InvalidateDisplayCache()
		End Sub
	#endif

	'Draws the image on the canvas of the Ctrl, at the place the
	'StretchImage/CenterImage/ScaleFactor/StartX/StartY properties define.
	'ClipX/Y/W/H (optional, in control pixels) limit the drawing to the dirty
	'rectangle: with the cache the call becomes a BitBlt of the dirty part only.
	Private Sub GraphicType.Draw(ClipX As Integer = 0, ClipY As Integer = 0, ClipW As Integer = 0, ClipH As Integer = 0)
		If Ctrl = 0 OrElse Visible = False Then Return
		#ifdef __USE_WINAPI__
			If Bitmap.Handle = 0 Then Return
		#endif
		Dim As Double destX = StartX, destY = StartY, destW, destH
		Select Case StretchImage
		Case StretchMode.smNone
			'The natural size is the design size: scaled with the scale of
			'the monitor (the raw pixels would show half as big on a 200% one)
			destW = ScaleX(Bitmap.Width)
			destH = ScaleY(Bitmap.Height)
		Case StretchMode.smStretch
			destW = ScaleX(Ctrl->Width) * ScaleFactor
			destH = ScaleY(Ctrl->Height) * ScaleFactor
		Case Else 'StretchMode.smStretchProportional
			Dim As Double imgWidth = Bitmap.Width
			Dim As Double imgHeight = Bitmap.Height
			Dim As Double PicBoxWidth = ScaleX(Ctrl->Width) * ScaleFactor
			Dim As Double PicBoxHeight = ScaleY(Ctrl->Height) * ScaleFactor
			Dim As Double img_ratio = imgWidth / imgHeight
			Dim As Double PicBox_ratio = PicBoxWidth / PicBoxHeight
			If (PicBox_ratio >= img_ratio) Then
				imgHeight = PicBoxHeight
				imgWidth = imgHeight * img_ratio
			Else
				imgWidth = PicBoxWidth
				imgHeight = imgWidth / img_ratio
			End If
			If CenterImage Then
				destX = Max((PicBoxWidth - imgWidth * ScaleFactor) / 2, StartX)
				destY = Max((PicBoxHeight - imgHeight * ScaleFactor) / 2, StartY)
				destW = imgWidth * ScaleFactor
				destH = imgHeight * ScaleFactor
			Else
				destW = imgWidth
				destH = imgHeight
			End If
		End Select
		With Ctrl->Canvas
			#ifdef __USE_WINAPI__
				Dim As Integer W = CInt(destW + 0.5), H = CInt(destH + 0.5)
				If W <= 0 OrElse H <= 0 Then Return
				#ifdef __USE_NANOSVG__
					'SVG bitmaps: re-rasterize at the destination size so resize
					'and DPI scaling stay crisp - the drawing becomes a 1:1 blend
					'instead of stretched pixels (Width/Height keep the intrinsic
					'size; a failed re-render keeps the old bitmap and just scales)
					If Bitmap.FSvgLoaded Then
						If Bitmap.FSvgW <> W OrElse Bitmap.FSvgH <> H Then
							Bitmap.RenderSvgAt(W, H)
						End If
					End If
				#endif
				If FCacheBmp = 0 OrElse FCacheSrc <> Bitmap.Handle OrElse FCacheW <> W OrElse FCacheH <> H OrElse FCacheMode <> CInt(StretchImage) Then
					If SourceHasAlpha(Bitmap.Handle) Then
						'Transparent images: keep the exact per-pixel blend of the direct path
						.DrawAlpha(destX, destY, destW, destH, Bitmap)
						Return
					End If
					UpdateDisplayCache(W, H)
					If FCacheBmp = 0 Then
						.DrawAlpha(destX, destY, destW, destH, Bitmap)
						Return
					End If
				End If
				Dim As Integer sx = 0, sy = 0
				Dim As Integer bx = CInt(destX + 0.5), by = CInt(destY + 0.5), bw = FCacheW, bh = FCacheH
				If ClipW > 0 AndAlso ClipH > 0 Then
					Dim As Integer cl = Max(bx, ClipX), ct = Max(by, ClipY)
					Dim As Integer cr = Min(bx + bw, ClipX + ClipW), cb = Min(by + bh, ClipY + ClipH)
					If cr <= cl OrElse cb <= ct Then Return
					sx += cl - bx
					sy += ct - by
					bx = cl: by = ct: bw = cr - cl: bh = cb - ct
				End If
				BitBlt(.Handle, bx, by, bw, bh, FCacheDC, sx, sy, SRCCOPY)
			#else
				#ifdef __USE_GTK__
					Dim As Integer W = CInt(destW + 0.5), H = CInt(destH + 0.5)
					If W > 0 AndAlso H > 0 AndAlso Bitmap.Handle <> 0 Then
						If FCachePixbuf = 0 OrElse FCacheSrc <> Bitmap.Handle OrElse FCacheW <> W OrElse FCacheH <> H OrElse FCacheMode <> CInt(StretchImage) Then
							UpdateDisplayCache(W, H)
						End If
						If FCachePixbuf <> 0 Then
							.DrawAlpha(destX, destY, destW, destH, FCachePixbuf)
							Return
						End If
					End If
				#endif
				.DrawAlpha(destX, destY, destW, destH, Bitmap)
			#endif
		End With
	End Sub

	Private Sub GraphicType.BitmapChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.BitmapType)
		If Sender.Graphic Then
			With QGraphic(Sender.Graphic)
				'#IfNDef __USE_GTK__
				'A new image: the display cache and the remembered alpha scan are stale
				.InvalidateDisplayCache()
				#ifdef __USE_WINAPI__
					.FAlphaCheckedSrc = 0
				#endif
				.Image = Sender.Handle
				.ImageType = 0
				If .Ctrl Then
					'QGraphic(Sender.Graphic).Ctrl->Perform(CM_CHANGEIMAGE,IMAGE_BITMAP,0)
					If .OnChange Then .OnChange(*QGraphic(Sender.Graphic).Designer, QGraphic(Sender.Graphic), Sender.Handle, .ImageType)
				End If
				'#EndIf
			End With
		End If
	End Sub
	
	Private Sub GraphicType.IconChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Icon)
		If Sender.Graphic Then
			With QGraphic(Sender.Graphic)
				'#IfNDef __USE_GTK__
				.Image = Sender.Handle
				.ImageType = 1
				If .Ctrl Then
					If .OnChange Then .OnChange(*QGraphic(Sender.Graphic).Designer, QGraphic(Sender.Graphic), Sender.Handle, .ImageType)
				End If
				'#EndIf
			End With
		End If
	End Sub
	
	Private Sub GraphicType.CursorChanged(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Cursor)
		If Sender.Graphic Then
			With QGraphic(Sender.Graphic)
				'#IfNDef __USE_GTK__
				.Image = Sender.Handle
				.ImageType = 2
				If .Ctrl Then
					If .OnChange Then .OnChange(*QGraphic(Sender.Graphic).Designer, QGraphic(Sender.Graphic), Sender.Handle, .ImageType)
				End If
				'#EndIf
			End With
		End If
	End Sub
	
	#ifndef GraphicType_LoadFromFile_Off
		Private Function GraphicType.LoadFromFile(ByRef File As WString, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			Dim As Integer Pos1 = InStrRev(File, ".")
			Select Case LCase(Mid(File, Pos1 + 1))
			Case "bmp": Return Bitmap.LoadFromFile(File, cxDesired, cyDesired)
			Case "png": Return Bitmap.LoadFromFile(File, cxDesired, cyDesired)
			Case "svg": Return Bitmap.LoadFromFile(File, cxDesired, cyDesired) 'parsed by NanoSVG and rasterized into a bitmap (Windows); pixbuf on GTK
			Case "ico": Return Icon.LoadFromFile(File, cxDesired, cyDesired)
			Case "cur": Return Cursor.LoadFromFile(File, cxDesired, cyDesired)
			Case Else: Return Bitmap.LoadFromFile(File, cxDesired, cyDesired)
			End Select
		End Function
	#endif

	#ifdef __USE_NANOSVG__
		Private Function GraphicType.LoadSvgString(ByRef SvgData As String, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			Return Bitmap.LoadSvgString(SvgData, cxDesired, cyDesired)
		End Function
	#endif
	
	#ifndef GraphicType_LoadFromResourceID_Off
		Private Function GraphicType.LoadFromResourceID(ResID As Integer, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			#ifdef __USE_GTK__
				Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
			#elseif defined(__USE_WINAPI__)
				WLet(FResName, Str(ResID))
				#ifdef __USE_NANOSVG__
					If FindResource(ModuleHandle, *FResName, "SVG") Then
						Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
					End If
				#endif
				If FindResource(ModuleHandle, *FResName, RT_BITMAP) Then
					Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, *FResName, "PNG") Then
					Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, *FResName, RT_ICON) Then
					Return Icon.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, *FResName, RT_CURSOR) Then
					Return Cursor.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, *FResName, RT_RCDATA) Then
					Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				Else
					Return Bitmap.LoadFromResourceID(ResID, ModuleHandle, cxDesired, cyDesired)
				End If
			#else
				Return False
			#endif
		End Function
	#endif
	
	#ifndef GraphicType_LoadFromResourceName_Off
		Private Function GraphicType.LoadFromResourceName(ResName As String, ModuleHandle As Any Ptr = 0, cxDesired As Integer = 0, cyDesired As Integer = 0) As Boolean
			WLet(FResName, ResName)
			#ifdef __USE_GTK__
				Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
				Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
			#elseif defined(__USE_WINAPI__)
				#ifdef __USE_NANOSVG__
					If FindResource(ModuleHandle, ResName, "SVG") Then
						Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
					End If
				#endif
				If FindResource(ModuleHandle, ResName, RT_BITMAP) Then
					Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, ResName, "PNG") Then
					Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, ResName, RT_ICON) Then
					Return Icon.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, ResName, RT_CURSOR) Then
					Return Cursor.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				ElseIf FindResource(ModuleHandle, ResName, RT_RCDATA) Then
					Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				Else
					Return Bitmap.LoadFromResourceName(ResName, ModuleHandle, cxDesired, cyDesired)
				End If
			#else
				Return False
			#endif
		End Function
	#endif
	
	#ifndef GraphicType_SaveToFile_Off
		Private Function GraphicType.SaveToFile(ByRef File As WString) As Boolean
			If Bitmap.Handle <> 0 Then
				Return Bitmap.SaveToFile(File)
			ElseIf Icon.Handle <> 0 Then
				Return Icon.SaveToFile(File)
			ElseIf Cursor.Handle <> 0 Then
				Return Cursor.SaveToFile(File)
			End If
			Return False
		End Function
	#endif
	
	Private Operator GraphicType.Let(ByRef Value As WString)
		#ifdef __USE_WASM__
			If InStr(Value, "/") > 0 OrElse InStr(Value, ".") > 0 Then
				LoadFromFile(Value)
			Else
				LoadFromResourceName(Value)
			End If
		#else
			If (Not LoadFromResourceID(Val(Value))) AndAlso (Not LoadFromResourceName(Value)) Then
				LoadFromFile(Value)
			End If
		#endif
	End Operator
	
	Private Operator GraphicType.Let(ByRef Value As My.Sys.Drawing.BitmapType)
		Bitmap.Handle = Value.Handle
		BitmapChanged *This.Designer, Bitmap
	End Operator
	
	Private Operator GraphicType.Let(ByRef Value As My.Sys.Drawing.Icon)
		Icon.Handle = Value.Handle
		IconChanged *This.Designer, Icon
	End Operator
	
	Private Operator GraphicType.Let(ByRef Value As My.Sys.Drawing.Cursor)
		Cursor.Handle = Value.Handle
		CursorChanged *This.Designer, Cursor
	End Operator
	
	Private Function GraphicType.ToString() ByRef As WString
		If FResName > 0 Then Return *FResName Else Return ""
	End Function
	
	Private Constructor GraphicType
		WLet(FClassName, "GraphicType")
		This.Bitmap.Graphic = @This
		This.Bitmap.Changed = @BitmapChanged
		This.Icon.Graphic   = @This
		This.Icon.Changed   = @IconChanged
		This.Cursor.Graphic = @This
		This.Cursor.Changed = @CursorChanged
	End Constructor
	
	Private Destructor GraphicType
		InvalidateDisplayCache()
		If FResName Then _Deallocate(FResName)
	End Destructor
End Namespace

#ifdef __EXPORT_PROCS__
	Sub GraphicTypeLoadFromFile Alias "GraphicTypeLoadFromFile"(Graphic As My.Sys.Drawing.GraphicType Ptr, ByRef File As WString, cxDesired As Integer = 0, cyDesired As Integer = 0) __EXPORT__
		Graphic->LoadFromFile(File, cxDesired, cyDesired)
	End Sub
#endif
