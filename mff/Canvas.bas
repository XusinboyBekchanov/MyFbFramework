'################################################################################
'#  Canvas.bas                                                                   #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                      #
'#  Based on:                                                                   #
'#   TCanvas.bi                                                                 #
'#   FreeBasic Windows GUI ToolKit                                              #
'#   Copyright (c) 2007-2008 Nastase Eodor                                      #
'#   Version 1.0.0                                                              #
'################################################################################

#include once "Canvas.bi"

#ifdef __USE_GTK__
	' The canvas of a draw callback (SetHandle) has no layout from GetDevice: the layout is made for the context
	#macro CanvasEnsureLayout
		If layout = 0 AndAlso HANDLE <> 0 Then layout = pango_cairo_create_layout(HANDLE)
		' Without a context (the widget is not shown yet) the text is measured with the layout of the widget
		If layout = 0 AndAlso ParentControl <> 0 Then If ParentControl->Handle Then layout = gtk_widget_create_pango_layout(ParentControl->Handle, NULL)
		' The font can be changed after the layout was made
		If layout <> 0 AndAlso Font.Handle <> 0 Then pango_layout_set_font_description(layout, Font.Handle)
	#endmacro
#endif

#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
	'Web and Android: the cairo calls of the drawing code go to the Canvas* functions (SysUtils.bi).
	'Like in cairo, the color and the line width are the current state; fill/stroke clear the path, *_preserve keeps it.
	'The path is also kept here as a list of operations for cairo_copy_path/cairo_append_path (Chart).
	Type MffPathOp
		Kind As Integer ' 1 - move, 2 - line, 3 - curve, 4 - arc, 5 - negative arc, 6 - rectangle, 7 - close
		V(5) As Double
	End Type
	Type MffPath
		Count As Integer
		Ops As MffPathOp Ptr
	End Type
	Dim Shared As Integer mcairo_color, mcairo_alpha = 255
	Dim Shared As Double mcairo_width = 1
	Dim Shared As String mcairo_dash
	Dim Shared As MffPathOp mcairo_ops()
	Dim Shared As Integer mcairo_count

	Private Sub mcairo_record(Kind As Integer, v0 As Double = 0, v1 As Double = 0, v2 As Double = 0, v3 As Double = 0, v4 As Double = 0, v5 As Double = 0)
		If mcairo_count > UBound(mcairo_ops) Then ReDim Preserve mcairo_ops(mcairo_count * 2 + 15)
		With mcairo_ops(mcairo_count)
			.Kind = Kind
			.V(0) = v0: .V(1) = v1: .V(2) = v2: .V(3) = v3: .V(4) = v4: .V(5) = v5
		End With
		mcairo_count += 1
	End Sub

	Private Sub mcairo_play(h As Any Ptr, ByRef Op As MffPathOp)
		With Op
			Select Case .Kind
			Case 1: CanvasMoveTo(h, .V(0), .V(1))
			Case 2: CanvasLineTo(h, .V(0), .V(1))
			Case 3: CanvasCurveTo(h, .V(0), .V(1), .V(2), .V(3), .V(4), .V(5))
			Case 4: CanvasArc(h, .V(0), .V(1), .V(2), .V(3), .V(4), 0)
			Case 5: CanvasArc(h, .V(0), .V(1), .V(2), .V(3), .V(4), 1)
			Case 6: CanvasRectPath(h, .V(0), .V(1), .V(2), .V(3))
			Case 7: CanvasClosePath(h)
			End Select
		End With
	End Sub

	Private Sub mcairo_set_source_rgb(h As Any Ptr, r As Double, g As Double, b As Double)
		mcairo_color = CInt(r * 255) Or (CInt(g * 255) Shl 8) Or (CInt(b * 255) Shl 16)
		mcairo_alpha = 255
	End Sub

	Private Sub mcairo_set_source_rgba(h As Any Ptr, r As Double, g As Double, b As Double, a As Double)
		mcairo_color = CInt(r * 255) Or (CInt(g * 255) Shl 8) Or (CInt(b * 255) Shl 16)
		mcairo_alpha = IIf(a < 0, 0, IIf(a > 1, 255, CInt(a * 255)))
	End Sub

	Private Sub mcairo_set_line_width(h As Any Ptr, w As Double)
		mcairo_width = w
	End Sub

	Private Sub mcairo_set_dash(h As Any Ptr, dashes As Double Ptr, n As Integer, offset As Double)
		mcairo_dash = ""
		For i As Integer = 0 To n - 1
			mcairo_dash &= IIf(i = 0, "", ",") & Str(dashes[i])
		Next
	End Sub

	Private Sub mcairo_new_path(h As Any Ptr)
		mcairo_count = 0
		CanvasNewPath(h)
	End Sub

	Private Sub mcairo_move_to(h As Any Ptr, x As Double, y As Double)
		mcairo_record 1, x, y
		CanvasMoveTo(h, x, y)
	End Sub

	Private Sub mcairo_line_to(h As Any Ptr, x As Double, y As Double)
		mcairo_record 2, x, y
		CanvasLineTo(h, x, y)
	End Sub

	Private Sub mcairo_curve_to(h As Any Ptr, x1 As Double, y1 As Double, x2 As Double, y2 As Double, x3 As Double, y3 As Double)
		mcairo_record 3, x1, y1, x2, y2, x3, y3
		CanvasCurveTo(h, x1, y1, x2, y2, x3, y3)
	End Sub

	Private Sub mcairo_arc(h As Any Ptr, xc As Double, yc As Double, r As Double, a1 As Double, a2 As Double)
		mcairo_record 4, xc, yc, r, a1, a2
		CanvasArc(h, xc, yc, r, a1, a2, 0)
	End Sub

	Private Sub mcairo_arc_negative(h As Any Ptr, xc As Double, yc As Double, r As Double, a1 As Double, a2 As Double)
		mcairo_record 5, xc, yc, r, a1, a2
		CanvasArc(h, xc, yc, r, a1, a2, 1)
	End Sub

	Private Sub mcairo_rectangle(h As Any Ptr, x As Double, y As Double, w As Double, hh As Double)
		mcairo_record 6, x, y, w, hh
		CanvasRectPath(h, x, y, w, hh)
	End Sub

	Private Sub mcairo_close_path(h As Any Ptr)
		mcairo_record 7
		CanvasClosePath(h)
	End Sub

	Private Sub mcairo_fill_preserve(h As Any Ptr)
		CanvasFill(h, mcairo_color, mcairo_alpha)
	End Sub

	Private Sub mcairo_fill(h As Any Ptr)
		CanvasFill(h, mcairo_color, mcairo_alpha)
		mcairo_new_path h
	End Sub

	Private Sub mcairo_stroke(h As Any Ptr)
		CanvasStroke(h, mcairo_color, mcairo_alpha, mcairo_width, mcairo_dash)
		mcairo_new_path h
	End Sub

	Private Sub mcairo_save(h As Any Ptr)
		CanvasSave(h)
	End Sub

	Private Sub mcairo_restore(h As Any Ptr)
		CanvasRestore(h)
	End Sub

	'A copy of the current path (cairo_path_destroy frees it)
	Private Function mcairo_copy_path(h As Any Ptr) As Any Ptr
		Dim As MffPath Ptr p = _CAllocate(SizeOf(MffPath))
		p->Count = mcairo_count
		If mcairo_count > 0 Then
			p->Ops = _CAllocate(mcairo_count * SizeOf(MffPathOp))
			For i As Integer = 0 To mcairo_count - 1
				p->Ops[i] = mcairo_ops(i)
			Next
		End If
		Return p
	End Function

	Private Sub mcairo_append_path(h As Any Ptr, Path As Any Ptr)
		Dim As MffPath Ptr p = Path
		If p = 0 Then Exit Sub
		For i As Integer = 0 To p->Count - 1
			mcairo_record p->Ops[i].Kind, p->Ops[i].V(0), p->Ops[i].V(1), p->Ops[i].V(2), p->Ops[i].V(3), p->Ops[i].V(4), p->Ops[i].V(5)
			mcairo_play h, p->Ops[i]
		Next
	End Sub

	Private Sub mcairo_path_destroy(Path As Any Ptr)
		Dim As MffPath Ptr p = Path
		If p = 0 Then Exit Sub
		If p->Ops Then _Deallocate(p->Ops)
		_Deallocate(p)
	End Sub

	'An edge of a figure for the winding number of the point (px, py)
	Private Sub mcairo_edge(ByRef wn As Integer, px As Double, py As Double, x0 As Double, y0 As Double, x1 As Double, y1 As Double)
		Dim As Double s = (x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)
		If y0 <= py Then
			If y1 > py AndAlso s > 0 Then wn += 1
		ElseIf y1 <= py AndAlso s < 0 Then
			wn -= 1
		End If
	End Sub

	'Goes along a path (curves and arcs as lines): the winding number of the point (px, py)
	'and the last point of the path (LastX, LastY). The figures are closed like for a fill.
	Private Function mcairo_path_walk(Path As Any Ptr, px As Double, py As Double, ByRef LastX As Double, ByRef LastY As Double) As Integer
		Const MffPi = 3.141592653589793
		Dim As MffPath Ptr p = Path
		Dim As Integer wn, n
		Dim As Double cx, cy, sx, sy, nx, ny, bx, by, a1, a2, t, u
		Dim As Boolean HasPoint
		LastX = 0: LastY = 0
		If p = 0 Then Return 0
		For i As Integer = 0 To p->Count - 1
			With p->Ops[i]
				Select Case .Kind
				Case 1
					If HasPoint Then mcairo_edge wn, px, py, cx, cy, sx, sy
					cx = .V(0): cy = .V(1): sx = cx: sy = cy
					HasPoint = True
				Case 2
					If HasPoint Then
						mcairo_edge wn, px, py, cx, cy, .V(0), .V(1)
					Else
						sx = .V(0): sy = .V(1)
						HasPoint = True
					End If
					cx = .V(0): cy = .V(1)
				Case 3
					If Not HasPoint Then
						cx = .V(0): cy = .V(1): sx = cx: sy = cy
						HasPoint = True
					End If
					bx = cx: by = cy
					For s As Integer = 1 To 16
						t = s / 16: u = 1 - t
						nx = u * u * u * bx + 3 * u * u * t * .V(0) + 3 * u * t * t * .V(2) + t * t * t * .V(4)
						ny = u * u * u * by + 3 * u * u * t * .V(1) + 3 * u * t * t * .V(3) + t * t * t * .V(5)
						mcairo_edge wn, px, py, cx, cy, nx, ny
						cx = nx: cy = ny
					Next
				Case 4, 5
					a1 = .V(3): a2 = .V(4)
					If .Kind = 4 Then
						While a2 < a1
							a2 += 2 * MffPi
						Wend
					Else
						While a2 > a1
							a2 -= 2 * MffPi
						Wend
					End If
					n = CInt(Abs(a2 - a1) * 16)
					If n < 4 Then n = 4
					For s As Integer = 0 To n
						nx = .V(0) + .V(2) * Cos(a1 + (a2 - a1) * s / n)
						ny = .V(1) + .V(2) * Sin(a1 + (a2 - a1) * s / n)
						If HasPoint Then
							mcairo_edge wn, px, py, cx, cy, nx, ny
						Else
							sx = nx: sy = ny
							HasPoint = True
						End If
						cx = nx: cy = ny
					Next
				Case 6
					If HasPoint Then mcairo_edge wn, px, py, cx, cy, sx, sy
					mcairo_edge wn, px, py, .V(0), .V(1), .V(0) + .V(2), .V(1)
					mcairo_edge wn, px, py, .V(0) + .V(2), .V(1), .V(0) + .V(2), .V(1) + .V(3)
					mcairo_edge wn, px, py, .V(0) + .V(2), .V(1) + .V(3), .V(0), .V(1) + .V(3)
					mcairo_edge wn, px, py, .V(0), .V(1) + .V(3), .V(0), .V(1)
					cx = .V(0): cy = .V(1): sx = cx: sy = cy
					HasPoint = True
				Case 7
					If HasPoint Then mcairo_edge wn, px, py, cx, cy, sx, sy
					LastX = cx: LastY = cy
					cx = sx: cy = sy
					Continue For
				End Select
				LastX = cx: LastY = cy
			End With
		Next
		If HasPoint Then mcairo_edge wn, px, py, cx, cy, sx, sy
		Return wn
	End Function

	'Is the point in the filled path (the nonzero rule of cairo; Chart: the item under the mouse)
	Private Function mcairo_in_fill(Path As Any Ptr, x As Double, y As Double) As Boolean
		Dim As Double LastX, LastY
		Return mcairo_path_walk(Path, x, y, LastX, LastY) <> 0
	End Function

	'The last point of the path before it is closed (Chart: the place of the tooltip)
	Private Sub mcairo_path_last_point(Path As Any Ptr, ByRef x As Double, ByRef y As Double)
		mcairo_path_walk Path, 0, 0, x, y
	End Sub

	'The point of the canvas (scale and offset of Canvas.Scale)
	#define MffX(v) (ScaleX(v) * imgScaleX + imgOffsetX)
	#define MffY(v) (ScaleY(v) * imgScaleY + imgOffsetY)
	'The view in which a control is drawn: Android - its layout (a Form is an Activity), Web - its element
	#ifdef __USE_JNI__
		#define MffView(Ctrl) IIf((Ctrl)->LayoutHandle, Cast(Any Ptr, (Ctrl)->LayoutHandle), Cast(Any Ptr, (Ctrl)->Handle))
	#else
		#define MffView(Ctrl) Cast(Any Ptr, (Ctrl)->Handle)
	#endif
	'The picture file of a BitmapType: Web - its URL, Android - the file it was loaded from
	#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
		#define MffImagePath(Img) ToUtf8((Img).Handle)
	#else
		#define MffImagePath(Img) ToUtf8((Img).ToString)
	#endif
	'The picture file of an image handle (Canvas.Draw with Any Ptr): Web - a WString Ptr of the URL
	'(BitmapType.Handle, GraphicType.Image), Android - a Java String of the file (BitmapType.Handle)
	Private Function MffHandlePath(Image As Any Ptr) As String
		If Image = 0 Then Return ""
		#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			Return ToUtf8(*Cast(WString Ptr, Image))
		#else
			If env = 0 OrElse (*env)->IsInstanceOf(env, Image, FindJNIClass("java/lang/String")) = 0 Then Return ""
			Dim As ZString Ptr pPath = (*env)->GetStringUTFChars(env, Image, 0)
			If pPath = 0 Then Return ""
			Function = *pPath
			(*env)->ReleaseStringUTFChars(env, Image, pPath)
		#endif
	End Function
	'The pixel size of the font of the canvas (the default font of the Web has no size: 9 pt)
	#define MffFontSize ScaleY(IIf(Font.Size > 0, Font.Size, 9) * 96 / 72)
#endif

