'###############################################################################
'#  QRCode.bas - QR Code / 1D barcode display control                           #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'###############################################################################

#include once "QRCode.bi"

Namespace My.Sys.Forms
	'=====================================================================
	' 生成
	'=====================================================================
	Function QRCode.Generate() As Boolean
		WLet(FLastError, "")
		Select Case FSym
		Case My.Sys.Drawing.BarcodeSym_QRCODE
			#ifdef __USE_WINAPI__
				If FText = 0 Then
					FOk = My.Sys.Drawing.QRCodegenEncode("", FQrCode, FEccLevel, 1, 40, FMask, True)
				Else
					FOk = My.Sys.Drawing.QRCodegenEncodeW(*FText, FQrCode, FEccLevel, 1, 40, FMask, True)
				End If
				If Not FOk Then WLet(FLastError, "QR 编码失败（数据过长？）")
			#else
				Dim sUtf As String
				If FText <> 0 Then sUtf = *FText
				FOk = My.Sys.Drawing.QRCodegenEncode(sUtf, FQrCode, FEccLevel, 1, 40, FMask, True)
				If Not FOk Then WLet(FLastError, "QR encode failed")
			#endif
		Case Else
			Dim sAnsi As String
			If FText <> 0 Then sAnsi = *FText
			Dim As String sDisplay, sError
			FOk = My.Sys.Drawing.BarcodeEncode(sAnsi, FSym, FModules(), FModuleCount, FGuards(), FGuardCount, sDisplay, sError)
			If FOk Then
				WLet(FDisplayText, sDisplay)
				'--- 护栏加长标记
				ReDim FIsGuard(0 To FModuleCount - 1)
				For nIdx As Long = 0 To FGuardCount - 1
					FIsGuard(FGuards(nIdx)) = 1
				Next
			Else
				WLet(FLastError, sError)
			End If
		End Select
		FDirty = False
		Return FOk
	End Function

	'=====================================================================
	' 绘制
	'=====================================================================
	'--- 颜色解析：Control.BackColor 默认 -1（未设置），绘制时按白色处理
	Private Function QRCode.ResolveBackColor(ByVal nColor As Long) As Long
		If nColor = -1 Then Return &HFFFFFF
		Return nColor
	End Function

	Private Function QRCode.ResolveForeColor(ByVal nColor As Long) As Long
		If nColor = -1 Then Return &H000000
		Return nColor
	End Function

	Private Sub QRCode.PaintQR
		Dim lQrSize As Long = My.Sys.Drawing.QRCodegenGetSize(FQrCode)
		If lQrSize <= 0 Then Exit Sub
		#ifdef __USE_WINAPI__
			Dim nAvailW As Long = FPaintW
			Dim nAvailH As Long = FPaintH
		#else
			Dim nAvailW As Long = This.ClientWidth
			Dim nAvailH As Long = This.ClientHeight
		#endif
		If nAvailW <= 0 OrElse nAvailH <= 0 Then Exit Sub
		Dim nTotal As Long = lQrSize + 2 * FMargin
		Dim nModule As Long
		If FModuleSize > 0 Then
			nModule = FModuleSize
		Else
			nModule = nAvailW \ nTotal
			If nAvailH \ nTotal < nModule Then nModule = nAvailH \ nTotal
		End If
		If nModule < 1 Then nModule = 1
		Dim nPixSize As Long = nTotal * nModule
		Dim nOffX As Long = (nAvailW - nPixSize) \ 2
		Dim nOffY As Long = (nAvailH - nPixSize) \ 2
		'--- 背景与静区
		Dim rcFill As My.Sys.Drawing.Rect
		rcFill.Left = nOffX : rcFill.Top = nOffY
		rcFill.Right = nOffX + nPixSize : rcFill.Bottom = nOffY + nPixSize
		Canvas.FillRect(rcFill, ResolveBackColor(This.BackColor))
		'--- 暗模块按行游程合并绘制
		For lY As Long = 0 To lQrSize - 1
			Dim lX As Long = 0
			Do While lX < lQrSize
				If My.Sys.Drawing.QRCodegenGetModule(FQrCode, lX, lY) Then
					Dim lRun As Long = 1
					Do While lX + lRun < lQrSize AndAlso My.Sys.Drawing.QRCodegenGetModule(FQrCode, lX + lRun, lY)
						lRun += 1
					Loop
					rcFill.Left = nOffX + (FMargin + lX) * nModule
					rcFill.Top = nOffY + (FMargin + lY) * nModule
					rcFill.Right = rcFill.Left + lRun * nModule
					rcFill.Bottom = rcFill.Top + nModule
					Canvas.FillRect(rcFill, ResolveForeColor(This.ForeColor))
					lX += lRun
				Else
					lX += 1
				End If
			Loop
		Next
	End Sub

	Private Sub QRCode.PaintBarcode
		If FModuleCount <= 0 Then Exit Sub
		#ifdef __USE_WINAPI__
			Dim nAvailW As Long = FPaintW
			Dim nAvailH As Long = FPaintH
		#else
			Dim nAvailW As Long = This.ClientWidth
			Dim nAvailH As Long = This.ClientHeight
		#endif
		If nAvailW <= 0 OrElse nAvailH <= 0 Then Exit Sub
		'--- 文本区高度
		Dim nTextH As Long = 0
		Dim bDrawText As Boolean = FShowText AndAlso FDisplayText <> 0 AndAlso Len(*FDisplayText) > 0
		If bDrawText Then
			Canvas.Font = This.Font
			nTextH = Canvas.TextHeight(*FDisplayText) + 2
			If nTextH > nAvailH \ 3 Then nTextH = nAvailH \ 3
		End If
		Dim nTotal As Long = FModuleCount + 2 * FMargin
		Dim nModule As Long
		If FModuleSize > 0 Then
			nModule = FModuleSize
		Else
			nModule = nAvailW \ nTotal
		End If
		If nModule < 1 Then nModule = 1
		Dim nPixSize As Long = nTotal * nModule
		Dim nOffX As Long = (nAvailW - nPixSize) \ 2
		If nOffX < 0 Then nOffX = 0
		Dim nBarH As Long = nAvailH - nTextH
		If nBarH < 1 Then nBarH = 1
		'--- 护栏加长（EAN 起/中/止护栏向下延伸约 5 模块）
		Dim nGuardExtra As Long = 0
		If FGuardCount > 0 AndAlso nTextH > 0 Then
			nGuardExtra = nModule * 5
			If nGuardExtra > nTextH Then nGuardExtra = nTextH
		End If
		'--- 背景
		Dim rcFill As My.Sys.Drawing.Rect
		rcFill.Left = 0 : rcFill.Top = 0
		rcFill.Right = nAvailW : rcFill.Bottom = nAvailH
		Canvas.FillRect(rcFill, ResolveBackColor(This.BackColor))
		'--- 条空
		For lX As Long = 0 To FModuleCount - 1
			If FModules(lX) <> 0 Then
				Dim lH As Long = nBarH
				If FIsGuard(lX) <> 0 Then lH = nBarH + nGuardExtra
				rcFill.Left = nOffX + (FMargin + lX) * nModule
				rcFill.Top = 0
				rcFill.Right = rcFill.Left + nModule
				rcFill.Bottom = lH
				Canvas.FillRect(rcFill, ResolveForeColor(This.ForeColor))
			End If
		Next
		'--- 人读文本（居中）
		If bDrawText Then
			Dim sText As String = *FDisplayText
			Dim nTextW As Long = Canvas.TextWidth(sText)
			Dim nTextX As Long = (nAvailW - nTextW) \ 2
			If nTextX < 0 Then nTextX = 0
			Canvas.TextOut(nTextX, nBarH + 1, sText, ResolveForeColor(This.ForeColor), -1)
		End If
	End Sub

	Sub QRCode.Paint()
		If FDirty Then Generate()
		#ifdef __USE_WINAPI__
			Dim nW As Long = FPaintW
			Dim nH As Long = FPaintH
		#else
			Dim nW As Long = This.ClientWidth
			Dim nH As Long = This.ClientHeight
		#endif
		Dim rcFill As My.Sys.Drawing.Rect
		rcFill.Left = 0 : rcFill.Top = 0
		rcFill.Right = nW : rcFill.Bottom = nH
		Canvas.FillRect(rcFill, IIf(FParent, ResolveBackColor(Cast(Control Ptr, FParent)->BackColor), ResolveBackColor(This.BackColor)))
		If FOk Then
			If FSym = My.Sys.Drawing.BarcodeSym_QRCODE Then
				PaintQR
			Else
				PaintBarcode
			End If
		Else
			'--- 失败提示
			Dim sMsg As WString Ptr = FLastError
			If sMsg = 0 Then sMsg = @"编码失败"
			Canvas.Font = This.Font
			Canvas.TextOut(4, 4, *sMsg, ResolveForeColor(This.ForeColor), -1)
		End If
	End Sub

	'=====================================================================
	' 消息处理（Windows：双缓冲 WM_PAINT，仿 Chart）
	'=====================================================================
	Private Sub QRCode.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Select Case Message.Msg
			Case CM_PAINT
				cr = Canvas.Handle
				This.Paint
				cr = 0
				Message.Result = 0
				Exit Sub
			End Select
		#elseif defined(__USE_WINAPI__)
			Select Case Message.Msg
			Case WM_ERASEBKGND
				Message.Result = 0
				Exit Sub
			Case WM_PAINT
				Dim ps As PAINTSTRUCT
				Dim Dc As HDC
				Dim As HBITMAP bufBMP
				Dim As Integer nClientWidth = ScaleX(This.ClientWidth), nClientHeight = ScaleY(This.ClientHeight)
				Dc = BeginPaint(This.Handle, @ps)
				Dim hd As HDC = CreateCompatibleDC(Dc)
				bufBMP = CreateCompatibleBitmap(Dc, nClientWidth, nClientHeight)
				SelectObject(hd, bufBMP)
				FPaintW = nClientWidth                                             ' 绘制布局用设备像素
				FPaintH = nClientHeight
				Canvas.SetHandle(hd)
				This.Paint
				Canvas.UnSetHandle
				BitBlt(Dc, 0, 0, nClientWidth, nClientHeight, hd, 0, 0, SRCCOPY)
				DeleteDC hd
				DeleteObject bufBMP
				EndPaint(This.Handle, @ps)
				Message.Result = 0
				Exit Sub
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub

	#ifdef __USE_WINAPI__
		Private Sub QRCode.WndProc(ByRef Message As Message)
		End Sub
	#elseif defined(__USE_GTK__)
		Private Function QRCode.OnDraw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As gpointer) As gboolean
			Dim pCtrl As QRCode Ptr = Cast(QRCode Ptr, data1)
			pCtrl->Canvas.HandleSetted = True
			pCtrl->Canvas.Handle = cr
			pCtrl->Canvas.layout = pCtrl->layout
			pCtrl->Canvas.Font.Name = pCtrl->Font.Name
			pCtrl->Canvas.Font.Size = pCtrl->Font.Size
			pCtrl->Paint
			'Both are not of the canvas: it would release them once more (the program hung at its end)
			pCtrl->Canvas.layout = 0
			pCtrl->Canvas.Handle = 0
			pCtrl->Canvas.HandleSetted = False
			Return False
		End Function

		#ifdef __USE_GTK2__
			'"expose-event" is a signal of GTK2 only (GTK3 and GTK4 use "draw")
			Private Function QRCode.OnExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As gpointer) As gboolean
				'The expose event carries no cairo context: create one for the window,
				'draw, and destroy it (the CalendarEx pattern - a GdkWindow is not a
				'cairo_t and passing it over drew into garbage).
				Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
				QRCode.OnDraw(widget, cr, data1)
				cairo_destroy(cr)
				Return False
			End Function
		#endif
	#endif

	'=====================================================================
	' 属性系统
	'=====================================================================
	#ifndef ReadProperty_Off
		Private Function QRCode.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "text": Return FText
			Case "barcodetype": Return @FSym
			Case "ecclevel": Return @FEccLevel
			Case "mask": Return @FMask
			Case "margin": Return @FMargin
			Case "showtext": Return @FShowText
			Case "modulesize": Return @FModuleSize
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function QRCode.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "text": If Value <> 0 Then This.Text = QWString(Value)
			Case "barcodetype": If Value <> 0 Then This.BarcodeType = Cast(My.Sys.Drawing.BarcodeSymbology, *Cast(Long Ptr, Value))
			Case "ecclevel": If Value <> 0 Then This.EccLevel = QLong(Value)
			Case "mask": If Value <> 0 Then This.Mask = QLong(Value)
			Case "margin": If Value <> 0 Then This.Margin = QLong(Value)
			Case "showtext": If Value <> 0 Then This.ShowText = QBoolean(Value)
			Case "modulesize": If Value <> 0 Then This.ModuleSize = QLong(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	Private Property QRCode.Text ByRef As WString
		If FText = 0 Then Return "" Else Return *FText
	End Property

	Private Property QRCode.Text(ByRef Value As WString)
		WLet(FText, Value)
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.BarcodeType As My.Sys.Drawing.BarcodeSymbology
		Return FSym
	End Property

	Private Property QRCode.BarcodeType(Value As My.Sys.Drawing.BarcodeSymbology)
		FSym = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.EccLevel As Long
		Return FEccLevel
	End Property

	Private Property QRCode.EccLevel(Value As Long)
		FEccLevel = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.Mask As Long
		Return FMask
	End Property

	Private Property QRCode.Mask(Value As Long)
		FMask = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.Margin As Long
		Return FMargin
	End Property

	Private Property QRCode.Margin(Value As Long)
		FMargin = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.ShowText As Boolean
		Return FShowText
	End Property

	Private Property QRCode.ShowText(Value As Boolean)
		FShowText = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.ModuleSize As Long
		Return FModuleSize
	End Property

	Private Property QRCode.ModuleSize(Value As Long)
		FModuleSize = Value
		FDirty = True
		Repaint
	End Property

	Private Property QRCode.LastError ByRef As WString
		If FLastError = 0 Then Return "" Else Return *FLastError
	End Property

	'=====================================================================
	' 保存 BMP
	'=====================================================================
	Function QRCode.SaveBmp(ByRef sFileName As String) As Boolean
		If FDirty Then Generate()
		If Not FOk Then Return False
		Dim nModule As Long = FModuleSize
		Select Case FSym
		Case My.Sys.Drawing.BarcodeSym_QRCODE
			If nModule <= 0 Then nModule = 8
			Return My.Sys.Drawing.QRCodegenSaveBmp(sFileName, FQrCode, nModule, FMargin, ResolveForeColor(This.ForeColor), ResolveBackColor(This.BackColor))
		Case Else
			If FModuleCount <= 0 Then Return False
			If nModule <= 0 Then nModule = 4
			Dim sAnsi As String
			If FText <> 0 Then sAnsi = *FText
			Return My.Sys.Drawing.BarcodeSaveBmp(sFileName, sAnsi, FSym, nModule, 80, FMargin, ResolveForeColor(This.ForeColor), ResolveBackColor(This.BackColor))
		End Select
	End Function

	'=====================================================================
	' 构造 / 析构
	'=====================================================================
	Private Operator QRCode.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator

	Private Constructor QRCode
		With This
			WLet(FClassName, "QRCode")
			#ifdef __USE_GTK__
				widget = gtk_layout_new(NULL, NULL)
				.RegisterClass "QRCode", @This
				#ifndef __USE_GTK2__
					#ifdef __USE_GTK4__
						gtk4compat_signal_connect(widget, "draw", G_CALLBACK(@OnDraw), @This)
					#else
						g_signal_connect(widget, "draw", G_CALLBACK(@OnDraw), @This)
					#endif
				#else
					g_signal_connect(widget, "expose-event", G_CALLBACK(@OnExposeEvent), @This)
				#endif
				pcontext = gtk_widget_create_pango_context(widget)
				layout = pango_layout_new(pcontext)
			#elseif defined(__USE_WINAPI__)
				.Style        = WS_CHILD
				.ExStyle      = 0
				.RegisterClass "QRCode", ""
				.ChildProc    = @WndProc
			#endif
			#ifdef __USE_WINAPI__
				'条码绘制走 Canvas 的经典 GDI 路径（不需要 GDI+）
				.Canvas.Ctrl = @This
			#else
				.Canvas.Ctrl = @This
			#endif
			.Child = @This
			.Width  = 120
			.Height = 120
			'--- 默认属性
			FSym = My.Sys.Drawing.BarcodeSym_QRCODE
			FEccLevel = My.Sys.Drawing.QRCodegenEcc_MEDIUM
			FMask = My.Sys.Drawing.QRCodegenMask_AUTO
			FMargin = 4
			FShowText = True
			FModuleSize = 0
			FDirty = True
			FOk = False
			#ifdef __USE_WINAPI__
				FPaintW = 0
				FPaintH = 0
			#endif
		End With
	End Constructor

	Private Destructor QRCode
		WDeAllocate(FText)
		WDeAllocate(FLastError)
		WDeAllocate(FDisplayText)
		#ifdef __USE_GTK__
			If pcontext <> 0 Then g_object_unref(pcontext)
			If layout <> 0 Then g_object_unref(layout)
		#endif
	End Destructor
End Namespace
