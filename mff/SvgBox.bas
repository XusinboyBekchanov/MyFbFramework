'###############################################################################
'#  SvgBox.bas                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Implementation of SvgBox (see SvgBox.bi).                                  #
'###############################################################################

#include once "SvgBox.bi"

Namespace My.Sys.Forms

	#ifndef ReadProperty_Off
		Private Function SvgBox.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "filename": Return FFileName
			Case "stretch": Return @FStretch
			Case "renderonresize": Return @FRenderOnResize
			Case "svg": Return @SVG
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif

	#ifndef WriteProperty_Off
		Private Function SvgBox.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "filename": This.FileName = QWString(Value)
			Case "stretch": If Value <> 0 Then This.Stretch = QBoolean(Value)
			Case "renderonresize": If Value <> 0 Then This.RenderOnResize = QBoolean(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif

	Private Property SvgBox.FileName ByRef As WString
		If FFileName Then Return *FFileName
		Return ""
	End Property

	Private Property SvgBox.FileName(ByRef Value As WString)
		WLet(FFileName, Value)
		If Not DesignMode Then
			LoadFile
		End If
		RepaintBox
	End Property

	Private Property SvgBox.Stretch As Boolean
		Return FStretch
	End Property

	Private Property SvgBox.Stretch(Value As Boolean)
		If Value <> FStretch Then
			FStretch = Value
			'The caches are keyed by the stretch mode: drop them so the next
			'paint rasterizes in the new mode
			SVG.FreeCaches
			RepaintBox
		End If
	End Property

	Private Property SvgBox.RenderOnResize As Boolean
		Return FRenderOnResize
	End Property

	Private Property SvgBox.RenderOnResize(Value As Boolean)
		FRenderOnResize = Value
	End Property

	Private Function SvgBox.LoadFromString(ByRef SvgData As String) As Boolean
		WLet(FFileName, "")
		Function = SVG.LoadFromString(SvgData)
		RepaintBox
	End Function

	Private Sub SvgBox.RepaintBox
		#ifdef __USE_WINAPI__
			If FHandle Then InvalidateRect(FHandle, 0, True)
		#elseif defined(__USE_GTK__)
			If widget Then gtk_widget_queue_draw(widget)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			ShowInHost
		#endif
	End Sub

	#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		Private Sub SvgBox.ShowInHost
			If FHandle = 0 OrElse FDesignMode Then Exit Sub
			'The document itself (a file read by the program); a file which the
			'runtime could not read goes to the host by its path
			Dim As String sURL = SVG.DataURL
			If sURL = "" AndAlso FFileName <> 0 Then sURL = ToUtf8(*FFileName)
			#ifdef __USE_WASM__
				'The background image of the element: "contain" fits and centers
				'(SVG "meet"), "cover" fills and crops ("slice")
				LoadImage(FHandle, sURL, False)
				SetStyle(FHandle, "background-size", IIf(FStretch, "cover", "contain"))
			#else
				'A page with the SVG as an image on the background color of the box
				Dim As String sBack = "transparent"
				If BackColor <> -1 Then sBack = "rgb(" & GetRed(BackColor) & "," & GetGreen(BackColor) & "," & GetBlue(BackColor) & ")"
				Dim As String sHtml = "<!DOCTYPE html><html><head><meta name='viewport' content='width=device-width,initial-scale=1'></head>" & _
					"<body style='margin:0;overflow:hidden;background:" & sBack & "'>"
				If sURL <> "" Then
					sHtml &= "<img src='" & sURL & "' style='display:block;width:100vw;height:100vh;object-fit:" & IIf(FStretch, "cover", "contain") & "'>"
				End If
				sHtml &= "</body></html>"
				LoadHTML(FHandle, sHtml)
			#endif
		End Sub

		Private Sub SvgBox.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QSvgBox(Sender.Child)
					If CBool(.FFileName <> 0) AndAlso (Not .DesignMode) AndAlso (Not .SVG.Loaded) Then .LoadFile
					.ShowInHost
				End With
			End If
		End Sub
	#endif
	
	#ifdef __USE_GTK__
		Private Function SvgBox.SvgDraw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As Any Ptr) As gboolean
			Dim As SvgBox Ptr box = data1
			#if Not defined(__USE_GTK2__) OrElse defined(__USE_GTK4__)
				Dim As Integer AllocatedWidth = gtk_widget_get_allocated_width(widget), AllocatedHeight = gtk_widget_get_allocated_height(widget)
			#else
				Dim As Integer AllocatedWidth = widget->allocation.width, AllocatedHeight = widget->allocation.height
			#endif
			If AllocatedWidth < 1 OrElse AllocatedHeight < 1 Then Return False
			If box->FDesignMode Then
				'Designer placeholder: dashed frame
				Dim As Double dashed(1) = {3.0, 3.0}
				cairo_rectangle(cr, 0.5, 0.5, AllocatedWidth - 1, AllocatedHeight - 1)
				cairo_set_dash(cr, @dashed(0), 2, 0)
				cairo_set_source_rgb(cr, 0.5, 0.5, 0.5)
				cairo_stroke(cr)
				Return False
			End If
			If box->SVG.Loaded Then
				Dim As GdkPixbuf Ptr pb = box->SVG.RenderToPixbuf(AllocatedWidth, AllocatedHeight, box->FStretch)
				If pb Then
					gdk_cairo_set_source_pixbuf(cr, pb, 0, 0)
					cairo_paint(cr)
				End If
			End If
			Return False
		End Function
		
		Private Function SvgBox.SvgExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As Any Ptr) As gboolean
			#ifdef __USE_GTK4__
				Dim As cairo_t Ptr cr = gdk_cairo_create(NULL)
			#else
				Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
			#endif
			SvgDraw(widget, cr, data1)
			cairo_destroy(cr)
			Return False
		End Function
	#endif
	
	Private Sub SvgBox.LoadFile
		If FFileName Then
			SVG.LoadFromFile(*FFileName)
		Else
			SVG.Free
		End If
	End Sub

	#ifdef __USE_WINAPI__
		Private Sub SvgBox.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QSvgBox(Sender.Child)
					If Not .DesignMode AndAlso .FFileName <> 0 Then
						.LoadFile
					End If
					InvalidateRect(.Handle, 0, True)
				End With
			End If
		End Sub

		Private Sub SvgBox.WndProc(ByRef Message As Message)
		End Sub
	#endif

	Private Sub SvgBox.Paint
		'Double-buffered paint (the WM_PAINT handler in ProcessMessage has
		'prepared the Canvas on a memory DC of physical pixel size)
		#ifdef __USE_WINAPI__
			Dim As Long paintWidth = ScaleX(ClientWidth)
			Dim As Long paintHeight = ScaleY(ClientHeight)
			If paintWidth < 1 OrElse paintHeight < 1 Then Exit Sub
			'Background (the SVG may be partly transparent: alpha blends onto it)
			Dim As .RECT rcFill = Type(0, 0, paintWidth, paintHeight)
			FillRect(Canvas.Handle, @rcFill, Cast(HBRUSH, GetSysColorBrush(COLOR_BTNFACE)))
			If DesignMode Then
				'Designer placeholder: dashed frame + file name
				Dim As HPEN dashedPen = CreatePen(PS_DOT, 1, RGB(128, 128, 128))
				Dim As HPEN oldPen = SelectObject(Canvas.Handle, dashedPen)
				Dim As HBRUSH oldBrush = SelectObject(Canvas.Handle, GetStockObject(NULL_BRUSH))
				Rectangle(Canvas.Handle, 0, 0, paintWidth, paintHeight)
				SelectObject(Canvas.Handle, oldBrush)
				SelectObject(Canvas.Handle, oldPen)
				DeleteObject(dashedPen)
				SetBkMode(Canvas.Handle, TRANSPARENT)
				SetTextColor(Canvas.Handle, RGB(128, 128, 128))
				Dim As WString * 128 caption = "SVGBox: " & FileName
				TextOut(Canvas.Handle, 4, 4, caption, Len(caption))
				Exit Sub
			End If
			If SVG.Loaded Then
				Dim As Any Ptr hbm = Cast(Any Ptr, SVG.RenderToHBitmap(paintWidth, paintHeight, FStretch))
				If hbm Then
					Canvas.DrawAlpha(0, 0, paintWidth, paintHeight, hbm)
				End If
			End If
		#endif
	End Sub

	Private Sub SvgBox.ProcessMessage(ByRef Message As Message)
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case WM_ERASEBKGND
				'The paint is double-buffered: no background erase (no flicker)
				Message.Result = 0
				Exit Sub
			Case WM_PAINT
				Dim As PAINTSTRUCT paintStruct
				Dim As HDC paintDC = BeginPaint(This.Handle, @paintStruct)
				Dim As Long paintWidth = ScaleX(ClientWidth)
				Dim As Long paintHeight = ScaleY(ClientHeight)
				If paintWidth > 0 AndAlso paintHeight > 0 Then
					Dim As HDC bufferDC = CreateCompatibleDC(paintDC)
					Dim As HBITMAP bufferBitmap = CreateCompatibleBitmap(paintDC, paintWidth, paintHeight)
					Dim As HGDIOBJ oldBitmap = SelectObject(bufferDC, bufferBitmap)
					Canvas.SetHandle(bufferDC)
					This.Paint
					Canvas.UnSetHandle
					BitBlt(paintDC, 0, 0, paintWidth, paintHeight, bufferDC, 0, 0, SRCCOPY)
					SelectObject(bufferDC, oldBitmap)
					DeleteObject(bufferBitmap)
					DeleteDC(bufferDC)
				End If
				EndPaint(This.Handle, @paintStruct)
				Message.Result = 0
				Exit Sub
			Case WM_SIZE
				'New size: drop the raster caches so the SVG renders crisp at
				'the new physical size (RenderOnResize = False keeps the old
				'bitmap, scaled by the caller caches until a repaint)
				If FRenderOnResize Then
					SVG.FreeCaches
				End If
				InvalidateRect(Handle, 0, True)
			Case WM_DPICHANGED
				'The scale changes: adopt it before the base rescales the bounds
				If Message.lParam <> 0 AndAlso Message.wParamLo > 0 AndAlso Message.wParamHi > 0 Then
					xdpi = Message.wParamLo / 96
					ydpi = Message.wParamHi / 96
					If xdpi = 0 Then xdpi = 1
					If ydpi = 0 Then ydpi = 1
					If FRenderOnResize Then
						SVG.FreeCaches
					End If
				End If
			Case CM_CTLCOLOR
				Dim As HDC ctlDC = Cast(HDC, Message.wParam)
				SetBkMode(ctlDC, TRANSPARENT)
				SetTextColor(ctlDC, This.Font.Color)
				SetBkColor(ctlDC, This.BackColor)
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub

	Private Operator SvgBox.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator

	Private Constructor SvgBox
		With This
			WLet(FClassName, "SvgBox")
			.Child       = @This
			#ifdef __USE_GTK__
				widget = gtk_drawing_area_new()
				eventboxwidget = gtk_event_box_new()
				gtk_container_add(GTK_CONTAINER(eventboxwidget), widget)
				gtk_widget_set_app_paintable(widget, True)
				#ifdef __USE_GTK4__
					mff_widget_set_draw_func(widget, @SvgDraw, @This)
				#elseif Not defined(__USE_GTK2__)
					g_signal_connect(widget, "draw", G_CALLBACK(@SvgDraw), @This)
				#else
					g_signal_connect(widget, "expose-event", G_CALLBACK(@SvgExposeEvent), @This)
				#endif
				.RegisterClass "SvgBox", @This
			#endif
			#ifdef __USE_WINAPI__
				.Style        = WS_CHILD
				.ExStyle      = 0
				.RegisterClass "SvgBox", ""
				.ChildProc    = @WndProc
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_WASM__)
				WLet(FClassAncestor, "div")
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "mff:WebView")
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_APPLE__)
				'The web view of the host (WKWebView)
				WLet(FClassAncestor, "mff:WebBrowser")
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			#ifdef __USE_WINAPI__
				.BackColor       = GetSysColor(COLOR_BTNFACE)
				FDefaultBackColor = .BackColor
			#endif
			FStretch        = False
			FRenderOnResize = True
			.Canvas.Ctrl = @This
			#ifdef __USE_WINAPI__
				'The premultiplied DIB is drawn with plain GDI AlphaBlend: keep the
				'GDI path even when Direct2D is missing (the GDI+ branch of
				'Canvas.DrawAlpha cannot take a raw HBITMAP)
				.Canvas.UsingGdip = False
			#endif
			.Width       = 100
			.Height      = 50
		End With
	End Constructor

	Private Destructor SvgBox
		WDeAllocate(FFileName)
		'The SvgImage member cleans itself up (document and caches)
	End Destructor

End Namespace