Namespace My.Sys.Drawing
	#ifndef ReadProperty_Off
		Private Function Canvas.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "pen": Return @Pen
			Case "brush": Return @Brush
			Case "font": Return @Font
			Case "clip": Return @Clip
			Case "copymode": Return @CopyMode
				#ifdef __USE_GTK__
				Case "handle": Return Handle
				#else
				Case "handle": Return @Handle
				#endif
			Case "height": iTemp = This.Height: Return @iTemp
			Case "width": iTemp = This.Width: Return @iTemp
			Case "usedirect2d": Return @FUseDirect2D
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function Canvas.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "clip": This.Clip = QBoolean(Value)
			Case "copymode": This.CopyMode = QInteger(Value)
			Case "usedirect2d": UseDirect2D = QBoolean(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	Private Property Canvas.BackColor As Integer
		Return FBackColor
	End Property
	
	Private Property Canvas.BackColor(Value As Integer)
		FBackColor = Value
		FillColor = FBackColor
	End Property
	
	Private Property Canvas.FillColor As Integer
		Return FFillColor
	End Property
	
	Private Property Canvas.FillColor(Value As Integer)
		If FFillColor <> Value Then
			FFillColor = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				If FFillColor = -1 Then FFillColor = FBackColor
				SetBkColor Handle, FFillColor
				Brush.Color = FFillColor
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(FFillColor) / 255.0): iGreen = Abs(GetGreen(FFillColor) / 255.0): iBlue = Abs(GetBlue(FFillColor) / 255.0)
					Dim clr As D2D1_COLOR_F = Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0)
					If pBrushFill <> 0 Then
						pBrushFill->lpVtbl->SetColor(pBrushFill, @clr)
					Else
						If pRenderTarget <> 0 Then pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @clr, 0, @pBrushFill)
					End If
					If pBrushOpacity = 0 Then pBrushOpacity = Cast(ID2D1Brush Ptr, pBrushFill)
				ElseIf UsingGdip Then
					If GdipBrush Then GdipDeleteBrush(GdipBrush)
					GdipCreateSolidFill(RGBtoARGB(FFillColor, FillOpacity), Cast(GpSolidFill Ptr Ptr, @GdipBrush))
				End If
			#elseif defined(__USE_CAIRO__)
				If Handle <> 0 Then
					cairo_set_source_rgb(Handle, GetRedD(FFillColor), GetGreenD(FFillColor), GetBlueD(FFillColor))
				End If
			#endif
			
		End If
	End Property
	
	Private Property Canvas.FillMode As BrushFillMode
		Return FFillMode
	End Property
	
	Private Property Canvas.FillMode(Value As BrushFillMode)
		If FFillMode <> Value Then
			FFillMode = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				SetBkMode Handle, FFillMode
			#elseif defined(__USE_CAIRO__)
				' 补齐 Cairo 的 FillMode 支持 (交替填充与环绕填充)
				If Handle <> 0 Then
					If FFillMode = BrushFillMode.bmOpaque Then
						cairo_set_fill_rule(Handle, CAIRO_FILL_RULE_EVEN_ODD)
					Else
						cairo_set_fill_rule(Handle, CAIRO_FILL_RULE_WINDING)
					End If
				End If
			#endif
		End If
	End Property
	
	Private Property Canvas.HatchStyle As HatchStyles
		Return FHatchStyle
	End Property
	
	Private Property Canvas.HatchStyle(Value As HatchStyles)
		If FHatchStyle <> Value Then
			FHatchStyle = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				Brush.HatchStyle = Value
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					'TODO 用 pattern bitmap 时，你可以画出任意图案来模拟常见 HatchStyles：
					'If pBrushFill Then pBrushFill->lpVtbl->Release(pBrushFill): pBrushFill = 0
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(FFillColor) / 255.0): iGreen = Abs(GetGreen(FFillColor) / 255.0): iBlue = Abs(GetBlue(FFillColor) / 255.0)
					Dim clr As D2D1_COLOR_F = Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0)
					If pBrushFill <> 0 Then
						pBrushFill->lpVtbl->SetColor(pBrushFill, @clr)
					Else
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @pBrushFill)
					End If
					If pBrushOpacity = 0 Then pBrushOpacity = Cast(ID2D1Brush Ptr, pBrushFill)
				ElseIf UsingGdip Then
					If GdipBrush Then GdipDeleteBrush(GdipBrush)
					GdipCreateHatchBrush(GdipHatchStyles, RGBtoARGB(FFillColor, FillOpacity), RGBtoARGB(FDrawColor, FillOpacity), Cast(GpHatch Ptr Ptr, @GdipBrush))
				End If
			#elseif defined(__USE_CAIRO__)
				' 补齐 Cairo 的 HatchStyle 设置（记录状态，绘制时根据状态模拟图案）
				''TODO: Cairo 无原生 Hatch，需基于 Surface Pattern 模拟实现
			#endif
		End If
	End Property
	
	Private Property Canvas.FillStyles As BrushStyles
		Return FFillStyles
	End Property
	
	Private Property Canvas.FillStyles(Value As BrushStyles)
		'https://learn.microsoft.com/zh-cn/windows/win32/gdiplus/-gdiplus-brushes-and-filled-shapes-about
		'If FFillStyles <> Value Then
		FFillStyles = Value
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Brush.Style= Value
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				'TODO
			ElseIf UsingGdip Then
				If GdipBrush Then GdipDeleteBrush(GdipBrush)
				Select Case FFillStyles
				Case BrushStyles.bsHatch
					GdipCreateHatchBrush(GdipHatchStyles, RGBtoARGB(FFillColor, FillOpacity), RGBtoARGB(FDrawColor, FillOpacity), Cast(GpHatch Ptr Ptr, @GdipBrush))
				Case BrushStyles.bsPattern
					GdipCreateLineBrush(@GpLineGradientPara.PointFrom, @GpLineGradientPara.PointTo, RGBtoARGB(GpLineGradientPara.ColorStart, FillOpacity), RGBtoARGB(GpLineGradientPara.ColorEnd, FillOpacity),  GpLineGradientPara.WrapModes, Cast(GpLineGradient Ptr Ptr, @GdipBrush))
					'Print "GdipBrush=" & GdipBrush
					'Case BrushStyles.bsClear
					'	'ElseIf Value = BrushStyles.bsHatch Then
					'	'GdipCreateHatchBrush(HatchStyle.
				Case Else
					GdipCreateSolidFill(RGBtoARGB(FFillColor, FillOpacity), Cast(GpSolidFill Ptr Ptr, @GdipBrush))
				End Select
			End If
		#elseif defined(__USE_CAIRO__)
			' 补齐 Cairo 的 FillStyles 设置记录
			''TODO: Cairo 需根据 FillStyles 在绘制时应用不同的 Source (Pattern)
		#endif
		'End If
	End Property
	
	Private Property Canvas.Width As Integer
		If ParentControl Then
			Return ParentControl->Width
		Else
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				Scope
					Dim As BITMAP header
					ZeroMemory(@header, SizeOf(BITMAP))
					
					Dim As HGDIOBJ bmp = GetCurrentObject(Handle, OBJ_BITMAP)
					GetObject(bmp, SizeOf(BITMAP), @header)
					Dim As Integer iWidth = header.bmWidth
					If iWidth > 1 Then
						Return iWidth
					End If
				End Scope
				Return GetDeviceCaps(Handle, LOGPIXELSX)
			#else
				''TODO Cairo/GTK 等其他环境后备
				Return 0
			#endif
		End If
	End Property
	
	Private Property Canvas.Height As Integer
		If ParentControl Then
			Return ParentControl->Height
		Else
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				Scope
					Dim As BITMAP header
					ZeroMemory(@header, SizeOf(BITMAP))
					
					Dim As HGDIOBJ bmp = GetCurrentObject(Handle, OBJ_BITMAP)
					GetObject(bmp, SizeOf(BITMAP), @header)
					Dim As Integer iHeight = header.bmHeight
					If iHeight > 1 Then
						Return iHeight
					End If
				End Scope
				Return GetDeviceCaps(Handle, LOGPIXELSY)
			#else
			#endif
		End If
	End Property
	
	Private Property Canvas.ScaleWidth As Integer
		Return FScaleWidth
	End Property
	
	Private Property Canvas.ScaleHeight As Integer
		Return FScaleHeight
	End Property
	
	Private Property Canvas.DrawWidth As Integer
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D OrElse UsingGdip Then Return FDrawWidth
		#endif
		Return Pen.Size
	End Property
	
	Private Property Canvas.DrawWidth(Value As Integer)
		If FDrawWidth <> Value Then
			FDrawWidth = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				Pen.Size = Value
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					' D2D 绘时通过参数传递线宽，无需单独创建笔刷，但需保持 FDrawWidth 更新
				ElseIf UsingGdip Then
					If GdipPen Then GdipDeletePen(GdipPen)
					GdipCreatePen1(RGBtoARGB(Pen.Color, BackColorOpacity), FDrawWidth, &H2, @GdipPen)
					GdipSetPenEndCap GdipPen, 2
				End If
			#elseif defined(__USE_CAIRO__)
				If Handle <> 0 Then cairo_set_line_width(Handle, FDrawWidth)
			#endif
		End If
	End Property
	
	Private Property Canvas.DrawColor As Integer
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D OrElse UsingGdip Then Return FDrawColor
		#endif
		Return Pen.Color
	End Property
	
	Private Property Canvas.DrawColor(Value As Integer)
		If FDrawColor <> Value Then
			FDrawColor = Value
			Pen.Color = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(FDrawColor) / 255.0): iGreen = Abs(GetGreen(FDrawColor) / 255.0): iBlue = Abs(GetBlue(FDrawColor) / 255.0)
					Dim clr As D2D1_COLOR_F = Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0)
					If pBrushBorder <> 0 Then
						pBrushBorder->lpVtbl->SetColor(pBrushBorder, @clr)
					Else
						If pRenderTarget <> 0 Then pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @clr, 0, @pBrushBorder)
					End If
				ElseIf UsingGdip Then
					If GdipPen Then GdipDeletePen(GdipPen)
					GdipCreatePen1(RGBtoARGB(Pen.Color, BackColorOpacity), FDrawWidth, &H2, @GdipPen)
					GdipSetPenEndCap GdipPen, 2
				Else
					SelectObject(Handle, Pen.Handle)
				End If
			#elseif defined(__USE_CAIRO__)
				If Handle <> 0 Then cairo_set_source_rgb(Handle, GetRedD(FDrawColor), GetGreenD(FDrawColor), GetBlueD(FDrawColor))
			#endif
		End If
	End Property
	
	Private Property Canvas.DrawStyle As PenStyle
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D OrElse UsingGdip Then Return FDrawStyle
		#endif
		Return Pen.Style
	End Property
	'https://learn.microsoft.com/zh-cn/windows/win32/api/gdipluspen/nf-gdipluspen-pen-setdashstyle
	Private Property Canvas.DrawStyle(Value As PenStyle)
		If FDrawStyle <> Value Then
			FDrawStyle = Value
			Pen.Style = Value
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					' D2D 虚线通过 ID2D1StrokeStyle 实现
					If pStrokeStyle Then pStrokeStyle->lpVtbl->Release(pStrokeStyle): pStrokeStyle = 0
					Dim As D2D1_STROKE_STYLE_PROPERTIES strokeProps
					strokeProps.startCap = D2D1_CAP_STYLE_FLAT
					strokeProps.endCap = D2D1_CAP_STYLE_FLAT
					strokeProps.dashCap = D2D1_CAP_STYLE_FLAT
					strokeProps.lineJoin = D2D1_LINE_JOIN_MITER
					strokeProps.miterLimit = 10.0
					strokeProps.dashOffset = 0.0
					Select Case Value
					Case PenStyle.psDash
						strokeProps.dashStyle = D2D1_DASH_STYLE_CUSTOM
						Dim dashes_dash(1) As Single = {6.0, 3.0}
						pD2D1Factory->lpVtbl->CreateStrokeStyle(pD2D1Factory, @strokeProps, @dashes_dash(0), 2, @pStrokeStyle)
					Case PenStyle.psDot
						strokeProps.dashStyle = D2D1_DASH_STYLE_CUSTOM
						Dim dashes_dot(1) As Single = {1.0, 3.0}
						pD2D1Factory->lpVtbl->CreateStrokeStyle(pD2D1Factory, @strokeProps, @dashes_dot(0), 2, @pStrokeStyle)
					Case PenStyle.psDashDot
						strokeProps.dashStyle = D2D1_DASH_STYLE_CUSTOM
						Dim dashes_dashdot(3) As Single = {6.0, 3.0, 1.0, 3.0}
						pD2D1Factory->lpVtbl->CreateStrokeStyle(pD2D1Factory, @strokeProps, @dashes_dashdot(0), 4, @pStrokeStyle)
					Case PenStyle.psDashDotDot
						strokeProps.dashStyle = D2D1_DASH_STYLE_CUSTOM
						Dim dashes_dashdotdot(5) As Single = {6.0, 3.0, 1.0, 3.0, 1.0, 3.0}
						pD2D1Factory->lpVtbl->CreateStrokeStyle(pD2D1Factory, @strokeProps, @dashes_dashdotdot(0), 6, @pStrokeStyle)
					Case Else
						strokeProps.dashStyle = D2D1_DASH_STYLE_SOLID
						pD2D1Factory->lpVtbl->CreateStrokeStyle(pD2D1Factory, @strokeProps, 0, 0, @pStrokeStyle)
					End Select
				ElseIf UsingGdip Then
					If GdipPen Then GdipDeletePen(GdipPen)
					GdipCreatePen1(RGBtoARGB(Pen.Color, BackColorOpacity), FDrawWidth, &H2, @GdipPen)
					GdipSetPenEndCap GdipPen, 2
					Dim As GpDashStyle tGpDashStyle
					Select Case Value
					Case PenStyle.psDash
						tGpDashStyle = DashStyleDash
					Case PenStyle.psDot
						tGpDashStyle = DashStyleDot
					Case PenStyle.psDashDot
						tGpDashStyle = DashStyleDashDot
					Case PenStyle.psDashDotDot
						tGpDashStyle = DashStyleDashDotDot
					Case Else
						tGpDashStyle = DashStyleSolid
					End Select
					GdipSetPenDashStyle(GdipPen, tGpDashStyle)
				End If
			#elseif defined(__USE_CAIRO__)
				If Handle <> 0 Then
					Select Case Value
					Case PenStyle.psDash
						Dim As Double dashes(1) = {10.0, 5.0}
						cairo_set_dash(Handle, @dashes(0), 2, 0)
					Case PenStyle.psDot
						Dim As Double dashes(1) = {2.0, 4.0}
						cairo_set_dash(Handle, @dashes(0), 2, 0)
					Case PenStyle.psDashDot
						Dim As Double dashes(3) = {10.0, 5.0, 2.0, 5.0}
						cairo_set_dash(Handle, @dashes(0), 4, 0)
					Case PenStyle.psDashDotDot
						Dim As Double dashes(5) = {10.0, 5.0, 2.0, 5.0, 2.0, 5.0}
						cairo_set_dash(Handle, @dashes(0), 6, 0)
					Case Else ' Solid
						cairo_set_dash(Handle, 0, 0, 0)
					End Select
				End If
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				Select Case Value
				Case PenStyle.psDash: mcairo_dash = "10,5"
				Case PenStyle.psDot: mcairo_dash = "2,4"
				Case PenStyle.psDashDot: mcairo_dash = "10,5,2,5"
				Case PenStyle.psDashDotDot: mcairo_dash = "10,5,2,5,2,5"
				Case Else: mcairo_dash = ""
				End Select
			#endif
		End If
	End Property
	
	Private Sub Canvas.Cls(x As Double = 0, y As Double = 0, x1 As Double = 0, y1 As Double = 0)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Any Ptr hCanvas = IIf(HandleSetted, Cast(Any Ptr, Handle), IIf(ParentControl, MffView(ParentControl), 0))
			If hCanvas = 0 Then Exit Sub
			If x = x1 AndAlso y = y1 AndAlso x = y Then
				imgScaleX = 1
				imgScaleY = 1
				imgOffsetX = 0
				imgOffsetY = 0
				FDrawWidth = 1
				FScaleWidth = ScaleX(This.Width)
				FScaleHeight = ScaleY(This.Height)
				CanvasBegin(hCanvas)
				If FBackColor <> -1 Then CanvasFillRect(hCanvas, 0, 0, 100000, 100000, FBackColor, 255)
			Else
				CanvasFillRect(hCanvas, MffX(x), MffY(y), MffX(x1) - MffX(x), MffY(y1) - MffY(y), IIf(FBackColor = -1, &hFFFFFF, FBackColor), 255)
			End If
			If Not HandleSetted Then CanvasEnd(hCanvas)
			Exit Sub
		#endif
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		If ParentControl > 0 Then
			#ifdef __USE_CAIRO__
				cairo_set_source_rgb(Handle, GetRed(FBackColor) / 255.0, GetGreen(FBackColor) / 255.0, GetBlue(FBackColor) / 255.0)
			#elseif defined(__USE_WINAPI__)
				Dim As HBRUSH B = CreateSolidBrush(FBackColor)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Dim As D2D1_COLOR_F Color1
					Color1.r = GetRed(FBackColor) / 255.0
					Color1.g = GetGreen(FBackColor) / 255.0
					Color1.b = GetBlue(FBackColor) / 255.0
					Color1.a = 1.0
					pRenderTarget->lpVtbl->Clear(pRenderTarget, @Color1)
				ElseIf Not UsingGdip Then
					
				Else
					GdipGraphicsClear(GdipGraphics, RGBtoARGB(FBackColor, 255))
					DeleteObject B
					
				End If
			#endif
			Dim As Rect R
			If x = x1 AndAlso y = y1 AndAlso x = y Then
				R.Left = 0
				R.Top = 0
				R.Right = ScaleX(ParentControl->Width)
				R.Bottom = ScaleY(ParentControl->Height)
				'Remove Scale
				imgScaleX = 1
				imgScaleY = 1
				imgOffsetX = 0
				imgOffsetY = 0
				FDrawWidth = 1
				FScaleWidth = ScaleX(This.Width)
				FScaleHeight =  ScaleY(This.Height)
				#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
					If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Else
						.FillRect Handle, Cast(..Rect Ptr, @R), B
					End If
				#endif
			Else
				R.Left = ScaleX(x) * imgScaleX + imgOffsetX
				R.Top = ScaleY(y) * imgScaleY + imgOffsetY
				R.Right = ScaleX(x1) * imgScaleX + imgOffsetX
				R.Bottom = ScaleY(y1) * imgScaleY + imgOffsetY
				#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
					If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Else
						.FillRect Handle, Cast(..Rect Ptr, @R), B
					End If
				#endif
			End If
			#ifdef __USE_CAIRO__
				.cairo_rectangle(Handle, ScaleX(R.Left) - 0.5, ScaleY(R.Top) - 0.5, ScaleX(R.Right - R.Left) - 0.5, ScaleY(R.Bottom - R.Top) - 0.5)
				cairo_set_source_rgb(Handle, GetRedD(FBackColor), GetGreenD(FBackColor), GetBlueD(FBackColor))
				cairo_fill_preserve(Handle)
			#elseif defined(__USE_WINAPI__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Else
					.FillRect Handle, Cast(..Rect Ptr, @R), B
				End If
				DeleteObject B
			#endif
		End If
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	Private Property Canvas.Ctrl As My.Sys.ComponentModel.Component Ptr
		Return ParentControl
	End Property
	
	Private Property Canvas.Ctrl(Value As My.Sys.ComponentModel.Component Ptr)
		ParentControl = Value
		If ParentControl Then
			'			ParentControl->Canvas = @This
			'			If *Ctrl Is My.Sys.Forms.Control Then
			'				Brush.Color = Cast(My.Sys.Forms.Control Ptr, Ctrl)->BackColor
			'			End If
		End If
	End Property
	
	Private Property Canvas.Pixel(xy As Point) As Integer
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Dim iResult As Integer = .GetPixel(Handle, ScaleX(xy.X), ScaleY(xy.Y))
			If Not HandleSetted Then ReleaseDevice Handle_
			Return iResult
		#else
			Return 0
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Property
	
	Private Property Canvas.Pixel(xy As Point, Value As Integer)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_set_source_rgb(Handle, GetRed(Value) / 255.0, GetGreen(Value) / 255.0, GetBlue(Value) / 255.0)
			cairo_rectangle(Handle, ScaleX(xy.X) * imgScaleX + imgOffsetX - 0.5, ScaleY(xy.Y) * imgScaleY + imgOffsetY - 0.5, 1, 1)
			cairo_fill(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_set_source_rgb(Handle, GetRed(Value) / 255.0, GetGreen(Value) / 255.0, GetBlue(Value) / 255.0)
			mcairo_rectangle(Handle, ScaleX(xy.X) * imgScaleX + imgOffsetX - 0.5, ScaleY(xy.Y) * imgScaleY + imgOffsetY - 0.5, 1, 1)
			mcairo_fill(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				' 使用 DrawLine 绘制 1px 点
				Dim As D2D1_POINT_2F pt = Type<D2D1_POINT_2F>(ScaleX(xy.X) * imgScaleX + imgOffsetX, ScaleY(xy.Y) * imgScaleY + imgOffsetY)
				pRenderTarget->lpVtbl->DrawLine(pRenderTarget, pt, pt, pBrushBorder, DrawWidth, pStrokeStyle)
			Else
				.SetPixel(Handle, ScaleX(xy.X) * imgScaleX + imgOffsetX, ScaleY(xy.Y) * imgScaleY + imgOffsetY, Value)
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Property
	
	Private Function Canvas.GetDevice As Any Ptr
		Dim As Any Ptr Handle_
		If Not HandleSetted Then
			If ParentControl Then
				#ifdef __USE_GTK__
					If ParentControl->Handle Then
						pcontext = gtk_widget_create_pango_context(ParentControl->Handle)
						layout = pango_layout_new(pcontext)
						pango_layout_set_font_description(layout, Font.Handle)
						If Not HandleSetted Then
							If ParentControl->layoutwidget Then
								#ifdef __USE_GTK4__
									' GTK4 draws only in the frame cycle: paints into the buffer of the widget (see mff_layout_snapshot)
									Handle_ = mff_widget_begin_paint(ParentControl->layoutwidget)
								#else
									Handle_ = gdk_cairo_create(gtk_layout_get_bin_window(GTK_LAYOUT(ParentControl->layoutwidget)))
								#endif
							End If
						End If
					End If
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					Handle_ = MffView(ParentControl)
				#elseif defined(__USE_CAIRO__)
					If ParentControl->Handle Then
						If Clip Then
							DeviceContextHandle = GetDCEx(ParentControl->Handle, 0, DCX_PARENTCLIP Or DCX_CACHE)
						Else
							DeviceContextHandle = GetDC(ParentControl->Handle)
						End If
						cairoSurface = cairo_win32_surface_create(DeviceContextHandle)
						Handle_ = cairo_create(cairoSurface)
						cairo_set_antialias(cairoSurface, CAIRO_ANTIALIAS_BEST)
						cairo_set_line_cap(cairoSurface, CAIRO_LINE_CAP_ROUND)
						cairo_set_line_join(cairoSurface, CAIRO_LINE_JOIN_ROUND)
					End If
				#elseif defined(__USE_WINAPI__)
					If ParentControl->Handle Then
						If FUseDirect2D AndAlso pRenderTarget <> 0 Then
							pRenderTarget->lpVtbl->BeginDraw(pRenderTarget)
						Else
							If Clip Then
								Handle_ = GetDCEx(ParentControl->Handle, 0, DCX_PARENTCLIP Or DCX_CACHE)
							Else
								Handle_ = GetDC(ParentControl->Handle)
							End If
							SelectObject(Handle_, Font.Handle)
							SelectObject(Handle_, Pen.Handle)
							SelectObject(Handle_, Brush.Handle)
							SetROP2 Handle_, Pen.Mode
							If UsingGdip Then
								' Recreate on the DC we just acquired -- never reuse a
								' GdipGraphics cached on an earlier (already released)
								' HDC. Paired with UnSetHandle clearing the pointer,
								' each drawing session owns exactly one graphics.
								If GdipGraphics Then GdipDeleteGraphics(GdipGraphics)
								GdipCreateFromHDC(Handle_, @GdipGraphics)
								If  GdipGraphics = NULL Then
									Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & " (Line " & __LINE__ & ") " & "Initial GdipGraphics failure! "
								Else
									GdipSetSmoothingMode(GdipGraphics, SmoothingModeAntiAlias)
									GdipSetCompositingQuality(GdipGraphics, &H3) 'CompositingQualityGammaCorrected
									GdipSetInterpolationMode(GdipGraphics, 7)
								End If
								'Handle_ = GdipGraphics
							End If
						End If
					End If
				#endif
			End If
			Handle = Handle_
		Else
			Handle_ = Handle
		End If
		HandleSetted = True
		Return Handle_
	End Function
	
	Private Sub Canvas.ReleaseDevice(Handle As Any Ptr = 0)
		Dim As Any Ptr Handle_ = Handle
		If Handle_ = 0 Then Handle_ = This.Handle
		#ifdef __USE_GTK__
			If layout Then g_object_unref(layout): layout = 0
			#ifdef __USE_GTK4__
				If pcontext Then g_object_unref(pcontext): pcontext = 0
				If Handle_ Then
					If ParentControl AndAlso ParentControl->layoutwidget Then
						mff_widget_end_paint(ParentControl->layoutwidget, Handle_)
					Else
						cairo_destroy(Handle_)
					End If
				End If
				This.Handle = 0
				HandleSetted = False
			#else
				If pcontext Then g_object_unref(pcontext)
				If Handle_ AndAlso G_IS_OBJECT(Handle_) Then cairo_destroy(Handle_)
				This.Handle = 0
				HandleSetted = False
			#endif
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Handle_ Then CanvasEnd(Handle_)
			This.Handle = 0
			HandleSetted = False
		#elseif defined(__USE_CAIRO__)
			If Not HandleSetted Then Exit Sub
			cairo_destroy(Handle_)
			cairo_surface_destroy(cairoSurface)
			If ParentControl AndAlso DeviceContextHandle Then
				ReleaseDC ParentControl->Handle, DeviceContextHandle
			End If
			This.Handle = 0
		#elseif defined(__USE_WINAPI__)
			If Not HandleSetted Then Exit Sub
			If ParentControl AndAlso Handle_ Then
				'If ParentControl->DoubleBuffered Then
				'	BitBlt(Handle_, 0, 0, R.Right - R.left, R.Bottom - R.top, memDC, 0, 0, SRCCOPY)
				'	DeleteObject(CompatibleBmp)
				'	DeleteDC(memDC)
				'End If
				If pRenderTarget <> 0 Then
					pRenderTarget->lpVtbl->EndDraw(pRenderTarget, 0, 0)
					ReleaseDirect2D
				Else
					If HandleSetted Then Exit Sub
					ReleaseDC ParentControl->Handle, Handle_
				End If
			End If
		#endif
		'HandleSetted = False
	End Sub
	
	Private Sub Canvas.Scale(x As Double, y As Double, x1 As Double, y1 As Double)
		If ParentControl Then
			imgScaleX = Min(ParentControl->Width, ParentControl->Height) / (x1 - x)
			imgScaleY = Min(ParentControl->Width, ParentControl->Height) / (y1 - y)
			imgOffsetX = ScaleX(IIf(ParentControl->Width > ParentControl->Height, (ParentControl->Width - ParentControl->Height) / 2 - x * imgScaleX, -x * imgScaleX))
			imgOffsetY = ScaleY(IIf(ParentControl->Height > ParentControl->Width, (ParentControl->Height - ParentControl->Width) / 2 - y * imgScaleY, -y * imgScaleY))
			FScaleWidth = ScaleX(x1 - x)
			FScaleHeight = ScaleY(y1 - y)
		Else
			imgScaleX = 1
			imgScaleY = 1
			imgOffsetX = 0
			imgOffsetY = 0
			FDrawWidth = 1
			FScaleWidth = ScaleX(This.Width)
			FScaleHeight = ScaleY( This.Height)
		End If
	End Sub
	
	Private Sub Canvas.MoveTo(x As Double, y As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to(Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				FMoveToX = ScaleX(x) * imgScaleX + imgOffsetX : FMoveToY = ScaleY(y) * imgScaleY + imgOffsetY
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				FMoveToX = ScaleX(x) * imgScaleX + imgOffsetX : FMoveToY = ScaleY(y) * imgScaleY + imgOffsetY
			Else
				.MoveToEx Handle, ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, 0
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.LineTo(x As Double, y As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		Dim As Double FMoveToXNew = ScaleX(x) * imgScaleX + imgOffsetX - 0.5
		Dim As Double FMoveToYNew = ScaleY(y) * imgScaleY + imgOffsetY - 0.5
		#ifdef __USE_CAIRO__
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_line_to(Handle, FMoveToXNew, FMoveToYNew)
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_line_to(Handle, FMoveToXNew, FMoveToYNew)
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawLine(pRenderTarget, Type<D2D1_POINT_2F>(FMoveToX, FMoveToY), Type<D2D1_POINT_2F>(FMoveToXNew, FMoveToYNew), pBrushBorder, DrawWidth)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				GdipDrawLine GdipGraphics, GdipPen, FMoveToX, FMoveToY, FMoveToXNew, FMoveToYNew
			Else
				.LineTo Handle, FMoveToXNew, FMoveToYNew
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Line(x As Double, y As Double, x1 As Double, y1 As Double, FillColorBk As Integer = -1, BoxBF As String = "" )
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		FMoveToX = x1: FMoveToY = y1
		If BoxBF <> "" Then
			If BoxBF = "F" Then
				'Special code for VB6
				Dim As Integer OldFillColor = Brush.Color
				If FillColorBk <> Brush.Color Then
					If FillColorBk = -1 Then FillColorBk = FBackColor
					Brush.Color = FillColorBk
				End If
				#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
					If FUseDirect2D AndAlso pRenderTarget <> 0 Then
						If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Type<D2D1_RECT_F>(x, y, x1, y1), Cast(ID2D1Brush Ptr, pBrushFill))
					ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
						GdipFillRectangle(GdipGraphics, GdipBrush, x, y, x1, y1)
					Else
						Rectangle(x, y, x1, y1)
					End If
				#else
					Rectangle(x, y, x1, y1)
				#endif
				If FillColorBk <> OldFillColor Then
					Brush.Color = OldFillColor
				End If
			Else
				#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
					If FUseDirect2D AndAlso pRenderTarget <> 0 Then
						If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawLine(pRenderTarget, Type<D2D1_POINT_2F>(x, y), Type<D2D1_POINT_2F>(x1, y1), pBrushBorder, DrawWidth)
					ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
						GdipDrawLine GdipGraphics, GdipPen, x, y, x1, y1
					Else
						Rectangle(x, y, x1, y1)
					End If
				#else
					Rectangle(x, y, x1, y1)
				#endif
			End If
		Else
			Dim As Integer OldPenColor
			If FillColorBk <> -1 Then
				OldPenColor = Pen.Color
				Pen.Color = FillColorBk
			End If
			#ifdef __USE_CAIRO__
				cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				cairo_move_to(Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
				cairo_line_to(Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				cairo_stroke(Handle)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				mcairo_move_to(Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
				mcairo_line_to(Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				mcairo_stroke(Handle)
			#elseif defined(__USE_WINAPI__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawLine(pRenderTarget, Type<D2D1_POINT_2F>(ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY), Type<D2D1_POINT_2F>(ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY), pBrushBorder, DrawWidth)
				ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
					GdipDrawLine GdipGraphics, GdipPen, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY
				Else
					.MoveToEx Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, 0
					.LineTo Handle, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY
				End If
			#endif
			If FillColorBk <> -1 Then Pen.Color = OldPenColor
		End If
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	#ifndef Canvas_Rectangle_Double_Double_Double_Double_Off
		Private Sub Canvas.Rectangle Overload(x As Double, y As Double, x1 As Double, y1 As Double)
			Dim As Any Ptr Handle_
			If Not HandleSetted Then Handle_ = GetDevice
			#ifdef __USE_CAIRO__
				cairo_move_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
				cairo_line_to (Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
				cairo_line_to (Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				cairo_line_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				cairo_line_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5)
				cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
				cairo_fill_preserve(Handle)
				cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				cairo_stroke(Handle)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'Like Rectangle of Windows the frame is on the pixels from x, y to x1 - 1, y1 - 1 (the middle of the pixels)
				mcairo_move_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX + 0.5, ScaleY(y) * imgScaleY + imgOffsetY + 0.5)
				mcairo_line_to (Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY + 0.5)
				mcairo_line_to (Handle, ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				mcairo_line_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX + 0.5, ScaleY(y1) * imgScaleY + imgOffsetY - 0.5)
				mcairo_line_to (Handle, ScaleX(x) * imgScaleX + imgOffsetX + 0.5, ScaleY(y) * imgScaleY + imgOffsetY + 0.5)
				mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
				mcairo_fill_preserve(Handle)
				mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				mcairo_stroke(Handle)
			#elseif defined(__USE_WINAPI__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Type<D2D1_RECT_F>(ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX , ScaleY(y1) * imgScaleY + imgOffsetY), Cast(ID2D1Brush Ptr, pBrushFill))
					If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawRectangle(pRenderTarget, @Type<D2D1_RECT_F>(ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX , ScaleY(y1) * imgScaleY + imgOffsetY), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
				ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
					If GdipBrush Then GdipFillRectangle(GdipGraphics, GdipBrush, ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1 - x) * imgScaleX, ScaleY(y1 - y) * imgScaleY)
					GdipDrawRectangle(GdipGraphics, GdipPen,  ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1 - x) * imgScaleX, ScaleY(y1 - y) * imgScaleY)
				Else
					.Rectangle Handle, ScaleX(x) * imgScaleX + imgOffsetX , ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX , ScaleY(y1) * imgScaleY + imgOffsetY
				End If
			#endif
			If Not HandleSetted Then ReleaseDevice Handle_
		End Sub
	#endif
	
	Private Sub Canvas.Rectangle(R As Rect)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			.cairo_rectangle(Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top) * imgScaleY + imgOffsetY - 0.5, ScaleX(R.Right - R.Left) * imgScaleY - 0.5, ScaleY(R.Bottom - R.Top) * imgScaleY - 0.5)
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			.mcairo_rectangle(Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX + 0.5, ScaleY(R.Top) * imgScaleY + imgOffsetY + 0.5, ScaleX(R.Right - R.Left) * imgScaleX - 1, ScaleY(R.Bottom - R.Top) * imgScaleY - 1)
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				' 先填充再描边（与其他后端行为一致）
				Dim As D2D1_RECT_F rc = Type<D2D1_RECT_F>(ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
				If pBrushFill Then pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @rc, Cast(ID2D1Brush Ptr, pBrushFill))
				If pBrushBorder Then pRenderTarget->lpVtbl->DrawRectangle(pRenderTarget, @rc, Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				If GdipBrush Then GdipFillRectangle(GdipGraphics, GdipBrush, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
				GdipDrawRectangle(GdipGraphics, GdipPen, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX , ScaleY(R.Bottom - R.Top) * imgScaleY)
			Else
				.Rectangle Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right) * imgScaleX + imgOffsetX, ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Ellipse Overload(x As Double, y As Double, x1 As Double, y1 As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_new_path Handle ' a current point would add a line from it to the start of the arc
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_arc(Handle, ScaleX(x + (x1 - x) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y + (y1 - y) / 2) * imgScaleY + imgOffsetY - 0.5, ScaleX((x1 - x) / 2) * imgScaleX, 0, 2 * G_PI)
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_new_path Handle ' a current point would add a line from it to the start of the arc
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_arc(Handle, ScaleX(x + (x1 - x) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y + (y1 - y) / 2) * imgScaleY + imgOffsetY - 0.5, ScaleX((x1 - x) / 2) * imgScaleX, 0, 2 * G_PI)
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(x + (x1 - x) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y + (y1 - y) / 2) * imgScaleY + imgOffsetY - 0.5), ScaleX((x1 - x) / 2) * imgScaleX, ScaleY((y1 - y) / 2) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushFill))
				If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(x + (x1 - x) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y + (y1 - y) / 2) * imgScaleY + imgOffsetY - 0.5), ScaleX((x1 - x) / 2) * imgScaleX, ScaleY((y1 - y) / 2) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, NULL)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				If GdipBrush Then GdipFillEllipse(GdipGraphics, GdipBrush, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX((x1)) * imgScaleX, ScaleY((y1)) * imgScaleY)
				GdipDrawEllipse(GdipGraphics, GdipPen, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX, ScaleY(y1) * imgScaleY)
			Else
				.Ellipse(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY)
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Ellipse(R As Rect)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_move_to Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top) * imgScaleY + imgOffsetY - 0.5
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_arc(Handle, ScaleX(R.Left + (R.Right - R.Left) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top + (R.Bottom - R.Top) / 2) * imgScaleY + imgOffsetY - 0.5, ScaleX((R.Right - R.Left) / 2) * imgScaleX, 0, 2 * G_PI)
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top) * imgScaleY + imgOffsetY - 0.5
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_arc(Handle, ScaleX(R.Left + (R.Right - R.Left) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top + (R.Bottom - R.Top) / 2) * imgScaleY + imgOffsetY - 0.5, ScaleX((R.Right - R.Left) / 2) * imgScaleX, 0, 2 * G_PI)
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(R.Left + (R.Right - R.Left) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top + (R.Bottom - R.Top) / 2) * imgScaleY + imgOffsetY - 0.5), ScaleX((R.Right - R.Left) / 2) * imgScaleX, ScaleY((R.Bottom - R.Top) / 2) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushFill))
				If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(R.Left + (R.Right - R.Left) / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top + (R.Bottom - R.Top) / 2) * imgScaleY + imgOffsetY - 0.5), ScaleX((R.Right - R.Left) / 2) * imgScaleX, ScaleY((R.Bottom - R.Top) / 2) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, NULL)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				If GdipBrush Then GdipFillEllipse(GdipGraphics, GdipBrush, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
				GdipDrawEllipse(GdipGraphics, GdipPen, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
			Else
				.Ellipse Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right) * imgScaleX + imgOffsetX, ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Circle(x As Double, y As Double, Radial As Double, FillColorBK As Integer = -1)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		'Special code for VB6
		If FillColorBK = -1 Then FillColorBK = FFillColor
		Dim As Integer OldFillColor = Brush.Color
		Brush.Color = FillColorBK
		#ifdef __USE_CAIRO__
			cairo_move_to Handle, ScaleX(x + Radial / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_arc(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(Radial) / 2 * imgScaleX, 0, 2 * G_PI)
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to Handle, ScaleX(x + Radial / 2) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_arc(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(Radial) / 2 * imgScaleX, 0, 2 * G_PI)
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5), ScaleX(Radial) * imgScaleX, ScaleY(Radial) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushFill))
				If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawEllipse(pRenderTarget, @Type<D2D1_ELLIPSE>(Type<D2D1_POINT_2F>(ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5), ScaleX(Radial) * imgScaleX, ScaleY(Radial) * imgScaleY), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, NULL)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				If GdipBrush Then GdipFillEllipse(GdipGraphics, GdipBrush, ScaleX(x - Radial / 2) * imgScaleX + imgOffsetX, ScaleY(y - Radial / 2) * imgScaleY + imgOffsetY, ScaleX(Radial) * imgScaleX, ScaleY(Radial) * imgScaleY)
				GdipDrawEllipse GdipGraphics, GdipPen, ScaleX(x - Radial / 2) * imgScaleX + imgOffsetX, ScaleY(y - Radial / 2) * imgScaleY + imgOffsetY, ScaleX(Radial) * imgScaleX, ScaleY(Radial) * imgScaleY
			Else
				.Ellipse Handle, ScaleX(x - Radial / 2) * imgScaleX + imgOffsetX, ScaleY(y - Radial / 2) * imgScaleY + imgOffsetY, ScaleX(x + Radial / 2) * imgScaleX + imgOffsetX, ScaleY(y + Radial / 2) * imgScaleY + imgOffsetY
			End If
		#endif
		Brush.Color = OldFillColor
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.RoundRect Overload(x As Double, y As Double, x1 As Double, y1 As Double, nWidth As Integer, nHeight As Integer)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			' The rectangle from x, y to x1, y1 with the round corners (nWidth, nHeight: the width and the height of the
			' ellipse of a corner, as RoundRect of Windows). The line is inside the rectangle on the middle of the pixels.
			Dim As Double rLeft = ScaleX(x) * imgScaleX + imgOffsetX + 0.5, rTop = ScaleY(y) * imgScaleY + imgOffsetY + 0.5
			Dim As Double rRight = ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, rBottom = ScaleY(y1) * imgScaleY + imgOffsetY - 0.5
			If rRight > rLeft AndAlso rBottom > rTop Then
				Dim As Double r = Min(ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY) / 2
				r = Max(0.0, Min(r, Min(rRight - rLeft, rBottom - rTop) / 2))
				cairo_new_sub_path(Handle)
				cairo_arc(Handle, rRight - r, rTop + r, r, -G_PI / 2, 0)
				cairo_arc(Handle, rRight - r, rBottom - r, r, 0, G_PI / 2)
				cairo_arc(Handle, rLeft + r, rBottom - r, r, G_PI / 2, G_PI)
				cairo_arc(Handle, rLeft + r, rTop + r, r, G_PI, 3 * G_PI / 2)
				cairo_close_path Handle
				cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
				cairo_fill_preserve(Handle)
				cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				cairo_stroke(Handle)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			' The rectangle from x, y to x1, y1 with the round corners (nWidth, nHeight: the width and the height of the
			' ellipse of a corner, as RoundRect of Windows). The line is inside the rectangle on the middle of the pixels.
			Dim As Double rLeft = ScaleX(x) * imgScaleX + imgOffsetX + 0.5, rTop = ScaleY(y) * imgScaleY + imgOffsetY + 0.5
			Dim As Double rRight = ScaleX(x1) * imgScaleX + imgOffsetX - 0.5, rBottom = ScaleY(y1) * imgScaleY + imgOffsetY - 0.5
			If rRight > rLeft AndAlso rBottom > rTop Then
				Dim As Double r = Min(ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY) / 2
				r = Max(0.0, Min(r, Min(rRight - rLeft, rBottom - rTop) / 2))
				mcairo_new_path(Handle)
				mcairo_arc(Handle, rRight - r, rTop + r, r, -G_PI / 2, 0)
				mcairo_arc(Handle, rRight - r, rBottom - r, r, 0, G_PI / 2)
				mcairo_arc(Handle, rLeft + r, rBottom - r, r, G_PI / 2, G_PI)
				mcairo_arc(Handle, rLeft + r, rTop + r, r, G_PI, 3 * G_PI / 2)
				mcairo_close_path Handle
				mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
				mcairo_fill_preserve(Handle)
				mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
				mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
				mcairo_stroke(Handle)
			End If
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillRoundedRectangle(pRenderTarget, @Type<D2D1_ROUNDED_RECT>(Type<D2D1_RECT_F>(ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY), ScaleX(nWidth) * imgScaleX / 2, ScaleY(nHeight) * imgScaleY / 2), Cast(ID2D1Brush Ptr, pBrushFill))
				If pBrushBorder <> 0 Then pRenderTarget->lpVtbl->DrawRoundedRectangle(pRenderTarget, @Type<D2D1_ROUNDED_RECT>(Type<D2D1_RECT_F>(ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY), ScaleX(nWidth) * imgScaleX / 2, ScaleY(nHeight) * imgScaleY / 2), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim As GpPath Ptr gPath
				GdipCreatePath(FillMode, @gPath)
				Dim As Single rx = nWidth / 2, ry = nHeight / 2
				' 右上角
				GdipAddPathArc(gPath, ScaleX(x1 - nWidth) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY, 270, 90)
				' 右角
				GdipAddPathArc(gPath, ScaleX(x1 - nWidth) * imgScaleX + imgOffsetX, ScaleY(y1 - nHeight) * imgScaleY + imgOffsetY, ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY, 0, 90)
				' 左下角
				GdipAddPathArc(gPath, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y1 - nHeight) * imgScaleY + imgOffsetY, ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY, 90, 90)
				' 左上角
				GdipAddPathArc(gPath, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(nWidth) * imgScaleX, ScaleY(nHeight) * imgScaleY, 180, 90)
				GdipClosePathFigure(gPath)
				If GdipBrush Then GdipFillPath(GdipGraphics, GdipBrush, gPath)
				GdipDrawPath(GdipGraphics, GdipPen, gPath)
				GdipDeletePath(gPath)
			Else
				.RoundRect Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY, ScaleX(nWidth) * imgScaleX , ScaleY(nHeight) * imgScaleY
				
			End If
			
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Polygon(Points() As Point, Count As Long)
		If Count < 3 Then Return
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			For i As Integer = 1 To Count - 1
				cairo_line_to(Handle, ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5)
			Next
			cairo_close_path(Handle) ' 闭合
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			For i As Integer = 1 To Count - 1
				mcairo_line_to(Handle, ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5)
			Next
			mcairo_close_path(Handle) ' 闭合
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim pD2DPoints(0 To Count - 1) As D2D1_POINT_2F
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						For i As Integer = 0 To Count - 1
							pD2DPoints(i) = Type<D2D1_POINT_2F>(ScaleX(Points(i).X) * imgScaleX + imgOffsetX, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY)
						Next
						pSink->lpVtbl->BeginFigure(pSink, pD2DPoints(0), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddLines(pSink, @pD2DPoints(1), Count - 1)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_CLOSED)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
						pRenderTarget->lpVtbl->FillGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushFill), NULL) 'pBrushOpacity
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim tGpPoints(Count - 1) As GpPointF
				For i As Integer = 0 To Count - 1
					tGpPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX
					tGpPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				If GdipBrush Then GdipFillPolygon GdipGraphics, GdipBrush, @tGpPoints(0), Count, FillMode
				GdipDrawPolygon GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count
			Else
				Dim tPoints(Count - 1) As Point
				For i As Integer = 0 To Count - 1
					tPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX : tPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				.Polygon Handle, Cast(..Point Ptr, @tPoints(0)), Count
			End If
		#else
			Print "The function is not ready in this OS."  & "   Canvas.Polygon(Points() As Point, Count As Long)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.RoundRect(R As Rect, nWidth As Integer, nHeight As Integer)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		This.RoundRect R.Left, R.Top, R.Right, R.Bottom, nWidth, nHeight
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Chord(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		Dim As Single sx = ScaleX(x) * imgScaleX + imgOffsetX, sy = ScaleY(y) * imgScaleY + imgOffsetY
		Dim As Single sw = ScaleX(x1 - x) * imgScaleX, sh = ScaleY(y1 - y) * imgScaleY
		If sw <= 0 OrElse sh <= 0 Then Return
		
		Dim As Double cx = sx + sw / 2, cy = sy + sh / 2
		Dim As Double sX_ = ScaleX(nXRadial1) * imgScaleX + imgOffsetX, sY_ = ScaleY(nYRadial1) * imgScaleY + imgOffsetY
		Dim As Double eX_ = ScaleX(nXRadial2) * imgScaleX + imgOffsetX, eY_ = ScaleY(nYRadial2) * imgScaleY + imgOffsetY
		
		Dim As Double startAngle = Atan2(sY_ - cy, sX_ - cx)
		Dim As Double endAngle = Atan2(eY_ - cy, eX_ - cx)
		Dim As Double sweepAngle = endAngle - startAngle
		If sweepAngle <= 0 Then sweepAngle += 2 * G_PI
		
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, sX_, sY_)
			Dim As Double r = Min(sw, sh) / 2
			' 如果是椭圆需要 Save/Scale/Restore，此处简化采用半径较小的圆
			cairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			cairo_close_path(Handle) ' 闭合弦
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to(Handle, sX_, sY_)
			Dim As Double r = Min(sw, sh) / 2
			' 如果是椭圆需要 Save/Scale/Restore，此处简化采用半径较小的圆
			mcairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			mcairo_close_path(Handle) ' 闭合弦
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim As D2D1_ARC_SEGMENT arcSeg
						arcSeg.point = Type<D2D1_POINT_2F>(eX_, eY_)
						arcSeg.size = Type<D2D1_SIZE_F>(sw / 2, sh / 2)
						arcSeg.rotationAngle = 0
						arcSeg.sweepDirection = D2D1_SWEEP_DIRECTION_CLOCKWISE
						arcSeg.arcSize = IIf(sweepAngle > G_PI, D2D1_ARC_SIZE_LARGE, D2D1_ARC_SIZE_SMALL)
						
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						' 从弧的起点开始，画弧到终点，然后闭合图形（自动连回起点形成弦）
						pSink->lpVtbl->BeginFigure(pSink, Type<D2D1_POINT_2F>(sX_, sY_), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddArc(pSink, @arcSeg)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_CLOSED)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						If pBrushFill Then pRenderTarget->lpVtbl->FillGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushFill), NULL)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim As Double startAngleDeg = startAngle * 180.0 / G_PI
				Dim As Double sweepAngleDeg = sweepAngle * 180.0 / G_PI
				
				' GDI+ 没有直接的 GdipDrawChord，需要用 Path 实现
				Dim As GpPath Ptr path
				GdipCreatePath(0, @path)
				GdipAddPathArc(path, sx, sy, sw, sh, startAngleDeg, sweepAngleDeg)
				GdipClosePathFigure(path) ' 闭合
				
				If GdipBrush Then GdipFillPath(GdipGraphics, GdipBrush, path)
				GdipDrawPath(GdipGraphics, GdipPen, path)
				GdipDeletePath(path)
			Else
				.Chord(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY, ScaleX(nXRadial1) * imgScaleX, ScaleY(nYRadial1) * imgScaleY, ScaleX(nXRadial2) * imgScaleX, ScaleY(nYRadial2) * imgScaleY)
			End If
		#else
			Print "The function is not ready in this OS." & "  Canvas.Chord(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double))"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Pie(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		
		Dim As Single sx = ScaleX(x) * imgScaleX + imgOffsetX, sy = ScaleY(y) * imgScaleY + imgOffsetY
		Dim As Single sw = ScaleX(x1 - x) * imgScaleX, sh = ScaleY(y1 - y) * imgScaleY
		If sw <= 0 OrElse sh <= 0 Then Return
		
		Dim As Double cx = sx + sw / 2, cy = sy + sh / 2
		Dim As Double sX_ = ScaleX(nXRadial1) * imgScaleX + imgOffsetX, sY_ = ScaleY(nYRadial1) * imgScaleY + imgOffsetY
		Dim As Double eX_ = ScaleX(nXRadial2) * imgScaleX + imgOffsetX, eY_ = ScaleY(nYRadial2) * imgScaleY + imgOffsetY
		
		Dim As Double startAngle = Atan2(sY_ - cy, sX_ - cx)
		Dim As Double endAngle = Atan2(eY_ - cy, eX_ - cx)
		Dim As Double sweepAngle = endAngle - startAngle
		If sweepAngle <= 0 Then sweepAngle += 2 * G_PI
		#ifdef __USE_CAIRO__
			Dim As Double r = Min(sw, sh) / 2
			cairo_move_to(Handle, cx, cy) ' 移动到圆心
			cairo_line_to(Handle, sX_, sY_) ' 连线到弧起点
			cairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			cairo_close_path(Handle) ' 闭合回圆心
			cairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			cairo_fill_preserve(Handle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Double r = Min(sw, sh) / 2
			mcairo_move_to(Handle, cx, cy) ' 移动到圆心
			mcairo_line_to(Handle, sX_, sY_) ' 连线到弧起点
			mcairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			mcairo_close_path(Handle) ' 闭合回圆心
			mcairo_set_source_rgb(Handle, GetRedD(Brush.Color), GetGreenD(Brush.Color), GetBlueD(Brush.Color))
			mcairo_fill_preserve(Handle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim As D2D1_ARC_SEGMENT arcSeg
						arcSeg.point = Type<D2D1_POINT_2F>(eX_,eY_)
						arcSeg.size = Type<D2D1_SIZE_F>(sw / 2, sh / 2)
						arcSeg.rotationAngle = 0
						arcSeg.sweepDirection = D2D1_SWEEP_DIRECTION_CLOCKWISE
						arcSeg.arcSize = IIf(sweepAngle > G_PI, D2D1_ARC_SIZE_LARGE, D2D1_ARC_SIZE_SMALL)
						
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						pSink->lpVtbl->BeginFigure(pSink, Type<D2D1_POINT_2F>(cx, cy), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddLine(pSink, Type<D2D1_POINT_2F>(sX_, sY_))
						pSink->lpVtbl->AddArc(pSink, @arcSeg)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_CLOSED) ' 闭合回圆心
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						If pBrushFill Then pRenderTarget->lpVtbl->FillGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushFill), NULL)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim As Double startAngleDeg = startAngle * 180.0 / G_PI
				Dim As Double sweepAngleDeg = sweepAngle * 180.0 / G_PI
				If GdipBrush Then GdipFillPie(GdipGraphics, GdipBrush, sx, sy, sw, sh, startAngleDeg, sweepAngleDeg)
				GdipDrawPie(GdipGraphics, GdipPen, sx, sy, sw, sh, startAngleDeg, sweepAngleDeg)
			Else
				.Pie(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY, ScaleX(nXRadial1) * imgScaleX, ScaleY(nYRadial1) * imgScaleY, ScaleX(nXRadial2) * imgScaleX , ScaleY(nYRadial2) * imgScaleY)
			End If
		#else
			Print "The function is not ready in this OS." & "  Canvas.Pie(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Arc(x As Double, y As Double, x1 As Double, y1 As Double, xStart As Double, yStart As Double, xEnd As Double, yEnd As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		
		Dim As Single sx = ScaleX(x) * imgScaleX + imgOffsetX, sy = ScaleY(y) * imgScaleY + imgOffsetY
		Dim As Single sw = ScaleX(x1 - x) * imgScaleX, sh = ScaleY(y1 - y) * imgScaleY
		If sw <= 0 OrElse sh <= 0 Then Return ' 防止除零
		
		Dim As Double cx = sx + sw / 2, cy = sy + sh / 2
		Dim As Double sX_ = ScaleX(xStart) * imgScaleX + imgOffsetX, sY_ = ScaleY(yStart) * imgScaleY + imgOffsetY
		Dim As Double eX_ = ScaleX(xEnd) * imgScaleX + imgOffsetX, eY_ = ScaleY(yEnd) * imgScaleY + imgOffsetY
		
		' 计算起始角和扫掠角 (弧度)
		Dim As Double startAngle = Atan2(sY_ - cy, sX_ - cx)
		Dim As Double endAngle = Atan2(eY_ - cy, eX_ - cx)
		Dim As Double sweepAngle = endAngle - startAngle
		If sweepAngle <= 0 Then sweepAngle += 2 * G_PI ' 保证逆时针/顺时针一致性
		
		#ifdef __USE_CAIRO__
			' Cairo 的逻辑已在之前提供，此处省略或保留原有
			cairo_move_to Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5
			cairo_arc(Handle, cx, cy, Min(sw, sh) / 2, startAngle, endAngle)
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			' Cairo 的逻辑已在之前提供，此处省略或保留原有
			mcairo_move_to Handle, ScaleX(x) * imgScaleX + imgOffsetX - 0.5, ScaleY(y) * imgScaleY + imgOffsetY - 0.5
			mcairo_arc(Handle, cx, cy, Min(sw, sh) / 2, startAngle, endAngle)
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim As D2D1_ARC_SEGMENT arcSeg
						arcSeg.point = Type<D2D1_POINT_2F>(eX_, eY_) ' 终点
						arcSeg.size = Type<D2D1_SIZE_F>(sw / 2, sh / 2)
						arcSeg.rotationAngle = 0
						arcSeg.sweepDirection = D2D1_SWEEP_DIRECTION_CLOCKWISE
						arcSeg.arcSize = IIf(sweepAngle > G_PI, D2D1_ARC_SIZE_LARGE, D2D1_ARC_SIZE_SMALL)
						
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						pSink->lpVtbl->BeginFigure(pSink, Type<D2D1_POINT_2F>(sX_, sY_), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddArc(pSink, @arcSeg)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_OPEN)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder),DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				' GDI+ 需要角度制
				Dim As Double startAngleDeg = startAngle * 180.0 / G_PI
				Dim As Double sweepAngleDeg = sweepAngle * 180.0 / G_PI
				GdipDrawArc(GdipGraphics, GdipPen, sx, sy, sw, sh, startAngleDeg, sweepAngleDeg)
			Else
				.Arc(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY, ScaleX(xStart) * imgScaleX + imgOffsetX, ScaleY(yStart) * imgScaleY + imgOffsetY, ScaleX(xEnd) * imgScaleX + imgOffsetX, ScaleY(yEnd) * imgScaleY + imgOffsetY)
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.ArcTo(x As Double, y As Double, x1 As Double, y1 As Double, nXRadial1 As Double, nYRadial1 As Double, nXRadial2 As Double, nYRadial2 As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		
		Dim As Single sx = ScaleX(x) * imgScaleX + imgOffsetX, sy = ScaleY(y) * imgScaleY + imgOffsetY
		Dim As Single sw = ScaleX(x1 - x) * imgScaleX, sh = ScaleY(y1 - y) * imgScaleY
		If sw <= 0 OrElse sh <= 0 Then Return
		
		Dim As Double cx = sx + sw / 2, cy = sy + sh / 2
		Dim As Double sX_ = ScaleX(nXRadial1) * imgScaleX + imgOffsetX, sY_ = ScaleY(nYRadial1) * imgScaleY + imgOffsetY
		Dim As Double eX_ = ScaleX(nXRadial2) * imgScaleX + imgOffsetX, eY_ = ScaleY(nYRadial2) * imgScaleY + imgOffsetY
		
		Dim As Double startAngle = Atan2(sY_ - cy, sX_ - cx)
		Dim As Double endAngle = Atan2(eY_ - cy, eX_ - cx)
		Dim As Double sweepAngle = endAngle - startAngle
		If sweepAngle <= 0 Then sweepAngle += 2 * G_PI
		
		#ifdef __USE_CAIRO__
			Dim As Double r = Min(sw, sh) / 2
			cairo_move_to(Handle, FMoveToX, FMoveToY)
			cairo_line_to(Handle, sX_, sY_) ' 连线到弧起点
			cairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
			' 更新当前点
			FMoveToX = eX_: FMoveToY = eY_
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Double r = Min(sw, sh) / 2
			mcairo_move_to(Handle, FMoveToX, FMoveToY)
			mcairo_line_to(Handle, sX_, sY_) ' 连线到弧起点
			mcairo_arc(Handle, cx, cy, r, startAngle, endAngle)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
			' 更新当前点
			FMoveToX = eX_: FMoveToY = eY_
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry,@pSink) = S_OK Then
						Dim As D2D1_ARC_SEGMENT arcSeg
						arcSeg.point = Type<D2D1_POINT_2F>(eX_, eY_) ' 终点
						arcSeg.size = Type<D2D1_SIZE_F>(sw / 2, sh / 2)
						arcSeg.rotationAngle = 0
						arcSeg.sweepDirection = D2D1_SWEEP_DIRECTION_CLOCKWISE
						arcSeg.arcSize = IIf(sweepAngle > G_PI, D2D1_ARC_SIZE_LARGE, D2D1_ARC_SIZE_SMALL)
						
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						pSink->lpVtbl->BeginFigure(pSink, Type<D2D1_POINT_2F>(sX_, sY_), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddArc(pSink, @arcSeg)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_OPEN)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder),DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
				' 更新点到弧终点
				FMoveToX = eX_: FMoveToY = eY_
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim As Double startAngleDeg = startAngle * 180.0 / G_PI
				Dim As Double sweepAngleDeg = sweepAngle * 180.0 / G_PI
				GdipDrawLine(GdipGraphics, GdipPen, FMoveToX, FMoveToY, sX_, sY_)
				GdipDrawArc(GdipGraphics, GdipPen, sx, sy, sw, sh, startAngleDeg, sweepAngleDeg)
				FMoveToX = eX_: FMoveToY = eY_
			Else
				.ArcTo Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y)*imgScaleY + imgOffsetY, ScaleX(x1) * imgScaleX + imgOffsetX, ScaleY(y1) * imgScaleY + imgOffsetY, ScaleX(nXRadial1) * imgScaleX , ScaleY(nYRadial1) * imgScaleY, ScaleX(nXRadial2) * imgScaleX, ScaleY(nYRadial2) * imgScaleY
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.AngleArc(x As Double, y As Double, Radius As Double, startAngle As Double, sweepAngle As Double)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		Dim As Single cx = ScaleX(x) * imgScaleX + imgOffsetX
		Dim As Single cy = ScaleY(y) * imgScaleY + imgOffsetY
		Dim As Single r = ScaleX(Radius) * imgScaleX ' 假设各向同性缩放
		
		#ifdef __USE_CAIRO__
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			' Cairo的角度是弧度，且Y轴向下为正，因此负的sweepAngle对应GDI的正sweepAngle
			cairo_arc(Handle, cx, cy, r, -startAngle * G_PI / 180.0, -(startAngle + sweepAngle) * G_PI / 180.0)
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			' Cairo的角度是弧度，且Y轴向下为正，因此负的sweepAngle对应GDI的正sweepAngle
			mcairo_arc(Handle, cx, cy, r, -startAngle * G_PI / 180.0, -(startAngle + sweepAngle) * G_PI / 180.0)
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim As Single startRad = startAngle * G_PI / 180.0
						Dim As Single endRad = (startAngle + sweepAngle) * G_PI / 180.0
						
						' 计算起点和终点
						Dim As D2D1_POINT_2F startPoint = Type<D2D1_POINT_2F>(cx + r * Cos(startRad), cy - r * Sin(startRad))
						Dim As D2D1_POINT_2F endPoint = Type<D2D1_POINT_2F>(cx + r * Cos(endRad), cy - r * Sin(endRad))
						
						Dim As D2D1_ARC_SEGMENT arcSeg
						arcSeg.point = endPoint
						arcSeg.size = Type<D2D1_SIZE_F>(r, r)
						arcSeg.rotationAngle = 0
						arcSeg.sweepDirection = IIf(sweepAngle >= 0, D2D1_SWEEP_DIRECTION_COUNTER_CLOCKWISE, D2D1_SWEEP_DIRECTION_CLOCKWISE)
						arcSeg.arcSize = IIf(Abs(sweepAngle) > 180, D2D1_ARC_SIZE_LARGE, D2D1_ARC_SIZE_SMALL)
						
						pSink->lpVtbl->BeginFigure(pSink, startPoint, D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddArc(pSink, @arcSeg)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_OPEN)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder),DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				' 修复GDI+边界框：需转换为外接矩形
				Dim As Single sx = cx - r, sy = cy - r
				Dim As Single sw = r * 2, sh = r * 2
				GdipDrawArc(GdipGraphics, GdipPen, sx, sy, sw, sh, startAngle, sweepAngle)
			Else
				.MoveToEx Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, 0
				.AngleArc Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, ScaleX(Radius) * imgScaleX, startAngle, sweepAngle
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Polyline(Points() As Point, Count As Long)
		If Count < 2 Then Return
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			For i As Integer = 1 To Count - 1
				cairo_line_to(Handle, ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5)
			Next
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle) ' 折线不闭合不填充
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			For i As Integer = 1 To Count - 1
				mcairo_line_to(Handle, ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5)
			Next
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle) ' 折线不闭合不填充
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim pD2DPoints(0 To Count - 1) As D2D1_POINT_2F
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						For i As Integer = 0 To Count - 1
							pD2DPoints(i) = Type<D2D1_POINT_2F>(ScaleX(Points(i).X) * imgScaleX + imgOffsetX, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY)
						Next
						pSink->lpVtbl->BeginFigure(pSink, pD2DPoints(0), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddLines(pSink, @pD2DPoints(1), Count - 1)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_CLOSED)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim tGpPoints(Count - 1) As GpPointF
				For i As Integer = 0 To Count - 1
					tGpPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX
					tGpPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				GdipDrawLines GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count
			Else
				Dim tPoints(Count - 1) As Point
				For i As Integer = 0 To Count - 1
					tPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX : tPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				.Polyline Handle, Cast(..Point Ptr, @tPoints(0)), Count
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.PolylineTo(Points() As Point, Count As Long)
		If Count < 2 Then Return
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, FMoveToX, FMoveToY)
			For i As Integer = 0 To Count - 1
				Dim As Double px = ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5
				Dim As Double py = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5
				cairo_line_to(Handle, px, py)
			Next
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
			FMoveToX = ScaleX(Points(Count-1).X) * imgScaleX + imgOffsetX - 0.5
			FMoveToY = ScaleY(Points(Count - 1).Y) * imgScaleY + imgOffsetY - 0.5
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			mcairo_move_to(Handle, FMoveToX, FMoveToY)
			For i As Integer = 0 To Count - 1
				Dim As Double px = ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5
				Dim As Double py = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5
				mcairo_line_to(Handle, px, py)
			Next
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
			FMoveToX = ScaleX(Points(Count-1).X) * imgScaleX + imgOffsetX - 0.5
			FMoveToY = ScaleY(Points(Count - 1).Y) * imgScaleY + imgOffsetY - 0.5
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim pD2DPoints(0 To Count - 1) As D2D1_POINT_2F
						pSink->lpVtbl->SetFillMode(pSink, D2D1_FILL_MODE_WINDING)
						For i As Integer = 0 To Count - 1
							pD2DPoints(i) = Type<D2D1_POINT_2F>(ScaleX(Points(i).X) * imgScaleX + imgOffsetX, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY)
						Next
						pSink->lpVtbl->BeginFigure(pSink, pD2DPoints(0), D2D1_FIGURE_BEGIN_FILLED)
						pSink->lpVtbl->AddLines(pSink, @pD2DPoints(1), Count - 1)
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_CLOSED)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
				FMoveToX = ScaleX(Points(Count - 1).X) * imgScaleX + imgOffsetX
				FMoveToY = ScaleY(Points(Count - 1).Y) * imgScaleY + imgOffsetY
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				' 修复：PolylineTo应闭合，需加入起点(FMoveToX, FMoveToY)
				Dim tGpPoints(Count) As GpPointF ' 多一个起点
				tGpPoints(0).X = FMoveToX: tGpPoints(0).Y = FMoveToY
				For i As Integer = 0 To Count - 1
					tGpPoints(i+1).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX
					tGpPoints(i+1).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				GdipDrawLines GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count + 1
				FMoveToX = tGpPoints(Count).X: FMoveToY = tGpPoints(Count).Y
			Else
				Dim tPoints(Count - 1) As Point
				For i As Integer = 0 To Count - 1
					tPoints(i).X = ScaleX(Points(i).X)*imgScaleX + imgOffsetX : tPoints(i).Y = ScaleY(Points(i).Y)*imgScaleY + imgOffsetY
				Next
				.PolylineTo Handle, Cast(..Point Ptr, @tPoints(0)), Count
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.PolyBezier(Points() As Point, Count As Long)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		
		#ifdef __USE_CAIRO__
			If Count < 4 Then Return
			cairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			Dim i As Integer = 1
			While i + 2 <= Count - 1
				cairo_curve_to(Handle, _
				ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 1).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 1).Y) * imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 2).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 2).Y) * imgScaleY + imgOffsetY - 0.5)
				i += 3
			Wend
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Count < 4 Then Return
			mcairo_move_to(Handle, ScaleX(Points(0).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(0).Y) * imgScaleY + imgOffsetY - 0.5)
			Dim i As Integer = 1
			While i + 2 <= Count - 1
				mcairo_curve_to(Handle, _
				ScaleX(Points(i).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y) * imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 1).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 1).Y) * imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 2).X) * imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 2).Y) * imgScaleY + imgOffsetY - 0.5)
				i += 3
			Wend
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim pBegin As D2D1_POINT_2F = Type<D2D1_POINT_2F>(ScaleX(Points(0).X)*imgScaleX + imgOffsetX, ScaleY(Points(0).Y)*imgScaleY + imgOffsetY)
						pSink->lpVtbl->BeginFigure(pSink, pBegin, D2D1_FIGURE_BEGIN_FILLED)
						Dim i As Integer = 1
						While i + 2 <= Count - 1
							Dim bezSeg As D2D1_BEZIER_SEGMENT
							bezSeg.point1 = Type<D2D1_POINT_2F>(ScaleX(Points(i).X)*imgScaleX + imgOffsetX, ScaleY(Points(i).Y)*imgScaleY + imgOffsetY)
							bezSeg.point2 = Type<D2D1_POINT_2F>(ScaleX(Points(i + 1).X)*imgScaleX + imgOffsetX, ScaleY(Points(i + 1).Y)*imgScaleY + imgOffsetY)
							bezSeg.point3 = Type<D2D1_POINT_2F>(ScaleX(Points(i + 2).X)*imgScaleX + imgOffsetX, ScaleY(Points(i + 2).Y)*imgScaleY + imgOffsetY)
							pSink->lpVtbl->AddBezier(pSink, @bezSeg)
							i += 3
						Wend
						
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_OPEN)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder),DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim tGpPoints(Count - 1) As GpPointF
				For i As Integer = 0 To Count - 1
					tGpPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX
					tGpPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				If GdipBrush Then GdipFillClosedCurve(GdipGraphics, GdipBrush, Cast(GpPointF Ptr, @tGpPoints(0)), Count)
				GdipDrawBeziers(GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count)
			Else
				Dim tPoints(Count - 1) As Point
				For i As Integer = 0 To Count - 1
					tPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX : tPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				.PolyBezier Handle, Cast(..Point Ptr, @tPoints(0)), Count
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.PolyBezierTo(Points() As Point, Count As Long)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			If Count < 3 Then Return
			cairo_move_to(Handle, FMoveToX, FMoveToY)
			Dim i As Integer = 0
			While i + 2 <= Count - 1
				cairo_curve_to(Handle, _
				ScaleX(Points(i).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y)*imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 1).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 1).Y)*imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 2).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 2).Y)*imgScaleY + imgOffsetY - 0.5)
				i += 3
			Wend
			cairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			cairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			cairo_stroke(Handle)
			FMoveToX = ScaleX(Points(Count - 1).X)*imgScaleX + imgOffsetX - 0.5
			FMoveToY = ScaleY(Points(Count - 1).Y)*imgScaleY + imgOffsetY - 0.5
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Count < 3 Then Return
			mcairo_move_to(Handle, FMoveToX, FMoveToY)
			Dim i As Integer = 0
			While i + 2 <= Count - 1
				mcairo_curve_to(Handle, _
				ScaleX(Points(i).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i).Y)*imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 1).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 1).Y)*imgScaleY + imgOffsetY - 0.5, _
				ScaleX(Points(i + 2).X)*imgScaleX + imgOffsetX - 0.5, ScaleY(Points(i + 2).Y)*imgScaleY + imgOffsetY - 0.5)
				i += 3
			Wend
			mcairo_set_source_rgb(Handle, GetRedD(Pen.Color), GetGreenD(Pen.Color), GetBlueD(Pen.Color))
			mcairo_set_line_width(Handle, IIf(FDrawWidth > 0, FDrawWidth, 1)) ' a new context of a draw callback has the width 2
			mcairo_stroke(Handle)
			FMoveToX = ScaleX(Points(Count - 1).X)*imgScaleX + imgOffsetX - 0.5
			FMoveToY = ScaleY(Points(Count - 1).Y)*imgScaleY + imgOffsetY - 0.5
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim pGeometry As ID2D1PathGeometry Ptr
				If pD2D1Factory->lpVtbl->CreatePathGeometry(pD2D1Factory, @pGeometry) = S_OK Then
					'If pGeometry = 0 Then Print __FUNCTION__ & " Line: " & __LINE__ & ": can not run CreatePathGeometry! pD2D1Factory=" & pD2D1Factory : Return
					Dim pSink As ID2D1GeometrySink Ptr
					If pGeometry->lpVtbl->Open(pGeometry, @pSink) = S_OK Then
						Dim pBegin As D2D1_POINT_2F = Type<D2D1_POINT_2F>(ScaleX(Points(0).X)*imgScaleX + imgOffsetX, ScaleY(Points(0).Y)*imgScaleY + imgOffsetY)
						pSink->lpVtbl->BeginFigure(pSink, pBegin, D2D1_FIGURE_BEGIN_FILLED)
						Dim i As Integer = 1
						While i + 2 <= Count - 1
							Dim bezSeg As D2D1_BEZIER_SEGMENT
							bezSeg.point1 = Type<D2D1_POINT_2F>(ScaleX(Points(i).X)*imgScaleX + imgOffsetX, ScaleY(Points(i).Y)*imgScaleY + imgOffsetY)
							bezSeg.point2 = Type<D2D1_POINT_2F>(ScaleX(Points(i + 1).X)*imgScaleX + imgOffsetX, ScaleY(Points(i + 1).Y)*imgScaleY + imgOffsetY)
							bezSeg.point3 = Type<D2D1_POINT_2F>(ScaleX(Points(i + 2).X)*imgScaleX + imgOffsetX, ScaleY(Points(i + 2).Y)*imgScaleY + imgOffsetY)
							pSink->lpVtbl->AddBezier(pSink, @bezSeg)
							i += 3
						Wend
						
						pSink->lpVtbl->EndFigure(pSink, D2D1_FIGURE_END_OPEN)
						pSink->lpVtbl->Close(pSink)
						pSink->lpVtbl->Release(pSink)
						pRenderTarget->lpVtbl->DrawGeometry(pRenderTarget, Cast(ID2D1Geometry Ptr, pGeometry), Cast(ID2D1Brush Ptr, pBrushBorder), DrawWidth, pStrokeStyle)
					End If
					pGeometry->lpVtbl->Release(pGeometry)
				End If
				FMoveToX = ScaleX(Points(Count - 1).X)*imgScaleX + imgOffsetX
				FMoveToY = ScaleY(Points(Count - 1).Y)*imgScaleY + imgOffsetY
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim tGpPoints(Count - 1) As GpPointF
				For i As Integer = 0 To Count - 1
					tGpPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX
					tGpPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				'GdipFillPolygon GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count
				GdipDrawBeziers GdipGraphics, GdipPen, Cast(GpPointF Ptr, @tGpPoints(0)), Count
			Else
				Dim tPoints(Count - 1) As Point
				For i As Integer = 0 To Count - 1
					tPoints(i).X = ScaleX(Points(i).X) * imgScaleX + imgOffsetX : tPoints(i).Y = ScaleY(Points(i).Y) * imgScaleY + imgOffsetY
				Next
				.PolyBezierTo Handle, Cast(..Point Ptr, @tPoints(0)), Count
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.SetPixel(x As Double, y As Double, PixelColor As Integer)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		Dim As Single px = ScaleX(x) * imgScaleX + imgOffsetX
		Dim As Single py = ScaleY(y) * imgScaleY + imgOffsetY
		#ifdef __USE_CAIRO__
			' 修复：RGB顺序和数值(0-1)
			cairo_set_source_rgb(Handle, GetRed(PixelColor) / 255.0, GetGreen(PixelColor) / 255.0, GetBlue(PixelColor) / 255.0)
			cairo_rectangle(Handle, px, py, 1, 1)
			cairo_fill(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			' 修复：RGB顺序和数值(0-1)
			mcairo_set_source_rgb(Handle, GetRed(PixelColor) / 255.0, GetGreen(PixelColor) / 255.0, GetBlue(PixelColor) / 255.0)
			mcairo_rectangle(Handle, px, py, 1, 1)
			mcairo_fill(Handle)
		#elseif defined(__USE_WINAPI__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				' D2D使用1x1矩形填充模拟
				Dim As Double iRed = GetRed(PixelColor) / 255.0, iGreen = GetGreen(PixelColor) / 255.0, iBlue = GetBlue(PixelColor) / 255.0
				Dim As ID2D1SolidColorBrush Ptr pPixelBrush = 0
				pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @pPixelBrush)
				If pPixelBrush Then
					pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Type<D2D1_RECT_F>(px, py, px + 1, py + 1), Cast(ID2D1Brush Ptr, pPixelBrush))
					pPixelBrush->lpVtbl->Release(pPixelBrush)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				' GDI+ 同样用1x1矩形模拟
				Dim As GpBrush Ptr pPixelBrush = 0
				GdipCreateSolidFill(RGBtoARGB(PixelColor, FillOpacity), Cast(GpSolidFill Ptr Ptr, @pPixelBrush))
				If pPixelBrush Then
					GdipFillRectangle(GdipGraphics, pPixelBrush, px, py, 1, 1)
					GdipDeleteBrush(pPixelBrush)
				End If
			Else
				.SetPixel Handle, px, py, PixelColor
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Function Canvas.GetPixel(x As Double, y As Double) As Integer
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			Dim As cairo_surface_t Ptr surface = cairo_get_target(Handle)
			If surface <> 0 Then
				Dim As Integer fmt = cairo_image_surface_get_format(surface)
				If fmt = CAIRO_FORMAT_ARGB32 OrElse fmt = CAIRO_FORMAT_RGB24 Then
					Dim As Integer px = ScaleX(x) * imgScaleX + imgOffsetX
					Dim As Integer py = ScaleY(y) * imgScaleY + imgOffsetY
					Dim As Integer w = cairo_image_surface_get_width(surface)
					Dim As Integer h = cairo_image_surface_get_height(surface)
					If px >= 0 AndAlso py >= 0 AndAlso px < w AndAlso py < h Then
						Dim As Integer stride = cairo_image_surface_get_stride(surface)
						Dim As UByte Ptr dataPtr = cairo_image_surface_get_data(surface)
						If dataPtr <> 0 Then
							Dim As Integer idx = py * stride + px * 4
							Function = RGB(dataPtr[idx + 2], dataPtr[idx + 1], dataPtr[idx])
							If Not HandleSetted Then ReleaseDevice Handle_
							Return 0
						End If
					End If
				End If
			End If
			Function = 0
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Function = CanvasGetPixel(Handle, MffX(x), MffY(y))
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Function = .GetPixel(Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY)
		#else
			Function = 0
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Function
	
	#ifdef __USE_CAIRO__
		Private Sub Canvas.SetHandle(CanvasHandle As cairo_t Ptr)
			Handle = CanvasHandle
			HandleSetted = True
		End Sub
	#endif
	#ifdef __USE_WINAPI__
		Private Sub Canvas.SetHandle(CanvasHandle As HDC)
			#ifdef __USE_CAIRO__
				cairoSurface = cairo_win32_surface_create(CanvasHandle)
				Handle = cairo_create(cairoSurface)
				DeviceContextHandle = CanvasHandle
			#else
				Handle = CanvasHandle
				'SelectObject(Handle, Font.Handle)
				If FUseDirect2D AndAlso pD2D1Factory <> 0 AndAlso pDWriteFactory <> 0 Then
					'If (pRenderTarget = 0 OrElse ParentControl->Width <> PrevWidth OrElse ParentControl->Height <> PrevHeight) Then
					PrevWidth = ParentControl->Width
					PrevHeight = ParentControl->Height
					'If pRenderTarget = 0 Then
					Dim As ..Rect RC
					GetClientRect(ParentControl->Handle, @RC)
					ReleaseDirect2D
					Dim As D2D1_RENDER_TARGET_PROPERTIES rtProps
					With rtProps
						.type_ = D2D1_RENDER_TARGET_TYPE_SOFTWARE 'D2D1_RENDER_TARGET_TYPE_DEFAULT '
						.pixelFormat.format = DXGI_FORMAT_B8G8R8A8_UNORM   'DXGI_FORMAT_UNKNOWN  '
						.pixelFormat.alphaMode = D2D1_ALPHA_MODE_PREMULTIPLIED  'D2D1_ALPHA_MODE_UNKNOWN '
						.usage = D2D1_RENDER_TARGET_USAGE_NONE '
						.minLevel = D2D1_FEATURE_LEVEL_DEFAULT
					End With
					'Print __FUNCTION__ & " Line:" & __LINE__ & ". Initial CreateDCRenderTarget"
					'Dim As D2D1_HWND_RENDER_TARGET_PROPERTIES hwndProps
					'With hwndProps
					'	.hwnd = ParentControl->Handle
					'	.pixelSize.width = PrevWidth * xdpi
					'	.pixelSize.height = PrevHeight * xdpi 'ScaleY(Height)
					'	.presentOptions = D2D1_PRESENT_OPTIONS_NONE
					'End With
					'Dim As Long hr = pD2D1Factory->CreateHwndRenderTarget(pD2D1Factory,@rtProps, @hwndProps, @pRenderTarget)
					Dim As Long hr = pD2D1Factory->lpVtbl->CreateDCRenderTarget(pD2D1Factory, @rtProps, @pRenderTarget)
					If SUCCEEDED(hr) AndAlso pRenderTarget <> 0 Then
						pRenderTarget->lpVtbl->SetDpi(pRenderTarget, 96.0f, 96.0f)
						pRenderTarget->lpVtbl->BindDC(pRenderTarget, Handle, @RC)
						pRenderTarget->lpVtbl->SetTextAntialiasMode(pRenderTarget, D2D1_TEXT_ANTIALIAS_MODE_CLEARTYPE)
						pRenderTarget->lpVtbl->SetAntialiasMode(pRenderTarget, D2D1_ANTIALIAS_MODE_PER_PRIMITIVE)
						pDWriteFactory->lpVtbl->CreateTextFormat(pDWriteFactory, @(Font.Name), 0, DWRITE_FONT_WEIGHT_THIN, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, Font.Size * ydpi / 72 * 96, @"", @pTextFormat)
						Dim As Double iRed, iGreen, iBlue
						iRed = Abs(GetRed(Font.Color) / 255.0): iGreen = Abs(GetGreen(Font.Color) / 255.0): iBlue = Abs(GetBlue(Font.Color) / 255.0)
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @pBrushBorder)
						Dim As Integer iFillColor = IIf(FFillColor = -1 OrElse FFillColor = 0, FBackColor, FFillColor)
						iRed = Abs(GetRed(iFillColor) / 255.0): iGreen = Abs(GetGreen(iFillColor) / 255.0): iBlue = Abs(GetBlue(iFillColor) / 255.0)
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @pBrushFill)
						If pBrushOpacity = 0 Then pBrushOpacity = Cast(ID2D1Brush Ptr, pBrushFill)
					Else
						Print __FUNCTION__ & " Line:" & __LINE__ & ". Initial CreateDCRenderTarget failure! HR: 0x" & Hex(hr, 8)
						ReleaseDirect2D
						pRenderTarget = 0
						FUseDirect2D = False
					End If
					'Else
					'	pRenderTarget->Resize(@Type<D2D1_SIZE_U>(PrevWidth * xdpi, PrevHeight * ydpi))
					'End If
					'End If
					If pRenderTarget <> 0 Then pRenderTarget->lpVtbl->BeginDraw(pRenderTarget)
				ElseIf UsingGdip Then
					If GdipGraphics Then GdipDeleteGraphics(GdipGraphics)
					GdipCreateFromHDC(Handle, @GdipGraphics)
					If  GdipGraphics = NULL Then
						Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & " (Line " & __LINE__ & ") " & "Initial GdipGraphics failure! "
					Else
						GdipSetSmoothingMode(GdipGraphics, SmoothingModeAntiAlias)
						GdipSetCompositingQuality(GdipGraphics, &H3) 'CompositingQualityGammaCorrected
						GdipSetInterpolationMode(GdipGraphics, 7)
					End If
				End If
			#endif
			HandleSetted = True
		End Sub
	#elseif defined(__USE_JNI__)
		Private Sub Canvas.SetHandle(CanvasHandle As jobject)
			Handle = CanvasHandle
			HandleSetted = True
		End Sub
	#elseif Not defined(__USE_CAIRO__)
		Private Sub Canvas.SetHandle(CanvasHandle As Any Ptr)
			Handle = CanvasHandle
			HandleSetted = True
		End Sub
	#endif
	
	Private Property Canvas.UseDirect2D As Boolean
		Return FUseDirect2D
	End Property
	
	#ifdef __USE_WINAPI__
		Private Sub Canvas.ReleaseDirect2D
			If pBrushBorder <> 0 Then pBrushBorder->lpVtbl->Release(pBrushBorder): pBrushBorder = 0
			If pBrushFill <> 0 Then pBrushFill->lpVtbl->Release(pBrushFill): pBrushFill = 0
			If pRenderTarget <> 0 Then pRenderTarget->lpVtbl->Release(pRenderTarget): pRenderTarget = 0
			If pTextFormat Then pTextFormat->lpVtbl->Release(pTextFormat): pTextFormat = 0
			If pTargetBitmap Then pTargetBitmap->lpVtbl->Release(pTargetBitmap): pTargetBitmap = 0
		End Sub
	#endif
	
	Private Property Canvas.UseDirect2D(Value As Boolean)
		FUseDirect2D = Value
		Dim As Long hr = 0
		#ifdef __USE_WINAPI__
			If Value Then
				''Print "hD2D1=" & hD2D1
				'If hD2D1 = 0 Then
				'	hr = LoadD2D1
				'Else
				'	hr = 1
				'End If
				'UsingGdip = False
			Else
				If pRenderTarget <> 0 Then ReleaseDirect2D
			End If
			'FUseDirect2D = IIf(pRenderTarget <> 0, True, False)
			'Print __FUNCTION__ & " Line:" & __LINE__ & " FUseDirect2D = " & IIf(FUseDirect2D, "true" , "False") &  " pD2D1Factory =" & pD2D1Factory & " pRenderTarget =" & pRenderTarget
		#endif
	End Property
	
	Private Sub Canvas.UnSetHandle()
		#if defined(__USE_CAIRO__) AndAlso Not defined(__USE_GTK__)
			cairo_destroy(Handle)
			cairo_surface_destroy(cairoSurface)
			Handle = 0
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				pRenderTarget->lpVtbl->EndDraw(pRenderTarget, 0, 0)
			ElseIf UsingGdip Then
				If GdipGraphics Then GdipDeleteGraphics(GdipGraphics)
				' Must clear the pointer: the next paint session's SetHandle
				' deletes whatever is in GdipGraphics before recreating it, so a
				' dangling pointer here turned every repaint into a double free
				' of a GpGraphics object
				GdipGraphics = 0
			End If
			If hGdipPath <> 0 Then GdipDeletePath(hGdipPath)
			hGdipPath = 0
			Handle = 0
		#endif
		HandleSetted = False
	End Sub

	'Path-based drawing (Windows: GDI+, GTK: cairo, WASM/JNI: mcairo).
	'The Path* methods work in device (physical) pixels: no Canvas scale transform is
	'applied, so a control that already scales its geometry can feed its coordinates in
	'directly. Colors are passed the same way the control renders them on its platform
	'(ARGB on Windows, the ShiftColor layout on GTK/WASM) and Opacity is 0..100.
	Private Sub Canvas.PathStart()
		#ifdef __USE_CAIRO__
			cairo_new_path(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_new_path(Handle)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath <> 0 Then GdipDeletePath(hGdipPath)
			hGdipPath = 0
			GdipCreatePath(0, @hGdipPath)
		#endif
	End Sub

	Private Sub Canvas.PathMoveTo(x As Double, y As Double)
		#ifdef __USE_CAIRO__
			cairo_move_to(Handle, x, y)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_move_to(Handle, x, y)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			GdipStartPathFigure(hGdipPath)
			'The FLOAT variants: the I variants would truncate a fractional
			'coordinate (a half-pixel outset) back to the integer grid
			GdipAddPathLine(hGdipPath, x, y, x, y)
		#endif
	End Sub

	Private Sub Canvas.PathLineTo(x As Double, y As Double)
		#ifdef __USE_CAIRO__
			cairo_line_to(Handle, x, y)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_line_to(Handle, x, y)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			Dim pLast As GpPointF
			If GdipGetPathLastPoint(hGdipPath, @pLast) = 0 Then
				GdipAddPathLine(hGdipPath, pLast.x, pLast.y, x, y)
			Else
				GdipAddPathLine(hGdipPath, x, y, x, y)
			End If
		#endif
	End Sub

	Private Sub Canvas.PathArc(x As Double, y As Double, W As Double, H As Double, StartAngle As Double, SweepAngle As Double)
		#ifdef __USE_CAIRO__
			If W = 0 OrElse H = 0 Then Exit Sub
			cairo_save(Handle)
			cairo_translate(Handle, x + W / 2, y + H / 2)
			cairo_scale(Handle, W / 2, H / 2)
			If SweepAngle >= 0 Then
				cairo_arc(Handle, 0, 0, 1, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			Else
				cairo_arc_negative(Handle, 0, 0, 1, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			End If
			cairo_restore(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			If W = 0 OrElse H = 0 Then Exit Sub
			If SweepAngle >= 0 Then
				mcairo_arc(Handle, x + W / 2, y + H / 2, W / 2, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			Else
				mcairo_arc_negative(Handle, x + W / 2, y + H / 2, W / 2, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			End If
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			GdipAddPathArc(hGdipPath, x, y, W, H, StartAngle, SweepAngle)
		#endif
	End Sub

	Private Sub Canvas.PathPie(x As Double, y As Double, W As Double, H As Double, StartAngle As Double, SweepAngle As Double)
		#ifdef __USE_CAIRO__
			If W = 0 OrElse H = 0 Then Exit Sub
			cairo_save(Handle)
			cairo_translate(Handle, x + W / 2, y + H / 2)
			cairo_scale(Handle, W / 2, H / 2)
			cairo_move_to(Handle, 0, 0)
			If SweepAngle >= 0 Then
				cairo_arc(Handle, 0, 0, 1, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			Else
				cairo_arc_negative(Handle, 0, 0, 1, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			End If
			cairo_restore(Handle)
			cairo_close_path(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			If W = 0 OrElse H = 0 Then Exit Sub
			mcairo_move_to(Handle, x + W / 2, y + H / 2)
			If SweepAngle >= 0 Then
				mcairo_arc(Handle, x + W / 2, y + H / 2, W / 2, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			Else
				mcairo_arc_negative(Handle, x + W / 2, y + H / 2, W / 2, StartAngle * G_PI / 180, (StartAngle + SweepAngle) * G_PI / 180)
			End If
			mcairo_close_path(Handle)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			GdipAddPathPie(hGdipPath, x, y, W, H, StartAngle, SweepAngle)
		#endif
	End Sub

	Private Sub Canvas.PathRoundRect(x As Double, y As Double, W As Double, H As Double, Radius As Double)
		'One knob for all four corners: the historical behaviour, kept exactly
		'as it was (including the Windows half-pixel outset for a square rect).
		PathRoundRect(x, y, W, H, Radius, Radius, Radius, Radius)
	End Sub

	Private Sub Canvas.PathRoundRect(x As Double, y As Double, W As Double, H As Double, RadiusTopLeft As Double, RadiusTopRight As Double, RadiusBottomRight As Double, RadiusBottomLeft As Double)
		'Composed from four quarter arcs: consecutive PathArcs connect with a
		'line on every backend (GDI+ connects consecutive figures, cairo draws
		'a line from the current point to the arc start). Each corner may have
		'its own radius; when they are all equal the single-radius code path is
		'used so the default look does not change by a single pixel.
		If W <= 0 OrElse H <= 0 Then Exit Sub
		Dim radTL As Double = RadiusTopLeft
		Dim radTR As Double = RadiusTopRight
		Dim radBR As Double = RadiusBottomRight
		Dim radBL As Double = RadiusBottomLeft
		If radTL < 0 Then radTL = 0
		If radTR < 0 Then radTR = 0
		If radBR < 0 Then radBR = 0
		If radBL < 0 Then radBL = 0

		If radTL = radTR AndAlso radTR = radBR AndAlso radBR = radBL Then
			Dim r As Double = radTL
		Dim rMax As Double = IIf(W < H, W, H) / 2
		If r > rMax Then r = rMax
		If r < 0 Then r = 0
		If r = 0 Then
			#ifdef __USE_WINAPI__
				'GDI+ maps path coordinates to PIXEL CENTRES, so a polygon
				'stretched exactly over (x, y)-(x+W, y+H) runs its left and top
				'edge through the centre of the first pixel row/column and
				'half-covers it - blended with whatever the target bitmap held,
				'that is the 1px grey line every owner-drawn control showed
				'along its top and left edge. Outset by half a pixel so the fill
				'covers the requested pixel rect EXACTLY (cairo/mcairo already
				'speak the boundary convention and need no shift).
				PathMoveTo(x - 0.5, y - 0.5)
				PathLineTo(x + W - 0.5, y - 0.5)
				PathLineTo(x + W - 0.5, y + H - 0.5)
				PathLineTo(x - 0.5, y + H - 0.5)
				PathClose
			#else
			PathMoveTo(x, y)
			PathLineTo(x + W, y)
			PathLineTo(x + W, y + H)
			PathLineTo(x, y + H)
			PathClose
			#endif
		Else
			PathArc(x, y, r * 2, r * 2, 180, 90)
			PathArc(x + W - r * 2, y, r * 2, r * 2, 270, 90)
			PathArc(x + W - r * 2, y + H - r * 2, r * 2, r * 2, 0, 90)
			PathArc(x, y + H - r * 2, r * 2, r * 2, 90, 90)
			PathClose
			End If
			Exit Sub
		End If

		'Neighbouring radii may not overlap along an edge: shrink all four by
		'the same factor (the CSS border-radius rule). A radius of zero on one
		'corner simply becomes a straight line to that corner point.
		Dim fScale As Double = 1
		If radTL + radTR > W Then fScale = IIf(W / (radTL + radTR) < fScale, W / (radTL + radTR), fScale)
		If radBL + radBR > W Then fScale = IIf(W / (radBL + radBR) < fScale, W / (radBL + radBR), fScale)
		If radTL + radBL > H Then fScale = IIf(H / (radTL + radBL) < fScale, H / (radTL + radBL), fScale)
		If radTR + radBR > H Then fScale = IIf(H / (radTR + radBR) < fScale, H / (radTR + radBR), fScale)
		If fScale < 1 Then
			radTL *= fScale : radTR *= fScale : radBR *= fScale : radBL *= fScale
		End If
		PathMoveTo(x, y + radTL)
		If radTL > 0 Then PathArc(x, y, radTL * 2, radTL * 2, 180, 90)
		PathLineTo(x + W - radTR, y)
		If radTR > 0 Then PathArc(x + W - radTR * 2, y, radTR * 2, radTR * 2, 270, 90)
		PathLineTo(x + W, y + H - radBR)
		If radBR > 0 Then PathArc(x + W - radBR * 2, y + H - radBR * 2, radBR * 2, radBR * 2, 0, 90)
		PathLineTo(x + radBL, y + H)
		If radBL > 0 Then PathArc(x, y + H - radBL * 2, radBL * 2, radBL * 2, 90, 90)
		PathClose
	End Sub

	Private Sub Canvas.PathCurveTo(x1 As Double, y1 As Double, x2 As Double, y2 As Double, x3 As Double, y3 As Double)
		#ifdef __USE_CAIRO__
			cairo_curve_to(Handle, x1, y1, x2, y2, x3, y3)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_curve_to(Handle, x1, y1, x2, y2, x3, y3)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			'GDI+ bezier needs the explicit start point (cairo implies the current one)
			Dim pLast As GpPointF
			If GdipGetPathLastPoint(hGdipPath, @pLast) = 0 Then
				GdipAddPathBezier(hGdipPath, pLast.x, pLast.y, x1, y1, x2, y2, x3, y3)
			Else
				GdipAddPathBezier(hGdipPath, x1, y1, x1, y1, x2, y2, x3, y3)
			End If
		#endif
	End Sub

	Private Sub Canvas.PathAddPolyline(ByVal Points As Any Ptr, ByVal Count As Long)
		#ifdef __USE_CAIRO__
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			For i As Long = 0 To Count - 1
				cairo_line_to(Handle, pPt[i].X, pPt[i].Y)
			Next
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			For i As Long = 0 To Count - 1
				mcairo_line_to(Handle, pPt[i].X, pPt[i].Y)
			Next
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			If Count > 0 Then GdipAddPathLine2I(hGdipPath, Cast(GpPoint Ptr, Points), Count)
		#endif
	End Sub

	Private Sub Canvas.PathAddCurve(ByVal Points As Any Ptr, ByVal Count As Long)
		#ifdef __USE_CAIRO__
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			If Count <= 0 Then Exit Sub
			For i As Long = 1 To Count - 1
				Dim Y As Double
				If i Mod 2 = 1 Then
					If pPt[i].Y > pPt[i - 1].Y Then
						Y = IIf(pPt[i - 1].Y > pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					Else
						Y = IIf(pPt[i - 1].Y < pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					End If
				Else
					If pPt[i].Y > pPt[i - 1].Y Then
						Y = IIf(pPt[i - 1].Y < pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					Else
						Y = IIf(pPt[i - 1].Y > pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					End If
				End If
				cairo_curve_to(Handle, pPt[i - 1].X, pPt[i - 1].Y, (pPt[i].X + pPt[i - 1].X) / 2, Y, pPt[i].X, pPt[i].Y)
			Next
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			If Count <= 0 Then Exit Sub
			For i As Long = 1 To Count - 1
				Dim Y As Double
				If i Mod 2 = 1 Then
					If pPt[i].Y > pPt[i - 1].Y Then
						Y = IIf(pPt[i - 1].Y > pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					Else
						Y = IIf(pPt[i - 1].Y < pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					End If
				Else
					If pPt[i].Y > pPt[i - 1].Y Then
						Y = IIf(pPt[i - 1].Y < pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					Else
						Y = IIf(pPt[i - 1].Y > pPt[i].Y, pPt[i - 1].Y, pPt[i].Y)
					End If
				End If
				mcairo_curve_to(Handle, pPt[i - 1].X, pPt[i - 1].Y, (pPt[i].X + pPt[i - 1].X) / 2, Y, pPt[i].X, pPt[i].Y)
			Next
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 Then GdipCreatePath(0, @hGdipPath)
			If Count > 0 Then GdipAddPathCurveI(hGdipPath, Cast(GpPoint Ptr, Points), Count)
		#endif
	End Sub

	Private Sub Canvas.PathClose()
		#ifdef __USE_CAIRO__
			cairo_close_path(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_close_path(Handle)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath <> 0 Then GdipClosePathFigure(hGdipPath)
		#endif
	End Sub

	Private Sub Canvas.PathDiscard()
		#ifdef __USE_CAIRO__
			cairo_new_path(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			mcairo_new_path(Handle)
		#elseif defined(__USE_WINAPI__)
			If hGdipPath <> 0 Then GdipDeletePath(hGdipPath)
			hGdipPath = 0
		#endif
	End Sub

	Private Sub Canvas.FillPath(PathColor As ULong, Opacity As Long = 100)
		#ifdef __USE_CAIRO__
			cairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			cairo_fill_preserve(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			'The mcairo shim has no fill_preserve: keep the path by copying it
			'before the fill and appending it back afterwards
			Dim pKeep As Any Ptr = mcairo_copy_path(Handle)
			mcairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			mcairo_fill(Handle)
			If pKeep <> 0 Then
				mcairo_append_path(Handle, pKeep)
				mcairo_path_destroy(pKeep)
			End If
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 OrElse GdipGraphics = 0 Then Exit Sub
			Dim hBrush As GpSolidFill Ptr = 0
			GdipCreateSolidFill(PathColor, @hBrush)
			GdipFillPath(GdipGraphics, Cast(GpBrush Ptr, hBrush), hGdipPath)
			GdipDeleteBrush(Cast(GpBrush Ptr, hBrush))
		#endif
	End Sub

	Private Sub Canvas.FillPathGradient(PathColor As ULong, GradientColor As ULong, Opacity As Long = 100, GradientOpacity As Long = 10, RLeft As Double = 0, RTop As Double = 0, RWidth As Double = 0, RHeight As Double = 0, Angle As Single = 90)
		#ifdef __USE_CAIRO__
			Dim As Double CX = RLeft + RWidth / 2, CY = RTop + RHeight / 2
			Dim As Double Half = Sqr(RWidth * RWidth + RHeight * RHeight) / 2
			Dim As Double Rad = Angle * G_PI / 180
			Dim As Double DX = Cos(Rad), DY = Sin(Rad)
			Dim As cairo_pattern_t Ptr Pattern = cairo_pattern_create_linear(CX - DX * Half, CY - DY * Half, CX + DX * Half, CY + DY * Half)
			cairo_pattern_add_color_stop_rgba(Pattern, 0, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			cairo_pattern_add_color_stop_rgba(Pattern, 1, GetRedD(GradientColor), GetGreenD(GradientColor), GetBlueD(GradientColor), GradientOpacity / 100)
			cairo_set_source(Handle, Pattern)
			cairo_fill_preserve(Handle)
			cairo_pattern_destroy(Pattern)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			'The mcairo shim has no fill_preserve: keep the path by copying it
			'before the fill and appending it back afterwards
			Dim pKeep As Any Ptr = mcairo_copy_path(Handle)
			mcairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			mcairo_fill(Handle)
			If pKeep <> 0 Then
				mcairo_append_path(Handle, pKeep)
				mcairo_path_destroy(pKeep)
			End If
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 OrElse GdipGraphics = 0 Then Exit Sub
			Dim hBrush As GpLineGradient Ptr = 0
			Dim rGradient As GpRect = Type<GpRect>(CInt(RLeft), CInt(RTop), CInt(RWidth), CInt(RHeight))
			GdipCreateLineBrushFromRectWithAngleI(@rGradient, PathColor, GradientColor, Angle, 0, WrapModeTileFlipXY, @hBrush)
			'Gamma-corrected compositing slows antialiased gradient fills down
			'by an order of magnitude: fill with AssumedLinear (4), restore after
			Dim OldQuality As CompositingQuality
			GdipGetCompositingQuality(GdipGraphics, @OldQuality)
			GdipSetCompositingQuality(GdipGraphics, Cast(CompositingQuality, 4))
			GdipFillPath(GdipGraphics, Cast(GpBrush Ptr, hBrush), hGdipPath)
			GdipSetCompositingQuality(GdipGraphics, OldQuality)
			GdipDeleteBrush(Cast(GpBrush Ptr, hBrush))
		#endif
	End Sub

	Private Sub Canvas.StrokePath(PathColor As ULong, PenWidth As Single = 1, Opacity As Long = 100, ByVal RoundCap As Boolean = False)
		#ifdef __USE_CAIRO__
			cairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			cairo_set_line_width(Handle, PenWidth)
			'Set the round cap and put it back: the cap is canvas state, and the
			'next stroke on this canvas expects the default butt
			If RoundCap Then cairo_set_line_cap(Handle, CAIRO_LINE_CAP_ROUND)
			cairo_stroke_preserve(Handle)
			If RoundCap Then cairo_set_line_cap(Handle, CAIRO_LINE_CAP_BUTT)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			'Same preserve trick as FillPath (the mcairo shim has no stroke_preserve);
			'the shim has no cap state, so RoundCap stays flat there
			Dim pKeep As Any Ptr = mcairo_copy_path(Handle)
			mcairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			mcairo_set_line_width(Handle, PenWidth)
			mcairo_stroke(Handle)
			If pKeep <> 0 Then
				mcairo_append_path(Handle, pKeep)
				mcairo_path_destroy(pKeep)
			End If
		#elseif defined(__USE_WINAPI__)
			If hGdipPath = 0 OrElse GdipGraphics = 0 Then Exit Sub
			Dim hPen As GpPen Ptr = 0
			GdipCreatePen1(PathColor, PenWidth, UnitPixel, @hPen)
			If RoundCap Then GdipSetPenLineCap197819(hPen, LineCapRound, LineCapRound, DashCapFlat)
			GdipDrawPath(GdipGraphics, hPen, hGdipPath)
			GdipDeletePen(hPen)
		#endif
	End Sub

	Private Sub Canvas.StrokePolyline(ByVal Points As Any Ptr, ByVal Count As Long, PathColor As ULong, PenWidth As Single = 1, Opacity As Long = 100)
		#ifdef __USE_CAIRO__
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			If Count <= 0 Then Exit Sub
			cairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			cairo_set_line_width(Handle, PenWidth)
			cairo_move_to(Handle, pPt[0].X, pPt[0].Y)
			For i As Long = 1 To Count - 1
				cairo_line_to(Handle, pPt[i].X, pPt[i].Y)
			Next
			cairo_stroke(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			Dim pPt As Point Ptr = Cast(Point Ptr, Points)
			If Count <= 0 Then Exit Sub
			mcairo_set_source_rgba(Handle, GetRedD(PathColor), GetGreenD(PathColor), GetBlueD(PathColor), Opacity / 100)
			mcairo_set_line_width(Handle, PenWidth)
			mcairo_move_to(Handle, pPt[0].X, pPt[0].Y)
			For i As Long = 1 To Count - 1
				mcairo_line_to(Handle, pPt[i].X, pPt[i].Y)
			Next
			mcairo_stroke(Handle)
		#elseif defined(__USE_WINAPI__)
			If GdipGraphics = 0 OrElse Count <= 1 Then Exit Sub
			Dim hPen As GpPen Ptr = 0
			GdipCreatePen1(PathColor, PenWidth, UnitPixel, @hPen)
			GdipDrawLinesI(GdipGraphics, hPen, Cast(GpPoint Ptr, Points), Count)
			GdipDeletePen(hPen)
		#endif
	End Sub

	Private Function Canvas.PathCopy() As Any Ptr
		#ifdef __USE_CAIRO__
			Return cairo_copy_path(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__)
			Return mcairo_copy_path(Handle)
		#elseif defined(__USE_WINAPI__)
			Dim pClone As GpPath Ptr = 0
			If hGdipPath <> 0 Then GdipClonePath(hGdipPath, @pClone)
			Return pClone
		#else
			'macOS, iOS: the Canvas has no path to copy
			Return 0
		#endif
	End Function

	Private Sub Canvas.TextOut(x As Double, y As Double, ByRef s As WString, FG As Integer = -1, BK As Integer = -1)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		Dim As Double StartX = ScaleX(x) * imgScaleX + imgOffsetX
		Dim As Double StartY = ScaleY(y) * imgScaleY + imgOffsetY
		#ifdef __USE_GTK__
			Dim As PangoRectangle extend2
			Dim As Double iRed, iGreen, iBlue
			CanvasEnsureLayout
			If s = "" Then
				pango_layout_set_text(layout, !"\0", 0)
			Else
				pango_layout_set_text(layout, ToUtf8(s), Len(ToUtf8(s)))
			End If
			pango_cairo_update_layout(Handle, layout)
			#ifdef pango_version
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(layout, 0)
			#else
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(layout, 0)
			#endif
			pango_layout_line_get_pixel_extents(pl, NULL, @extend2)
			If BK <> -1 Then
				iRed = Abs(GetRed(BK) / 255.0): iGreen = Abs(GetGreen(BK) / 255.0): iBlue = Abs(GetBlue(BK) / 255.0)
				cairo_set_source_rgb(Handle, iRed, iGreen, iBlue)
				cairo_rectangle (Handle, StartX- 0.5, StartY- 0.5, extend2.width, extend2.height)
				cairo_fill (Handle)
			End If
			' The text begins at y like in WinAPI: the baseline is the ascent (-y of the logical extents) below it
			cairo_move_to(Handle, StartX + 0.5, StartY - extend2.y + 0.5)
			If FG = -1 Then
				iRed = Abs(GetRed(Font.Color) / 255.0): iGreen = Abs(GetGreen(Font.Color) / 255.0): iBlue = Abs(GetBlue(Font.Color) / 255.0)
			Else
				iRed = Abs(GetRed(FG) / 255.0): iGreen = Abs(GetGreen(FG) / 255.0): iBlue = Abs(GetBlue(FG) / 255.0)
			End If
			cairo_set_source_rgb(Handle, iRed, iGreen, iBlue)
			pango_cairo_show_layout_line(Handle, pl)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			CanvasText(Handle, StartX, StartY, ToUtf8(s), IIf(FG = -1, Font.Color, FG), BK, ToUtf8(Font.Name), MffFontSize, Font.Bold, Font.Italic)
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Dim As ..Size Sz = Type<..Size>(TextWidth(s), TextHeight(s))
					Dim As D2D1_RECT_F Rc = Type<D2D1_RECT_F>(StartX - 1, StartY - 1, StartX + ScaleX(Sz.cx) * imgScaleX + 1, StartY + ScaleY(Sz.cy) * imgScaleY + 1)
					Dim ClrFG As D2D1_COLOR_F
					If FG = -1 Then
						ClrFG = Type<D2D1_COLOR_F>(Abs(GetRed(Font.Color) / 255.0), Abs(GetGreen(Font.Color) / 255.0), Abs(GetBlue(Font.Color) / 255.0), 1.0)
					Else
						ClrFG = Type<D2D1_COLOR_F>(Abs(GetRed(FG) / 255.0), Abs(GetGreen(FG) / 255.0), Abs(GetBlue(FG) / 255.0), 1.0)
					End If
					If pBrushBorder <> 0 Then
						pBrushBorder->lpVtbl->SetColor(pBrushBorder, @ClrFG)
					Else
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @ClrFG, 0, @pBrushBorder)
					End If
					If BK <> -1 Then
						Dim Clr As D2D1_COLOR_F  = Type<D2D1_COLOR_F>(Abs(GetRed(BK) / 255.0), Abs(GetGreen(BK) / 255.0), Abs(GetBlue(BK) / 255.0), 1.0)
						Dim pBrushBK As ID2D1SolidColorBrush Ptr = 0
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @Clr, 0, @pBrushBK)
						If pBrushBK <> 0 Then
							pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Rc, Cast(ID2D1Brush Ptr, pBrushBK))
							pRenderTarget->lpVtbl->DrawRectangle(pRenderTarget, @Rc, Cast(ID2D1Brush Ptr, pBrushBK), 1, NULL)
							pBrushBK->lpVtbl->Release(pBrushBK)
						End If
					End If
					pRenderTarget->lpVtbl->DrawText(pRenderTarget, @s, Len(s), pTextFormat, @Rc, Cast(ID2D1Brush Ptr, pBrushBorder))
			Else
				SetBkMode Handle, TRANSPARENT
				If FG = -1 Then SetTextColor(Handle, Font.Color) Else SetTextColor(Handle, FG)
				If BK = -1 Then
					Brush = GetStockObject(NULL_BRUSH)
				Else
					SetBkColor(Handle, BK)
					SetBkMode(Handle, OPAQUE)
				End If
				SelectObject(Handle, Font.Handle)
				.TextOut(Handle, StartX, StartY, @s, Len(s))
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Function Canvas.Get(x As Double, y As Double, nWidth As Integer, nHeight As Integer, ByRef ImageSource As My.Sys.Drawing.BitmapType) As Any Ptr
		#if defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			Return 0
		#else
			Return Get(x, y, nWidth , nHeight, ImageSource.Handle)
		#endif
	End Function
	
	Private Function Canvas.Get(x As Double, y As Double, nWidth As Integer, nHeight As Integer, ByVal ImageSource As Any Ptr) As Any Ptr
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_GTK__
			Dim As GdkPixbuf Ptr ImageDest
			If nWidth <> 0 AndAlso nHeight <> 0 Then
				ImageDest = gdk_pixbuf_new(GDK_COLORSPACE_RGB, True, 8 , nWidth, nHeight)
				If ImageDest Then
					gdk_pixbuf_copy_area(ImageSource, x, y, nWidth, nHeight, ImageDest, 0, 0)
					Return ImageDest
				End If
			End If
			Return 0
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Dim As GpImage Ptr pImage1
			Dim As GpImage Ptr pImage2
			Dim As HBITMAP     ImageDest
			GdipCreateBitmapFromHBITMAP(ImageSource, NULL, Cast(GpBitmap Ptr Ptr, @pImage1))
			GdipCloneBitmapArea (x, y, nWidth, nHeight, 0, Cast(GpBitmap Ptr , pImage1) , Cast(GpBitmap Ptr Ptr, @pImage2))
			If UsingGdip Then
				' // Free the image
				If pImage1 Then GdipDisposeImage pImage1
				Return pImage2
			Else
				GdipCreateHBITMAPFromBitmap(Cast(GpBitmap Ptr , pImage2) , @ImageDest, 0)
				If pImage1 Then GdipDisposeImage pImage1
				If pImage2 Then GdipDisposeImage pImage2
				Return ImageDest
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
		Return 0
	End Function
	
	Private Sub Canvas.DrawAlpha(x As Double, y As Double, nWidth As Double = -1, nHeight As Double = -1, ByRef Image As My.Sys.Drawing.BitmapType, iSourceAlpha As Integer = 255)
		If nWidth = -1 Then nWidth = ScaleX(Image.Width)
		If nHeight = -1 Then nHeight = ScaleY(Image.Height)
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If CBool(Image.pImage = NULL) OrElse UsingGdip = False OrElse UseDirect2D = True Then
				DrawAlpha(x, y, nWidth, nHeight, Image.Handle, iSourceAlpha)
			Else
				If Image.pImage <> NULL Then DrawAlpha(x, y, nWidth, nHeight, Image.pImage, iSourceAlpha)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Any Ptr Handle_
			If Not HandleSetted Then Handle_ = GetDevice
			CanvasImage(Handle, MffImagePath(Image), x, y, IIf(nWidth > 0, nWidth, -1), IIf(nHeight > 0, nHeight, -1), iSourceAlpha)
			If Not HandleSetted Then ReleaseDevice Handle_
		#else
			DrawAlpha(x, y, nWidth, nHeight, Image.Handle, iSourceAlpha)
		#endif
	End Sub
	
	#ifdef __USE_WINAPI__
		Function GuidFrom(ByRef s As WString) As GUID
			Dim g As GUID
			CLSIDFromString(@s, @g)
			Return g
		End Function
		
		Private Function Canvas.CreateD2DBitmapFromHBITMAP Overload(ByVal pRT As ID2D1DCRenderTarget Ptr, ByVal hBmp As HBITMAP, ByRef pOut As ID2D1Bitmap Ptr) As HRESULT
			Dim hr As HRESULT = E_FAIL
			pOut = 0
			Dim As Integer Index = pID2D1BitmapList.IndexOf(hBmp)
			If Index <> -1 Then  
				pOut = Cast(ID2D1Bitmap Ptr, pID2D1BitmapList.Object(Index))
				If Not pID2D1BitmapList.Sorted Then pID2D1BitmapList.Sort
				Return 0
			End If
			Dim clsidFactory As CLSID = GuidFrom("{CACAF262-9370-4615-A13B-9F5539DA4C0A}") ' CLSID_WICImagingFactory
			Dim iidFactory   As IID   = GuidFrom("{EC5EC8A9-C395-4314-9C77-54D7A935FF70}") ' IID_IWICImagingFactory
			
			Dim pWic As IWICImagingFactory Ptr = 0
			hr = CoCreateInstance(@clsidFactory, 0, CLSCTX_INPROC_SERVER, @iidFactory, @pWic)
			If hr <> S_OK Or pWic = 0 Then Return hr
			
			Dim pWicBitmap As IWICBitmap Ptr = 0
			hr = pWic->lpVtbl->CreateBitmapFromHBITMAP(pWic, hBmp, 0, WICBitmapUseAlpha, @pWicBitmap)
			If hr <> S_OK Then
				pWic->lpVtbl->Release(pWic) : Return hr
			End If
			
			Dim pConv As IWICFormatConverter Ptr = 0
			hr = pWic->lpVtbl->CreateFormatConverter(pWic, @pConv)
			If hr <> S_OK Then
				pWicBitmap->lpVtbl = pWicBitmap->lpVtbl ' silence warnings
				pWicBitmap->lpVtbl->Release(pWicBitmap)
				pWic->lpVtbl->Release(pWic)
				Return hr
			End If
			
			Dim fmtPBGRA As GUID = GuidFrom("{6FDDC324-4E03-4BFE-B185-3D77768DC910}") ' GUID_WICPixelFormat32bppPBGRA
			
			hr = pConv->lpVtbl->Initialize(pConv, Cast(IWICBitmapSource Ptr, pWicBitmap), @fmtPBGRA, WICBitmapDitherTypeNone, 0, 0, WICBitmapPaletteTypeCustom)
			
			pWicBitmap->lpVtbl->Release(pWicBitmap)
			If hr <> S_OK Then
				pConv->lpVtbl->Release(pConv)
				pWic->lpVtbl->Release(pWic)
				Return hr
			End If
			
			Dim props As D2D1_BITMAP_PROPERTIES
			props.pixelFormat.format = DXGI_FORMAT_B8G8R8A8_UNORM
			props.pixelFormat.alphaMode = D2D1_ALPHA_MODE_PREMULTIPLIED
			props.dpiX = 96.0 : props.dpiY = 96.0
			
			hr = pRT->lpVtbl->CreateBitmapFromWicBitmap(pRT, Cast(IWICBitmapSource Ptr, pConv), @props, @pOut)
			
			pConv->lpVtbl->Release(pConv)
			pWic->lpVtbl->Release(pWic)
			pID2D1BitmapList.Add(hBmp, pOut)
			Return hr
		End Function
		
		Private Function Canvas.CreateD2DBitmapFromHBITMAP Overload(ByVal pRT As ID2D1DeviceContext Ptr, ByVal hBmp As HBITMAP, ByRef pOut As ID2D1Bitmap Ptr) As HRESULT
			Dim hr As HRESULT = E_FAIL
			pOut = 0
			Dim As Integer Index = pID2D1BitmapList.IndexOf(hBmp)
			If Index <> -1 Then  
				pOut = Cast(ID2D1Bitmap Ptr, pID2D1BitmapList.Object(Index))
				If Not pID2D1BitmapList.Sorted Then pID2D1BitmapList.Sort
				Return 0
			End If
			Dim clsidFactory As CLSID = GuidFrom("{CACAF262-9370-4615-A13B-9F5539DA4C0A}") ' CLSID_WICImagingFactory
			Dim iidFactory   As IID   = GuidFrom("{EC5EC8A9-C395-4314-9C77-54D7A935FF70}") ' IID_IWICImagingFactory
			
			Dim pWic As IWICImagingFactory Ptr = 0
			hr = CoCreateInstance(@clsidFactory, 0, CLSCTX_INPROC_SERVER, @iidFactory, @pWic)
			If hr <> S_OK Or pWic = 0 Then Return hr
			
			Dim pWicBitmap As IWICBitmap Ptr = 0
			hr = pWic->lpVtbl->CreateBitmapFromHBITMAP(pWic, hBmp, 0, WICBitmapUseAlpha, @pWicBitmap)
			If hr <> S_OK Then
				pWic->lpVtbl->Release(pWic) : Return hr
			End If
			
			Dim pConv As IWICFormatConverter Ptr = 0
			hr = pWic->lpVtbl->CreateFormatConverter(pWic, @pConv)
			If hr <> S_OK Then
				pWicBitmap->lpVtbl = pWicBitmap->lpVtbl ' silence warnings
				pWicBitmap->lpVtbl->Release(pWicBitmap)
				pWic->lpVtbl->Release(pWic)
				Return hr
			End If
			
			Dim fmtPBGRA As GUID = GuidFrom("{6FDDC324-4E03-4BFE-B185-3D77768DC910}") ' GUID_WICPixelFormat32bppPBGRA
			
			hr = pConv->lpVtbl->Initialize(pConv, Cast(IWICBitmapSource Ptr, pWicBitmap), @fmtPBGRA, WICBitmapDitherTypeNone, 0, 0, WICBitmapPaletteTypeCustom)
			
			pWicBitmap->lpVtbl->Release(pWicBitmap)
			If hr <> S_OK Then
				pConv->lpVtbl->Release(pConv)
				pWic->lpVtbl->Release(pWic)
				Return hr
			End If
			
			Dim props As D2D1_BITMAP_PROPERTIES
			props.pixelFormat.format = DXGI_FORMAT_B8G8R8A8_UNORM
			props.pixelFormat.alphaMode = D2D1_ALPHA_MODE_PREMULTIPLIED
			props.dpiX = 96.0 : props.dpiY = 96.0
			
			hr = pRT->lpVtbl->CreateBitmapFromWicBitmap(pRT, Cast(IWICBitmapSource Ptr, pConv), @props, @pOut)
			
			pConv->lpVtbl->Release(pConv)
			pWic->lpVtbl->Release(pWic)
			pID2D1BitmapList.Add(hBmp, pOut)
			Return hr
		End Function
	#endif
	
	Private Sub Canvas.DrawAlpha(x As Double, y As Double, nWidth As Double = -1, nHeight As Double = -1, ByVal Image As Any Ptr, iSourceAlpha As Integer = 255)
		If Image = 0 Then Return                      ' 快速过滤无效图像
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				Dim bmp As ID2D1Bitmap Ptr
				If CreateD2DBitmapFromHBITMAP(pRenderTarget, Image, bmp) = 0 Then
					If bmp <> 0 Then
						Dim As BITMAP Bitmap01
						GetObject(Image, SizeOf(Bitmap01), @Bitmap01)
						Dim destRect As D2D1_RECT_F
						destRect.left   = x
						destRect.top    = y
						destRect.right  = x + IIf(nWidth = -1, Bitmap01.bmWidth, nWidth) 'nWidth
						destRect.bottom = y + IIf(nHeight = -1, Bitmap01.bmHeight, nHeight) 'nHeight
						pRenderTarget->lpVtbl->DrawBitmap(pRenderTarget, bmp, @destRect, CSng(iSourceAlpha) / 255.0, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, 0)
					End If
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				If nWidth = -1 Then nWidth = ScaleX(Width)
				If nHeight = -1 Then nHeight = ScaleY(Height)
				GdipDrawImageRect(GdipGraphics, Image, x, y, nWidth, nHeight)
			Else
				Dim As HDC hMemDC = CreateCompatibleDC(Handle) ' Create Dc
				SelectObject(hMemDC, Image) ' Select BITMAP in New Dc
				Dim As BITMAP Bitmap01
				GetObject(Image, SizeOf(Bitmap01), @Bitmap01)
				
				If nWidth = -1 Then nWidth = ScaleX(Bitmap01.bmWidth)
				If nHeight = -1 Then nHeight = ScaleY(Bitmap01.bmHeight)
				Dim As Integer dstW = CInt(nWidth + 0.5), dstH = CInt(nHeight + 0.5)
				If Bitmap01.bmBitsPixel <> 32 AndAlso iSourceAlpha = 255 Then
					'No alpha channel to blend: plain BitBlt/StretchBlt, visibly
					'faster than AlphaBlend on big images (HALFTONE only when
					'stretching, BitBlt skips the stretch machinery at 1:1)
					If dstW = Bitmap01.bmWidth AndAlso dstH = Bitmap01.bmHeight Then
						BitBlt(Handle, CInt(x + 0.5), CInt(y + 0.5), dstW, dstH, hMemDC, 0, 0, SRCCOPY)
					Else
						SetStretchBltMode(Handle, HALFTONE)
						StretchBlt(Handle, CInt(x + 0.5), CInt(y + 0.5), dstW, dstH, hMemDC, 0, 0, Bitmap01.bmWidth, Bitmap01.bmHeight, SRCCOPY)
					End If
				Else
				Dim As BLENDFUNCTION bfn ' Struct With info For AlphaBlend
				bfn.BlendOp = AC_SRC_OVER
				bfn.BlendFlags = 0
				bfn.SourceConstantAlpha = iSourceAlpha
				bfn.AlphaFormat = AC_SRC_ALPHA
					If dstW <> Bitmap01.bmWidth OrElse dstH <> Bitmap01.bmHeight Then
				SetStretchBltMode(Handle, HALFTONE)
					End If
				AlphaBlend(Handle, x, y, nWidth, nHeight, hMemDC, 0, 0, Bitmap01.bmWidth, Bitmap01.bmHeight, bfn) ' Display BITMAP
				End If
				DeleteDC(hMemDC) ' Delete Dc
				
			End If
		#elseif defined(__USE_GTK__)
			Dim As cairo_surface_t Ptr image_surface
			#ifndef __USE_GTK2__
				image_surface = gdk_cairo_surface_create_from_pixbuf(Image, 1, NULL)
			#else
				Dim As Integer image_width = gdk_pixbuf_get_width(Image)
				Dim As Integer image_height = gdk_pixbuf_get_height(Image)
				Dim As Integer stride = cairo_format_stride_for_width(CAIRO_FORMAT_ARGB32, image_width)
				
				image_surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, image_width, image_height)
				If cairo_surface_status(image_surface) <> CAIRO_STATUS_SUCCESS Then
					Return
				End If
				
				Dim As UByte Ptr cairo_data = cairo_image_surface_get_data(image_surface)
				Dim As Const UByte Ptr pixbuf_data = gdk_pixbuf_get_pixels(Image)
				Dim As Integer pixbuf_rowstride = gdk_pixbuf_get_rowstride(Image)
				Dim As Integer n_channels = gdk_pixbuf_get_n_channels(Image)
				
				For y As Integer = 0 To image_height - 1
					Dim As UByte Ptr cairo_row = cairo_data + y * stride
					Dim As Const UByte Ptr pixbuf_row = pixbuf_data + y * pixbuf_rowstride
					
					For x As Integer = 0 To image_width - 1
						Dim As UByte r, g, b, a
						
						r = pixbuf_row[x * n_channels]
						g = pixbuf_row[x * n_channels + 1]
						b = pixbuf_row[x * n_channels + 2]
						a = IIf(n_channels = 4, pixbuf_row[x * n_channels + 3], 255)
						
						cairo_row[x * 4] = b
						cairo_row[x * 4 + 1] = g
						cairo_row[x * 4 + 2] = r
						cairo_row[x * 4 + 3] = a
					Next
				Next
				
				cairo_surface_mark_dirty(image_surface)
			#endif
			' 修正 Cairo 缩放和 Alpha 透明度
			Dim As Double draw_width = nWidth
			Dim As Double draw_height = nHeight
			If draw_width = -1 Then draw_width = cairo_image_surface_get_width(image_surface)
			If draw_height = -1 Then draw_height = cairo_image_surface_get_height(image_surface)
			
			Dim As Double img_w = cairo_image_surface_get_width(image_surface)
			Dim As Double img_h = cairo_image_surface_get_height(image_surface)
			
			cairo_save(Handle)
			cairo_translate(Handle, x, y)
			If draw_width <> img_w OrElse draw_height <> img_h Then
				cairo_scale(Handle, draw_width / img_w, draw_height / img_h)
			End If
			cairo_set_source_surface(Handle, image_surface, 0, 0)
			cairo_paint_with_alpha(Handle, CSng(iSourceAlpha) / 255.0)
			cairo_restore(Handle)
			
			cairo_surface_destroy(image_surface)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			CanvasImage(Handle, MffHandlePath(Image), x, y, IIf(nWidth > 0, nWidth, -1), IIf(nHeight > 0, nHeight, -1), iSourceAlpha)
		#else
			Print "The function is not ready in this OS."  & " DrawAlpha(x As Double, y As Double, nWidth As Double = -1, nHeight As Double = -1, ByVal Image As Any Ptr, iSourceAlpha As Integer = 255)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Draw(x As Double, y As Double, Image As Any Ptr)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0 Then
				
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				GdipDrawImageRect(GdipGraphics, Image, x, y, ScaleX(Width), ScaleY(Height))
			Else
				Dim As HDC MemDC
				Dim As HBITMAP OldBitmap
				Dim As BITMAP Bitmap01
				MemDC = CreateCompatibleDC(Handle)
				OldBitmap = SelectObject(MemDC, Cast(HBITMAP, Image))
				GetObject(Cast(HBITMAP, Image), SizeOf(Bitmap01), @Bitmap01)
				BitBlt(Handle, ScaleX(x), ScaleY(y), Bitmap01.bmWidth, Bitmap01.bmHeight, MemDC, 0, 0, SRCCOPY)
				SelectObject(MemDC, OldBitmap)
				DeleteDC(MemDC)
			End If
		#elseif defined(__USE_GTK__)
			' 补充 Cairo 后端 Draw 实现
			Dim As cairo_surface_t Ptr image_surface
			#ifndef __USE_GTK2__
				image_surface = gdk_cairo_surface_create_from_pixbuf(Image, 1, NULL)
			#else
				Dim As Integer image_width = gdk_pixbuf_get_width(Image)
				Dim As Integer image_height = gdk_pixbuf_get_height(Image)
				Dim As Integer stride = cairo_format_stride_for_width(CAIRO_FORMAT_ARGB32, image_width)
				image_surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, image_width, image_height)
				If cairo_surface_status(image_surface) = CAIRO_STATUS_SUCCESS Then
					Dim As UByte Ptr cairo_data = cairo_image_surface_get_data(image_surface)
					Dim As Const UByte Ptr pixbuf_data = gdk_pixbuf_get_pixels(Image)
					Dim As Integer pixbuf_rowstride = gdk_pixbuf_get_rowstride(Image)
					Dim As Integer n_channels = gdk_pixbuf_get_n_channels(Image)
					For yy As Integer = 0 To image_height - 1
						Dim As UByte Ptr cairo_row = cairo_data + yy * stride
						Dim As Const UByte Ptr pixbuf_row = pixbuf_data + yy * pixbuf_rowstride
						For xx As Integer = 0 To image_width - 1
							cairo_row[xx * 4] = pixbuf_row[xx * n_channels + 2]
							cairo_row[xx * 4 + 1] = pixbuf_row[xx * n_channels + 1]
							cairo_row[xx * 4 + 2] = pixbuf_row[xx * n_channels]
							cairo_row[xx * 4 + 3] = IIf(n_channels = 4, pixbuf_row[xx * n_channels + 3], 255)
						Next
					Next
					cairo_surface_mark_dirty(image_surface)
				End If
			#endif
			cairo_set_source_surface(Handle, image_surface, x, y)
			cairo_paint(Handle)
			cairo_surface_destroy(image_surface)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			CanvasImage(Handle, MffHandlePath(Image), x, y, -1, -1, 255)
		#else
			Print "The function is not ready in this OS."  & " Canvas.Draw(x As Double, y As Double, Image As Any Ptr)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.Draw(x As Double, y As Double, ByRef Image As My.Sys.Drawing.BitmapType)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Any Ptr Handle_
			If Not HandleSetted Then Handle_ = GetDevice
			CanvasImage(Handle, MffImagePath(Image), x, y, -1, -1, 255)
			If Not HandleSetted Then ReleaseDevice Handle_
		#else
			This.Draw(x, y, Image.Handle)
		#endif
	End Sub
	
	Private Sub Canvas.Draw(x As Double, y As Double, ByRef Image As My.Sys.Drawing.Icon)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			DrawIconEx(Handle, x, y, Image.Handle, Image.Width, Image.Height, 0, 0, DI_NORMAL)
		#else
			Print "The function is not ready in this OS."  & " Draw(x As Double, y As Double, ByRef Image As My.Sys.Drawing.Icon)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	#ifndef Canvas_DrawTransparent_Off
		Private Sub Canvas.DrawTransparent(x As Double, y As Double, Image As Any Ptr, cTransparentColor As UInteger = 0)
			Dim As Any Ptr Handle_
			If Not HandleSetted Then Handle_ = GetDevice
			#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					' Direct2D 通常基于 Alpha 通道进行透明绘制。颜色键透明需要提前转换像素。
					' 此处降级为带 Alpha 通道的绘制，类似于 Draw 函数
					Dim As ID2D1Bitmap Ptr bmp
					Dim As Long hr = CreateD2DBitmapFromHBITMAP(pRenderTarget, Image, bmp)
					If bmp <> 0 Then
						Dim As BITMAP Bitmap01
						GetObject(Image, SizeOf(Bitmap01), @Bitmap01)
						Dim destRect As D2D1_RECT_F
						destRect.left   = x
						destRect.top    = y
						destRect.right  = x + Bitmap01.bmWidth
						destRect.bottom = y + Bitmap01.bmHeight
						pRenderTarget->lpVtbl->DrawBitmap(pRenderTarget, bmp, @destRect, 1.0, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, 0)
						'bmp->lpVtbl->Release(bmp)
					End If
				ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
					' GDI+ 原生支持 Alpha 通道。若需严格颜色键透明，需借助 ImageAttributes ColorKeys，此处采用原生 Alpha 绘制降级
					GdipDrawImage(GdipGraphics, Image, x, y)
				Else
					Dim As BITMAP     bm
					Dim As COLORREF   cColor
					Dim As HBITMAP    bmAndBack, bmAndObject, bmAndMem, bmSave
					Dim As HBITMAP    bmBackOld, bmObjectOld, bmMemOld, bmSaveOld
					Dim As HDC        hdcMem, hdcBack, hdcObject, hdcTemp, hdcSave
					Dim As ..Point      ptSize
					
					hdcTemp = CreateCompatibleDC(Handle)
					SelectObject(hdcTemp, Cast(HBITMAP, Image))   ' Выбираем битмап
					
					GetObject(Cast(HBITMAP, Image), SizeOf(BITMAP), Cast(LPSTR, @bm))
					ptSize.X = bm.bmWidth            ' Получаем ширину битмапа
					ptSize.Y = bm.bmHeight           ' Получаем высоту битмапа
					DPtoLP(hdcTemp, @ptSize, 1)      ' Конвертируем из координат
					' устройства в логические
					' точки
					
					' Создаём несколько DC для хранения временных данных.
					hdcBack   = CreateCompatibleDC(Handle)
					hdcObject = CreateCompatibleDC(Handle)
					hdcMem    = CreateCompatibleDC(Handle)
					hdcSave   = CreateCompatibleDC(Handle)
					
					' Создаём битмап для каждого DC.
					
					' Монохромный DC
					bmAndBack   = CreateBitmap(ptSize.X, ptSize.Y, 1, 1, NULL)
					
					' Монохромный DC
					bmAndObject = CreateBitmap(ptSize.X, ptSize.Y, 1, 1, NULL)
					
					bmAndMem    = CreateCompatibleBitmap(Handle, ptSize.X, ptSize.Y)
					bmSave      = CreateCompatibleBitmap(Handle, ptSize.X, ptSize.Y)
					
					' В каждом DC должен быть выбран объект битмапа для хранения
					' пикселей.
					bmBackOld   = SelectObject(hdcBack, bmAndBack)
					bmObjectOld = SelectObject(hdcObject, bmAndObject)
					bmMemOld    = SelectObject(hdcMem, bmAndMem)
					bmSaveOld   = SelectObject(hdcSave, bmSave)
					
					' Устанавливаем режим маппинга.
					SetMapMode(hdcTemp, GetMapMode(Handle))
					
					' Сохраняем битмап, переданный в параметре функции, так как
					' он будет изменён.
					BitBlt(hdcSave, 0, 0, ptSize.X, ptSize.Y, hdcTemp, 0, 0, SRCCOPY)
					
					' Устанавливаем фоновый цвет (в исходном DC) тех частей,
					' которые будут прозрачными.
					cColor = SetBkColor(hdcTemp, cTransparentColor)
					
					' Создаём маску для битмапа путём вызова BitBlt из исходного
					' битмапа на монохромный битмап.
					BitBlt(hdcObject, 0, 0, ptSize.X, ptSize.Y, hdcTemp, 0, 0, SRCCOPY)
					
					' Устанавливаем фоновый цвет исходного DC обратно в
					' оригинальный цвет.
					SetBkColor(hdcTemp, cColor)
					
					' Создаём инверсию маски.
					BitBlt(hdcBack, 0, 0, ptSize.X, ptSize.Y, hdcObject, 0, 0, NOTSRCCOPY)
					
					' Копируем фон главного DC в конечный.
					BitBlt(hdcMem, 0, 0, ptSize.X, ptSize.Y, Handle, x, y, SRCCOPY)
					
					' Накладываем маску на те места, где будет помещён битмап.
					BitBlt(hdcMem, 0, 0, ptSize.X, ptSize.Y, hdcObject, 0, 0, SRCAND)
					
					' Накладываем маску на прозрачные пиксели битмапа.
					BitBlt(hdcTemp, 0, 0, ptSize.X, ptSize.Y, hdcBack, 0, 0, SRCAND)
					
					' Xor-им битмап с фоном на конечном DC.
					BitBlt(hdcMem, 0, 0, ptSize.X, ptSize.Y, hdcTemp, 0, 0, SRCPAINT)
					
					' Копируем на экран.
					BitBlt(Handle, x, y, ptSize.X, ptSize.Y, hdcMem, 0, 0, SRCCOPY)
					
					' Помещаем оригинальный битмап обратно в битмап, переданный в
					' параметре функции.
					BitBlt(hdcTemp, 0, 0, ptSize.X, ptSize.Y, hdcSave, 0, 0, SRCCOPY)
					
					' Удаляем битмапы из памяти.
					DeleteObject(SelectObject(hdcBack, bmBackOld))
					DeleteObject(SelectObject(hdcObject, bmObjectOld))
					DeleteObject(SelectObject(hdcMem, bmMemOld))
					DeleteObject(SelectObject(hdcSave, bmSaveOld))
					
					' Удаляем DC из памяти.
					DeleteDC(hdcMem)
					DeleteDC(hdcBack)
					DeleteDC(hdcObject)
					DeleteDC(hdcSave)
					DeleteDC(hdcTemp)
				End If
			#elseif defined(__USE_GTK__)
				' Cairo 基于 Alpha 通道绘制，不支持动态高性能颜色键剔除，降级为 Draw
				This.Draw(x, y, Image)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				CanvasImage(Handle, MffHandlePath(Image), x, y, -1, -1, 255)
			#else
				Print "The function is not ready in this OS."  & " DrawTransparent(x As Double, y As Double, Image As Any Ptr, cTransparentColor As UInteger = 0)"
			#endif
			If Not HandleSetted Then ReleaseDevice Handle_
		End Sub
		
		Private Sub Canvas.DrawTransparent(x As Double, y As Double, ByRef Image As My.Sys.Drawing.BitmapType, cTransparentColor As UInteger = 0)
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				Dim As Any Ptr Handle_
				If Not HandleSetted Then Handle_ = GetDevice
				CanvasImage(Handle, MffImagePath(Image), ScaleX(x), ScaleY(y), -1, -1, 255)
				If Not HandleSetted Then ReleaseDevice Handle_
			#else
				DrawTransparent ScaleX(x), ScaleY(y), Image.Handle, cTransparentColor
			#endif
		End Sub
	#endif
	
	Private Sub Canvas.DrawStretch(x As Double, y As Double, nWidth As Integer, nHeight As Integer, Image As Any Ptr)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			If FUseDirect2D AndAlso pRenderTarget <> 0  Then
				Dim As ID2D1Bitmap Ptr bmp
				Dim As Long hr = CreateD2DBitmapFromHBITMAP(pRenderTarget, Image, bmp)
				If bmp <> 0 Then
					Dim destRect As D2D1_RECT_F
					destRect.left   = x
					destRect.top    = y
					destRect.right  = x + nWidth
					destRect.bottom = y + nHeight
					pRenderTarget->lpVtbl->DrawBitmap(pRenderTarget, bmp, @destRect, 1.0, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, 0)
					'bmp->lpVtbl->Release(bmp)
				End If
			ElseIf UsingGdip AndAlso GdipGraphics <> 0 Then
				Dim As BITMAP Bitmap01
				GetObject(Image, SizeOf(Bitmap01), @Bitmap01)
				GdipDrawImageRect(GdipGraphics, Image, x, y, nWidth, nHeight)
			Else
				Dim As HDC MemDC
				Dim As HBITMAP OldBitmap
				Dim As BITMAP Bitmap01
				MemDC = CreateCompatibleDC(Handle)
				OldBitmap = SelectObject(MemDC, Cast(HBITMAP, Image))
				GetObject(Cast(HBITMAP, Image), SizeOf(Bitmap01), @Bitmap01)
				SetStretchBltMode(Handle, HALFTONE)
				'SetStretchBltMode(Handle, COLORONCOLOR)
				StretchBlt(Handle, ScaleX(x), ScaleY(y), ScaleX(nWidth), ScaleX(nHeight), MemDC, 0, 0, Bitmap01.bmWidth, Bitmap01.bmHeight, SRCCOPY)
				SelectObject(MemDC, OldBitmap)
				DeleteDC(MemDC)
			End If
		#elseif defined(__USE_GTK__)
			' 补充 Cairo DrawStretch 实现
			Dim As cairo_surface_t Ptr image_surface
			#ifndef __USE_GTK2__
				image_surface = gdk_cairo_surface_create_from_pixbuf(Image, 1, NULL)
			#else
				Dim As Integer image_width = gdk_pixbuf_get_width(Image)
				Dim As Integer image_height = gdk_pixbuf_get_height(Image)
				Dim As Integer stride = cairo_format_stride_for_width(CAIRO_FORMAT_ARGB32, image_width)
				image_surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, image_width, image_height)
				If cairo_surface_status(image_surface) = CAIRO_STATUS_SUCCESS Then
					Dim As UByte Ptr cairo_data = cairo_image_surface_get_data(image_surface)
					Dim As Const UByte Ptr pixbuf_data = gdk_pixbuf_get_pixels(Image)
					Dim As Integer pixbuf_rowstride = gdk_pixbuf_get_rowstride(Image)
					Dim As Integer n_channels = gdk_pixbuf_get_n_channels(Image)
					For yy As Integer = 0 To image_height - 1
						Dim As UByte Ptr cairo_row = cairo_data + yy * stride
						Dim As Const UByte Ptr pixbuf_row = pixbuf_data + yy * pixbuf_rowstride
						For xx As Integer = 0 To image_width - 1
							cairo_row[xx * 4] = pixbuf_row[xx * n_channels + 2]
							cairo_row[xx * 4 + 1] = pixbuf_row[xx * n_channels + 1]
							cairo_row[xx * 4 + 2] = pixbuf_row[xx * n_channels]
							cairo_row[xx * 4 + 3] = IIf(n_channels = 4, pixbuf_row[xx * n_channels + 3], 255)
						Next
					Next
					cairo_surface_mark_dirty(image_surface)
				End If
			#endif
			Dim As Double img_w = cairo_image_surface_get_width(image_surface)
			Dim As Double img_h = cairo_image_surface_get_height(image_surface)
			If img_w > 0 AndAlso img_h > 0 Then
				cairo_save(Handle)
				cairo_translate(Handle, x, y)
				cairo_scale(Handle, nWidth / img_w, nHeight / img_h)
				cairo_set_source_surface(Handle, image_surface, 0, 0)
				cairo_paint(Handle)
				cairo_restore(Handle)
			End If
			cairo_surface_destroy(image_surface)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			CanvasImage(Handle, MffHandlePath(Image), x, y, nWidth, nHeight, 255)
		#else
			Print "The function is not ready in this OS."  & " Canvas.DrawStretch(x As Double, y As Double, nWidth As Integer, nHeight As Integer, Image As Any Ptr)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.CopyRect(Dest As Rect, SrcCvs As Canvas, Source As Rect)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.FloodFill(x As Double, y As Double, FillColorBK As Integer = -1, FillStyleBK As FillStyle)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		If FillColorBK = -1 Then FillColorBK = FBackColor
		#ifdef __USE_CAIRO__
			' Cairo 无原生 FloodFill，需通过 Surface 像素级操作实现
			' 简化实现：获取当前 Surface，执行泛洪填充算法
			Dim As cairo_surface_t Ptr surface = cairo_get_target(Handle)
			If surface <> 0 Then
				Dim As Integer fmt = cairo_image_surface_get_format(surface)
				If fmt = CAIRO_FORMAT_ARGB32 OrElse fmt = CAIRO_FORMAT_RGB24 Then
					Dim As Integer w = cairo_image_surface_get_width(surface)
					Dim As Integer h = cairo_image_surface_get_height(surface)
					Dim As Integer stride = cairo_image_surface_get_stride(surface)
					Dim As UByte Ptr dataPtr = cairo_image_surface_get_data(surface)
					If dataPtr <> 0 Then
						Dim As Integer px = ScaleX(x) * imgScaleX + imgOffsetX
						Dim As Integer py = ScaleY(y) * imgScaleY + imgOffsetY
						If px >= 0 AndAlso py >= 0 AndAlso px < w AndAlso py < h Then
							Dim As UByte fR = GetRed(FillColorBK), fG = GetGreen(FillColorBK), fB = GetBlue(FillColorBK)
							' 获取种子点颜色
							Dim As Integer idx = py * stride + px * 4
							Dim As UByte tB = dataPtr[idx], tG = dataPtr[idx + 1], tR = dataPtr[idx + 2]
							If tR <> fR OrElse tG <> fG OrElse tB <> fB Then
								' 简单栈式泛洪填充 (BFS)
								Dim As Integer qHead = 0, qTail = 0
								Dim maxQ As Integer = w * h
								Dim qX() As Integer, qY() As Integer
								ReDim qX(maxQ - 1), qY(maxQ - 1)
								qX(qTail) = px: qY(qTail) = py: qTail += 1
								While qHead < qTail
									Dim As Integer cx = qX(qHead), CY = qY(qHead): qHead += 1
									Dim As Integer cIdx = CY * stride + cx * 4
									If dataPtr[cIdx] <> tB OrElse dataPtr[cIdx + 1] <> tG OrElse dataPtr[cIdx + 2] <> tR Then Continue While
									dataPtr[cIdx] = fB: dataPtr[cIdx + 1] = fG: dataPtr[cIdx + 2] = fR
									If cx > 0 Then qX(qTail) = cx - 1: qY(qTail) = CY: qTail += 1
									If cx < w - 1 Then qX(qTail) = cx + 1: qY(qTail) = CY: qTail += 1
									If CY > 0 Then qX(qTail) = cx: qY(qTail) = CY - 1: qTail += 1
									If CY < h - 1 Then qX(qTail) = cx: qY(qTail) = CY + 1: qTail += 1
								Wend
								Erase qX, qY
								cairo_surface_mark_dirty(surface)
							End If
						End If
					End If
				End If
			End If
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			.ExtFloodFill Handle, ScaleX(x) * imgScaleX + imgOffsetX, ScaleY(y) * imgScaleY + imgOffsetY, FillColorBK, FillStyleBK
		#else
			Print "The function is not ready in this OS."  & " Canvas.FloodFill(x As Double, y As Double, FillColorBK As Integer = -1, FillStyleBK As FillStyle)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.FillRect(R As Rect, FillColorBK As Integer = -1)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		If FillColorBK = -1 Then FillColorBK = FBackColor
		#ifdef __USE_CAIRO__
			' The color components of cairo are 0..1; the path is not kept (the next lines would draw it too)
			cairo_set_source_rgb(Handle, GetRed(FillColorBK) / 255.0, GetGreen(FillColorBK) / 255.0, GetBlue(FillColorBK) / 255.0)
			cairo_rectangle(Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
			cairo_fill(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			' The color components of cairo are 0..1; the path is not kept (the next lines would draw it too)
			mcairo_set_source_rgb(Handle, GetRed(FillColorBK) / 255.0, GetGreen(FillColorBK) / 255.0, GetBlue(FillColorBK) / 255.0)
			mcairo_rectangle(Handle, ScaleX(R.Left) * imgScaleX + imgOffsetX, ScaleY(R.Top) * imgScaleY + imgOffsetY, ScaleX(R.Right - R.Left) * imgScaleX, ScaleY(R.Bottom - R.Top) * imgScaleY)
			mcairo_fill(Handle)
		#elseif defined(__USE_WINAPI__)
			Static As HBRUSH B
			If B Then DeleteObject B
			R.Left = ScaleX(R.Left) * imgScaleX + imgOffsetX
			R.Top = ScaleY(R.Top) * imgScaleY + imgOffsetY
			R.Right = ScaleX(R.Right) * imgScaleX + imgOffsetX
			R.Bottom = ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			If FillColorBK <> -1 Then
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(FillColorBK) / 255.0): iGreen = Abs(GetGreen(FillColorBK) / 255.0): iBlue = Abs(GetBlue(FillColorBK) / 255.0)
					Dim clr As D2D1_COLOR_F = Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0)
					If pBrushFill = 0 Then
						pRenderTarget->lpVtbl->CreateSolidColorBrush(pRenderTarget, @clr, 0, @pBrushFill)
					Else
						pBrushFill->lpVtbl->SetColor(pBrushFill, @clr)
					End If
					If pBrushOpacity = 0 Then pBrushOpacity = Cast(ID2D1Brush Ptr, pBrushFill)
					If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Type<D2D1_RECT_F>(ScaleX(R.Left) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top) * imgScaleX + imgOffsetX - 0.5, ScaleX(R.Right - R.Left) - 0.5, ScaleY(R.Bottom - R.Top) - 0.5), Cast(ID2D1Brush Ptr,  pBrushFill))
				ElseIf Not UsingGdip Then
					B = CreateSolidBrush(FillColorBK)
					.FillRect Handle, Cast(..Rect Ptr, @R), B
				Else
					GdipFillRectangle(GdipGraphics, GdipBrush, R.Left, R.Top, R.Right, R.Bottom)
				End If
			Else
				If FUseDirect2D AndAlso pRenderTarget <> 0 Then
					If pBrushFill <> 0 Then pRenderTarget->lpVtbl->FillRectangle(pRenderTarget, @Type<D2D1_RECT_F>(ScaleX(R.Left) * imgScaleX + imgOffsetX - 0.5, ScaleY(R.Top) * imgScaleX + imgOffsetX - 0.5, ScaleX(R.Right - R.Left) - 0.5, ScaleY(R.Bottom - R.Top) - 0.5), Cast(ID2D1Brush Ptr, pBrushFill))
				ElseIf Not UsingGdip Then
					.FillRect Handle, Cast(..Rect Ptr, @R), Brush.Handle
				Else
					GdipFillRectangle(GdipGraphics, GdipBrush, R.Left, R.Top, R.Right, R.Bottom)
				End If
			End If
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Sub Canvas.DrawFocusRect(R As Rect)
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_CAIRO__
			Dim As Double x1 = ScaleX(R.Left) * imgScaleX + imgOffsetX
			Dim As Double y1 = ScaleY(R.Top) * imgScaleY + imgOffsetY
			Dim As Double x2 = ScaleX(R.Right) * imgScaleX + imgOffsetX
			Dim As Double y2 = ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			cairo_save(Handle)
			cairo_set_line_width(Handle, 1)
			cairo_set_dash(Handle, @Type<Double>(1), 2, 0)
			cairo_set_source_rgb(Handle, 0, 0, 0)
			cairo_rectangle(Handle, x1, y1, x2 - x1, y2 - y1)
			cairo_stroke(Handle)
			cairo_restore(Handle)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Double x1 = ScaleX(R.Left) * imgScaleX + imgOffsetX
			Dim As Double y1 = ScaleY(R.Top) * imgScaleY + imgOffsetY
			Dim As Double x2 = ScaleX(R.Right) * imgScaleX + imgOffsetX
			Dim As Double y2 = ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			mcairo_save(Handle)
			mcairo_set_line_width(Handle, 1)
			mcairo_set_dash(Handle, @Type<Double>(1), 2, 0)
			mcairo_set_source_rgb(Handle, 0, 0, 0)
			mcairo_rectangle(Handle, x1, y1, x2 - x1, y2 - y1)
			mcairo_stroke(Handle)
			mcairo_restore(Handle)
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			R.Left = ScaleX(R.Left) * imgScaleX + imgOffsetX
			R.Top = ScaleY(R.Top) * imgScaleY + imgOffsetY
			R.Right = ScaleX(R.Right) * imgScaleX + imgOffsetX
			R.Bottom = ScaleY(R.Bottom) * imgScaleY + imgOffsetY
			.DrawFocusRect Handle, Cast(..Rect Ptr, @R)
		#else
			Print "The function is not ready in this OS."  & " DrawFocusRect(R As Rect)"
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Sub
	
	Private Function Canvas.TextWidth(ByRef sText As WString) As Integer
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_GTK__
			Dim As PangoRectangle extend
			CanvasEnsureLayout
			If layout = 0 Then If Not HandleSetted Then ReleaseDevice Handle_
			If layout = 0 Then Return 0
			If sText = "" Then
				pango_layout_set_text(layout, !"\0", 0)
			Else
				pango_layout_set_text(layout, ToUtf8(sText), Len(ToUtf8(sText)))
			End If
			If Handle Then pango_cairo_update_layout(Handle, layout)
			#ifdef pango_version
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(layout, 0)
			#else
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(layout, 0)
			#endif
			pango_layout_line_get_pixel_extents(pl, NULL, @extend)
			Function = UnScaleX(extend.width)
		#elseif defined(__USE_JNI__) OrElse defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			Function = UnScaleX(CanvasTextWidth(IIf(ParentControl, MffView(ParentControl), 0), ToUtf8(sText), ToUtf8(Font.Name), MffFontSize, Font.Bold, Font.Italic))
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Dim Sz As ..Size
			GetTextExtentPoint32(Handle, @sText, Len(sText), @Sz)
			Function = UnScaleX(Sz.cx)
		#elseif defined(__USE_CAIRO__)
			Dim As cairo_text_extents_t extents
			cairo_text_extents(Handle, StrPtr(sText), @extents)
			Return extents.width
			
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Function
	
	Private Function Canvas.TextHeight(ByRef sText As WString) As Integer
		Dim As Any Ptr Handle_
		If Not HandleSetted Then Handle_ = GetDevice
		#ifdef __USE_GTK__
			Dim As PangoRectangle extend
			CanvasEnsureLayout
			If layout = 0 Then If Not HandleSetted Then ReleaseDevice Handle_
			If layout = 0 Then Return 0
			If sText = "" Then
				pango_layout_set_text(layout, !"\0", 0)
			Else
				pango_layout_set_text(layout, ToUtf8(sText), Len(ToUtf8(sText)))
			End If
			If Handle Then pango_cairo_update_layout(Handle, layout)
			#ifdef pango_version
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(layout, 0)
			#else
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(layout, 0)
			#endif
			pango_layout_line_get_pixel_extents(pl, NULL, @extend)
			Function = UnScaleY(extend.height)
		#elseif defined(__USE_JNI__) OrElse defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
			Function = UnScaleY(CanvasTextHeight(IIf(ParentControl, MffView(ParentControl), 0), ToUtf8(Font.Name), MffFontSize, Font.Bold, Font.Italic))
		#elseif defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Dim Sz As ..Size
			GetTextExtentPoint32(Handle, @sText, Len(sText), @Sz)
			Function = UnScaleY(Sz.cy)
		#elseif defined(__USE_CAIRO__)
			Dim As cairo_text_extents_t extents
			cairo_text_extents(Handle, StrPtr(sText), @extents)
			Return extents.height
		#endif
		If Not HandleSetted Then ReleaseDevice Handle_
	End Function
	
	Private Operator Canvas.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Sub Canvas.Font_Create(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Font)
		With *Cast(Canvas Ptr, Sender.Parent)
			#ifdef __USE_GTK__
				If .Handle Then
					cairo_select_font_face(.Handle, Sender.Name, CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_BOLD)
					cairo_set_font_size(.Handle, Sender.Size)
					
					'A canvas of a draw callback has no layout before its first text call
					If .layout = 0 Then .layout = pango_cairo_create_layout(.Handle)
					Dim As PangoFontDescription Ptr desc
					desc = pango_font_description_from_string (Sender.Name & " " & Trim(Str(Sender.Size)))
					pango_layout_set_font_description(.layout, desc)
					pango_font_description_free(desc)
					
					Dim As PangoRectangle extend
					pango_layout_set_text(.layout, ToUtf8("|"), 1)
					pango_cairo_update_layout(.Handle, .layout)
					#ifdef pango_version
						Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(.layout, 0)
					#else
						Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(.layout, 0)
					#endif
					pango_layout_line_get_pixel_extents(pl, NULL, @extend)
					.dwCharX = .UnScaleX(extend.width)
					.dwCharY = .UnScaleY(extend.height)
				End If
			#elseif defined(__USE_WINAPI__)
				If .Handle Then
					SelectObject(.Handle, Sender.Handle)
					GetTextMetrics(.Handle, @.tm)
				Else
					Dim As HDC hd
					hd = GetDC(NULL)
					GetTextMetrics(hd, @.tm)
					ReleaseDC(NULL, hd)
				End If
				.dwCharX = .UnScaleX(.tm.tmAveCharWidth)
				.dwCharY = .UnScaleY(.tm.tmHeight)
				If .FUseDirect2D AndAlso .pRenderTarget <> 0 Then
					If .pTextFormat Then .pTextFormat->lpVtbl->Release(.pTextFormat): .pTextFormat = 0
					If pDWriteFactory <> NULL Then
						Dim As Long hr = pDWriteFactory->lpVtbl->CreateTextFormat(pDWriteFactory, @Sender.Name, 0, DWRITE_FONT_WEIGHT_THIN, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, Sender.Size * .ydpi / 72 * 96, @"", @.pTextFormat)
						If hr <> 0 Or .pTextFormat = NULL Then
							Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & " (Line " & __LINE__ & ") " & "ERROR: Failed to create text format"
							Return
						End If
					End If
				End If
			#endif
		End With
	End Sub
	
	Private Sub Canvas.Pen_Create(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Pen)
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			With *Cast(Canvas Ptr, Sender.Parent)
				If .FUseDirect2D AndAlso .pRenderTarget <> 0 Then
					If .pBrushBorder Then .pBrushBorder->lpVtbl->Release(.pBrushBorder): .pBrushBorder = 0
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(Sender.Color) / 255.0): iGreen = Abs(GetGreen(Sender.Color) / 255.0): iBlue = Abs(GetBlue(Sender.Color) / 255.0)
					.pRenderTarget->lpVtbl->CreateSolidColorBrush(.pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @.pBrushBorder)
				Else
					If .Handle Then
						SelectObject(.Handle, Sender.Handle)
						SetROP2 .Handle, Sender.Mode
					End If
					If .UsingGdip = True Then
						If .GdipPen Then GdipDeletePen(.GdipPen)
						GdipCreatePen1(RGBtoARGB(.Pen.Color, .BackColorOpacity), .FDrawWidth, &H2, @.GdipPen)
					End If
				End If
			End With
		#endif
	End Sub
	
	Private Sub Canvas.Brush_Create(ByRef Designer As My.Sys.Object, ByRef Sender As My.Sys.Drawing.Brush)
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			With *Cast(Canvas Ptr, Sender.Parent)
				If .FUseDirect2D AndAlso .pRenderTarget <> 0 Then
					If .pBrushFill Then .pBrushFill->lpVtbl->Release(.pBrushFill): .pBrushFill = 0
					Dim As Double iRed, iGreen, iBlue
					iRed = Abs(GetRed(.FFillColor) / 255.0): iGreen = Abs(GetGreen(.FFillColor) / 255.0): iBlue = Abs(GetBlue(.FFillColor) / 255.0)
					.pRenderTarget->lpVtbl->CreateSolidColorBrush(.pRenderTarget, @Type<D2D1_COLOR_F>(iRed, iGreen, iBlue, 1.0), 0, @.pBrushFill)
					If .pBrushOpacity = 0 Then .pBrushOpacity = Cast(ID2D1Brush Ptr, .pBrushFill)
				Else
					If .Handle Then SelectObject(.Handle, Sender.Handle)
					If .UsingGdip = True Then
						If .GdipBrush Then GdipDeleteBrush(.GdipBrush)
						GdipCreateSolidFill(RGBtoARGB(.FFillColor, .FillOpacity), Cast(GpSolidFill Ptr Ptr, @.GdipBrush))
					End If
				End If
			End With
		#endif
	End Sub
	
	Private Constructor Canvas
		Clip = False
		WLet(FClassName, "Canvas")
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			FGdipStartupInput.GdiplusVersion = 1                    ' attempt to start GDI+
			GdiplusStartup(@GdipToken, @FGdipStartupInput, NULL)
			If GdipToken = NULL Then Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & "Initial GDIPlus failure!  GdipToken = " & GdipToken
			If pDWriteFactory =  0  AndAlso pD2D1Factory = 0  Then
				Dim As Long hr = D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, @IID_ID2D1Factory, NULL, @pD2D1Factory)
				If FAILED(hr) And pD2D1Factory = 0 Then
					FUseDirect2D  = False
					UsingGdip = Not FUseDirect2D
					Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & " (Line " & __LINE__ & ") " & "Initial D2D1Factory failure! HR: 0x" & Hex(hr, 8)
				End If
				hr = DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, @IID_IDWriteFactory, @pDWriteFactory)
				If FAILED(hr) And pDWriteFactory = 0 Then
					If pD2D1Factory Then pD2D1Factory->lpVtbl->Release(pD2D1Factory) : pD2D1Factory = 0
					'CoUninitialize()
					FUseDirect2D  = False
					UsingGdip = Not FUseDirect2D
					Print Date & " " & Time & Chr(9) & __FUNCTION__ & Chr(9) & " (Line " & __LINE__ & ") " & "Initial DWriteFactory failure! HR: 0x" & Hex(hr, 8)
				End If
			End If
		#endif
		Font.Parent = @This
		Font.OnCreate = @Font_Create
		Pen.Parent = @This
		Pen.OnCreate = @Pen_Create
		Brush.Parent = @This
		Brush.OnCreate = @Brush_Create
		Brush.Style = BrushStyles.bsSolid
		imgScaleX = 1
		imgScaleY = 1
		FDrawWidth = 1
		FScaleWidth = ScaleX(This.Width)
		FScaleHeight = ScaleY(This.Height)
		FillOpacity = 50
		BackColorOpacity = 100
	End Constructor
	
	Private Destructor Canvas
		#ifdef __USE_CAIRO__
			If Handle Then ReleaseDevice
		#elseif defined(__USE_WINAPI__)
			If Handle Then ReleaseDevice
			' // Shutdown Gdiplus
			If hGdipPath Then GdipDeletePath(hGdipPath): hGdipPath = 0
			If GdipPen Then GdipDeletePen(GdipPen)
			If GdipBrush Then GdipDeleteBrush(GdipBrush)
			If GdipGraphics Then GdipDeleteGraphics(GdipGraphics)
			If GdipToken Then GdiplusShutdown GdipToken
			ReleaseDirect2D
			For i As Integer = pID2D1BitmapList.Count - 1  To 0 Step -1
				If pID2D1BitmapList.Object(i) <> 0 Then 
					pTargetBitmap = Cast(ID2D1Bitmap Ptr, pID2D1BitmapList.Object(i))
					If pTargetBitmap Then pTargetBitmap->lpVtbl->Release(pTargetBitmap): pTargetBitmap = 0
				End If
				pID2D1BitmapList.Remove i
			Next
		#endif
	End Destructor
End Namespace