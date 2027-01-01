'###############################################################################
'#  PrintPreviewControl.bas                                                           #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov                                                #
'###############################################################################

#include once "PrintPreviewControl.bi"

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function PrintPreviewControl.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "currentpage": Return @FCurrentPage
			Case "document": Return Document
			Case "orientation": Return @FOrientation
			Case "pagelength": Return @FPageLength
			Case "pagewidth": Return @FPageWidth
			Case "tabindex": Return @FTabIndex
			Case "zoom": Return @FZoom
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function PrintPreviewControl.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "currentpage": CurrentPage = QInteger(Value)
			Case "document": Document = Value
			Case "orientation": Orientation = *Cast(PrinterOrientation Ptr, Value)
			Case "pagelength": PageLength = QInteger(Value)
			Case "pagewidth": PageWidth = QInteger(Value)
			Case "tabindex": TabIndex = QInteger(Value)
			Case "zoom": Zoom = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	Private Property PrintPreviewControl.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property PrintPreviewControl.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property PrintPreviewControl.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property PrintPreviewControl.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	Private Property PrintPreviewControl.Orientation As PrinterOrientation
		Return FOrientation
	End Property
	
	Private Property PrintPreviewControl.Orientation(Value As PrinterOrientation)
		FOrientation = Value
		Document->PrinterSettings.Orientation = Value
		Document->Repaint
		SetScrollsInfo
		Repaint
	End Property
	
	Private Property PrintPreviewControl.PageLength As Integer
		Return FPageLength
	End Property
	
	Private Property PrintPreviewControl.PageLength(Value As Integer)
		FPageLength = Value
		Document->Repaint
		SetScrollsInfo
		Repaint
	End Property
	
	Private Property PrintPreviewControl.PageWidth As Integer
		Return FPageWidth
	End Property
	
	Private Property PrintPreviewControl.PageWidth(Value As Integer)
		FPageWidth = Value
		Document->Repaint
		SetScrollsInfo
		Repaint
	End Property
	
	Private Property PrintPreviewControl.PageSize As Integer
		Return FPageSize
	End Property
	
	Private Property PrintPreviewControl.PageSize(Value As Integer)
		FPageSize = Value
		Document->PrinterSettings.PageSize = Value
		Document->Repaint
		SetScrollsInfo
		Repaint
	End Property
	
	Private Property PrintPreviewControl.CurrentPage As Integer
		Return FCurrentPage
	End Property
	
	Private Property PrintPreviewControl.CurrentPage(Value As Integer)
		FCurrentPage = Value
		SetScrollsInfo
		Repaint
	End Property
	
	Private Property PrintPreviewControl.Zoom As Integer
		Return FZoom
	End Property
	
	Private Property PrintPreviewControl.Zoom(Value As Integer)
		FZoom = Value
		SetScrollsInfo
		Repaint
	End Property
	
	Private Sub PrintPreviewControl.SetScrollsInfo
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The place of the page stays in the new size (PaintControl)
			If Document = 0 Then Exit Sub
			FScrollX = Max(0, Min(FScrollX, Document->PrinterSettings.PrintableWidth * FZoom / 100 + 20 - ClientWidth))
			FScrollY = Max(0, Min(FScrollY, Document->PrinterSettings.PrintableHeight * FZoom / 100 + 20 - ClientHeight))
		#endif
		#ifdef __USE_WINAPI__
			Dim Si As SCROLLINFO
			Dim As Integer MaxWidth, MaxHeight
			
			Dim As Integer iPageWidth = Document->PrinterSettings.PrintableWidth
			Dim As Integer iPageHeight = Document->PrinterSettings.PrintableHeight
			Dim As Integer iWidth = iPageWidth * FZoom / 100
			Dim As Integer iHeight = iPageHeight * FZoom / 100
			Dim As Integer iLeft = (Canvas.Width - iWidth) / 2, iTop = 10
			
			MaxWidth = iWidth + 20
			MaxHeight = iHeight + 20
			
			Si.cbSize = SizeOf(Si)
			Si.fMask  = SIF_ALL
			GetScrollInfo (This.Handle, SB_HORZ, @Si)
			Si.cbSize = SizeOf(Si)
			Si.fMask  = SIF_RANGE Or SIF_PAGE Or SIF_POS
			Si.nPos   = Max(0, (MaxWidth - This.ClientWidth) / 2)
			Si.nMin   = 0
			Si.nMax   = MaxWidth - 1
			Si.nPage  = This.ClientWidth
			SetScrollInfo(This.Handle, SB_HORZ, @Si, True)
			
			Si.cbSize = SizeOf(Si)
			Si.fMask  = SIF_ALL
			GetScrollInfo (This.Handle, SB_VERT, @Si)
			Si.cbSize = SizeOf(Si)
			Si.fMask  = SIF_RANGE Or SIF_PAGE Or SIF_POS
			Si.nMin   = 0
			Si.nMax   = MaxHeight - 1
			Si.nPos   = Min(Si.nPos, Si.nMax)
			Si.nPage  = This.ClientHeight
			SetScrollInfo(This.Handle, SB_VERT, @Si, True)
		#elseif defined(__USE_GTK__)
			If FDrawingArea = 0 OrElse Document = 0 Then Exit Sub
			' The scrolled window shows scrollbars when the drawing area is bigger than the view
			Dim As Integer iWidth = Document->PrinterSettings.PrintableWidth * FZoom / 100
			Dim As Integer iHeight = Document->PrinterSettings.PrintableHeight * FZoom / 100
			gtk_widget_set_size_request(FDrawingArea, iWidth + 20, iHeight + 20)
			gtk_widget_queue_draw(FDrawingArea)
		#endif
	End Sub

	#ifdef __USE_GTK__
		Private Sub PrintPreviewControl.DrawPage(cr As cairo_t Ptr)
			' Background around the page
			cairo_set_source_rgb(cr, 0.75, 0.75, 0.75)
			cairo_paint(cr)
			If Document = 0 Then Exit Sub
			If Document->Pages.Count = 0 Then Document->Repaint
			If Document->Pages.Count = 0 Then Exit Sub

			FCurrentPage = Max(1, Min(FCurrentPage, Document->Pages.Count))

			Dim As Integer iPageWidth = Document->PrinterSettings.PrintableWidth
			Dim As Integer iPageHeight = Document->PrinterSettings.PrintableHeight
			If iPageWidth <= 0 OrElse iPageHeight <= 0 Then Exit Sub
			Dim As Double dScale = FZoom / 100
			Dim As Integer iWidth = iPageWidth * dScale
			Dim As Integer iHeight = iPageHeight * dScale

			Dim As GtkAllocation Alloc
			gtk_widget_get_allocation(FDrawingArea, @Alloc)
			Dim As Integer iLeft = IIf(Alloc.width - iWidth > 20, (Alloc.width - iWidth) \ 2, 10), iTop = 10

			' White paper with a border
			cairo_set_source_rgb(cr, 1, 1, 1)
			cairo_rectangle(cr, iLeft, iTop, iWidth, iHeight)
			cairo_fill(cr)
			cairo_set_source_rgb(cr, 0, 0, 0)
			cairo_set_line_width(cr, 1)
			cairo_rectangle(cr, iLeft - 0.5, iTop - 0.5, iWidth + 1, iHeight + 1)
			cairo_stroke(cr)

			' Replay the recorded page scaled by Zoom
			Dim As cairo_surface_t Ptr Surface = Document->Pages.Item(FCurrentPage - 1)->Surface
			If Surface = 0 Then Exit Sub
			cairo_save(cr)
			cairo_rectangle(cr, iLeft, iTop, iWidth, iHeight)
			cairo_clip(cr)
			cairo_translate(cr, iLeft, iTop)
			cairo_scale(cr, dScale, dScale)
			cairo_set_source_surface(cr, Surface, 0, 0)
			cairo_paint(cr)
			cairo_restore(cr)
		End Sub

		Private Function PrintPreviewControl.DrawingArea_Draw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As gpointer) As gboolean
			Dim As PrintPreviewControl Ptr ppc = Cast(Any Ptr, data1)
			If ppc Then ppc->DrawPage(cr)
			Return True
		End Function

		Private Function PrintPreviewControl.DrawingArea_ExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As gpointer) As gboolean
			#ifdef __USE_GTK4__
				Dim As cairo_t Ptr cr = gdk_cairo_create(NULL)
			#else
				Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
			#endif
			DrawingArea_Draw(widget, cr, data1)
			cairo_destroy(cr)
			Return True
		End Function
	#endif

	#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		'Web: the recorded page (an offscreen canvas, PrintDocument.Repaint) scaled by Zoom on gray like the other systems,
		'in the middle when it is smaller than the control, moved by the mouse wheel when it is bigger.
		'Android: the page is an MffPage (a Picture), it is moved by a drag
		Private Sub PrintPreviewControl.PaintControl
			#ifdef __USE_JNI__
				Dim As Any Ptr PaintView = IIf(layoutview, Cast(Any Ptr, layoutview), Cast(Any Ptr, FHandle))
			#else
				Dim As Any Ptr PaintView = FHandle
			#endif
			CanvasFillRect(PaintView, 0, 0, 100000, 100000, &hC0C0C0, 255)
			If Document = 0 Then Exit Sub
			If Document->Pages.Count = 0 Then Document->Repaint
			If Document->Pages.Count = 0 Then Exit Sub
			FCurrentPage = Max(1, Min(FCurrentPage, Document->Pages.Count))
			Dim As Integer iWidth = Document->PrinterSettings.PrintableWidth * FZoom / 100
			Dim As Integer iHeight = Document->PrinterSettings.PrintableHeight * FZoom / 100
			If iWidth <= 0 OrElse iHeight <= 0 Then Exit Sub
			SetScrollsInfo
			Dim As Integer iLeft = IIf(iWidth + 20 <= ClientWidth, (ClientWidth - iWidth) \ 2, 10 - FScrollX)
			Dim As Integer iTop = IIf(iHeight + 20 <= ClientHeight, (ClientHeight - iHeight) \ 2, 10 - FScrollY)
			#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				PageDraw(PaintView, Document->Pages.Item(FCurrentPage - 1)->Handle, ScaleX(iLeft), ScaleY(iTop), ScaleX(iWidth), ScaleY(iHeight))
			#else
				PageDraw(PaintView, Document->Pages.Item(FCurrentPage - 1), ScaleX(iLeft), ScaleY(iTop), ScaleX(iWidth), ScaleY(iHeight))
			#endif
		End Sub
	#endif
	
	#ifdef __USE_WINAPI__
		Private Sub PrintPreviewControl.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QPrintPreviewControl(Sender.Child)
					.SetScrollsInfo
				End With
			End If
		End Sub
		
		Private Sub PrintPreviewControl.WNDPROC(ByRef Message As Message)
		End Sub
		
		Private Sub PrintPreviewControl.PaintControl
			If Document->Pages.Count = 0 Then Document->Repaint
			
			Dim As ENHMETAHEADER emh
			Dim As Double MillimetersPerPixelsX, MillimetersPerPixelsY
			Dim As Rect rc
			
			FCurrentPage = Max(1, Min(FCurrentPage, Document->Pages.Count))
			
			Dim Si As SCROLLINFO
			Dim As Integer HScrollPos, VScrollPos
			
			Si.cbSize = SizeOf(Si)
			Si.fMask  = SIF_ALL
			GetScrollInfo(FHandle, SB_HORZ, @Si)
			HScrollPos = Si.nPos
			GetScrollInfo(FHandle, SB_VERT, @Si)
			VScrollPos = Si.nPos
			
			MillimetersPerPixelsX = GetDeviceCaps(Canvas.Handle, HORZRES) / GetDeviceCaps(Canvas.Handle, HORZSIZE) / 100
			MillimetersPerPixelsY = GetDeviceCaps(Canvas.Handle, VERTRES) / GetDeviceCaps(Canvas.Handle, VERTSIZE) / 100
			
			Dim As Integer iPageWidth = Document->PrinterSettings.PrintableWidth
			Dim As Integer iPageHeight = Document->PrinterSettings.PrintableHeight
			Dim As Integer iWidth = iPageWidth * FZoom / 100
			Dim As Integer iHeight = iPageHeight * FZoom / 100
			
			Dim As Integer iLeft = IIf(iWidth - Canvas.Width > 0, 10 - HScrollPos, (Canvas.Width - iWidth) / 2), iTop = 10 - VScrollPos
			
			GetEnhMetaFileHeader(Document->Pages.Item(FCurrentPage - 1)->Handle, SizeOf(emh), @emh)
			
			rc.Left   = emh.rclFrame.Left * MillimetersPerPixelsX
			rc.Right  = rc.Left + (emh.rclFrame.Right - emh.rclFrame.Left) * MillimetersPerPixelsX
			rc.Top    = emh.rclFrame.Top * MillimetersPerPixelsX
			rc.Bottom = rc.Top + (emh.rclFrame.Bottom - emh.rclFrame.Top) * MillimetersPerPixelsX
			
			Dim As HDC hdcDesktop, memDC
			Dim As HBITMAP Bmp, BmpOld
			Dim As Rect rcPage, rcClient
			Dim As Long nLeft, nTop, cxPage, cyPage
			
			rcPage.Left   = 0
			rcPage.Top    = 0
			rcPage.Right  = iPageWidth
			rcPage.Bottom = iPageHeight
			
			hdcDesktop = GetDC(0)
			memDC      = CreateCompatibleDC(0)
			Bmp        = CreateCompatibleBitmap(hdcDesktop, iPageWidth, iPageHeight)
			BmpOld     = SelectObject(memDC, Bmp)
			
			SelectObject(memDC, GetStockObject(WHITE_BRUSH))
			PatBlt(memDC, 0, 0, iPageWidth, iPageHeight, PATCOPY)
			
			Canvas.Rectangle iLeft, iTop, iLeft + iWidth, iTop + iHeight
			PlayEnhMetaFile(memDC, Document->Pages.Item(FCurrentPage - 1)->Handle, @rc)
			StretchBlt(Canvas.Handle, iLeft + 1, iTop + 1, iWidth - 2, iHeight - 2, memDC, 0, 0, iPageWidth, iPageHeight, SRCCOPY)
			
		End Sub
	#endif
	
	Private Sub PrintPreviewControl.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Select Case Message.Msg
			Case CM_PAINT
				PaintControl
			#ifdef __USE_JNI__
			Case CM_MOUSEDOWN
				'Android: a drag of the finger moves the page bigger than the control
				If Message.wParam = 0 Then
					FDragging = True
					FDragX = MffPointX(Message.lParam)
					FDragY = MffPointY(Message.lParam)
				End If
			Case CM_MOUSEMOVE
				If FDragging AndAlso Document <> 0 Then
					Dim As Integer x = MffPointX(Message.lParam), y = MffPointY(Message.lParam)
					Dim As Integer dx = UnScaleX(x - FDragX), dy = UnScaleY(y - FDragY)
					If dx <> 0 OrElse dy <> 0 Then
						FScrollX -= dx: FScrollY -= dy
						If dx <> 0 Then FDragX = x
						If dy <> 0 Then FDragY = y
						SetScrollsInfo
						Repaint
					End If
				End If
			Case CM_MOUSEUP, CM_MOUSELEAVE
				FDragging = False
			#endif
			Case CM_MOUSEWHEEL
				'Up (1) and down (-1): the page moves up and down, sideways when only its width is bigger
				If Document <> 0 Then
					Dim As Integer iWidth = Document->PrinterSettings.PrintableWidth * FZoom / 100
					Dim As Integer iHeight = Document->PrinterSettings.PrintableHeight * FZoom / 100
					If iHeight + 20 > ClientHeight Then
						FScrollY -= Message.wParam * FVerticalMouseWheelChangeSize
					ElseIf iWidth + 20 > ClientWidth Then
						FScrollX -= Message.wParam * FHorizontalMouseWheelChangeSize
					End If
					SetScrollsInfo
					Repaint
					Message.Result = 1
				End If
			End Select
		#endif
		#ifdef __USE_WINAPI__
			Static bShifted As Boolean, bCtrl As Boolean
			Static scrStyle As Integer, scrDirection As Integer
			Dim Si As SCROLLINFO
			Dim As Integer MaxWidth, MaxHeight, ScrollPos
			bShifted = GetKeyState(VK_SHIFT) And 8000
			bCtrl = GetKeyState(VK_CONTROL) And 8000
			Select Case Message.Msg
			Case WM_PAINT
				Dim As HDC Dc, memDC
				Dim As HBITMAP Bmp
				Dim As PAINTSTRUCT Ps
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					If Not FDarkMode Then
						SetDark True
					End If
				Else
					If FDarkMode Then
						SetDark False
					End If
				End If
				Dc = BeginPaint(Handle, @Ps)
				If DoubleBuffered Then
					memDC = CreateCompatibleDC(Dc)
					Bmp   = CreateCompatibleBitmap(Dc, Ps.rcPaint.Right, Ps.rcPaint.Bottom)
					SelectObject(memDC, Bmp)
					SendMessage(Handle, WM_ERASEBKGND, CInt(memDC), CInt(memDC))
					FillRect memDC, @Ps.rcPaint, Brush.Handle
					Canvas.SetHandle memDC
					PaintControl
					If OnPaint Then OnPaint(*Designer, This, Canvas)
					Canvas.UnSetHandle
					If Focused Then DrawFocusRect memDC, @Ps.rcPaint
					BitBlt(Dc, 0, 0, Ps.rcPaint.Right, Ps.rcPaint.Bottom, memDC, 0, 0, SRCCOPY)
					DeleteObject(Bmp)
					DeleteDC(memDC)
				Else
					FillRect Dc, @Ps.rcPaint, Brush.Handle
					Canvas.SetHandle Dc
					PaintControl
					Canvas.UnSetHandle
					If Focused Then DrawFocusRect memDC, @Ps.rcPaint
					If OnPaint Then OnPaint(*Designer, This, Canvas)
				End If
				EndPaint Handle,@Ps
				Message.Result = 0
				Return
			Case WM_SETFOCUS
				Repaint
			Case WM_KILLFOCUS
				Repaint
			Case WM_MOUSEWHEEL
				#ifdef __FB_64BIT__
					If Message.wParam < 4000000000 Then
						scrDirection = 1
					Else
						scrDirection = -1
					End If
				#else
					scrDirection = Sgn(Message.wParam)
				#endif
				Dim As Integer iPageHeight = Document->PrinterSettings.PrintableHeight
				Dim As Integer iHeight = iPageHeight * FZoom / 100 + 20
				If bCtrl Then
					Dim As Integer OldZoom = FZoom
					FZoom = Min(500, Max(10, FZoom + scrDirection))
					If OldZoom <> FZoom Then
						If OnZoom Then OnZoom(*Designer, This)
						Repaint
					End If
				ElseIf This.ClientHeight > iHeight Then
					Dim As Integer OldCurrentPage = FCurrentPage
					FCurrentPage = Min(Document->Pages.Count, Max(1, FCurrentPage - scrDirection))
					If OldCurrentPage <> FCurrentPage Then
						If OnCurrentPageChanged Then OnCurrentPageChanged(*Designer, This)
						Repaint
					End If
				Else
					Var scrStyle = IIf(bShifted, SB_HORZ, SB_VERT)
					Var ArrowChangeSize = IIf(bShifted, FHorizontalMouseWheelChangeSize, FVerticalMouseWheelChangeSize) * 3
					Si.cbSize = SizeOf(Si)
					Si.fMask  = SIF_ALL
					GetScrollInfo (Message.hWnd, scrStyle, @Si)
					ScrollPos = Si.nPos
					If scrDirection = -1 Then
						Si.nPos = Min(Si.nPos + ArrowChangeSize, Si.nMax)
					Else
						Si.nPos = Max(Si.nPos - ArrowChangeSize, Si.nMin)
					End If
					Si.fMask = SIF_POS
					SetScrollInfo(Message.hWnd, scrStyle, @Si, True)
					GetScrollInfo (Message.hWnd, scrStyle, @Si)
					
					If Si.nPos <> ScrollPos Then
						'If bShifted Then
						'	ScrollWindow(Message.hWnd, (ScrollPos - Si.nPos), 0, NULL, NULL)
						'Else
						'	ScrollWindow(Message.hWnd, 0, (ScrollPos - Si.nPos), NULL, NULL)
						'End If
						'If Si.nPos = 0 Then SetScrollsInfo
						'UpdateWindow (Message.hWnd)
						
						If OnScroll Then OnScroll(*Designer, This)
						
						Repaint
						
					End If
				End If
			Case WM_VSCROLL
				Si.cbSize = SizeOf(Si)
				Si.fMask  = SIF_ALL
				GetScrollInfo (Message.hWnd, SB_VERT, @Si)
				
				ScrollPos = Si.nPos
				
				Select Case LoWord(Message.wParam)
				Case SB_TOP
					Si.nPos = Si.nMin
				Case SB_BOTTOM
					Si.nPos = Si.nMax
				Case SB_LINEUP
					Si.nPos -= FVerticalArrowChangeSize
				Case SB_LINEDOWN
					Si.nPos += FVerticalArrowChangeSize
				Case SB_PAGEUP
					Si.nPos -= Si.nPage
				Case SB_PAGEDOWN
					Si.nPos += Si.nPage
				Case SB_THUMBTRACK
					Si.nPos = Si.nTrackPos
				End Select
				
				Si.fMask = SIF_POS
				SetScrollInfo (Message.hWnd, SB_VERT, @Si, True)
				GetScrollInfo (Message.hWnd, SB_VERT, @Si)
				
				If Si.nPos <> ScrollPos Then
					
					'ScrollWindow(Message.hWnd, 0, (ScrollPos - Si.nPos), NULL, NULL)
					'If Si.nPos = 0 Then SetScrollsInfo
					'UpdateWindow (Message.hWnd)
					
					'If Si.nPos > Si.nMax - ClientHeight AndAlso FCurrentPage < Document->Pages.Count Then
					'	FCurrentPage += 1
					'	Si.nPos = 0
					'	If OnCurrentPageChanged Then OnCurrentPageChanged(*Designer, This)
					'ElseIf Si.nPos < Si.nMax AndAlso FCurrentPage > 1 Then
					'	FCurrentPage -= 1
					'	Si.nPos = Si.nMax - ClientHeight
					'	If OnCurrentPageChanged Then OnCurrentPageChanged(*Designer, This)
					'End If
					
					If OnScroll Then OnScroll(*Designer, This)
					
					Repaint
					
				End If
			Case WM_HSCROLL
				Si.cbSize = SizeOf(Si)
				Si.fMask  = SIF_ALL
				GetScrollInfo (Message.hWnd, SB_HORZ, @Si)
				
				ScrollPos = Si.nPos
				
				Select Case LoWord(Message.wParam)
				Case SB_LEFT
					Si.nPos = Si.nMin
				Case SB_RIGHT
					Si.nPos = Si.nMax
				Case SB_LINELEFT
					Si.nPos -= FHorizontalArrowChangeSize
				Case SB_LINERIGHT
					Si.nPos += FHorizontalArrowChangeSize
				Case SB_PAGELEFT
					Si.nPos -= Si.nPage
				Case SB_PAGERIGHT
					Si.nPos += Si.nPage
				Case SB_THUMBTRACK
					Si.nPos = Si.nTrackPos
				End Select
				
				Si.fMask = SIF_POS
				SetScrollInfo (Message.hWnd, SB_HORZ, @Si, True)
				GetScrollInfo (Message.hWnd, SB_HORZ, @Si)
				
				If Si.nPos <> ScrollPos Then
					
					'ScrollWindow (Message.hWnd, (ScrollPos - Si.nPos), 0, NULL, NULL)
					'If Si.nPos = 0 Then SetScrollsInfo
					'UpdateWindow (Message.hWnd)
					
					If OnScroll Then OnScroll(*Designer, This)
					
					Repaint
					
				End If
			Case WM_GETDLGCODE: Message.Result = DLGC_HASSETSEL Or DLGC_WANTCHARS Or DLGC_WANTALLKEYS Or DLGC_WANTARROWS Or DLGC_WANTMESSAGE
			Case WM_LBUTTONDOWN
				If Not Focused Then This.SetFocus
			Case WM_KEYDOWN
				Select Case Message.wParam
				Case VK_LEFT: SendMessage Message.hWnd, WM_HSCROLL, SB_LINELEFT, 0
				Case VK_RIGHT: SendMessage Message.hWnd, WM_HSCROLL, SB_LINERIGHT, 0
				Case VK_UP: SendMessage Message.hWnd, WM_VSCROLL, SB_LINEUP, 0
				Case VK_DOWN: SendMessage Message.hWnd, WM_VSCROLL, SB_LINEDOWN, 0
				Case VK_PRIOR: If bShifted Then SendMessage Message.hWnd, WM_HSCROLL, SB_PAGELEFT, 0 Else SendMessage Message.hWnd, WM_VSCROLL, SB_PAGEUP, 0
				Case VK_NEXT: If bShifted Then SendMessage Message.hWnd, WM_HSCROLL, SB_PAGERIGHT, 0 Else SendMessage Message.hWnd, WM_VSCROLL, SB_PAGEDOWN, 0
				Case VK_HOME
					If bCtrl Then
						Dim As Integer OldCurrentPage = FCurrentPage
						FCurrentPage = 1
						If OldCurrentPage <> FCurrentPage Then
							If OnCurrentPageChanged Then OnCurrentPageChanged(*Designer, This)
							Repaint
						End If
					End If
					If bShifted Then SendMessage Message.hWnd, WM_HSCROLL, SB_LEFT, 0 Else SendMessage Message.hWnd, WM_VSCROLL, SB_TOP, 0
				Case VK_END
					If bCtrl Then
						Dim As Integer OldCurrentPage = FCurrentPage
						FCurrentPage = Document->Pages.Count
						If OldCurrentPage <> FCurrentPage Then
							If OnCurrentPageChanged Then OnCurrentPageChanged(*Designer, This)
							Repaint
						End If
					End If
					If bShifted Then SendMessage Message.hWnd, WM_HSCROLL, SB_RIGHT, 0 Else SendMessage Message.hWnd, WM_VSCROLL, SB_BOTTOM, 0
				End Select
			Case WM_SIZE
				SetScrollsInfo
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Operator PrintPreviewControl.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	Private Constructor PrintPreviewControl
		#ifdef __USE_GTK__
			#ifdef __USE_GTK4__
				widget = gtk_scrolled_window_new()
			#else
				widget = gtk_scrolled_window_new(NULL, NULL)
			#endif
			gtk_scrolled_window_set_policy(GTK_SCROLLED_WINDOW(widget), GTK_POLICY_AUTOMATIC, GTK_POLICY_AUTOMATIC)
			'g_signal_connect(widget, "value-changed", G_CALLBACK(@Range_ValueChanged), @This)
			FDrawingArea = gtk_drawing_area_new()
			#ifdef __USE_GTK4__
				gtk_container_add(GTK_CONTAINER(widget), FDrawingArea)
			#else
				gtk_scrolled_window_add_with_viewport(GTK_SCROLLED_WINDOW(widget), FDrawingArea)
			#endif
			#ifndef __USE_GTK2__
				#ifdef __USE_GTK4__
					gtk4compat_signal_connect(FDrawingArea, "draw", G_CALLBACK(@DrawingArea_Draw), @This)
				#else
					g_signal_connect(FDrawingArea, "draw", G_CALLBACK(@DrawingArea_Draw), @This)
				#endif
			#else
				g_signal_connect(FDrawingArea, "expose-event", G_CALLBACK(@DrawingArea_ExposeEvent), @This)
			#endif
			gtk_widget_show(FDrawingArea)
			This.RegisterClass "PrintPreviewControl", @This
		#endif
		FTabIndex       = -1
		Canvas.Ctrl = @This
		DefaultDocument.Name = "DefaultDocument"
		Document = @DefaultDocument
		FOrientation = PrinterOrientation.poPortrait
		'Dim As UString DefaultPrinter = Document.PrinterSettings.GetDefaultPrinterDriver
		'If DefaultPrinter > "" Then
		'	This.PrinterName = DefaultPrinter
		'	' Set the default values for the printer
		'	This.Copies = 1
		'	This.Orientation = DMORIENT_PORTRAIT
		'	This.PaperWidth = 8.5
		'	This.PaperHeight = 11
		'End If
		FTabIndex = -1
		FTabStop = True
		With This
			.Child      = @This
			#ifdef __USE_WINAPI__
				.RegisterClass "PrintPreviewControl"
				.ChildProc   = @WNDPROC
				.ExStyle     = 0
				Base.Style       = WS_CHILD Or WS_TABSTOP Or WS_VSCROLL Or WS_HSCROLL Or CS_DBLCLKS
				.BackColor       = GetSysColor(COLOR_BTNFACE)
				FDefaultBackColor = .BackColor
				.OnHandleIsAllocated = @HandleIsAllocated
				.DoubleBuffered = True
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'The mouse wheel (Android: a drag) moves the page (ProcessMessage)
				FMouseEvents = True
			#endif
			WLet(FClassName, "PrintPreviewControl")
			FHorizontalArrowChangeSize = 10
			FVerticalArrowChangeSize = 10
			FHorizontalMouseWheelChangeSize = 30
			FVerticalMouseWheelChangeSize = 30
			FCurrentPage = 1
			.Width      = 121
			.Height     = 41
		End With
	End Constructor
	
	Private Destructor PrintPreviewControl
	End Destructor
End Namespace
