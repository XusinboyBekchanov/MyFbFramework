'################################################################################
'#  Chart.bas                                                                   #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov (2021)                                          #
'#  Based on:                                                                   #
'#   Module Name: ucPieChart                                                    #
'#   Date: 23/06/2020                                                           #
'#   Module Name: ucChartArea                                                   #
'#   Date: 23/06/2020                                                           #
'#   Module Name: ucChartBar                                                    #
'#   Date: 08/08/2020                                                           #
'#   Author:  Leandro Ascierto                                                  #
'#   Web: www.leandroascierto.com                                               #
'#   Version: 1.0.0                                                             #
'################################################################################

#include once "Chart.bi"
#include once "vbcompat.bi"
#include once "Application.bi"

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function Chart.ReadProperty(ByRef PropertyName As String) As Any Ptr
			FTempString = LCase(PropertyName)
			Select Case FTempString
			Case "axismax": Return @m_AxisMax
			Case "axismin": Return @m_AxisMin
			Case "backcoloropacity": Return @m_BackColorOpacity
			Case "border": Return @m_Border
			Case "bordercolor": Return @m_BorderColor
			Case "borderround": Return @m_BorderRound
			Case "candlecount": Return @m_CandleCount
			Case "candlestart": Return @m_CandleStart
			Case "candleupred": Return @m_CandleUpRed
			Case "candlevisible": Return @m_CandleVisible
			Case "candlewidthpercent": Return @m_CandleWidthPercent
			Case "showma": Return @m_ShowMA
			Case "canvas": Return @Canvas
			Case "chartstyle": Return @m_ChartStyle
			Case "chartorientation": Return @m_ChartOrientation
			Case "count": Return @ItemsCount
			Case "donutwidth": Return @m_DonutWidth
			Case "fillgradient": Return @m_FillGradient
			Case "fillopacity": Return @m_FillOpacity
				'Case "itemcolor": Return @m_ItemColor
			Case "labelsalignment": Return @m_LabelsAlignments
			Case "labelsformat": Return m_LabelsFormat.vptr
			Case "labelsformats": Return m_LabelsFormats.vptr
			Case "labelsposition": Return @m_LabelsPositions
			Case "labelsvisible": Return @m_LabelsVisible
			Case "legendalign": Return @m_LegendAlign
			Case "legendvisible": Return @m_LegendVisible
			Case "linescolor": Return @m_LinesColor
			Case "linescurve": Return @m_LinesCurve
			Case "lineswidth": Return @m_LinesWidth
			Case "rotation": Return @m_Rotation
			Case "separatorline": Return @m_SeparatorLine
			Case "separatorlinecolor": Return @m_SeparatorLineColor
			Case "separatorlinewidth": Return @m_SeparatorLineWidth
				'Case "special": Return @m_Special
			Case "title": Return m_Title.vptr
			Case "titlefont": Return @m_TitleFont
			Case "titleforecolor": Return @m_TitleForeColor
			Case "tooltipsformat": Return m_ToolTipsFormat.vptr
			Case "verticallines": Return @m_VerticalLines
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function Chart.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "axismax": AxisMax = QSingle(Value)
				Case "axismin": AxisMin = QSingle(Value)
				Case "backcoloropacity": BackColorOpacity = QLong(Value)
				Case "border": Border = QBoolean(Value)
				Case "bordercolor": BorderColor = QInteger(Value)
			Case "borderround": BorderRound = QLong(Value)
				Case "candlestart": CandleStart = QLong(Value)
				Case "candleupred": CandleUpRed = QBoolean(Value)
				Case "candlevisible": CandleVisible = QLong(Value)
				Case "candlewidthpercent": CandleWidthPercent = QLong(Value)
				Case "chartstyle": ChartStyle = *Cast(ChartStyles Ptr, Value)
				Case "chartorientation": ChartOrientation = *Cast(ChartOrientations Ptr, Value)
				Case "designmode": FDesignMode = QBoolean(Value): If FDesignMode Then Example: Refresh
				Case "donutwidth": DonutWidth = QSingle(Value)
				Case "fillgradient": FillGradient = QBoolean(Value)
				Case "fillopacity": FillOpacity = QLong(Value)
					'Case "itemcolor": ItemColor = QInteger(Value)
				Case "labelsalignment": LabelsAlignment = *Cast(LabelsAlignments Ptr, Value)
				Case "labelsformat": LabelsFormat = QWString(Value)
				Case "labelsformats": LabelsFormats = QWString(Value)
				Case "labelsposition": LabelsPosition = *Cast(LabelsPositions Ptr, Value)
				Case "labelsvisible": LabelsVisible = QBoolean(Value)
				Case "legendalign": LegendAlign = *Cast(LegendAligns Ptr, Value)
				Case "legendvisible": LegendVisible = QBoolean(Value)
				Case "linescolor": LinesColor = QInteger(Value)
				Case "linescurve": LinesCurve = QBoolean(Value)
				Case "lineswidth": LinesWidth = QLong(Value)
				Case "rotation": Rotation = QLong(Value)
				Case "separatorline": SeparatorLine = QBoolean(Value)
				Case "separatorlinecolor": SeparatorLineColor = QInteger(Value)
				Case "showma": ShowMA = QBoolean(Value)
				Case "showvolume": ShowVolume = QBoolean(Value)
				Case "volumepanepercent": VolumePanePercent = QLong(Value)
				Case "separatorlinewidth": SeparatorLineWidth = QSingle(Value)
					'Case "special": Special = QBoolean(Value)
				Case "title": Title = QWString(Value)
				Case "titleforecolor": TitleForeColor = QInteger(Value)
				Case "tooltipsformat": ToolTipsFormat = QWString(Value)
				Case "verticallines": VerticalLines = QBoolean(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Sub Chart.GetCenterPie(X As Single, Y As Single)
		X = m_CenterCircle.X
		Y = m_CenterCircle.Y
	End Sub
	
	Private Property Chart.Count() As Long
		Count = ItemsCount
	End Property
	
	Private Property Chart.Special(Index As Long, Value As Boolean)
		m_Item(Index).Special = Value
		Me.Refresh
	End Property
	
	Private Property Chart.Special(Index As Long) As Boolean
		Return m_Item(Index).Special
	End Property
	
	Private Property Chart.ItemColor(Index As Long, Value As ULong)
		m_Item(Index).ItemColor = Value
		Me.Refresh
	End Property
	
	Private Property Chart.ItemColor(Index As Long) As ULong
		Return m_Item(Index).ItemColor
	End Property
	
	Private Function Chart.SeriesCount As Long
		Return SerieCount
	End Function
	
	Private Function Chart.AxisItemsCount As Long
		If cAxisItem = 0 Then
			Return 0
		Else
			Return cAxisItem->Count
		End If
	End Function
	
	Private Sub Chart.Clear()
		Dim i As Long
		For i = 0 To ItemsCount - 1
			#ifdef __USE_WINAPI__
				GdipDeletePath m_Item(i).hPath
			#endif
		Next
		ItemsCount = 0
		ReDim Preserve m_Item(0)
		
		mHotBar = -1
		mHotSerie = -1
		Erase m_Serie
		SerieCount = 0
		
		Me.Refresh
	End Sub
	
	#ifndef Chart_AddItem_Off
		Private Sub Chart.AddItem(ByRef ItemName As WString, Value As Single, Item_Color As Long, bSpecial As Boolean = False)
			ReDim Preserve m_Item(ItemsCount)
			With m_Item(ItemsCount)
				.ItemName = ItemName
				.ItemColor = Item_Color
				.Value = Value
				.Special = bSpecial
			End With
			ItemsCount = ItemsCount + 1
		End Sub
	#endif
	
	#ifndef Chart_AddSerie_Off
		Private Sub Chart.AddSerie(ByVal SerieName As String, ByVal SerieColor As Long, Values As DoubleList Ptr, cCustomColors As IntegerList Ptr)
			ReDim Preserve m_Serie(SerieCount)
			With m_Serie(SerieCount)
				.SerieName = SerieName
				.SerieColor = SerieColor
				.Values = Values
				.CustomColors = cCustomColors
			End With
			SerieCount = SerieCount + 1
		End Sub
	#endif
	
	#ifndef Chart_AddAxisItems_Off
		Private Sub Chart.AddAxisItems(AxisItems As WStringList Ptr, ByVal WordWrap As Boolean = False, AxisAngle As Single = 0, AxisAlign As TextAlignmentH = cCenter)
			cAxisItem = AxisItems
			m_WordWrap = WordWrap
			m_AxisAngle = AxisAngle
			m_AxisAlign = AxisAlign
		End Sub
	#endif
	
	Private Property Chart.AxisMax As Single
		Return m_AxisMax
	End Property
	
	Private Property Chart.AxisMax(Value As Single)
		m_AxisMax = Value
		Refresh
	End Property
	
	Private Property Chart.AxisMin As Single
		Return m_AxisMin
	End Property
	
	Private Property Chart.AxisMin(Value As Single)
		m_AxisMin = Value
		Refresh
	End Property
	
	Private Property Chart.Title() ByRef As WString
		Return *m_Title.vptr
	End Property
	
	Private Property Chart.Title(ByRef New_Value As WString)
		m_Title = New_Value
		Refresh
	End Property
	
	Private Property Chart.TitleFont() ByRef As My.Sys.Drawing.Font
		Return m_TitleFont
	End Property
	
	Private Property Chart.TitleFont(ByRef New_Value As My.Sys.Drawing.Font)
		m_TitleFont = New_Value
		Refresh
	End Property
	
	Private Property Chart.TitleForeColor() As ULong
		TitleForeColor = m_TitleForeColor
	End Property
	
	Private Property Chart.TitleForeColor(ByVal New_Value As ULong)
		m_TitleForeColor = New_Value
		Refresh
	End Property
	
	Private Property Chart.BackColorOpacity() As Long
		BackColorOpacity = m_BackColorOpacity
	End Property
	
	Private Property Chart.BackColorOpacity(ByVal New_Value As Long)
		m_BackColorOpacity = New_Value
		Refresh
	End Property
	
	Private Property Chart.LinesColor() As ULong
		LinesColor = m_LinesColor
	End Property
	
	Private Property Chart.LinesColor(ByVal New_Value As ULong)
		m_LinesColor = New_Value
		Refresh
	End Property
	
	
	Private Property Chart.FillOpacity() As Long
		FillOpacity = m_FillOpacity
	End Property
	
	Private Property Chart.FillOpacity(ByVal New_Value As Long)
		m_FillOpacity = New_Value
		Refresh
	End Property
	
	Private Property Chart.Border() As Boolean
		Border = m_Border
	End Property
	
	Private Property Chart.Border(ByVal New_Value As Boolean)
		m_Border = New_Value
		Refresh
	End Property
	
	Private Property Chart.BorderRound() As Long
		BorderRound = m_BorderRound
	End Property
	
	Private Property Chart.BorderRound(ByVal New_Value As Long)
		m_BorderRound = New_Value
		Refresh
	End Property
	
	Private Property Chart.BorderColor() As ULong
		BorderColor = m_BorderColor
	End Property
	
	Private Property Chart.BorderColor(ByVal New_Value As ULong)
		m_BorderColor = New_Value
		Refresh
	End Property
	
	Private Property Chart.LabelsFormat() ByRef As WString
		Return *m_LabelsFormat.vptr
	End Property
	
	Private Property Chart.LabelsFormat(ByRef New_Value As WString)
		m_LabelsFormat = New_Value
		Refresh
	End Property
	
	Private Property Chart.LabelsFormats() ByRef As WString
		Return *m_LabelsFormats.vptr
	End Property
	
	Private Property Chart.LabelsFormats(ByRef New_Value As WString)
		m_LabelsFormats = New_Value
		Refresh
	End Property
	
	Private Property Chart.ToolTipsFormat() ByRef As WString
		Return *m_ToolTipsFormat.vptr
	End Property
	
	Private Property Chart.ToolTipsFormat(ByRef New_Value As WString)
		m_ToolTipsFormat = New_Value
		Refresh
	End Property
	
	Private Property Chart.LinesCurve() As Boolean
		LinesCurve = m_LinesCurve
	End Property
	
	Private Property Chart.LinesCurve(ByVal New_Value As Boolean)
		m_LinesCurve = New_Value
		Refresh
	End Property
	
	Private Property Chart.LinesWidth() As Long
		LinesWidth = m_LinesWidth
	End Property
	
	Private Property Chart.LinesWidth(ByVal New_Value As Long)
		m_LinesWidth = New_Value
		Refresh
	End Property
	
	Private Property Chart.FillGradient() As Boolean
		FillGradient = m_FillGradient
	End Property
	
	Private Property Chart.FillGradient(ByVal New_Value As Boolean)
		m_FillGradient = New_Value
		Refresh
	End Property
	
	Private Property Chart.VerticalLines() As Boolean
		VerticalLines = m_VerticalLines
	End Property
	
	Private Property Chart.VerticalLines(ByVal New_Value As Boolean)
		m_VerticalLines = New_Value
		Refresh
	End Property
	
	Private Property Chart.ChartStyle() As ChartStyles
		ChartStyle = m_ChartStyle
	End Property
	
	Private Property Chart.ChartStyle(ByVal New_Value As ChartStyles)
		m_ChartStyle = New_Value
		Select Case m_ChartStyle
		Case CS_Pie To CS_Donut
			m_FillOpacity = 100
			m_Border = True
			m_LabelsFormats = "{P}%"
		Case CS_Area
			m_FillOpacity = 50
			m_Border = True
			m_LabelsFormats = "{V}"
		Case CS_GroupedColumn To CS_StackedBarsPercent
			m_FillOpacity = 50
			m_Border = True
			m_LabelsFormats = "{V}"
		Case CS_CandleStick
			m_FillOpacity = 100
			m_Border = True
			m_LabelsFormats = "{V}"
		End Select
		Refresh
	End Property
	
	Private Property Chart.ChartOrientation() As ChartOrientations
		ChartOrientation = m_ChartOrientation
	End Property
	
	Private Property Chart.ChartOrientation(ByVal New_Value As ChartOrientations)
		m_ChartOrientation = New_Value
		Refresh
	End Property
	
	Private Property Chart.LegendAlign() As LegendAligns
		LegendAlign = m_LegendAlign
	End Property
	
	Private Property Chart.LegendAlign(ByVal New_Value As LegendAligns)
		m_LegendAlign = New_Value
		Refresh
	End Property
	
	Private Property Chart.LegendVisible() As Boolean
		LegendVisible = m_LegendVisible
	End Property
	
	Private Property Chart.LegendVisible(ByVal New_Value As Boolean)
		m_LegendVisible = New_Value
		Refresh
	End Property
	
	Private Property Chart.DonutWidth() As Single
		DonutWidth = m_DonutWidth
	End Property
	
	Private Property Chart.DonutWidth(ByVal New_Value As Single)
		m_DonutWidth = New_Value
		Refresh
	End Property
	
	Private Property Chart.SeparatorLine() As Boolean
		SeparatorLine = m_SeparatorLine
	End Property
	
	Private Property Chart.SeparatorLine(ByVal New_Value As Boolean)
		m_SeparatorLine = New_Value
		Refresh
	End Property
	
	Private Property Chart.SeparatorLineWidth() As Single
		SeparatorLineWidth = m_SeparatorLineWidth
	End Property
	
	Private Property Chart.SeparatorLineWidth(ByVal New_Value As Single)
		m_SeparatorLineWidth = New_Value
		Refresh
	End Property
	
	Private Property Chart.SeparatorLineColor() As ULong
		SeparatorLineColor = m_SeparatorLineColor
	End Property
	
	Private Property Chart.SeparatorLineColor(ByVal New_Value As ULong)
		m_SeparatorLineColor = New_Value
		Refresh
	End Property
	
	Private Property Chart.LabelsPosition() As LabelsPositions
		LabelsPosition = m_LabelsPositions
	End Property
	
	Private Property Chart.LabelsPosition(ByVal New_Value As LabelsPositions)
		m_LabelsPositions = New_Value
		Refresh
	End Property
	
	Private Property Chart.LabelsAlignment() As LabelsAlignments
		LabelsAlignment = m_LabelsAlignments
	End Property
	
	Private Property Chart.LabelsAlignment(ByVal New_Value As LabelsAlignments)
		m_LabelsAlignments = New_Value
		Refresh
	End Property
	
	#ifndef Chart_LabelsVisible_Get_Off
		Private Property Chart.LabelsVisible() As Boolean
			LabelsVisible = m_LabelsVisible
		End Property
	#endif
	
	#ifndef Chart_LabelsVisible_Set_Off
		Private Property Chart.LabelsVisible(ByVal New_Value As Boolean)
			m_LabelsVisible = New_Value
			Refresh
		End Property
	#endif
	
	Private Property Chart.Rotation() As Long
		Rotation = m_Rotation
	End Property
	
	Private Property Chart.Rotation(ByVal New_Value As Long)
		m_Rotation = New_Value Mod 360
		If m_Rotation < 0 Then m_Rotation = 360 + m_Rotation
		Refresh
	End Property
	
	Private Sub Chart.tmrMOUSEOVER_Timer_(ByRef Designer As My.Sys.Object, ByRef Sender As TimerComponent)
		(*Cast(Chart Ptr, Sender.Designer)).tmrMOUSEOVER_Timer(Sender)
	End Sub
	Private Sub Chart.tmrMOUSEOVER_Timer(ByRef Sender As TimerComponent)
		'		#ifndef __USE_GTK__
		'			Dim PT As Point
		'			Dim Rect As RectL
		'			If c_lhWnd = 0 Then Exit Sub
		'
		'			GetCursorPos @PT
		'			ScreenToClient c_lhWnd, @PT
		'
		'			With Rect
		'				.Left = m_PT.X - (m_Left - ScaleX(This.Left))
		'				.Top = m_PT.Y - (m_Top - ScaleY(This.Top))
		'				.Right = This.ClientWidth
		'				.Bottom = This.ClientHeight
		'			End With
		'
		'			If PtInRectL(Rect, PT.X, PT.Y) = 0 Then
		'				'mHotBar = -1
		'				HotItem = -1
		'				tmrMOUSEOVER.Interval = 0
		'				Me.Refresh
		'				'RaiseEvent MouseLeave
		'			End If
		'		#endif
	End Sub
	
	Private Sub Chart.InitProperties()
		m_Title = This.Name
		FBackColor = clWhite
		m_BackColorOpacity = 100
		FForeColor = clBlack
		mHotPie = -1
		m_LinesColor = &HF4F4F4
		Select Case ChartStyle
		Case CS_Pie To CS_Donut
			m_FillOpacity = 100
			m_Border = True
			m_LabelsFormats = "{P}%"
		Case CS_Area
			m_FillOpacity = 50
			m_Border = True
			m_LabelsFormats = "{V}"
		Case CS_GroupedColumn To CS_StackedBarsPercent
			m_FillOpacity = 50
			m_Border = True
			m_LabelsFormats = "{V}"
		Case CS_CandleStick
			m_FillOpacity = 100
			m_Border = True
			m_LabelsFormats = "{V}"
		End Select
		m_LabelsPositions = LP_Inside
		m_LabelsAlignments = LP_CENTER
		m_AxisXVisible = True
		m_AxisYVisible = True
		m_AxisMax = 0
		m_AxisMin = 0
		m_BorderColor = 12369084
		m_LinesWidth = 1
		m_VerticalLines = False
		m_FillGradient = False
		m_HorizontalLines = True
		m_ChartStyle = CS_Pie
		m_ChartOrientation = CO_Vertical
		m_LegendAlign = LA_RIGHT
		m_LegendVisible = True
		'm_TitleFont.Name = DefaultFont.Name
		m_TitleFont.Size = 16
		m_DonutWidth = 50
		m_SeparatorLine = True
		m_SeparatorLineWidth = 4
		m_SeparatorLineColor = clWhite
		m_LabelsVisible = True
		m_BorderRound = 0
	End Sub
	
	Private Sub Chart.GetTextSize(ByRef text_ As WString, ByVal lWidth As Long, ByVal Height As Long, ByRef oFont As My.Sys.Drawing.Font, ByVal bWordWrap As Boolean, ByRef SZ As SizeF)
		#ifdef __USE_GTK__
			Dim As PangoContext Ptr pcontext
			Dim As PangoLayout Ptr layout
			Dim As PangoFontDescription Ptr desc
		#elseif defined(__USE_WINAPI__)
			Dim hBrush As Long
			Dim hFontFamily As GpFontFamily Ptr
			Dim hFormat As GpStringFormat Ptr
			Dim hFont As GpFont Ptr
		#endif
		Dim layoutRect As RectF
		Dim lFontSize As Long
		Dim lFontStyle As GDIPLUS_FONTSTYLE
		Dim BB As RectF, CF As Long, LF As Long
		
		#ifdef __USE_GTK__
			pcontext = gtk_widget_create_pango_context(widget)
			layout = pango_layout_new(pcontext)
			desc = pango_font_description_from_string(oFont.Name & " " & oFont.Size)
			pango_layout_set_font_description (layout, desc)
		#elseif defined(__USE_WINAPI__)
			If GdipCreateFontFamilyFromName(WStrPtr(oFont.Name), 0, @hFontFamily) Then
				If GdipGetGenericFontFamilySansSerif(@hFontFamily) Then Exit Sub
			End If
		#endif
		
		#ifdef __USE_WINAPI__
			If GdipCreateStringFormat(0, 0, @hFormat) = 0 Then
				If Not bWordWrap Then GdipSetStringFormatFlags hFormat, StringFormatFlagsNoWrap
			End If
		#endif
		
		If oFont.Bold Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleBold
		If oFont.Italic Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleItalic
		If oFont.Underline Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleUnderline
		If oFont.StrikeOut Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleStrikeout
		
		#ifdef __USE_WINAPI__
			lFontSize = MulDiv(oFont.Size, GetDeviceCaps(GetDC(This.Handle), LOGPIXELSY), 72)
		#endif
		
		layoutRect.Width = lWidth * nScale: layoutRect.Height = Height * nScale
		
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The canvas measures one line: the lines of the text (the tooltips) one under the other
			Dim As Double LineHeight = CanvasTextHeight(cr, ToUtf8(oFont.Name), ScaleY(IIf(oFont.Size > 0, oFont.Size, 9) * 96 / 72), oFont.Bold, oFont.Italic)
			Dim As Integer LineStart = 1, LineEnd, LineLen, LineCount
			Dim As Double LineWidth
			SZ.Width = 0
			Do
				LineEnd = InStr(LineStart, text_, WChr(10))
				LineLen = IIf(LineEnd = 0, Len(text_) + 1, LineEnd) - LineStart
				If LineLen > 0 AndAlso Mid(text_, LineStart + LineLen - 1, 1) = WChr(13) Then LineLen -= 1
				LineWidth = CanvasTextWidth(cr, ToUtf8(Mid(text_, LineStart, LineLen)), ToUtf8(oFont.Name), ScaleY(IIf(oFont.Size > 0, oFont.Size, 9) * 96 / 72), oFont.Bold, oFont.Italic)
				If LineWidth > SZ.Width Then SZ.Width = LineWidth
				LineCount += 1
				LineStart = LineEnd + 1
			Loop While LineEnd > 0
			SZ.Height = LineHeight * LineCount
		#endif
		#ifdef __USE_GTK__
			Dim As PangoRectangle extend, extend2
			If text_ = "" Then
				pango_layout_set_text(layout, !"\0", 0)
			Else
				pango_layout_set_text(layout, ToUtf8(text_), Len(ToUtf8(text_)))
			End If
			pango_cairo_update_layout(cr, layout)
			pango_layout_get_pixel_extents(layout, @extend, @extend2)
			'			#ifdef PANGO_VERSION
			'				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(layout, 0)
			'			#else
			'				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(layout, 0)
			'			#endif
			'pango_layout_line_get_pixel_extents(pl, NULL, @extend)
			SZ.Width = extend2.width
			SZ.Height = extend2.height
			
			pango_font_description_free (desc)
			g_object_unref(layout)
			g_object_unref(pcontext)
		#elseif defined(__USE_WINAPI__)
			GdipCreateFont(hFontFamily, lFontSize, lFontStyle, UnitPixel, @hFont)
			
			GdipMeasureString hGraphics, @text_, -1, hFont, @layoutRect, hFormat, @BB, @CF, @LF
			
			SZ.Width = BB.Width
			SZ.Height = BB.Height
			
			GdipDeleteFont hFont
			GdipDeleteStringFormat hFormat
			GdipDeleteFontFamily hFontFamily
		#endif
		
	End Sub
	
	Private Sub Chart.DrawText(ByRef text As WString, ByVal X As Long, ByVal Y As Long, ByVal lWidth As Long, ByVal Height As Long, ByRef oFont As My.Sys.Drawing.Font, ByVal ForeColor As Long, HAlign As TextAlignmentH = 0, VAlign As TextAlignmentV = 0, bWordWrap As Boolean = False, Angle As Single = 0)
		#ifdef __USE_GTK__
			Dim As PangoFontDescription Ptr desc
		#elseif defined(__USE_WINAPI__)
			Dim hBrush As GpBrush Ptr
			Dim hFontFamily As GpFontFamily Ptr
			Dim hFormat As GpStringFormat Ptr
			Dim hFont As GpFont Ptr
			'Dim hDC As HDC
		#endif
		Dim layoutRect As RectF
		Dim lFontSize As Long
		Dim lFontStyle As GDIPLUS_FONTSTYLE
		Dim W As Single, H As Single
		W = lWidth
		H = Height
		If Angle <> 0 Then
			Select Case Angle
			Case Is <= 90
				W = lWidth + Angle * (Height - lWidth) / 90
			Case Is < 180
				W = lWidth + (180 - Angle) * (Height - lWidth) / 90
			Case Is < 270
				W = lWidth + (Angle Mod 90) * (Height - lWidth) / 90
			Case Else
				W = lWidth + (360 - Angle) * (Height - lWidth) / 90
			End Select
			
			X = X - ((W - lWidth) / 2)
			
			lWidth = W
			
			#ifdef __USE_WINAPI__
				GdipTranslateWorldTransform hGraphics, X + lWidth / 2, Y + Height / 2, 0
				GdipRotateWorldTransform hGraphics, Angle, 0
				GdipTranslateWorldTransform hGraphics, -(X + lWidth / 2), -(Y + Height / 2), 0
			#endif
		End If
		
		#ifdef __USE_GTK__
			desc = pango_font_description_from_string(oFont.Name & " " & oFont.Size)
			pango_layout_set_font_description (layout, desc)
		#elseif defined(__USE_WINAPI__)
			If GdipCreateFontFamilyFromName(@oFont.Name, 0, @hFontFamily) <> GDIP_OK Then
				If GdipGetGenericFontFamilySansSerif(@hFontFamily) <> GDIP_OK Then Exit Sub
			End If
		#endif
		
		#ifdef __USE_WINAPI__
			If GdipCreateStringFormat(0, 0, @hFormat) = GDIP_OK Then
				If Not bWordWrap Then GdipSetStringFormatFlags hFormat, StringFormatFlagsNoWrap
				GdipSetStringFormatAlign hFormat, HAlign
				GdipSetStringFormatLineAlign hFormat, VAlign
			End If
		#endif
		
		If oFont.Bold Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleBold
		If oFont.Italic Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleItalic
		If oFont.Underline Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleUnderline
		If oFont.StrikeOut Then lFontStyle = lFontStyle Or GDIPLUS_FONTSTYLE.FontStyleStrikeout
		
		#ifdef __USE_WINAPI__
			'hDC = GetDC(0&)
			lFontSize = MulDiv(oFont.Size, GetDeviceCaps(hd, LOGPIXELSY), 72)
			'ReleaseDC 0&, hDC
		#endif
		
		layoutRect.X = X: layoutRect.Y = Y
		layoutRect.Width = lWidth: layoutRect.Height = Height
		
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Double TextW = CanvasTextWidth(cr, ToUtf8(text), ToUtf8(oFont.Name), ScaleY(IIf(oFont.Size > 0, oFont.Size, 9) * 96 / 72), oFont.Bold, oFont.Italic)
			Dim As Double TextH = CanvasTextHeight(cr, ToUtf8(oFont.Name), ScaleY(IIf(oFont.Size > 0, oFont.Size, 9) * 96 / 72), oFont.Bold, oFont.Italic)
			Select Case HAlign
			Case cCenter: layoutRect.X += (layoutRect.Width - TextW) / 2
			Case cRight: layoutRect.X += layoutRect.Width - TextW
			End Select
			Select Case VAlign
			Case cMiddle: layoutRect.Y += (layoutRect.Height - TextH) / 2
			Case cBottom: layoutRect.Y += layoutRect.Height - TextH
			End Select
			CanvasText(cr, layoutRect.X, layoutRect.Y, ToUtf8(text), ForeColor, -1, ToUtf8(oFont.Name), ScaleY(IIf(oFont.Size > 0, oFont.Size, 9) * 96 / 72), oFont.Bold, oFont.Italic)
		#endif
		#ifdef __USE_GTK__
			Dim As PangoRectangle extend1, extend
			If text = "" Then
				pango_layout_set_text(layout, !"\0", 0)
			Else
				pango_layout_set_text(layout, ToUtf8(text), Len(ToUtf8(text)))
			End If
			pango_cairo_update_layout(cr, layout)
			'pango_layout_get_pixel_extents(layout, @extend1, @extend)
			#ifdef pango_version
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line_readonly(layout, 0)
			#else
				Dim As PangoLayoutLine Ptr pl = pango_layout_get_line(layout, 0)
			#endif
			pango_layout_line_get_pixel_extents(pl, NULL, @extend)
			
			Select Case HAlign
			Case cLeft
			Case cCenter: layoutRect.X += (layoutRect.Width - extend.width) / 2
			Case cRight: layoutRect.X += layoutRect.Width - extend.width
			End Select
			Select Case VAlign
			Case cTop
			Case cMiddle: layoutRect.Y += (layoutRect.Height - extend.height) / 2
			Case cBottom: layoutRect.Y += layoutRect.Height - extend.height
			End Select
			
			cairo_move_to(cr, layoutRect.X - 0.5, layoutRect.Y + extend.height - 0.5)
			cairo_set_source_rgb(cr, GetRedD(ForeColor), GetGreenD(ForeColor), GetBlueD(ForeColor))
			pango_cairo_show_layout_line(cr, pl)
			
			pango_font_description_free (desc)
		#elseif defined(__USE_WINAPI__)
			If GdipCreateSolidFill(ForeColor, Cast(GpSolidFill Ptr Ptr, @hBrush)) = GDIP_OK Then
				If GdipCreateFont(hFontFamily, lFontSize, lFontStyle, UnitPixel, @hFont) = GDIP_OK Then
					GdipDrawString hGraphics, @text, -1, hFont, @layoutRect, hFormat, hBrush
					GdipDeleteFont hFont
				End If
				GdipDeleteBrush hBrush
			End If
			
			If hFormat Then GdipDeleteStringFormat hFormat
			GdipDeleteFontFamily hFontFamily
			If Angle <> 0 Then GdipResetWorldTransform hGraphics
		#endif
	End Sub
	
	Private Function Chart.GetWindowsDPI() As Double
		#ifdef __USE_GTK__
			Return 1#
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The pixels of the canvas are the pixels of the screen: the scale of the form, like LOGPIXELSY / 96 of Windows
			Return IIf(ydpi > 0, ydpi, 1#)
		#elseif defined(__USE_WINAPI__)
			Dim hDC As HDC, LPX  As Double
			hDC = GetDC(0)
			LPX = CDbl(GetDeviceCaps(hDC, LOGPIXELSX))
			ReleaseDC 0, hDC
			
			If (LPX = 0) Then
				GetWindowsDPI = 1#
			Else
				GetWindowsDPI = LPX / 96#
			End If
		#endif
	End Function
	
	Private Sub Chart.HitTest(X As Single, Y As Single, HitResult As Integer)
		'			If This.Enabled Then
		'				HitResult = 3
		'				If Not DesignMode Then
		'					Dim PT As Point
		'
		'					If tmrMOUSEOVER.Interval = 0 Then
		'						GetCursorPos @PT
		'						ScreenToClient c_lhWnd, @PT
		'						m_PT.X = PT.X - X
		'						m_PT.Y = PT.Y - Y
		'
		'						m_Left = ScaleX(This.Left)
		'						m_Top = ScaleY(This.Top)
		'
		'
		'						tmrMOUSEOVER.Interval = 1
		'						'RaiseEvent MouseEnter
		'					End If
		'
		'				End If
		'			End If
	End Sub
	
	Private Function Chart.PtInPath(hPath As Any Ptr, X As Single, Y As Single) As Boolean
		#ifdef __USE_GTK__
			Dim As Boolean bResult
			#ifdef __USE_GTK4__
				' Only the path geometry is needed
				Dim As cairo_surface_t Ptr TempSurface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, 1, 1)
				Dim As cairo_t Ptr cr1 = cairo_create(TempSurface)
				cairo_surface_destroy(TempSurface)
			#else
				Dim As cairo_t Ptr cr1 = gdk_cairo_create(gtk_widget_get_window(widget))
			#endif
			Dim As cairo_path_t Ptr path = hPath
			cairo_new_path(cr1)
			cairo_append_path(cr1, path)
			cairo_close_path(cr)
			bResult = cairo_in_fill(cr1, X, Y)
			cairo_destroy(cr1)
			Return bResult
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Return mcairo_in_fill(hPath, X, Y)
		#elseif defined(__USE_WINAPI__)
			Dim lResult As Long
			GdipIsVisiblePathPoint(hPath, X, Y, 0, Cast(BOOL Ptr, @lResult))
			Return lResult
		#endif
	End Function
	
	Private Sub Chart.MouseUp(Button As Integer, Shift As Integer, X As Single, Y As Single)

		Dim i As Long
		Dim bResult As Boolean

		If Button <> 0 Then Exit Sub

		'Candlestick: mHotBar follows the mouse, raise OnCandleClick for it
		'(suppressed after a real drag-pan)
		If ChartStyle = CS_CandleStick Then
			If m_CandleCount > 0 Then
				Dim cndVEnd As Long = m_CandleCount
				If m_CandleVisible > 0 AndAlso m_CandleStart + m_CandleVisible < cndVEnd Then cndVEnd = m_CandleStart + m_CandleVisible
				If (Not m_CandleDragMoved) AndAlso mHotBar >= m_CandleStart AndAlso mHotBar < cndVEnd AndAlso OnCandleClick Then
					OnCandleClick(*Designer, This, mHotBar)
				End If
			End If
			m_CandleDragMoved = False
			Exit Sub
		End If

		For i = 0 To ItemsCount - 1
			
			bResult = PtInPath(m_Item(i).hPath, X, Y)
			
			If bResult Then
				If i = HotItem Then
					If OnItemClick Then OnItemClick(*Designer, This, i)
				End If
				Exit Sub
			End If
			
		Next
	End Sub
	Private Sub Chart.MouseMove(Button As Integer, Shift As Integer, X As Single, Y As Single)
		Select Case ChartStyle
		Case CS_Pie To CS_Donut
			Dim i As Long
			Dim bResult As Boolean 'BOOL
			'RaiseEvent MouseMove(Button, Shift, X, Y)
			If Button <> -1 Then Exit Sub
			If cAxisItem <> 0 AndAlso cAxisItem->Count > 0 AndAlso SerieCount > 0 Then
				'=================== MULTI PIE / DONUT (cAxisItem) ===================
				Dim nPies As Long = cAxisItem->Count
				
				For i = 0 To SerieCount - 1
					If PtInRectL(m_Serie(i).LegendRect, X, Y) Then
						If i <> mHotSerie Or mHotPie <> -1 Then
							mHotSerie = i
							mHotPie = -1
							Me.Refresh
						End If
						Exit Sub
					End If
				Next
				
				For p As Integer = 0 To nPies - 1
					For i = 0 To SerieCount - 1
						If p > UBound(m_Serie(i).hPath) Then Continue For
						If m_Serie(i).hPath(p) = 0 Then Continue For
						
						bResult = PtInPath(m_Serie(i).hPath(p), X, Y)
						If bResult Then
							If i <> mHotSerie Or p <> mHotPie Then
								mHotSerie = i
								mHotPie = p
								Me.Refresh
							End If
							Exit Sub
						End If
					Next
				Next
				
				If mHotSerie <> -1 Or mHotPie <> -1 Then
					mHotSerie = -1
					mHotPie = -1
					Me.Refresh
				End If
				
			Else
				For i = 0 To ItemsCount - 1
					If PtInRectL(m_Item(i).LegendRect, X, Y) Then
						If i <> HotItem Then
							HotItem = i
							Me.Refresh
						End If
						Exit Sub
					End If
					
					'?"MouseMove", X, Y
					bResult = PtInPath(m_Item(i).hPath, X, Y)
					
					If bResult Then
						If i <> HotItem Then
							HotItem = i
							Me.Refresh
						End If
						Exit Sub
					End If
					
				Next
				
				If HotItem <> -1 Then
					HotItem = -1
					Me.Refresh
				End If
			End If
		Case CS_Area
			Dim XX As Single, YY As Single, i As Long
			If X > MarginLeft And Y > TopHeader And X < MarginLeft + mWidth And Y < TopHeader + mHeight Then
				If SerieCount = 0 Then Exit Sub
				If PtDistance <= 0 Then Exit Sub
				'Remember the mouse position: the tooltip anchor when no per-point
				'PT array exists (pixel-column downsampling mode)
				m_PT.X = X
				m_PT.Y = Y
				XX = X - MarginLeft + PtDistance / 2
				'YY = Y '- TopHeader
				'Aborting due to runtime error 11 ("floating point error" signal)
				If CInt(XX / PtDistance) <> mHotBar Then
					mHotBar = CInt(XX / PtDistance)
					Me.Refresh
				End If
				Exit Sub
			Else
				For i = 0 To SerieCount - 1
					
					If PtInRectL(m_Serie(i).LegendRect, X, Y) Then
						If mHotSerie <> i Then
							mHotSerie = i
							mHotBar = -1
							Me.Refresh
						End If
						Exit Sub
					End If
				Next
			End If
			
			If mHotBar <> -1 Then
				mHotBar = -1
				Me.Refresh
			End If
			
			If mHotSerie <> -1 Then
				mHotSerie = -1
				Me.Refresh
			End If
		Case CS_CandleStick
			Dim cndI As Long
			Dim cndVEnd As Long
			If m_CandleCount = 0 OrElse PtDistance <= 0 Then
				If mHotBar <> -1 Then
					mHotBar = -1
					Me.Refresh
				End If
				Exit Sub
			End If
			cndVEnd = m_CandleCount
			If m_CandleVisible > 0 AndAlso m_CandleStart + m_CandleVisible < cndVEnd Then cndVEnd = m_CandleStart + m_CandleVisible
			If X > MarginLeft And Y > TopHeader And X < MarginLeft + mWidth And Y < TopHeader + mHeight Then
				'Left button held: drag the slice horizontally once the
				'threshold is passed (a plain click still fires OnCandleClick)
				If Button = 0 AndAlso m_CandleDragIdx >= 0 Then
					If m_CandleDragMoved OrElse Abs(X - m_CandleDragX) > 3 Then
						m_CandleDragMoved = True
						cndI = m_CandleDragIdx - Int((X - m_CandleDragX) / PtDistance)
						If cndI <> m_CandleStart Then CandlePan cndI - m_CandleStart
					End If
				End If
				'Remember the mouse position for the crosshair
				m_PT.X = X
				m_PT.Y = Y
				cndI = m_CandleStart + Int((X - MarginLeft) / PtDistance)
				If cndI > cndVEnd - 1 Then cndI = cndVEnd - 1
				If cndI < m_CandleStart Then cndI = m_CandleStart
				If cndI <> mHotBar Then
					mHotBar = cndI
					Me.Refresh
				End If
				Exit Sub
			End If
			If mHotBar <> -1 Then
				mHotBar = -1
				Me.Refresh
			End If
		Case CS_GroupedColumn To CS_StackedBarsPercent
			Dim i As Integer, j As Integer
			For i = 0 To SerieCount - 1
				With m_Serie(i)
					If PtInRectL(.LegendRect, X, Y) Then
						If i <> mHotSerie Then
							mHotSerie = i
							mHotBar = -1
							Me.Refresh
						End If
						Exit Sub
					End If
					For j = 0 To .Values->Count - 1
						If PtInRectL(.Rects(j), X, Y) Then
							If i <> mHotSerie Then
								mHotSerie = i
								mHotBar = j
								Me.Refresh
							End If
							Exit Sub
						End If
					Next
				End With
			Next
			
			If mHotSerie <> -1 Then
				mHotSerie = -1
				Me.Refresh
			End If
		End Select
	End Sub
	
	Private Sub Chart.UpdateSerie(ByVal Index As Integer, ByVal SerieName As String, ByVal SerieColor As Long, Values As DoubleList Ptr)
		Dim TempCol As DoubleList Ptr
		Dim i As Long, j As Long
		Dim Dif As Single
		Dim bCancel As Boolean
		Dim bVisible As Boolean
		bCancel = True
		bVisible = Me.LabelsVisible
		Me.LabelsVisible = False
		With m_Serie(Index)
			.SerieName = SerieName
			.SerieColor = SerieColor
			TempCol = .Values
			
			For i = 1 To 10
				.Values = _New(DoubleList)
				For j = 0 To Values->Count - 1
					Dif = Values->Item(j) - TempCol->Item(j)
					.Values->Add TempCol->Item(j) + i * Dif / 10
				Next
				Me.Refresh
				pApp->DoEvents
				Wait 1
				_Delete(.Values)
			Next
			.Values = Values
			Me.LabelsVisible = bVisible
		End With
	End Sub
	
	#ifndef Chart_Wait_Off
		Private Sub Chart.Wait(Interval As Integer)
			Dim t As Single
			t = Timer + Interval / 100
			Do While t > Timer
				'DoEvents
			Loop
		End Sub
	#endif
	
	Private Function Chart.PtInRectL(Rect_ As RectL, ByVal X As Long, ByVal Y As Long) As Boolean
		With Rect_
			'?"PtInRectL - X, Y: " & X & ", " & Y, "Left: " & .Left, "Width: " & .Right, "Right: " & .Left + .Right, "Top: " &  .Top, "Height: " &  .Bottom, "Bottom: " & .Top + .Bottom
			If X >= .Left And X <= .Left + .Right And Y >= .Top And Y <= .Top + .Bottom Then
				PtInRectL = True
			End If
		End With
	End Function
	
	Private Sub Chart.Paint()
		This.Draw
	End Sub
	
	Private Sub Chart.Refresh()
		'		Dim As HDC hd
		'		hd = GetDC(FHandle)
		'		This.Paint hd
		'		ReleaseDc FHandle, hd
		'Repaint
		#ifdef __USE_GTK__
			If GTK_IS_WIDGET(widget) Then gtk_widget_queue_draw(widget)
		#elseif defined(__USE_WINAPI__)
			RedrawWindow(FHandle, NULL, NULL, RDW_INVALIDATE)
			UpdateWindow FHandle
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Repaint
		#endif
	End Sub
	
	Private Sub Chart.Show()
		Me.Refresh
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub Chart.ManageGDIToken(ByVal projectHwnd As HWND) ' by LaVolpe
			'If projectHwnd = 0& Then Exit Function
			
			'			Dim hwndGDIsafe     As HWND                 'API window to monitor IDE shutdown
			'
			'			Do
			'				hwndGDIsafe = GetParent(projectHwnd)
			'				If Not hwndGDIsafe = 0& Then projectHwnd = hwndGDIsafe
			'			Loop Until hwndGDIsafe = 0&
			'			' ok, got the highest level parent, now find highest level owner
			'			Do
			'				hwndGDIsafe = GetWindow(projectHwnd, GW_OWNER)
			'				If Not hwndGDIsafe = 0& Then projectHwnd = hwndGDIsafe
			'			Loop Until hwndGDIsafe = 0&
			'
			'			hwndGDIsafe = FindWindowEx(projectHwnd, 0&, "Static", "GDI+Safe Patch")
			'
			'			If hwndGDIsafe Then
			'				ManageGDIToken = hwndGDIsafe    ' we already have a manager running for this VB instance
			'				Exit Function                   ' can abort
			'			End If
			'
			#ifdef __FB_64BIT__
				Dim StartupInput As GdiplusStartupInput  'GDI+ startup info
			#else
				Dim StartupInput As Gdiplus.GdiplusStartupInput  'GDI+ startup info
			#endif
			
			'	'
			'	'		'On Error Resume Next
			StartupInput.GdiPlusVersion = 1                    ' attempt to start GDI+
			GdiplusStartup(@gToken, @StartupInput, NULL)
			If gToken = 0& Then                         ' failed to start
				'If Err Then Err.Clear
				Exit Sub
			End If
			
			'			On Error Goto 0
			'
			'			Dim z_ScMem         As LPVOID                 'Thunk base address
			'			Dim z_Code()        As Long                 'Thunk machine-code initialised here
			'			Dim nAddr           As Long                 'hwndGDIsafe prev window procedure
			'
			'			Const WNDPROC_OFF   As Long = &H30          'Offset where window proc starts from z_ScMem
			'			Const PAGE_RWX      As Long = &H40&         'Allocate executable memory
			'			Const MEM_COMMIT    As Long = &H1000&       'Commit allocated memory
			'			Const MEM_RELEASE   As Long = &H8000&       'Release allocated memory flag
			'			Const MEM_LEN       As Long = &HD4          'Byte length of thunk
			'
			'			z_ScMem = VirtualAlloc(0, MEM_LEN, MEM_COMMIT, PAGE_RWX) 'Allocate executable memory
			'			If z_ScMem <> 0 Then                                     'Ensure the allocation succeeded
			'				' we make the api window a child so we can use FindWindowEx to locate it easily
			'				hwndGDIsafe = CreateWindowExW(0&, "Static", "GDI+Safe Patch", WS_CHILD, 0&, 0&, 0&, 0&, projectHwnd, 0&, GetModuleHandle(0), ByVal 0&)
			'				If hwndGDIsafe <> 0 Then
			'
			'					ReDim z_Code(0 To MEM_LEN \ 4 - 1)
			'
			'					z_Code(12) = &HD231C031: z_Code(13) = &HBBE58960: z_Code(14) = &H12345678: z_Code(15) = &H3FFF631: z_Code(16) = &H74247539: z_Code(17) = &H3075FF5B: z_Code(18) = &HFF2C75FF: z_Code(19) = &H75FF2875
			'					z_Code(20) = &H2C73FF24: z_Code(21) = &H890853FF: z_Code(22) = &HBFF1C45: z_Code(23) = &H2287D81: z_Code(24) = &H75000000: z_Code(25) = &H443C707: z_Code(26) = &H2&: z_Code(27) = &H2C753339: z_Code(28) = &H2047B81: z_Code(29) = &H75000000
			'					z_Code(30) = &H2C73FF23: z_Code(31) = &HFFFFFC68: z_Code(32) = &H2475FFFF: z_Code(33) = &H681C53FF: z_Code(34) = &H12345678: z_Code(35) = &H3268&: z_Code(36) = &HFF565600: z_Code(37) = &H43892053: z_Code(38) = &H90909020: z_Code(39) = &H10C261
			'					z_Code(40) = &H562073FF: z_Code(41) = &HFF2453FF: z_Code(42) = &H53FF1473: z_Code(43) = &H2873FF18: z_Code(44) = &H581053FF: z_Code(45) = &H89285D89: z_Code(46) = &H45C72C75: z_Code(47) = &H800030: z_Code(48) = &H20458B00: z_Code(49) = &H89145D89
			'					z_Code(50) = &H81612445: z_Code(51) = &H4C4&: z_Code(52) = &HC63FF00
			'
			'					z_Code(1) = 0                                                   ' shutDown mode; used internally by ASM
			'					z_Code(2) = zFnAddr("user32", "CallWindowProcA")                ' function pointer CallWindowProc
			'					z_Code(3) = zFnAddr("kernel32", "VirtualFree")                  ' function pointer VirtualFree
			'					z_Code(4) = zFnAddr("kernel32", "FreeLibrary")                  ' function pointer FreeLibrary
			'					z_Code(5) = gToken                                              ' Gdi+ token
			'					z_Code(10) = Cast(Long, LoadLibrary("gdiplus"))                             ' library pointer (add reference)
			'					z_Code(6) = Cast(Long, GetProcAddress(Cast(HMODULE, z_Code(10)), "GdiplusShutdown"))       ' function pointer GdiplusShutdown
			'					z_Code(7) = zFnAddr("user32", "SetWindowLongA")                 ' function pointer SetWindowLong
			'					z_Code(8) = zFnAddr("user32", "SetTimer")                       ' function pointer SetTimer
			'					z_Code(9) = zFnAddr("user32", "KillTimer")                      ' function pointer KillTimer
			'
			'					z_Code(14) = Cast(Long, z_ScMem)                                            ' ASM ebx start point
			'					z_Code(34) = Cast(Long, z_ScMem + WNDPROC_OFF)                              ' subclass window procedure location
			'
			'					RtlMoveMemory(z_ScMem, VarPtr(z_Code(0)), MEM_LEN)               'Copy the thunk code/data to the allocated memory
			'
			'					nAddr = SetWindowLongPtr(hwndGDIsafe, GWL_WNDPROC, Cast(LONG_PTR, z_ScMem + WNDPROC_OFF)) 'Subclass our API window
			'					RtlMoveMemory(z_ScMem + 44, VarPtr(nAddr), 4&) ' Add prev window procedure to the thunk
			'					gToken = 0& ' zeroize so final check below does not release it
			'
			'					ManageGDIToken = hwndGDIsafe    ' return handle of our GDI+ manager
			'				Else
			'					VirtualFree z_ScMem, 0, MEM_RELEASE     ' failure - release memory
			'					z_ScMem = 0&
			'				End If
			'			Else
			'				VirtualFree z_ScMem, 0, MEM_RELEASE           ' failure - release memory
			'				z_ScMem = 0&
			'			End If
			'
			'			If gToken Then GdiplusShutdown gToken       ' release token if error occurred
			
		End Sub
		
		'		Private Function Chart.zFnAddr(ByVal sDLL As String, ByVal sProc As String) As Long
		'			zFnAddr = Cast(Long, GetProcAddress(GetModuleHandleA(sDLL), sProc))  'Get the specified procedure address
		'		End Function
		
		Private Function Chart.SafeRange(Value As Long, Min As Long, Max As Long) As Long
			
			If Value < Min Then
				SafeRange = Min
			ElseIf Value > Max Then
				SafeRange = Max
			Else
				SafeRange = Value
			End If
		End Function
	#endif
	
	Private Function Chart.RGBtoARGB(ByVal RGBColor As ULong, ByVal Opacity As Long) As ULong
		#ifdef __USE_GTK__
			Return ShiftColor(RGBColor, clWhite, Opacity / 100 * 255)
			'Return ((Cast(ULong, Opacity / 100 * 255) Shl 24) + (Cast(ULong, Abs(GetRed(RGBColor))) Shl 16) + (Cast(ULong, Abs(GetGreen(RGBColor))) Shl 8) + (Cast(ULong, Abs(GetBlue(RGBColor)))))
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Return ShiftColor(RGBColor, clWhite, Opacity / 100 * 255)
			'Return ((Cast(ULong, Opacity / 100 * 255) Shl 24) + (Cast(ULong, Abs(GetRed(RGBColor))) Shl 16) + (Cast(ULong, Abs(GetGreen(RGBColor))) Shl 8) + (Cast(ULong, Abs(GetBlue(RGBColor)))))
		#elseif defined(__USE_WINAPI__)
			Return ((Cast(DWORD, Opacity / 100 * 255) Shl 24) + (Cast(DWORD, GetRed(RGBColor)) Shl 16) + (Cast(DWORD, GetGreen(RGBColor)) Shl 8) + Cast(DWORD, GetBlue(RGBColor)))
		#endif
		'Return Color_MakeARGB(Opacity / 100 * 255, GetRed(RGBColor), GetGreen(RGBColor), GetBlue(RGBColor))
	End Function
	
	Private Function Chart.RoundInteger(X As Double, Drob As Integer = 0) As Integer
		If Drob = 0 Then
			Return CInt(X)
		Else
			Return CInt(X * 10 ^ Drob) / 10 ^ Drob
		End If
	End Function
	
	Private Sub Chart.BuildValueCache(Index As Long)
		'Flat copy of the serie Values: iterating the DoubleList costs three
		'nested property calls per point, which dominates the paint time at
		'100000 points. The cache is rebuilt when the list object or its
		'count changes (in-place edits of the same list are not tracked).
		With m_Serie(Index)
			If .Values <> .CacheList Then
				If .ValuesCache <> 0 Then DeAllocate(.ValuesCache)
				.ValuesCache = 0
				.CacheCount = -1
				.CacheList = .Values
			End If
			If .Values = 0 Then Exit Sub
			If .CacheCount = .Values->Count Then Exit Sub
			Dim n As Long = .Values->Count
			If .ValuesCache <> 0 Then DeAllocate(.ValuesCache)
			.ValuesCache = 0
			If n <= 0 Then
				.CacheCount = n
				Exit Sub
			End If
			.ValuesCache = CAllocate(n * SizeOf(Double))
			For j As Long = 0 To n - 1
				.ValuesCache[j] = .Values->Item(j)
			Next
			.CacheCount = n
		End With
	End Sub

	Private Function Chart.GetMax() As Single
		Dim i As Long, j As Long, M As Single
		Dim Sum As Single
		If SerieCount = 0 Then Exit Function
		If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
			BuildValueCache(0)
			For i = 1 To m_Serie(0).CacheCount
				Sum = 0
				For j = 0 To SerieCount - 1
					BuildValueCache(j)
					If i <= m_Serie(j).CacheCount Then Sum = Sum + m_Serie(j).ValuesCache[i - 1]
				Next

				If M < Sum Then M = Sum
			Next
		Else
			For i = 0 To SerieCount - 1
				BuildValueCache(i)
				For j = 0 To m_Serie(i).CacheCount - 1
					If M < m_Serie(i).ValuesCache[j] Then
						M = m_Serie(i).ValuesCache[j]
					End If
				Next
			Next
		End If

		GetMax = M

	End Function


	Private Function Chart.GetMin() As Single
		Dim i As Long, j As Long, M As Single
		Dim Sum As Single
		If SerieCount = 0 Then Exit Function
		If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
			BuildValueCache(0)
			For i = 1 To m_Serie(0).CacheCount
				Sum = 0
				For j = 0 To SerieCount - 1
					BuildValueCache(j)
					If i <= m_Serie(j).CacheCount Then
						If m_Serie(j).ValuesCache[i - 1] < 0 Then
							Sum = Sum + m_Serie(j).ValuesCache[i - 1]
						End If
					End If
				Next

				If M > Sum Then M = Sum
			Next
		Else
			For i = 0 To SerieCount - 1
				BuildValueCache(i)
				For j = 0 To m_Serie(i).CacheCount - 1
					If m_Serie(i).ValuesCache[j] < M Then
						M = m_Serie(i).ValuesCache[j]
					End If
				Next
			Next
		End If

		GetMin = M

	End Function
	
	'*1
	Private Function Chart.SumSerieValues(Index As Long, bPositives As Boolean = False) As Single
		Dim i As Long
		Dim M As Single
		For i = 0 To SerieCount - 1
			M = M + Abs(m_Serie(i).Values->Item(Index))
		Next
		SumSerieValues = M
	End Function

	Private Function Chart.CandleNiceStep(Range_ As Double) As Double
		'Nice axis step (1 / 2 / 2.5 / 5 x 10^n) close to the requested range
		Dim mag As Double = 1
		Dim norm As Double
		If Range_ <= 0 Then Return 1
		Do While mag * 10 <= Range_
			mag = mag * 10
		Loop
		Do While mag > Range_
			mag = mag / 10
		Loop
		norm = Range_ / mag
		If norm >= 7.5 Then Return 10 * mag
		If norm >= 3.5 Then Return 5 * mag
		If norm >= 1.5 Then Return 2 * mag
		Return mag
	End Function

	Private Function Chart.CandleNumText(ByVal Value As Double) As String
		'Axis label without the trailing dot FB Format leaves for whole
		'numbers ("3200." -> "3200"); the separator follows the locale ("3200,")
		Dim s As String = Format(Value, "0.##")
		If Mid(s, Len(s), 1) = "." OrElse Mid(s, Len(s), 1) = "," Then s = Mid(s, 1, Len(s) - 1)
		Return s
	End Function

	Private Function Chart.CandleMA(ByVal Index As Long, ByVal Period As Long) As Double
		'Average close of [Index-Period+1 .. Index]; 0 when not enough data
		If Period < 1 OrElse Index < Period - 1 OrElse Index >= m_CandleCount Then Return 0
		Dim s As Double = 0
		For k As Long = Index - Period + 1 To Index
			s = s + m_Candle(k).ClosePrice
		Next
		Return s / Period
	End Function

	Private Sub Chart.CandleSetView(ByVal StartIdx As Long, ByVal VisibleCount As Long)
		'Clamps and applies the visible candle slice (VisibleCount 0 = to the end)
		If m_CandleCount <= 0 Then Exit Sub
		If VisibleCount > 0 Then
			If VisibleCount < 10 Then VisibleCount = 10
			If VisibleCount > m_CandleCount Then VisibleCount = 0
		End If
		If VisibleCount > 0 Then
			If StartIdx > m_CandleCount - VisibleCount Then StartIdx = m_CandleCount - VisibleCount
		Else
			If StartIdx > m_CandleCount - 1 Then StartIdx = m_CandleCount - 1
		End If
		If StartIdx < 0 Then StartIdx = 0
		m_CandleStart = StartIdx
		m_CandleVisible = VisibleCount
		mHotBar = -1
		Refresh
	End Sub

	Private Sub Chart.CandleZoom(ByVal Factor As Double, ByVal AnchorIdx As Long)
		'Factor > 1 zooms out, < 1 zooms in; AnchorIdx stays at its relative
		'place in the view (-1 = the view center)
		If m_CandleCount <= 0 Then Exit Sub
		Dim vEnd As Long = m_CandleCount
		If m_CandleVisible > 0 Then vEnd = m_CandleStart + m_CandleVisible
		If vEnd > m_CandleCount Then vEnd = m_CandleCount
		Dim nOld As Long = vEnd - m_CandleStart
		If nOld < 1 Then Exit Sub
		Dim nNew As Long = CInt(nOld * Factor)
		If nNew < 10 Then nNew = 10
		If AnchorIdx < m_CandleStart OrElse AnchorIdx >= vEnd Then AnchorIdx = (m_CandleStart + vEnd - 1) \ 2
		Dim ratio As Double = (AnchorIdx - m_CandleStart) / nOld
		Dim nStart As Long = CInt(AnchorIdx - ratio * nNew)
		CandleSetView nStart, nNew
	End Sub

	Private Sub Chart.CandlePan(ByVal ShiftIdx As Long)
		CandleSetView m_CandleStart + ShiftIdx, m_CandleVisible
	End Sub

	Private Property Chart.CandleVisible() As Long
		Return m_CandleVisible
	End Property

	Private Property Chart.CandleVisible(ByVal New_Value As Long)
		m_CandleVisible = New_Value
		If m_CandleVisible < 0 Then m_CandleVisible = 0
		mHotBar = -1
		Refresh
	End Property

	Private Property Chart.ShowMA() As Boolean
		Return m_ShowMA
	End Property

	Private Property Chart.ShowMA(ByVal New_Value As Boolean)
		m_ShowMA = New_Value
		Refresh
	End Property

	Private Sub Chart.AddCandle(ByRef DateText As WString, ByVal OpenPrice As Double, ByVal HighPrice As Double, ByVal LowPrice As Double, ByVal ClosePrice As Double, ByVal Volume As Double)
		'Grow the array in chunks: a ReDim Preserve per row would be quadratic
		'for files with thousands of rows
		If m_CandleCount > UBound(m_Candle) Then
			ReDim Preserve m_Candle(m_CandleCount + 1023)
		End If
		With m_Candle(m_CandleCount)
			WLet(.CandleDate, DateText)
			.OpenPrice = OpenPrice
			.HighPrice = HighPrice
			.LowPrice = LowPrice
			.ClosePrice = ClosePrice
			.Volume = Volume
			If m_CandleCount > 0 AndAlso m_Candle(m_CandleCount - 1).ClosePrice <> 0 Then
				.ChangePercent = (ClosePrice - m_Candle(m_CandleCount - 1).ClosePrice) / m_Candle(m_CandleCount - 1).ClosePrice * 100
			Else
				.ChangePercent = 0
			End If
		End With
		m_CandleCount = m_CandleCount + 1
	End Sub

	Private Sub Chart.ClearCandles()
		Dim i As Long
		For i = 0 To m_CandleCount - 1
			If m_Candle(i).CandleDate <> 0 Then WDeAllocate(m_Candle(i).CandleDate)
		Next
		ReDim m_Candle(0)
		m_CandleCount = 0
		m_CandleStart = 0
		mHotBar = -1
		Refresh
	End Sub

	Private Property Chart.CandleCount() As Long
		Return m_CandleCount
	End Property

	Private Property Chart.CandleStart() As Long
		Return m_CandleStart
	End Property

	Private Property Chart.CandleStart(ByVal New_Value As Long)
		m_CandleStart = New_Value
		If m_CandleStart > m_CandleCount - 1 Then m_CandleStart = m_CandleCount - 1
		If m_CandleStart < 0 Then m_CandleStart = 0
		mHotBar = -1
		Refresh
	End Property

	Private Property Chart.CandleUpRed() As Boolean
		Return m_CandleUpRed
	End Property

	Private Property Chart.CandleUpRed(ByVal New_Value As Boolean)
		m_CandleUpRed = New_Value
		Refresh
	End Property

	Private Property Chart.ShowVolume() As Boolean
		Return m_ShowVolume
	End Property

	Private Property Chart.ShowVolume(ByVal New_Value As Boolean)
		m_ShowVolume = New_Value
		Refresh
	End Property

	Private Property Chart.VolumePanePercent() As Long
		Return m_VolumePanePercent
	End Property

	Private Property Chart.VolumePanePercent(ByVal New_Value As Long)
		m_VolumePanePercent = New_Value
		If m_VolumePanePercent < 1 Then m_VolumePanePercent = 1
		If m_VolumePanePercent > 60 Then m_VolumePanePercent = 60
		Refresh
	End Property

	Private Property Chart.CandleWidthPercent() As Long
		Return m_CandleWidthPercent
	End Property

	Private Property Chart.CandleWidthPercent(ByVal New_Value As Long)
		m_CandleWidthPercent = New_Value
		If m_CandleWidthPercent < 10 Then m_CandleWidthPercent = 10
		If m_CandleWidthPercent > 100 Then m_CandleWidthPercent = 100
		Refresh
	End Property

	Private Function Chart.LoadCandlesFromCSV(ByRef FileName As WString, ByVal HasHeader As Boolean = True) As Boolean
		'CSV columns: date, open, high, low, close, volume (UTF-8, BOM optional)
		Dim As Long Fn = FreeFile
		Dim As Integer FileSize
		Dim pBuff As WString Ptr = 0
		Dim lines(Any) As WString Ptr
		Dim fields(Any) As WString Ptr
		Dim As Long i, k, nRows
		Dim bHeader As Boolean = HasHeader
		Dim As Double vOpen, vHigh, vLow, vClose, vVolume
		Dim sVal As String

		If Open(FileName For Input Encoding "utf-8" As #Fn) <> 0 Then Return False
		FileSize = LOF(Fn)
		If FileSize = 0 Then Close #Fn : Return False
		WLet(pBuff, WInput(FileSize, #Fn))
		Close #Fn
		If pBuff = 0 Then Return False

		ClearCandles
		Split(*pBuff, WChr(10), lines())
		WDeAllocate(pBuff)

		For i = 0 To UBound(lines)
			If lines(i) = 0 Then Continue For
			If Trim(*lines(i), Any !" \r") = "" Then
				_Deallocate(lines(i))
				Continue For
			End If
			If bHeader Then
				bHeader = False
				_Deallocate(lines(i))
				Continue For
			End If
			Split(*lines(i), ",", fields())
			If UBound(fields) >= 4 Then
				sVal = Trim(*fields(1)) : vOpen = Val(sVal)
				sVal = Trim(*fields(2)) : vHigh = Val(sVal)
				sVal = Trim(*fields(3)) : vLow = Val(sVal)
				sVal = Trim(*fields(4)) : vClose = Val(sVal)
				vVolume = 0
				If UBound(fields) >= 5 Then
					sVal = Trim(*fields(5)) : vVolume = Val(sVal)
				End If
				If fields(0) Then
					AddCandle *fields(0), vOpen, vHigh, vLow, vClose, vVolume
				Else
					AddCandle "", vOpen, vHigh, vLow, vClose, vVolume
				End If
				nRows = nRows + 1
			End If
			For k = 0 To UBound(fields)
				If fields(k) Then _Deallocate(fields(k))
			Next
			Erase fields
			_Deallocate(lines(i))
		Next
		Erase lines

		If nRows = 0 Then Return False
		Refresh
		Return True
	End Function

	Private Sub Chart.Draw()
		#ifndef __FB_JS__ 'WebAssembly has no computed gotos (fb_ErrorSetHandler)
			On Error Goto ErrorHandler
		#endif
		#ifdef __USE_WINAPI__
			Dim hPath As GpPath Ptr
			Dim hBrush As GpBrush Ptr, hPen As GpPen Ptr
		#endif
		Dim mRect As RectL
		Dim i As Single, j As Long
		Dim mPenWidth As Single
		Dim TextWidth As Single
		Dim TextHeight As Single
		Dim XX As Single, YY As Single
		Dim yRange As Single
		Dim lForeColor As Long
		Dim RectL_ As RectL
		Dim LabelsRect As RectL
		Dim iStep As Single
		Dim nVal As Single
		Dim NumDecim As Single
		Dim forLines As Single, toLines As Single
		Dim AxisX As SizeF
		Dim AxisY As SizeF
		Dim PT16 As Single
		Dim PT24 As Single
		Dim ColRow As Integer
		Dim LineSpace As Single
		Dim TitleSize As SizeF
		Dim sDisplay As String
		Dim SafePercent As Single
		Dim Min As Single, Max As Single, LastAngle As Single, Angle As Single, Total  As Single
		Dim DonutSize As Single
		Dim LW As Single
		Dim R1 As Single, R2 As Single, R3 As Single
		Dim CX As Single, CY   As Single
		Dim Left_ As Single, Top_ As Single
		Dim Percent As Single
		Const PItoRAD = 3.141592 / 180
		Dim lTop As Single
		Dim ZeroPoint As Long
		Dim sLabelText As String
		Dim bAngMaj180 As Boolean
		Dim LblWidth As Single
		Dim LblHeight As Single
		Dim mFormat As String
		Dim A As Single
		Dim Displacement As Single
		Dim lColor As Long
		Dim Value As Single
		Dim RangeHeight As Single
		Dim BarSpace As Single
		Dim BarWidth As Single
		Dim LastPositive() As Long, LastNegative() As Long
		'Fast path for large series (CS_Area): aggregated drawing points
		Dim nCount As Long
		Dim dStep As Single = 1
		Dim nOut As Long
		Dim pOut As POINTL Ptr = 0
		Dim Out(Any) As POINTL
		
		#ifdef __USE_WINAPI__
			'The Canvas owns the GDI+ graphics during the paint session (WM_PAINT has
			'called Canvas.SetHandle); fall back to the raw HDC for direct Paint calls
			If Canvas.GdipGraphics <> 0 Then
				hGraphics = Canvas.GdipGraphics
			Else
				If GdipCreateFromHDC(hd, @hGraphics) Then Exit Sub
			End If

			GdipSetSmoothingMode(hGraphics, SmoothingModeAntiAlias)
			GdipSetCompositingQuality(hGraphics, &H3) 'CompositingQualityGammaCorrected
		#endif
		
		Select Case ChartStyle
		Case CS_Pie To CS_Donut
			
			If cAxisItem <> 0 AndAlso cAxisItem->Count > 0 AndAlso SerieCount > 0 Then
				'=================== MULTI PIE / DONUT (cAxisItem) ===================
				Dim nPies As Integer = cAxisItem->Count
				Dim Cols As Integer = IIf(nPies > 1, 2, 1)
				Dim Rows As Integer = (nPies + Cols - 1) \ Cols
				Dim CellW As Single, CellH As Single, CapH As Single
				Dim x0 As Single, y0 As Single
				Dim PieTotal As Single, Val_ As Single
				Dim p As Integer, rw As Integer, PerRow As Integer
				Dim MidA As Single
				Dim RectF_ As RectF
				Dim LabelGap As Single
				
				PT16 = 16 * nScale
				mPenWidth = 1 * nScale
				DonutSize = m_DonutWidth * nScale
				lForeColor = RGBtoARGB(FForeColor, 100)
				
				MarginLeft = PT16
				TopHeader = PT16
				MarginRight = PT16
				Footer = PT16
				
				Canvas.Font = This.Font
				
				'Legend sizes (series)
				If m_LegendVisible Then
					For i = 0 To SerieCount - 1
						m_Serie(i).TextHeight = ScaleY(Canvas.TextHeight(m_Serie(i).SerieName)) * 1.5
						m_Serie(i).TextWidth = ScaleX(Canvas.TextWidth(m_Serie(i).SerieName)) * 1.5 + m_Serie(i).TextHeight
					Next
				End If
				
				If Len(m_Title) Then
					GetTextSize(m_Title, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
					TopHeader = TopHeader + TitleSize.Height
				End If
				mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
				mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer
				
				'Legend area
				If m_LegendVisible Then
					ColRow = 1
					Select Case m_LegendAlign
					Case LA_RIGHT, LA_LEFT
						With LabelsRect
							TextWidth = 0
							TextHeight = 0
							For i = 0 To SerieCount - 1
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									.Right = .Right + TextWidth
									ColRow = ColRow + 1
									TextWidth = 0
									TextHeight = 0
								End If
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Bottom = .Bottom + m_Serie(i).TextHeight
								If TextWidth < m_Serie(i).TextWidth Then TextWidth = m_Serie(i).TextWidth
							Next
							.Right = .Right + TextWidth
							If m_LegendAlign = LA_LEFT Then
								MarginLeft = MarginLeft + .Right
							Else
								MarginRight = MarginRight + .Right
							End If
							mWidth = mWidth - .Right
						End With
					Case LA_BOTTOM, LA_TOP
						With LabelsRect
							.Bottom = m_Serie(0).TextHeight + PT16 / 2
							TextWidth = 0
							For i = 0 To SerieCount - 1
								If TextWidth + m_Serie(i).TextWidth > mWidth Then
									.Bottom = .Bottom + m_Serie(i).TextHeight
									ColRow = ColRow + 1
									TextWidth = 0
								End If
								TextWidth = TextWidth + m_Serie(i).TextWidth
								.Right = .Right + m_Serie(i).TextWidth
							Next
							If m_LegendAlign = LA_TOP Then TopHeader = TopHeader + .Bottom
							mHeight = mHeight - .Bottom
						End With
					End Select
				End If
				
				'Background
				With RectF_
					.Width = ScaleX(This.ClientWidth) - 1 * nScale
					.Height = ScaleY(This.ClientHeight) - 1 * nScale
				End With
				RoundRect RectF_, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity
				
				'Cell sizes
				CapH = 0
				For p = 0 To nPies - 1
					TextHeight = ScaleY(Canvas.TextHeight(cAxisItem->Item(p))) * 1.3
					If TextHeight > CapH Then CapH = TextHeight
				Next
				CapH = CapH + PT16 / 4
				CellW = mWidth / Cols
				CellH = mHeight / Rows
				LabelGap = PT16 / 3
				
				'Max label size (estimate over all pies)
				LblWidth = 0: LblHeight = 0
				If m_LabelsVisible Then
					For p = 0 To nPies - 1
						For i = 0 To SerieCount - 1
							If p <= m_Serie(i).Values->Count - 1 Then
								sLabelText = Replace(m_LabelsFormats, "{A}", m_Serie(i).SerieName)
								sLabelText = Replace(sLabelText, "{P}", "100")
								sLabelText = Replace(sLabelText, "{V}", WStr(RoundInteger(m_Serie(i).Values->Item(p), 1)))
								sLabelText = Replace(sLabelText, "{LF}", Chr(10))
								TextWidth = ScaleX(Canvas.TextWidth(sLabelText)) * 1.5 + PT16 / 2
								TextHeight = ScaleY(Canvas.TextHeight(sLabelText)) * 1.8
								If TextWidth > LblWidth Then LblWidth = TextWidth
								If TextHeight > LblHeight Then LblHeight = TextHeight
							End If
						Next
					Next
				End If
				
				'Pie size (same for all pies)
				Dim PieMargin As Single
				PieMargin = IIf(CellW < CellH - CapH, CellW, CellH - CapH) * 0.08   ' ~8% margin
				If PieMargin > PT16 Then PieMargin = PT16
				If m_LabelsVisible And (CBool(m_LabelsPositions = LP_Outside) Or CBool(m_LabelsPositions = LP_TwoColumns)) Then
					Min = IIf(CellW - (LblWidth + LabelGap) * 2 < CellH - CapH - (LblHeight + LabelGap) * 2, _
					CellW - (LblWidth + LabelGap) * 2, CellH - CapH - (LblHeight + LabelGap) * 2)
				Else
					Min = IIf(CellW < CellH - CapH, CellW, CellH - CapH)
				End If
				Min = Min - PieMargin
				If Min < 1 Then Min = 1
				Dim DSize As Single = DonutSize
				If Min / 3 < DSize Then DSize = Min / 3
				R1 = Min / 2
				
				For i = 0 To SerieCount - 1
					#ifdef __USE_GTK__
						Dim k As Long
						If UBound(m_Serie(i).hPath) >= 0 Then
							For k = 0 To UBound(m_Serie(i).hPath)
								If m_Serie(i).hPath(k) <> 0 Then cairo_path_destroy m_Serie(i).hPath(k)
							Next
						End If
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						Dim k As Long
						If UBound(m_Serie(i).hPath) >= 0 Then
							For k = 0 To UBound(m_Serie(i).hPath)
								If m_Serie(i).hPath(k) <> 0 Then mcairo_path_destroy m_Serie(i).hPath(k)
							Next
						End If
					#elseif defined(__USE_WINAPI__)
						Dim k As Long
						If UBound(m_Serie(i).hPath) >= 0 Then
							For k = 0 To UBound(m_Serie(i).hPath)
								If m_Serie(i).hPath(k) <> 0 Then GdipDeletePath m_Serie(i).hPath(k)
							Next
						End If
					#endif
					ReDim (m_Serie(i).hPath)(nPies - 1)
				Next
				'---- draw each pie ----
				For p = 0 To nPies - 1
					rw = p \ Cols
					If Cols = 2 And (rw = Rows - 1) And (nPies Mod 2 = 1) Then PerRow = 1 Else PerRow = Cols
					
					If PerRow = 1 And Cols = 2 Then
						x0 = MarginLeft + (mWidth - CellW) / 2      'last single pie -> centered
					Else
						x0 = MarginLeft + CellW * (p Mod Cols)
					End If
					y0 = TopHeader + CellH * rw
					
					CX = x0 + CellW / 2
					CY = y0 + (CellH - CapH) / 2
					XX = CX - Min / 2
					YY = CY - Min / 2
					
					'Total of this pie
					PieTotal = 0
					For i = 0 To SerieCount - 1
						If p <= m_Serie(i).Values->Count - 1 Then
							Val_ = m_Serie(i).Values->Item(p)
							If Val_ > 0 Then PieTotal = PieTotal + Val_
						End If
					Next
					
					If PieTotal > 0 Then
						'---------- 1-ўтиш: бўлаклар ва ажратувчи чизиқлар ----------
						LastAngle = m_Rotation - 90
						For i = 0 To SerieCount - 1
							If p > m_Serie(i).Values->Count - 1 Then Continue For
							Val_ = m_Serie(i).Values->Item(p)
							If Val_ <= 0 Then Continue For
							Angle = 360 * Val_ / PieTotal
							
							Left_ = XX: Top_ = YY
							
							#ifdef __USE_GTK__
								cairo_new_path(cr)
								If m_ChartStyle = CS_Donut Then
									cairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
									cairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), (LastAngle + Angle) * (G_PI / 180))
									cairo_arc_negative(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2 - DSize, (LastAngle + Angle) * (G_PI / 180), LastAngle * (G_PI / 180))
								Else
									cairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
									cairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), (LastAngle + Angle) * (G_PI / 180))
								End If
								cairo_close_path(cr)

								m_Serie(i).hPath(p) = cairo_copy_path(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								mcairo_new_path(cr)
								If m_ChartStyle = CS_Donut Then
									mcairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
									mcairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), (LastAngle + Angle) * (G_PI / 180))
									mcairo_arc_negative(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2 - DSize, (LastAngle + Angle) * (G_PI / 180), LastAngle * (G_PI / 180))
								Else
									mcairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
									mcairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), (LastAngle + Angle) * (G_PI / 180))
								End If
								mcairo_close_path(cr)

								If m_Serie(i).hPath(p) <> 0 Then mcairo_path_destroy m_Serie(i).hPath(p)
								m_Serie(i).hPath(p) = mcairo_copy_path(cr)
							#elseif defined(__USE_WINAPI__)
								GdipCreatePath 0, @hPath
								If m_ChartStyle = CS_Donut Then
									GdipAddPathArc hPath, Left_, Top_, Min, Min, LastAngle, Angle
									GdipAddPathArc hPath, Left_ + DSize, Top_ + DSize, Min - DSize * 2, Min - DSize * 2, LastAngle + Angle, -Angle
								Else
									GdipAddPathPie hPath, Left_, Top_, Min, Min, LastAngle, Angle
								End If
							#endif
							
							If mHotSerie = i And (mHotPie = p Or mHotPie = -1) Then
								lColor = RGBtoARGB(ShiftColor(m_Serie(i).SerieColor, clWhite, 150), m_FillOpacity)
							Else
								lColor = RGBtoARGB(m_Serie(i).SerieColor, m_FillOpacity)
							End If
							
							#ifdef __USE_GTK__
								cairo_set_source_rgba(cr, GetRedD(lColor), GetGreenD(lColor), GetBlueD(lColor), m_FillOpacity / 100)
								cairo_fill(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								mcairo_set_source_rgba(cr, GetRedD(lColor), GetGreenD(lColor), GetBlueD(lColor), m_FillOpacity / 100)
								mcairo_fill(cr)
							#elseif defined(__USE_WINAPI__)
								If m_FillGradient Then
									With RectL_
										.Left = XX: .Top = YY: .Right = Min: .Bottom = Min
									End With
									GdipCreateLineBrushFromRectWithAngleI Cast(GpRect Ptr, @RectL_), lColor, RGBtoARGB(clWhite, 100), 180 + LastAngle + Angle / 2, 0, WrapModeTile, Cast(GpLineGradient Ptr Ptr, @hBrush)
								Else
									GdipCreateSolidFill lColor, Cast(GpSolidFill Ptr Ptr, @hBrush)
								End If
								GdipFillPath hGraphics, Cast(GpBrush Ptr, hBrush), hPath
								GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
								If m_Serie(i).hPath(p) <> 0 Then GdipDeletePath m_Serie(i).hPath(p)
								m_Serie(i).hPath(p) = hPath
							#endif
							
							If mHotSerie = i And mHotPie = p Then
								Dim HotPenW As Single
								HotPenW = m_LinesWidth * nScale * 2
								If HotPenW < 1 * nScale Then HotPenW = 1 * nScale
								#ifdef __USE_GTK__
									cairo_set_source_rgb(cr, GetRedD(RGBtoARGB(m_Serie(i).SerieColor, 100)), GetGreenD(RGBtoARGB(m_Serie(i).SerieColor, 100)), GetBlueD(RGBtoARGB(m_Serie(i).SerieColor, 100)))
									cairo_set_line_width(cr, HotPenW)
									cairo_append_path(cr, m_Serie(i).hPath(p))
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgb(cr, GetRedD(RGBtoARGB(m_Serie(i).SerieColor, 100)), GetGreenD(RGBtoARGB(m_Serie(i).SerieColor, 100)), GetBlueD(RGBtoARGB(m_Serie(i).SerieColor, 100)))
									mcairo_set_line_width(cr, HotPenW)
									mcairo_append_path(cr, m_Serie(i).hPath(p))
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									Dim hHotPen As GpPen Ptr
									GdipCreatePen1 RGBtoARGB(m_Serie(i).SerieColor, 100), HotPenW, &H2, @hHotPen
									GdipDrawPath hGraphics, hHotPen, m_Serie(i).hPath(p)
									GdipDeletePen hHotPen
								#endif
							End If
							
							If m_SeparatorLine Then
								#ifdef __USE_GTK__
									cairo_set_source_rgb(cr, GetRedD(m_SeparatorLineColor), GetGreenD(m_SeparatorLineColor), GetBlueD(m_SeparatorLineColor))
									cairo_set_line_width(cr, m_SeparatorLineWidth * nScale)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgb(cr, GetRedD(m_SeparatorLineColor), GetGreenD(m_SeparatorLineColor), GetBlueD(m_SeparatorLineColor))
									mcairo_set_line_width(cr, m_SeparatorLineWidth * nScale)
								#elseif defined(__USE_WINAPI__)
									GdipCreatePen1 RGBtoARGB(m_SeparatorLineColor, 100), m_SeparatorLineWidth * nScale, 2, @hPen
									GdipSetPenEndCap hPen, 2
								#endif
								Dim sx As Single = CX + (Min / 2) * Cos(LastAngle * PItoRAD)
								Dim sy As Single = CY + (Min / 2) * Sin(LastAngle * PItoRAD)
								Dim ex As Single = CX, ey As Single = CY
								If m_ChartStyle = CS_Donut Then
									ex = CX + (Min / 2 - DSize) * Cos(LastAngle * PItoRAD)
									ey = CY + (Min / 2 - DSize) * Sin(LastAngle * PItoRAD)
								End If
								#ifdef __USE_GTK__
									cairo_move_to(cr, sx, sy)
									cairo_line_to(cr, ex, ey)
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_move_to(cr, sx, sy)
									mcairo_line_to(cr, ex, ey)
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									GdipDrawLineI hGraphics, hPen, sx, sy, ex, ey
									GdipDeletePen hPen
								#endif
							End If
							
							LastAngle = LastAngle + Angle
						Next
						
						'---------- 2-ўтиш: ёзувлар (ҳамма бўлаклар устидан) ----------
						If m_LabelsVisible Then
							LastAngle = m_Rotation - 90
							For i = 0 To SerieCount - 1
								If p > m_Serie(i).Values->Count - 1 Then Continue For
								Val_ = m_Serie(i).Values->Item(p)
								If Val_ <= 0 Then Continue For
								Angle = 360 * Val_ / PieTotal
								
								Percent = RoundInteger(100 * Val_ / PieTotal, 1)
								sLabelText = Replace(m_LabelsFormats, "{A}", m_Serie(i).SerieName)
								sLabelText = Replace(sLabelText, "{P}", WStr(Percent))
								sLabelText = Replace(sLabelText, "{V}", WStr(RoundInteger(Val_, 1)))
								sLabelText = Replace(sLabelText, "{LF}", Chr(10))
								
								TextWidth = ScaleX(Canvas.TextWidth(sLabelText)) * 1.5 + PT16 / 2
								TextHeight = ScaleY(Canvas.TextHeight(sLabelText)) * 1.8
								R2 = TextWidth / 2
								R3 = TextHeight / 2
								MidA = (LastAngle + Angle / 2) * PItoRAD
								
								If m_LabelsPositions = LP_Inside Then
									Dim rr As Single
									If m_ChartStyle = CS_Donut Then rr = Min / 2 - DSize / 2 Else rr = Min / 2 * 0.65
									Left_ = CX + rr * Cos(MidA) - R2
									Top_ = CY + rr * Sin(MidA) - R3
									lForeColor = IIf(IsDarkColor(m_Serie(i).SerieColor), clWhite, clBlack)
									DrawText sLabelText, Left_, Top_, TextWidth, TextHeight, This.Font, RGBtoARGB(lForeColor, 100), cCenter, cMiddle
								Else  'Outside / TwoColumns
									Left_ = CX + (Min / 2 + LabelGap + R2) * Cos(MidA) - R2
									Top_ = CY + (Min / 2 + LabelGap + R3) * Sin(MidA) - R3
									DrawText sLabelText, Left_, Top_, TextWidth, TextHeight, This.Font, RGBtoARGB(FForeColor, 100), cCenter, cMiddle
								End If
								
								LastAngle = LastAngle + Angle
							Next
							lForeColor = RGBtoARGB(FForeColor, 100)
						End If
					End If
					
					'Caption under the pie (year)
					lForeColor = RGBtoARGB(FForeColor, 100)
					DrawText cAxisItem->Item(p), x0, y0 + CellH - CapH, CellW, CapH, This.Font, lForeColor, cCenter, cMiddle
				Next
				
				'---- Legend (series) ----
				If m_LegendVisible Then
					lForeColor = RGBtoARGB(FForeColor, 100)
					For i = 0 To SerieCount - 1
						Select Case m_LegendAlign
						Case LA_RIGHT, LA_LEFT
							With LabelsRect
								TextWidth = 0
								If .Left = 0 Then
									TextHeight = 0
									If m_LegendAlign = LA_LEFT Then .Left = PT16 Else .Left = MarginLeft + mWidth + PT16
									If ColRow = 1 Then .Top = TopHeader + mHeight / 2 - .Bottom / 2 Else .Top = TopHeader
								End If
								If TextWidth < m_Serie(i).TextWidth Then TextWidth = m_Serie(i).TextWidth
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									If i > 0 Then .Left = .Left + TextWidth
									.Top = TopHeader
									TextHeight = 0
								End If
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								#ifdef __USE_GTK__
									cairo_set_source_rgb(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgb(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillEllipseI hGraphics, Cast(GpBrush Ptr, hBrush), .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
								#endif
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Top = .Top + m_Serie(i).TextHeight
							End With
						Case LA_BOTTOM, LA_TOP
							With LabelsRect
								If .Left = 0 Then
									If ColRow = 1 Then .Left = MarginLeft + mWidth / 2 - .Right / 2 Else .Left = MarginLeft
									If m_LegendAlign = LA_TOP Then
										.Top = PT16 + TitleSize.Height
									Else
										.Top = TopHeader + mHeight + TitleSize.Height - PT16 / 2
									End If
								End If
								If .Left + m_Serie(i).TextWidth - MarginLeft > mWidth Then
									.Left = MarginLeft
									.Top = .Top + m_Serie(i).TextHeight
								End If
								#ifdef __USE_GTK__
									cairo_set_source_rgb(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgb(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillEllipseI hGraphics, Cast(GpBrush Ptr, hBrush), .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
								#endif
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								.Left = .Left + m_Serie(i).TextWidth
							End With
						End Select
					Next
				End If
				
			Else
				PT16 = 16 * nScale
				mPenWidth = 1 * nScale
				DonutSize = m_DonutWidth * nScale
				
				MarginLeft = PT16
				TopHeader = PT16
				MarginRight = PT16
				Footer = PT16
				
				Canvas.Font = This.Font
				If m_LegendVisible Then
					For i = 0 To ItemsCount - 1
						m_Item(i).TextHeight = ScaleY(Canvas.TextHeight(m_Item(i).ItemName)) * 1.5
						m_Item(i).TextWidth = ScaleX(Canvas.TextWidth(m_Item(i).ItemName)) * 1.5 + m_Item(i).TextHeight
					Next
				End If
				
				If Len(m_Title) Then
					GetTextSize(*m_Title.vptr, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
					TopHeader = TopHeader + TitleSize.Height
				End If
				mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
				mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer
				
				'Calculate the Legend Area
				If m_LegendVisible Then
					ColRow = 1
					Select Case m_LegendAlign
					Case LA_RIGHT, LA_LEFT
						With LabelsRect
							TextWidth = 0
							TextHeight = 0
							For i = 0 To ItemsCount - 1
								If TextHeight + m_Item(i).TextHeight > mHeight Then
									.Right = .Right + TextWidth
									ColRow = ColRow + 1
									TextWidth = 0
									TextHeight = 0
								End If
								
								TextHeight = TextHeight + m_Item(i).TextHeight
								.Bottom = .Bottom + m_Item(i).TextHeight
								
								If TextWidth < m_Item(i).TextWidth Then
									TextWidth = m_Item(i).TextWidth '+ PT16
								End If
							Next
							.Right = .Right + TextWidth
							If m_LegendAlign = LA_LEFT Then
								MarginLeft = MarginLeft + .Right
							Else
								MarginRight = MarginRight + .Right
							End If
							mWidth = mWidth - .Right
						End With
						
					Case LA_BOTTOM, LA_TOP
						With LabelsRect
							
							.Bottom = m_Item(0).TextHeight + PT16 / 2
							TextWidth = 0
							For i = 0 To ItemsCount - 1
								If TextWidth + m_Item(i).TextWidth > mWidth Then
									.Bottom = .Bottom + m_Item(i).TextHeight
									ColRow = ColRow + 1
									TextWidth = 0
								End If
								TextWidth = TextWidth + m_Item(i).TextWidth
								.Right = .Right + m_Item(i).TextWidth
							Next
							If m_LegendAlign = LA_TOP Then
								TopHeader = TopHeader + .Bottom
							End If
							mHeight = mHeight - .Bottom
						End With
					End Select
				End If
				
				
				Dim RectF_ As RectF
				With RectF_
					.Width = ScaleX(This.ClientWidth) - 1 * nScale
					.Height = ScaleY(This.ClientHeight) - 1 * nScale
				End With
				
				RoundRect RectF_, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity
				
				
				'    'Background
				'    If m_BackColorOpacity > 0 Then
				'        GdipCreateSolidFill RGBtoARGB(m_BackColor, m_BackColorOpacity), hBrush
				'        GdipFillRectangleI hGraphics, hBrush, 0, 0, This.ClientWidth, This.ClientHeight
				'        GdipDeleteBrush hBrush
				'    End If
				'
				'    'Border
				'    If m_Border Then
				'        Call GdipCreatePen1(RGBtoARGB(m_BorderColor, 50), mPenWidth, &H2, hPen)
				'        GdipDrawRectangleI hGraphics, hPen, mPenWidth / 2, mPenWidth / 2, This.ClientWidth - mPenWidth, This.ClientHeight - mPenWidth
				'        GdipDeletePen hPen
				'    End If
				'
				
				
				'Sum of itemes
				For i = 0 To ItemsCount - 1
					Total = Total + m_Item(i).Value
				Next
				
				'calculate max size of labels
				For i = 0 To ItemsCount - 1
					With m_Item(i)
						Percent = RoundInteger(100 * .Value / Total, 1)
						If i < ItemsCount - 1 Then
							SafePercent = SafePercent + Percent
						Else
							Percent = RoundInteger(100 - SafePercent, 1)
						End If
						.text = Replace(m_LabelsFormats, "{A}", .ItemName)
						.text = Replace(.text, "{P}", WStr(Percent))
						.text = Replace(.text, "{V}", WStr(RoundInteger(.Value, 1)))
						.text = Replace(.text, "{LF}", Chr(10))
						
						TextWidth = ScaleX(Canvas.TextWidth(.text)) * 1.3
						TextHeight = ScaleY(Canvas.TextHeight(.text)) * 1.3
						If TextWidth > LblWidth Then LblWidth = TextWidth
						If TextHeight > LblHeight Then LblHeight = TextHeight
					End With
				Next
				
				'size of pie
				If m_LabelsPositions = LP_Outside Or m_LabelsPositions = LP_TwoColumns Then
					Min = IIf(mWidth - LblWidth * 2 < mHeight - LblHeight * 2, mWidth - LblWidth * 2, mHeight - LblHeight * 2)
				Else
					Min = IIf(mWidth < mHeight, mWidth, mHeight)
				End If
				
				If Min / 3 < DonutSize Then DonutSize = Min / 3
				XX = MarginLeft + mWidth / 2 - Min / 2
				YY = TopHeader + mHeight / 2 - Min / 2
				m_CenterCircle.X = MarginLeft + mWidth / 2
				m_CenterCircle.Y = TopHeader + mHeight / 2
				R1 = Min / 2
				
				'    If m_SeparatorLine Then
				'        GdipCreateSolidFill RGBtoARGB(m_SeparatorLineColor, m_BackColorOpacity), hBrush
				'        GdipFillEllipseI hGraphics, hBrush, XX - m_SeparatorLineWidth, YY - m_SeparatorLineWidth, Min + m_SeparatorLineWidth * 2, Min + m_SeparatorLineWidth * 2
				'        GdipDeleteBrush hBrush
				'    End If
				
				LastAngle = m_Rotation - 90
				For i = 0 To ItemsCount - 1
					Angle = 360 * m_Item(i).Value / Total
					
					
					'*1
					If m_Item(i).Special Then
						R2 = PT16 / 1.5
						Left_ = XX + (R2 * Cos((LastAngle + Angle / 2) * PItoRAD))
						Top_ = YY + (R2 * Sin((LastAngle + Angle / 2) * PItoRAD))
					Else
						Left_ = XX
						Top_ = YY
					End If
					
					#ifdef __USE_GTK__
						If m_Item(i).hPath <> 0 Then cairo_path_destroy m_Item(i).hPath
						cairo_new_path(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						If m_Item(i).hPath <> 0 Then mcairo_path_destroy m_Item(i).hPath
						mcairo_new_path(cr)
					#elseif defined(__USE_WINAPI__)
						If m_Item(i).hPath <> 0 Then GdipDeletePath m_Item(i).hPath
						GdipCreatePath 0, @m_Item(i).hPath
					#endif
					
					If m_ChartStyle = CS_Donut Then
						#ifdef __USE_GTK__
							cairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
							cairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), LastAngle * (G_PI / 180) + Angle * (G_PI / 180))
							cairo_arc_negative(cr, Left_ + DonutSize + (Min - DonutSize * 2) / 2, Top_ + DonutSize + (Min - DonutSize * 2) / 2, (Min - DonutSize * 2) / 2, LastAngle  * (G_PI / 180) + Angle * (G_PI / 180),LastAngle  * (G_PI / 180) + Angle * (G_PI / 180) + -Angle * (G_PI / 180))
						#elseif defined(__USE_WINAPI__)
							GdipAddPathArc m_Item(i).hPath, Left_, Top_, Min, Min, LastAngle, Angle
							GdipAddPathArc m_Item(i).hPath, Left_ + DonutSize, Top_ + DonutSize, Min - DonutSize * 2, Min - DonutSize * 2, LastAngle + Angle, -Angle
						#endif
						#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
							mcairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), LastAngle * (G_PI / 180) + Angle * (G_PI / 180))
							mcairo_arc_negative(cr, Left_ + DonutSize + (Min - DonutSize * 2) / 2, Top_ + DonutSize + (Min - DonutSize * 2) / 2, (Min - DonutSize * 2) / 2, LastAngle * (G_PI / 180) + Angle * (G_PI / 180), LastAngle * (G_PI / 180))
						#endif
					Else
						#ifdef __USE_GTK__
							cairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
							cairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), LastAngle * (G_PI / 180) + Angle * (G_PI / 180)) 'LastAngle / 90, Angle / 90
						#elseif defined(__USE_WINAPI__)
							GdipAddPathPie m_Item(i).hPath, Left_, Top_, Min, Min, LastAngle, Angle
						#endif
						#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_move_to(cr, Left_ + Min / 2, Top_ + Min / 2)
							mcairo_arc(cr, Left_ + Min / 2, Top_ + Min / 2, Min / 2, LastAngle * (G_PI / 180), LastAngle * (G_PI / 180) + Angle * (G_PI / 180))
						#endif
					End If
					#ifdef __USE_GTK__
						m_Item(i).hPath = cairo_copy_path(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						m_Item(i).hPath = mcairo_copy_path(cr)
					#endif
					
					If HotItem = i Then
						lColor = RGBtoARGB(ShiftColor(m_Item(i).ItemColor, clWhite, 150), m_FillOpacity)
					Else
						lColor = RGBtoARGB(m_Item(i).ItemColor, m_FillOpacity)
					End If
					If m_FillGradient Then
						With RectL_
							.Left = MarginLeft - R2
							.Top = TopHeader - R2
							.Right = mWidth + R2 * 2
							.Bottom = mHeight + R2 * 2
						End With
						#ifdef __USE_WINAPI__
							GdipCreateLineBrushFromRectWithAngleI Cast(GpRect Ptr, @RectL_), lColor, RGBtoARGB(clWhite, 100), 180 + LastAngle + Angle / 2, 0, WrapModeTile, Cast(GpLineGradient Ptr Ptr, @hBrush)
						#endif
					Else
						#ifdef __USE_WINAPI__
							GdipCreateSolidFill lColor, Cast(GpSolidFill Ptr Ptr, @hBrush)
						#endif
					End If
					#ifdef __USE_GTK__
						cairo_set_source_rgba(cr, GetRedD(lColor), GetGreenD(lColor), GetBlueD(lColor), m_FillOpacity / 100)
						cairo_fill(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						mcairo_set_source_rgba(cr, GetRedD(lColor), GetGreenD(lColor), GetBlueD(lColor), m_FillOpacity / 100)
						mcairo_fill(cr)
					#elseif defined(__USE_WINAPI__)
						GdipFillPath hGraphics, Cast(GpBrush Ptr, hBrush), m_Item(i).hPath
						GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
					#endif
					
					If HotItem = i Then
						Dim HotPenW As Single
						HotPenW = m_LinesWidth * nScale * 2
						If HotPenW < 1 * nScale Then HotPenW = 1 * nScale
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(RGBtoARGB(m_Item(i).ItemColor, 100)), GetGreenD(RGBtoARGB(m_Item(i).ItemColor, 100)), GetBlueD(RGBtoARGB(m_Item(i).ItemColor, 100)))
							cairo_set_line_width(cr, HotPenW)
							cairo_append_path(cr, m_Item(i).hPath)
							cairo_stroke(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(RGBtoARGB(m_Item(i).ItemColor, 100)), GetGreenD(RGBtoARGB(m_Item(i).ItemColor, 100)), GetBlueD(RGBtoARGB(m_Item(i).ItemColor, 100)))
							mcairo_set_line_width(cr, HotPenW)
							mcairo_append_path(cr, m_Item(i).hPath)
							mcairo_stroke(cr)
						#elseif defined(__USE_WINAPI__)
							Dim hHotPen As GpPen Ptr
							GdipCreatePen1 RGBtoARGB(m_Item(i).ItemColor, 100), HotPenW, &H2, @hHotPen
							GdipDrawPath hGraphics, hHotPen, m_Item(i).hPath
							GdipDeletePen hHotPen
						#endif
					End If
					
					R1 = Min / 2
					R2 = m_Item(i).TextWidth / 2
					R3 = m_Item(i).TextHeight / 2
					
					CX = XX + Min / 2 + TextWidth
					CY = YY + Min / 2 + TextHeight
					
					Left_ = CX + ((R1 - R2) * Cos((LastAngle + Angle / 2) * PItoRAD)) - R2
					Top_ = CY + ((R1 - R3) * Sin((LastAngle + Angle / 2) * PItoRAD)) - R3
					'DrawText hGraphics, m_Item(i).ItemName, Left, Top, R2 * 2, R3 * 2, This.Font, lForeColor, cCenter, cMiddle
					LastAngle = LastAngle + Angle '+ 2
				Next
				
				'*2
				
				LastAngle = m_Rotation - 90
				bAngMaj180 = False
				For i = 0 To ItemsCount - 1
					Angle = 360 * m_Item(i).Value / Total
					
					If m_SeparatorLine Then
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(m_SeparatorLineColor), GetGreenD(m_SeparatorLineColor), GetBlueD(m_SeparatorLineColor))
							cairo_set_line_width (cr, m_SeparatorLineWidth * nScale)
							'?m_SeparatorLineWidth
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(m_SeparatorLineColor), GetGreenD(m_SeparatorLineColor), GetBlueD(m_SeparatorLineColor))
							mcairo_set_line_width (cr, m_SeparatorLineWidth * nScale)
							'?m_SeparatorLineWidth
						#elseif defined(__USE_WINAPI__)
							GdipCreatePen1 RGBtoARGB(m_SeparatorLineColor, 100), m_SeparatorLineWidth * nScale, 2, @hPen
							GdipSetPenEndCap hPen, 2
						#endif
						
						R1 = (Min + mPenWidth / 2) / 2
						R2 = (Min - mPenWidth / 2) / 2 - DonutSize
						
						CX = XX + Min / 2
						CY = YY + Min / 2
						
						Left_ = CX + (R1 * Cos((LastAngle) * PItoRAD))
						Top_ = CY + (R1 * Sin((LastAngle) * PItoRAD))
						
						If m_ChartStyle = CS_Donut Then
							CX = CX + (R2 * Cos((LastAngle) * PItoRAD))
							CY = CY + (R2 * Sin((LastAngle) * PItoRAD))
						Else
							'GdipDrawEllipseI hGraphics, hPen, XX, YY, Min, Min
						End If
						
						#ifdef __USE_GTK__
							cairo_move_to(cr, Left_, Top_)
							cairo_line_to(cr, CX, CY)
							cairo_stroke(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_move_to(cr, Left_, Top_)
							mcairo_line_to(cr, CX, CY)
							mcairo_stroke(cr)
						#elseif defined(__USE_WINAPI__)
							GdipDrawLineI hGraphics, hPen, Left_, Top_, CX, CY
							
							GdipDeletePen hPen
						#endif
					End If
					
					TextWidth = LblWidth
					TextHeight = LblHeight
					
					If m_LabelsPositions = LP_Inside Then
						If DonutSize > TextWidth Then TextWidth = DonutSize
						If DonutSize > TextHeight Then TextHeight = DonutSize
					End If
					
					R2 = TextWidth / 2
					R3 = TextHeight / 2
					Displacement = IIf(m_Item(i).Special, PT16 / 1.5, 0)
					
					CX = XX + Min / 2
					CY = YY + Min / 2
					
					A = LastAngle + Angle / 2
					
					If m_LabelsPositions = LP_Inside Then
						Left_ = CX + ((R1 - R2 + Displacement) * Cos(A * PItoRAD)) - R2
						Top_ = CY + ((R1 - R3 + Displacement) * Sin(A * PItoRAD)) - R3
					Else
						Left_ = CX + ((R1 + R2 + Displacement) * Cos(A * PItoRAD)) - R2
						Top_ = CY + ((R1 + R3 + Displacement) * Sin(A * PItoRAD)) - R3
					End If
					If m_LabelsVisible Then
						If m_LabelsPositions = LP_TwoColumns Then
							Dim LineOut As Integer
							LineOut = ScaleY(Canvas.TextHeight("Aj")) / 2
							
							#ifdef __USE_GTK__
								Var BrushColor = RGBtoARGB(m_Item(i).ItemColor, 50), BrushAlpha = 0.5
								Var PenColor = RGBtoARGB(m_Item(i).ItemColor, 50), PenAlpha = 1
								cairo_set_line_width(cr, 1 * nScale)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								Var BrushColor = RGBtoARGB(m_Item(i).ItemColor, 50), BrushAlpha = 0.5
								Var PenColor = RGBtoARGB(m_Item(i).ItemColor, 50), PenAlpha = 1
								mcairo_set_line_width(cr, 1 * nScale)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(m_Item(i).ItemColor, 50), Cast(GpSolidFill Ptr Ptr, @hBrush)
								GdipCreatePen1 RGBtoARGB(m_Item(i).ItemColor, 100), 1 * nScale, 2, @hPen
							#endif
							
							If (LastAngle + Angle / 2 + 90) Mod 359 < 180 Then
								If bAngMaj180 Then
									bAngMaj180 = False
									lTop = Top_
								End If
								
								If lTop <= 0 Then lTop = Top_
								
								If Top_ < lTop Then
									lTop = lTop
								Else
									lTop = Top_
								End If
								
								Left_ = XX + Min + PT16
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BrushAlpha)
									cairo_rectangle(cr, Left_, lTop, TextWidth, TextHeight)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BrushAlpha)
									mcairo_rectangle(cr, Left_, lTop, TextWidth, TextHeight)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipFillRectangleI hGraphics, Cast(GpBrush Ptr, hBrush), Left_, lTop, TextWidth, TextHeight
								#endif
								DrawText m_Item(i).text, Left_, lTop, TextWidth, TextHeight, This.Font, RGBtoARGB(FForeColor, 100), cCenter, cMiddle
								
								lTop = lTop + TextHeight
								
								Left_ = CX + (R1 * Cos(A * PItoRAD))
								Top_ = CY + (R1 * Sin(A * PItoRAD))
								CX = CX + ((R1 + LineOut) * Cos(A * PItoRAD))
								CY = CY + ((R1 + LineOut) * Sin(A * PItoRAD))
								
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									cairo_move_to(cr, Left_, Top_)
									cairo_line_to(cr, CX, CY)
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									mcairo_move_to(cr, Left_, Top_)
									mcairo_line_to(cr, CX, CY)
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									GdipDrawLineI hGraphics, hPen, Left_, Top_, CX, CY
								#endif
								Left_ = XX + Min + PT16
								Top_ = lTop - TextHeight / 2
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									cairo_move_to(cr, CX, CY)
									cairo_line_to(cr, Left_, Top_)
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									mcairo_move_to(cr, CX, CY)
									mcairo_line_to(cr, Left_, Top_)
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									GdipDrawLineI hGraphics, hPen, CX, CY, Left_, Top_
								#endif
							Else
								If bAngMaj180 = False Then
									bAngMaj180 = True
									lTop = TopHeader + mHeight
								End If
								
								If lTop <= 0 Then lTop = Top_
								
								If Top_ > lTop Then
									lTop = lTop
								Else
									lTop = Top_
								End If
								
								Left_ = XX - TextWidth - PT16
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BrushAlpha)
									cairo_rectangle(cr, Left_, lTop, TextWidth, TextHeight)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BrushAlpha)
									mcairo_rectangle(cr, Left_, lTop, TextWidth, TextHeight)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipFillRectangleI hGraphics, Cast(GpBrush Ptr, hBrush), Left_, lTop, TextWidth, TextHeight
								#endif
								DrawText m_Item(i).text, Left_, lTop, TextWidth, TextHeight, This.Font, RGBtoARGB(FForeColor, 100), cCenter, cMiddle
								
								Left_ = CX + (R1 * Cos(A * PItoRAD))
								Top_ = CY + (R1 * Sin(A * PItoRAD))
								CX = CX + ((R1 + LineOut) * Cos(A * PItoRAD))
								CY = CY + ((R1 + LineOut) * Sin(A * PItoRAD))
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									cairo_move_to(cr, Left_, Top_)
									cairo_line_to(cr, CX, CY)
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									mcairo_move_to(cr, Left_, Top_)
									mcairo_line_to(cr, CX, CY)
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									GdipDrawLineI hGraphics, hPen, Left_, Top_, CX, CY
								#endif
								Left_ = XX - PT16
								Top_ = lTop + TextHeight / 2
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									cairo_move_to(cr, CX, CY)
									cairo_line_to(cr, Left_, Top_)
									cairo_stroke(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), PenAlpha)
									mcairo_move_to(cr, CX, CY)
									mcairo_line_to(cr, Left_, Top_)
									mcairo_stroke(cr)
								#elseif defined(__USE_WINAPI__)
									GdipDrawLineI hGraphics, hPen, CX, CY, Left_, Top_
								#endif
								lTop = lTop - TextHeight
							End If
							#ifdef __USE_WINAPI__
								GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
								GdipDeletePen hPen
							#endif
							
						ElseIf m_LabelsPositions = LP_Inside Then
							'lForeColor = IIf(IsDarkColor(m_Item(i).ItemColor), &H808080, vbWhite)
							'DrawText hGraphics, m_Item(i).Text, Left + 1, Top + 1, TextWidth, TextHeight, This.Font, RGBtoARGB(lForeColor, 100), cCenter, cMiddle
							If HotItem = i Then
								lColor = ShiftColor(m_Item(i).ItemColor, clWhite, 150)
							Else
								lColor = m_Item(i).ItemColor
							End If
							lForeColor = IIf(IsDarkColor(lColor), clWhite, clBlack)
							DrawText m_Item(i).text, Left_, Top_, TextWidth, TextHeight, This.Font, RGBtoARGB(lForeColor, 100), cCenter, cMiddle
						Else
							DrawText m_Item(i).text, Left_, Top_, TextWidth, TextHeight, This.Font, RGBtoARGB(FForeColor, 100), cCenter, cMiddle
						End If
					End If
					LastAngle = LastAngle + Angle '+ 2
				Next
				
				
				
				If m_LegendVisible Then
					For i = 0 To ItemsCount - 1
						lForeColor = RGBtoARGB(FForeColor, 100)
						Select Case m_LegendAlign
						Case LA_RIGHT, LA_LEFT
							With LabelsRect
								TextWidth = 0
								
								If .Left = 0 Then
									TextHeight = 0
									If m_LegendAlign = LA_LEFT Then
										.Left = PT16
									Else
										.Left = MarginLeft + mWidth + PT16
									End If
									If ColRow = 1 Then
										.Top = TopHeader + mHeight / 2 - .Bottom / 2
									Else
										.Top = TopHeader
									End If
								End If
								
								If TextWidth < m_Item(i).TextWidth Then
									TextWidth = m_Item(i).TextWidth '+ PT16
								End If
								
								If TextHeight + m_Item(i).TextHeight > mHeight Then
									If i > 0 Then .Left = .Left + TextWidth
									.Top = TopHeader
									TextHeight = 0
								End If
								m_Item(i).LegendRect.Left = .Left
								m_Item(i).LegendRect.Top = .Top
								m_Item(i).LegendRect.Right = m_Item(i).TextWidth
								m_Item(i).LegendRect.Bottom = m_Item(i).TextHeight
								'?"LegendRect", m_Item(i).LegendRect.Left, m_Item(i).LegendRect.Top
								
								With m_Item(i).LegendRect
									#ifdef __USE_GTK__
										cairo_set_source_rgba(cr, GetRedD(m_Item(i).ItemColor), GetGreenD(m_Item(i).ItemColor), GetBlueD(m_Item(i).ItemColor), 1)
										cairo_arc(cr, .Left + (m_Item(i).TextHeight / 2) / 2 - 0.5, .Top + m_Item(i).TextHeight / 4 + (m_Item(i).TextHeight / 2) / 2 - 0.5, m_Item(i).TextHeight / 2 / 2 - 0.5, 0, 2 * G_PI)
										cairo_fill(cr)
									#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
										mcairo_new_path(cr)
										mcairo_set_source_rgba(cr, GetRedD(m_Item(i).ItemColor), GetGreenD(m_Item(i).ItemColor), GetBlueD(m_Item(i).ItemColor), 1)
										mcairo_arc(cr, .Left + (m_Item(i).TextHeight / 2) / 2 - 0.5, .Top + m_Item(i).TextHeight / 4 + (m_Item(i).TextHeight / 2) / 2 - 0.5, m_Item(i).TextHeight / 2 / 2 - 0.5, 0, 2 * G_PI)
										mcairo_fill(cr)
									#elseif defined(__USE_WINAPI__)
										GdipCreateSolidFill RGBtoARGB(m_Item(i).ItemColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush) '&hB0000000
										GdipFillEllipseI hGraphics, Cast(GpBrush Ptr, hBrush), .Left, .Top + m_Item(i).TextHeight / 4, m_Item(i).TextHeight / 2, m_Item(i).TextHeight / 2
										GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
									#endif
								End With
								DrawText m_Item(i).ItemName, .Left + m_Item(i).TextHeight / 1.5, .Top, m_Item(i).TextWidth, m_Item(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								TextHeight = TextHeight + m_Item(i).TextHeight
								.Top = .Top + m_Item(i).TextHeight
								
							End With
							
						Case LA_BOTTOM, LA_TOP
							With LabelsRect
								If .Left = 0 Then
									If ColRow = 1 Then
										.Left = MarginLeft + mWidth / 2 - .Right / 2
									Else
										.Left = MarginLeft
									End If
									If m_LegendAlign = LA_TOP Then
										.Top = PT16 + TitleSize.Height
									Else
										.Top = TopHeader + mHeight + TitleSize.Height - PT16 / 2
									End If
								End If
								
								If .Left + m_Item(i).TextWidth - MarginLeft > mWidth Then
									.Left = MarginLeft
									.Top = .Top + m_Item(i).TextHeight
								End If
								
								#ifdef __USE_GTK__
									cairo_set_source_rgba(cr, GetRedD(m_Item(i).ItemColor), GetGreenD(m_Item(i).ItemColor), GetBlueD(m_Item(i).ItemColor), 1)
									cairo_arc(cr, .Left + (m_Item(i).TextHeight / 2) / 2 - 0.5, .Top + m_Item(i).TextHeight / 4 + (m_Item(i).TextHeight / 2) / 2 - 0.5, m_Item(i).TextHeight / 2 / 2, 0, 2 * G_PI)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									mcairo_new_path(cr)
									mcairo_set_source_rgba(cr, GetRedD(m_Item(i).ItemColor), GetGreenD(m_Item(i).ItemColor), GetBlueD(m_Item(i).ItemColor), 1)
									mcairo_arc(cr, .Left + (m_Item(i).TextHeight / 2) / 2 - 0.5, .Top + m_Item(i).TextHeight / 4 + (m_Item(i).TextHeight / 2) / 2 - 0.5, m_Item(i).TextHeight / 2 / 2, 0, 2 * G_PI)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Item(i).ItemColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillEllipseI hGraphics, Cast(GpBrush Ptr, hBrush), .Left, .Top + m_Item(i).TextHeight / 4, m_Item(i).TextHeight / 2, m_Item(i).TextHeight / 2
									GdipDeleteBrush Cast(GpBrush Ptr, hBrush)
								#endif
								m_Item(i).LegendRect.Left = .Left
								m_Item(i).LegendRect.Top = .Top
								m_Item(i).LegendRect.Right = m_Item(i).TextWidth
								m_Item(i).LegendRect.Bottom = m_Item(i).TextHeight
								
								DrawText m_Item(i).ItemName, .Left + m_Item(i).TextHeight / 1.5, .Top, m_Item(i).TextWidth, m_Item(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								.Left = .Left + m_Item(i).TextWidth '+ M_ITEM(i).TextHeight / 1.5
							End With
						End Select
						
						
					Next
				End If
			End If
		Case CS_Area
			
			Canvas.Font = This.Font
			'PT16 = 16 * nScale
			PT16 = (ScaleX(This.ClientWidth) + ScaleY(This.ClientHeight)) * 2.5 / 100
			
			PT24 = 24 * nScale
			mPenWidth = 1 * nScale
			LW = m_LinesWidth * nScale
			If LW < 1 Then LW = 1
			lForeColor = RGBtoARGB(FForeColor, 100)
			
			'If SerieCount > 1 Then BarSpace = LW * 4
			
			Max = IIf(m_AxisMax <> 0, m_AxisMax, GetMax())
			Min = IIf(m_AxisMin <> 0, m_AxisMin, GetMin())
			
			If m_AxisXVisible Then
				If cAxisItem <> 0 Then
					'For huge item counts measure only a sample: the per-item text
					'measurement would dominate the paint time (and the axis labels
					'are skipped at small distances anyway)
					Dim iMeasureStep As Long = 1
					If cAxisItem->Count > 100 Then iMeasureStep = cAxisItem->Count \ 100
					For i = 0 To cAxisItem->Count - 1 Step iMeasureStep
						TextWidth = ScaleX(Canvas.TextWidth(cAxisItem->Item(i))) * 1.3
						TextHeight = ScaleY(Canvas.TextHeight(cAxisItem->Item(i))) * 1.3
						If TextWidth > AxisX.Width Then AxisX.Width = TextWidth
						If TextHeight > AxisX.Height Then AxisX.Height = TextHeight
					Next
				End If
				
				If m_AxisAngle <> 0 Then
					With AxisX
						Select Case m_AxisAngle
						Case Is <= 90
							.Height = .Height + m_AxisAngle * (.Width - .Height) / 90
						Case Is < 180
							.Height = .Height + (180 - m_AxisAngle) * (.Width - .Height) / 90
						Case Is < 270
							.Height = .Height + (m_AxisAngle Mod 90) * (.Width - .Height) / 90
						Case Else
							.Height = .Height + (360 - m_AxisAngle) * (.Width - .Height) / 90
						End Select
					End With
				End If
			End If
			
			If m_AxisYVisible Then
				Value = IIf(Len(WStr(Max)) > Len(WStr(Min)), Max, Min)
				sDisplay = Replace(m_LabelsFormats, "{V}", WStr(Value))
				sDisplay = Replace(sDisplay, "{LF}", Chr(10))
				If Len(sDisplay) = 1 Then sDisplay = "0.9"
				AxisY.Width = ScaleX(Canvas.TextWidth(WStr(sDisplay))) * 1.5
				AxisY.Height = ScaleY(Canvas.TextHeight(WStr(sDisplay))) * 1.5
			End If
			
			
			If m_LegendVisible Then
				For i = 0 To SerieCount - 1
					m_Serie(i).TextHeight = ScaleY(Canvas.TextHeight(m_Serie(i).SerieName)) * 1.5
					m_Serie(i).TextWidth = ScaleX(Canvas.TextWidth(m_Serie(i).SerieName)) * 1.5 + m_Serie(i).TextHeight
				Next
			End If
			
			If Len(m_Title) Then
				GetTextSize(m_Title, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
			End If
			
			MarginRight = PT16
			TopHeader = PT16 + TitleSize.Height
			MarginLeft = PT16 + AxisY.Width
			Footer = PT16 + AxisX.Height
			
			mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
			mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer
			
			If m_LegendVisible Then
				ColRow = 1
				Select Case m_LegendAlign
				Case LA_RIGHT, LA_LEFT
					With LabelsRect
						TextWidth = 0
						TextHeight = 0
						For i = 0 To SerieCount - 1
							If TextHeight + m_Serie(i).TextHeight > mHeight Then
								.Right = .Right + TextWidth
								ColRow = ColRow + 1
								TextWidth = 0
								TextHeight = 0
							End If
							
							TextHeight = TextHeight + m_Serie(i).TextHeight
							.Bottom = .Bottom + m_Serie(i).TextHeight
							
							If TextWidth < m_Serie(i).TextWidth Then
								TextWidth = m_Serie(i).TextWidth '+ PT16
							End If
						Next
						.Right = .Right + TextWidth
						If m_LegendAlign = LA_LEFT Then
							MarginLeft = MarginLeft + .Right
						Else
							MarginRight = MarginRight + .Right
						End If
						mWidth = mWidth - .Right
					End With
					
				Case LA_BOTTOM, LA_TOP
					With LabelsRect
						
						If SerieCount > 0 Then .Bottom = m_Serie(0).TextHeight + PT16 / 2
						TextWidth = 0
						For i = 0 To SerieCount - 1
							If TextWidth + m_Serie(i).TextWidth > mWidth Then
								.Bottom = .Bottom + m_Serie(i).TextHeight
								ColRow = ColRow + 1
								TextWidth = 0
							End If
							TextWidth = TextWidth + m_Serie(i).TextWidth
							.Right = .Right + m_Serie(i).TextWidth
						Next
						If m_LegendAlign = LA_TOP Then
							TopHeader = TopHeader + .Bottom
						End If
						mHeight = mHeight - .Bottom
					End With
				End Select
			End If
			
			If cAxisItem AndAlso cAxisItem->Count > 1 Then
				AxisDistance = (mWidth - mPenWidth) / (cAxisItem->Count - 1)
			ElseIf cAxisItem AndAlso cAxisItem->Count = 1 Then
				AxisDistance = mWidth
			End If

			If SerieCount > 0 Then
				If m_Serie(0).Values->Count > 1 Then
					PtDistance = (mWidth - mPenWidth) / (m_Serie(0).Values->Count - 1)
				Else
					PtDistance = mWidth
				End If
			End If
			
			'    If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
			'        BarWidth = (PtDistance / 2)
			'    Else
			'        BarWidth = (PtDistance / (SerieCount + 0.5))
			'    End If
			
			
			NumDecim = 1
			
			If m_AxisMin Then forLines = m_AxisMin
			If m_AxisMax Then toLines = m_AxisMax
			
			
			nVal = Max + Abs(Min)
			
			Do While nVal > 9.5
				nVal = nVal / 9.99
				NumDecim = NumDecim * 10
			Loop
			
			Select Case nVal
			Case 0 To 1.999999
				iStep = 0.2
			Case 2 To 4.799999
				iStep = 0.5
			Case 4.8 To 9.599999
				iStep = 1
			End Select
			
			Dim nDec As Single
			nDec = 1
			Do
				If nDec * iStep * NumDecim > IIf(Max > Abs(Min), Max, Abs(Min)) * 3 Then Exit Do
				
				If Max > 0 Then
					If m_AxisMax = 0 Then
						toLines = CInt((Max / NumDecim + iStep) / iStep) * (iStep * NumDecim)
					End If
				End If
				
				If Min < 0 Then
					If m_AxisMin = 0 Then
						forLines = CInt((Min / (iStep * NumDecim)) - 1) * (iStep * NumDecim)
					End If
				End If
				
				RangeHeight = (mHeight / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
				
				Exit Do
				If RangeHeight < AxisY.Height Then
					
					
					Select Case iStep
					Case Is = 0.2 * nDec: iStep = 0.5 * nDec
					Case Is = 0.5 * nDec: iStep = 1 * nDec
					Case Is = 1 * nDec: nDec = nDec * 10: iStep = 0.2 * nDec
					End Select
				Else
					Exit Do
				End If
			Loop
			
			
			'			If GdipCreateFromHDC(hD, @hGraphics) = 0 Then
			'
			'				GdipSetSmoothingMode(hGraphics, SmoothingModeAntiAlias)
			'				GdipSetCompositingQuality(hGraphics, &H3) 'CompositingQualityGammaCorrected
			'
			Dim RectF_ As RectF
			With RectF_
				.Width = ScaleX(This.ClientWidth) - 1 * nScale
				.Height = ScaleY(This.ClientHeight) - 1 * nScale
			End With
			
			RoundRect RectF_, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity
			
			
			'HORIZONTAL LINES AND vertical axis
			#ifdef __USE_GTK__
				Var PenColor = RGBtoARGB(m_LinesColor, 100)
				cairo_set_line_width(cr, mPenWidth)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				Var PenColor = RGBtoARGB(m_LinesColor, 100)
				mcairo_set_line_width(cr, mPenWidth)
			#elseif defined(__USE_WINAPI__)
				GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), mPenWidth, &H2, @hPen)
			#endif
			
			YY = TopHeader + mHeight
			yRange = forLines
			
			If toLines = 0 And forLines = 0 Then toLines = 1
			RangeHeight = (mHeight / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
			ZeroPoint = TopHeader + mHeight - RangeHeight * (Abs(forLines) / (iStep * NumDecim))
			
			For i = forLines / (iStep * NumDecim) To toLines / (iStep * NumDecim)
				If m_HorizontalLines Then
					#ifdef __USE_GTK__
						cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						cairo_move_to(cr, MarginLeft, YY)
						cairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, YY)
						cairo_stroke(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						mcairo_move_to(cr, MarginLeft, YY)
						mcairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, YY)
						mcairo_stroke(cr)
					#elseif defined(__USE_WINAPI__)
						GdipDrawLine hGraphics, hPen, MarginLeft, YY, ScaleX(This.ClientWidth) - MarginRight - mPenWidth, YY
					#endif
				End If
				
				If m_AxisYVisible Then
					sDisplay = Replace(m_LabelsFormats, "{V}", WStr(yRange))
					sDisplay = Replace(sDisplay, "{LF}", Chr(10))
					DrawText sDisplay, 0, YY - RangeHeight / 2, MarginLeft - 8 * nScale, RangeHeight, This.Font, lForeColor, cRight, cMiddle
				End If
				YY = YY - RangeHeight
				yRange = yRange + CLng(iStep * NumDecim)
			Next
			
			If m_VerticalLines AndAlso SerieCount > 0 AndAlso PtDistance >= 2 Then
				For i = 0 To m_Serie(0).Values->Count - 1
					XX = MarginLeft + PtDistance * i
					#ifdef __USE_GTK__
						cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						cairo_move_to(cr, XX, TopHeader)
						cairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						cairo_stroke(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						mcairo_move_to(cr, XX, TopHeader)
						mcairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						mcairo_stroke(cr)
					#elseif defined(__USE_WINAPI__)
						GdipDrawLine hGraphics, hPen, XX, TopHeader, XX, TopHeader + mHeight + 4 * nScale
					#endif
				Next
			End If
			
			#ifdef __USE_WINAPI__
				GdipDeletePen hPen
			#endif
			
			'Guard the point-to-pixel scaling against a zero span
			'(a zero toLines or forLines would divide by zero below)
			If toLines = 0 Then toLines = 1
			If forLines = 0 Then forLines = -1

			For i = 0 To SerieCount - 1
				'Calculo
				BuildValueCache(i)
				nCount = m_Serie(i).Values->Count
				dStep = 1
				If PtDistance > 0 AndAlso PtDistance < 1 Then dStep = 1 / PtDistance
				'The value-to-screen factors of this serie (toLines/forLines are
				'guarded against zero above)
				Dim kPos As Single = (ZeroPoint - TopHeader) / toLines
				Dim kNeg As Single = (TopHeader + mHeight - ZeroPoint) / forLines
				nOut = 0
				pOut = 0
				If dStep <= 1 Then
					'One pixel or more per point: fill the PT array (it is also
					'used by the markers, the curve mode and the tooltip anchor)
					ReDim (m_Serie(i).PT)(nCount - 1)
					For j = 0 To nCount - 1
						Value = m_Serie(i).ValuesCache[j]
						With m_Serie(i).PT(j)
							.x = MarginLeft + PtDistance * j
							If Value >= 0 Then
								.y = ZeroPoint - Value * kPos
							Else
								.y = ZeroPoint + Value * kNeg
							End If
						End With
					Next
					pOut = @m_Serie(i).PT(0)
					nOut = nCount
				ElseIf nCount > 1 Then
					'More points than pixels: aggregate min/max per pixel column
					'straight from the value cache. No per-point arrays are built,
					'the number of drawn primitives follows the visible pixels
					'(hit testing stays analytic through PtDistance)
					ReDim Out(2 * (mWidth + 2) + 2)
					Dim iCol As Long, i0 As Long, i1 As Long, jMin As Long, jMax As Long
					Dim jFirst As Long, jSecond As Long
					Dim vMin As Single, vMax As Single, vY As Single
					For iCol = 0 To mWidth
						i0 = CInt(iCol * dStep)
						i1 = CInt((iCol + 1) * dStep) - 1
						If i1 >= nCount Then i1 = nCount - 1
						If i1 < i0 Then i1 = i0
						If i0 > nCount - 1 Then Exit For
						vMin = m_Serie(i).ValuesCache[i0]
						vMax = vMin
						jMin = i0
						jMax = i0
						For j = i0 + 1 To i1
							If m_Serie(i).ValuesCache[j] < vMin Then
								vMin = m_Serie(i).ValuesCache[j]
								jMin = j
							End If
							If m_Serie(i).ValuesCache[j] > vMax Then
								vMax = m_Serie(i).ValuesCache[j]
								jMax = j
							End If
						Next
						'The two extreme points of the column, in data order
						If jMin <= jMax Then
							jFirst = jMin
							jSecond = jMax
						Else
							jFirst = jMax
							jSecond = jMin
						End If
						Out(nOut).x = MarginLeft + PtDistance * jFirst
						vY = m_Serie(i).ValuesCache[jFirst]
						Out(nOut).y = IIf(vY >= 0, ZeroPoint - vY * kPos, ZeroPoint + vY * kNeg)
						nOut += 1
						Out(nOut).x = MarginLeft + PtDistance * jSecond
						vY = m_Serie(i).ValuesCache[jSecond]
						Out(nOut).y = IIf(vY >= 0, ZeroPoint - vY * kPos, ZeroPoint + vY * kNeg)
						nOut += 1
					Next
					pOut = @Out(0)
				End If

				'fill Line/Curve through the Canvas path API
				If m_FillOpacity > 0 AndAlso nOut > 1 Then
					Canvas.PathStart
					Canvas.PathMoveTo MarginLeft, ZeroPoint
					Canvas.PathAddPolyline pOut, nOut
					Canvas.PathLineTo MarginLeft + mWidth - mPenWidth, ZeroPoint
					If m_FillGradient Then
						Canvas.FillPathGradient(RGBtoARGB(m_Serie(i).SerieColor, m_FillOpacity), RGBtoARGB(m_Serie(i).SerieColor, 10), m_FillOpacity, 10, MarginLeft, TopHeader, mWidth, ZeroPoint - TopHeader, 90)
					Else
						Canvas.FillPath(RGBtoARGB(m_Serie(i).SerieColor, m_FillOpacity), m_FillOpacity)
					End If
					Canvas.PathDiscard
				End If

				'Draw Lines or Curve through the Canvas
				If mHotSerie = i Then LW = m_LinesWidth * nScale * 1.5 Else LW = m_LinesWidth * nScale
				If LW < 1 Then LW = 1
				If nOut > 1 Then
					If dStep <= 1 AndAlso m_LinesCurve AndAlso nCount > 2 Then
						Canvas.PathStart
						Canvas.PathMoveTo m_Serie(i).PT(0).x, m_Serie(i).PT(0).y
						Canvas.PathAddCurve @m_Serie(i).PT(0), nCount
						Canvas.StrokePath(RGBtoARGB(m_Serie(i).SerieColor, 100), LW, 100)
						Canvas.PathDiscard
					Else
						'A flat polyline stroke is an order of magnitude faster
						'than routing it through the path engine
						Canvas.StrokePolyline(pOut, nOut, RGBtoARGB(m_Serie(i).SerieColor, 100), LW, 100)
					End If
				End If

				If m_LegendVisible Then
					Select Case m_LegendAlign
					Case LA_RIGHT, LA_LEFT
						With LabelsRect
							TextWidth = 0
							
							If .Left = 0 Then
								TextHeight = 0
								If m_LegendAlign = LA_LEFT Then
									.Left = PT16
								Else
									.Left = MarginLeft + mWidth + PT16
								End If
								If ColRow = 1 Then
									.Top = TopHeader + mHeight / 2 - .Bottom / 2
								Else
									.Top = TopHeader
								End If
							End If
							
							If TextWidth < m_Serie(i).TextWidth Then
								TextWidth = m_Serie(i).TextWidth '+ PT16
							End If
							
							If TextHeight + m_Serie(i).TextHeight > mHeight Then
								If i > 0 Then .Left = .Left + TextWidth
								.Top = TopHeader
								TextHeight = 0
							End If
							m_Serie(i).LegendRect.Left = .Left
							m_Serie(i).LegendRect.Top = .Top
							m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
							m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
							
							#ifdef __USE_GTK__
								Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
								cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
								cairo_fill(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
								mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
								mcairo_fill(cr)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
								GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
								GdipDeleteBrush hBrush
							#endif
							
							DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
							TextHeight = TextHeight + m_Serie(i).TextHeight
							.Top = .Top + m_Serie(i).TextHeight
							
						End With
						
					Case LA_BOTTOM, LA_TOP
						With LabelsRect
							If .Left = 0 Then
								If ColRow = 1 Then
									.Left = MarginLeft + mWidth / 2 - .Right / 2
								Else
									.Left = MarginLeft
								End If
								If m_LegendAlign = LA_TOP Then
									.Top = PT16 + TitleSize.Height
								Else
									.Top = TopHeader + mHeight + TitleSize.Height + PT16 / 2
								End If
							End If
							
							If .Left + m_Serie(i).TextWidth - MarginLeft > mWidth Then
								.Left = MarginLeft
								.Top = .Top + m_Serie(i).TextHeight
							End If
							
							#ifdef __USE_GTK__
								Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
								cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
								cairo_fill(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
								mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
								mcairo_fill(cr)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
								GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
								GdipDeleteBrush hBrush
							#endif
							m_Serie(i).LegendRect.Left = .Left
							m_Serie(i).LegendRect.Top = .Top
							m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
							m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
							
							DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
							.Left = .Left + m_Serie(i).TextWidth '+ m_Serie(i).TextHeight / 1.5
						End With
					End Select
				End If
				
				
				'            If m_LabelsVisible Then
				'                GdipCreateSolidFill RGBtoARGB(m_Serie(i).SeireColor, 80), hBrush
				'                For j = 0 To UBound(PT2)
				'                    GdipFillEllipseI hGraphics, hBrush, PT2(j).X - LW * 2 - mPenWidth, PT2(j).Y - LW * 2 - mPenWidth, LW * 6, LW * 6
				'                    GdipCreatePen1 RGBtoARGB(vbWhite, 100), LW, &H2, hPen
				'                    GdipDrawEllipseI hGraphics, hPen, PT2(j).X - LW * 2 - mPenWidth, PT2(j).Y - LW * 2 - mPenWidth, LW * 6, LW * 6
				'                    GdipDeletePen hPen
				'                    TextWidth = Canvas.TextWidth(CStr(m_Serie(i).Values(j + 1))) + 25
				'                    'DrawText hGraphics, m_Serie(i).Values(J + 1), PT2(J).x - TextWidth / 2 + 1, PT2(J).y - TextHeight * 1.5 + 1, TextWidth, TextHeight, This.Font, lForeColor, cCenter, cMiddle
				'                    DrawText hGraphics, m_Serie(i).Values(j + 1), PT2(j).X - TextWidth / 2, PT2(j).Y - TextHeight * 1.5, TextWidth, TextHeight, This.Font, RGBtoARGB(m_Serie(i).SeireColor, 100), cCenter, cMiddle
				'                Next
				'                GdipDeleteBrush hBrush
				'            End If
				
				
				'Marck Colors
				Dim PTSZ As Single
				PTSZ = LW * 2
				'Hot marker: a single point, drawn without iterating the series
				If mHotBar >= 0 AndAlso mHotBar < nCount Then
					j = mHotBar
					XX = MarginLeft + PtDistance * j
					#ifdef __USE_GTK__
						Var PenColor = RGBtoARGB(m_LinesColor, 100)
						cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						cairo_set_line_width(cr, mPenWidth)
						cairo_move_to(cr, XX, TopHeader)
						cairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						cairo_stroke(cr)
					#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						Var PenColor = RGBtoARGB(m_LinesColor, 100)
						mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
						mcairo_set_line_width(cr, mPenWidth)
						mcairo_move_to(cr, XX, TopHeader)
						mcairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						mcairo_stroke(cr)
					#elseif defined(__USE_WINAPI__)
						GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), mPenWidth, &H2, @hPen)
						GdipDrawLine hGraphics, hPen, XX, TopHeader, XX, TopHeader + mHeight + 4 * nScale
						GdipDeletePen hPen
					#endif
					If mHotSerie = i Then
						Dim vHot As Single = m_Serie(i).ValuesCache[j]
						Dim yHot As Single = IIf(vHot >= 0, ZeroPoint - vHot * kPos, ZeroPoint + vHot * kNeg)
						#ifdef __USE_GTK__
							Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 50)
							cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), 0.5)
							cairo_arc(cr, XX - PTSZ * 2 + PTSZ * 4 / 2 - 0.5, yHot - PTSZ * 2 + PTSZ * 4 / 2 - 0.5, PTSZ * 4 / 2, 0, 2 * G_PI)
							cairo_fill(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 50)
							mcairo_new_path(cr)
							mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), 0.5)
							mcairo_arc(cr, XX, yHot, PTSZ * 2, 0, 2 * G_PI)
							mcairo_fill(cr)
						#elseif defined(__USE_WINAPI__)
							GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 50), Cast(GpSolidFill Ptr Ptr, @hBrush)
							GdipFillEllipseI hGraphics, hBrush, XX - PTSZ * 2, yHot - PTSZ * 2, PTSZ * 4, PTSZ * 4
							GdipDeleteBrush hBrush
						#endif
					End If
				End If
				'Data markers: only while one point owns enough pixels, at 100000
				'points the circles would only blur the line
				If PtDistance >= 3 Then
					For j = 0 To nCount - 1
						#ifdef __USE_GTK__
							Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
							cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
							cairo_arc(cr, m_Serie(i).PT(j).x - PTSZ + PTSZ * 2 / 2 - 0.5, m_Serie(i).PT(j).y - PTSZ + PTSZ * 2 / 2 - 0.5, PTSZ * 2 / 2, 0, 2 * G_PI)
							cairo_fill(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
							mcairo_new_path(cr)
							mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
							mcairo_arc(cr, m_Serie(i).PT(j).x, m_Serie(i).PT(j).y, PTSZ, 0, 2 * G_PI)
							mcairo_fill(cr)
						#elseif defined(__USE_WINAPI__)
							GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
							GdipFillEllipseI hGraphics, hBrush, m_Serie(i).PT(j).x - PTSZ, m_Serie(i).PT(j).y - PTSZ, PTSZ * 2, PTSZ * 2
							GdipDeleteBrush hBrush
						#endif

						#ifdef __USE_GTK__
							Var BrushColor1 = RGBtoARGB(FBackColor, 100 - m_FillOpacity)
							cairo_set_source_rgba(cr, GetRedD(BrushColor1), GetGreenD(BrushColor1), GetBlueD(BrushColor1), (100 - m_FillOpacity) / 100)
							cairo_arc(cr, m_Serie(i).PT(j).x - PTSZ + PTSZ * 2 / 2 - 0.5, m_Serie(i).PT(j).y - PTSZ + PTSZ * 2 / 2 - 0.5, PTSZ * 2 / 2, 0, 2 * G_PI)
							cairo_stroke(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							Var BrushColor1 = RGBtoARGB(FBackColor, 100 - m_FillOpacity)
							mcairo_new_path(cr)
							mcairo_set_line_width(cr, mPenWidth)
							mcairo_set_source_rgba(cr, GetRedD(BrushColor1), GetGreenD(BrushColor1), GetBlueD(BrushColor1), (100 - m_FillOpacity) / 100)
							mcairo_arc(cr, m_Serie(i).PT(j).x, m_Serie(i).PT(j).y, PTSZ, 0, 2 * G_PI)
							mcairo_stroke(cr)
						#elseif defined(__USE_WINAPI__)
							GdipCreatePen1(RGBtoARGB(FBackColor, 100 - m_FillOpacity), mPenWidth, &H2, @hPen)
							GdipDrawEllipseI hGraphics, hPen, m_Serie(i).PT(j).x - PTSZ, m_Serie(i).PT(j).y - PTSZ, PTSZ * 2, PTSZ * 2
							GdipDeletePen hPen
						#endif
					Next
				End If
			Next
			
			'Horizontal Axis
			If m_AxisXVisible Then
				If cAxisItem AndAlso AxisDistance >= 8 * nScale Then
					'Labels are skipped at small distances: with 100000 items each
					'DrawText would cost more than the whole chart body
					For i = 0 To cAxisItem->Count - 1
						XX = MarginLeft + AxisDistance * (i) - (AxisDistance / 2) ' - 1
						m_AxisAlign = cCenter
						DrawText cAxisItem->Item(i), XX, TopHeader + mHeight, AxisDistance, Footer, This.Font, lForeColor, m_AxisAlign, cMiddle, m_WordWrap, m_AxisAngle
					Next
				End If
			End If
			
			'End If
		Case CS_CandleStick
			'Stock candlestick (K线) chart: a price pane with OHLC candles and
			'an optional volume sub-pane below. The data comes from AddCandle /
			'LoadCandlesFromCSV, not from the series; the visible slice starts
			'at CandleStart.
			Canvas.Font = This.Font
			PT16 = (ScaleX(This.ClientWidth) + ScaleY(This.ClientHeight)) * 2.5 / 100
			PT24 = 24 * nScale
			mPenWidth = 1 * nScale
			lForeColor = RGBtoARGB(FForeColor, 100)

			Dim cndUpColor As Long = IIf(m_CandleUpRed, clRed, clGreen)
			Dim cndDownColor As Long = IIf(m_CandleUpRed, clGreen, clRed)
			Dim cndVMax As Double, cndVMin As Double, cndVolMax As Double
			Dim cndRange As Double
			Dim cndPriceH As Single, cndVolH As Single, cndVolGap As Single, cndVolTop As Single
			Dim cndPriceK As Double, cndVolK As Double
			Dim cndBodyW As Single, cndXC As Single
			Dim cndYH As Single, cndYL As Single, cndYO As Single, cndYC As Single
			Dim cndBodyTop As Single, cndBodyH As Single
			Dim cndRectF As RectF
			Dim cndGridStep As Double, cndGridVal As Double
			Dim cndLblH As Single, cndLblStep As Long, cndLblW As Single
			Dim cndLastUp As Boolean
			Dim cndLastY As Single
			Dim cndInfo As UString
			Dim cndDirColor As Long
			Dim cndShowVol As Boolean
			Dim cndFirst As Long, cndN As Long
			Dim cndI As Long, cndJ As Long
			Dim cndP As Long
			Dim cndLastIdx As Long
			Dim cndMAPeriod(5) As Long
			Dim cndMACol(5) As Long
			Dim cndMAV As Double
			Dim cndMAStarted As Boolean
			Dim cndRef As Long
			Dim cndMAW As Single

			'The visible candle slice (CandleVisible 0 = to the end)
			cndMAPeriod(0) = 5:   cndMACol(0) = RGB(96, 96, 96)    'MA5  dark gray
			cndMAPeriod(1) = 10:  cndMACol(1) = RGB(176, 176, 0)   'MA10 dark yellow
			cndMAPeriod(2) = 20:  cndMACol(2) = RGB(255, 0, 255)   'MA20 magenta
			cndMAPeriod(3) = 30:  cndMACol(3) = RGB(0, 160, 0)     'MA30 green
			cndMAPeriod(4) = 60:  cndMACol(4) = RGB(0, 0, 255)     'MA60 blue
			cndMAPeriod(5) = 250: cndMACol(5) = RGB(255, 96, 0)    'MA250 orange
			cndFirst = m_CandleStart
			If cndFirst > m_CandleCount - 1 Then cndFirst = m_CandleCount - 1
			If cndFirst < 0 Then cndFirst = 0
			cndN = m_CandleCount - cndFirst
			If m_CandleVisible > 0 AndAlso m_CandleVisible < cndN Then cndN = m_CandleVisible
			cndLastIdx = cndFirst + cndN - 1
			cndVMax = -1E+308
			cndVMin = 1E+308
			cndVolMax = 0
			For cndI = cndFirst To cndLastIdx
				If m_Candle(cndI).HighPrice > cndVMax Then cndVMax = m_Candle(cndI).HighPrice
				If m_Candle(cndI).LowPrice < cndVMin Then cndVMin = m_Candle(cndI).LowPrice
				If m_Candle(cndI).Volume > cndVolMax Then cndVolMax = m_Candle(cndI).Volume
			Next

			'Measure the axis label areas from sample texts
			cndLblH = ScaleY(Canvas.TextHeight("8888.88")) * 1.5
			If m_AxisXVisible AndAlso cndN > 0 Then
				sDisplay = *m_Candle(cndLastIdx).CandleDate
				AxisX.Width = ScaleX(Canvas.TextWidth(sDisplay)) * 1.3
				AxisX.Height = ScaleY(Canvas.TextHeight(sDisplay)) * 1.3
			End If
			If m_AxisYVisible AndAlso cndVMax > cndVMin Then
				sDisplay = CandleNumText(cndVMax)
				AxisY.Width = ScaleX(Canvas.TextWidth(sDisplay)) * 1.5
				AxisY.Height = ScaleY(Canvas.TextHeight(sDisplay)) * 1.5
			End If

			If Len(m_Title) Then
				GetTextSize(m_Title, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
			End If

			MarginRight = PT16
			TopHeader = PT16 + TitleSize.Height
			MarginLeft = PT16 + AxisY.Width
			Footer = PT16 + AxisX.Height

			mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
			mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer

			'Background (also without data)
			With cndRectF
				.Width = ScaleX(This.ClientWidth) - 1 * nScale
				.Height = ScaleY(This.ClientHeight) - 1 * nScale
			End With
			RoundRect cndRectF, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity

			If cndN > 0 AndAlso mWidth >= 10 AndAlso mHeight >= 10 Then

				'Layout of the price pane and the volume sub-pane
				cndShowVol = m_ShowVolume AndAlso cndVolMax > 0
				cndPriceH = mHeight
				cndVolH = 0
				cndVolGap = 0
				cndVolTop = TopHeader + mHeight
				If cndShowVol Then
					cndVolGap = PT16 / 4
					cndVolH = mHeight * m_VolumePanePercent / 100
					If cndVolH > mHeight / 2 Then cndVolH = mHeight / 2
					If cndVolH < mPenWidth * 4 Then
						cndShowVol = False
						cndVolH = 0
						cndVolGap = 0
					Else
						cndPriceH = mHeight - cndVolH - cndVolGap
						cndVolTop = TopHeader + cndPriceH + cndVolGap
					End If
				End If

				'Pad the price scale by 5% on both ends
				cndRange = cndVMax - cndVMin
				If cndRange <= 0 Then cndRange = Abs(cndVMax) * 0.1 + 1
				cndVMax = cndVMax + cndRange * 0.05
				cndVMin = cndVMin - cndRange * 0.05
				cndRange = cndVMax - cndVMin
				If cndRange <= 0 Then cndRange = 1
				cndPriceK = cndPriceH / cndRange

				'One slot per candle
				PtDistance = mWidth / cndN
				cndBodyW = PtDistance * m_CandleWidthPercent / 100
				If cndBodyW < mPenWidth Then cndBodyW = mPenWidth
				If cndBodyW > PtDistance Then cndBodyW = PtDistance

				'--- Horizontal grid lines and the price axis labels
				If m_HorizontalLines OrElse m_AxisYVisible Then
					cndGridStep = CandleNiceStep(cndRange / 5)
					'-Int(-x) is the bitness- and header-independent ceiling: Ceil
					'is not an fbc builtin and crt/math.bi is not in this chain
					cndGridVal = -Int(-(cndVMin / cndGridStep)) * cndGridStep
					Canvas.PathStart
					Do While cndGridVal <= cndVMax + cndGridStep / 2
						YY = TopHeader + (cndVMax - cndGridVal) * cndPriceK
						If m_HorizontalLines Then
							Canvas.PathMoveTo MarginLeft, YY
							Canvas.PathLineTo MarginLeft + mWidth, YY
						End If
						If m_AxisYVisible Then
							sDisplay = CandleNumText(cndGridVal)
							DrawText sDisplay, 0, YY - cndLblH / 2, MarginLeft - 8 * nScale, cndLblH, This.Font, lForeColor, cRight, cMiddle
						End If
						cndGridVal = cndGridVal + cndGridStep
					Loop
					Canvas.StrokePath(RGBtoARGB(m_LinesColor, 100), mPenWidth, 100)
					Canvas.PathDiscard
				End If

				'--- The volume pane: separator line and the maximum label
				If cndShowVol Then
					cndVolK = cndVolH / cndVolMax
					YY = TopHeader + cndPriceH + cndVolGap / 2
					Canvas.PathStart
					Canvas.PathMoveTo MarginLeft, YY
					Canvas.PathLineTo MarginLeft + mWidth, YY
					Canvas.StrokePath(RGBtoARGB(m_LinesColor, 100), mPenWidth, 100)
					Canvas.PathDiscard
					If m_AxisYVisible Then
						sDisplay = Format(cndVolMax, "#,##0")
						DrawText sDisplay, 0, cndVolTop - cndLblH / 2, MarginLeft - 8 * nScale, cndLblH, This.Font, lForeColor, cRight, cMiddle
					End If
				End If

				'--- The candlesticks grouped by direction: wicks first, then the
				'bodies; all figures of one color share a single path
				If PtDistance >= 0.5 Then
					For cndJ = 0 To 1
						cndDirColor = IIf(cndJ = 0, cndUpColor, cndDownColor)
						Canvas.PathStart
						For cndI = cndFirst To cndLastIdx
							cndLastUp = m_Candle(cndI).ClosePrice >= m_Candle(cndI).OpenPrice
							If (cndJ = 0) <> cndLastUp Then Continue For
							cndXC = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
							cndYH = TopHeader + (cndVMax - m_Candle(cndI).HighPrice) * cndPriceK
							cndYL = TopHeader + (cndVMax - m_Candle(cndI).LowPrice) * cndPriceK
							Canvas.PathMoveTo cndXC, cndYH
							Canvas.PathLineTo cndXC, cndYL
						Next
						Canvas.StrokePath(RGBtoARGB(cndDirColor, 100), mPenWidth, 100)
						Canvas.PathDiscard
					Next
					If PtDistance >= 2 Then
						For cndJ = 0 To 1
							cndDirColor = IIf(cndJ = 0, cndUpColor, cndDownColor)
							Canvas.PathStart
							For cndI = cndFirst To cndLastIdx
								cndLastUp = m_Candle(cndI).ClosePrice >= m_Candle(cndI).OpenPrice
								If (cndJ = 0) <> cndLastUp Then Continue For
								cndXC = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
								cndYO = TopHeader + (cndVMax - m_Candle(cndI).OpenPrice) * cndPriceK
								cndYC = TopHeader + (cndVMax - m_Candle(cndI).ClosePrice) * cndPriceK
								If cndYO > cndYC Then
									cndBodyTop = cndYC
									cndBodyH = cndYO - cndYC
								Else
									cndBodyTop = cndYO
									cndBodyH = cndYC - cndYO
								End If
								If cndBodyH < mPenWidth Then cndBodyH = mPenWidth
								Canvas.PathMoveTo cndXC - cndBodyW / 2, cndBodyTop
								Canvas.PathLineTo cndXC + cndBodyW / 2, cndBodyTop
								Canvas.PathLineTo cndXC + cndBodyW / 2, cndBodyTop + cndBodyH
								Canvas.PathLineTo cndXC - cndBodyW / 2, cndBodyTop + cndBodyH
								Canvas.PathClose
							Next
							Canvas.FillPath(RGBtoARGB(cndDirColor, 100), 100)
							Canvas.PathDiscard
						Next
					End If
				Else
					'More candles than pixels: one H-L line per pixel column
					For cndJ = 0 To 1
						cndDirColor = IIf(cndJ = 0, cndUpColor, cndDownColor)
						Canvas.PathStart
						For cndI = cndFirst To cndLastIdx
							cndLastUp = m_Candle(cndI).ClosePrice >= m_Candle(cndI).OpenPrice
							If (cndJ = 0) <> cndLastUp Then Continue For
							XX = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
							cndXC = Int(XX - MarginLeft)
							If cndXC > mWidth - mPenWidth Then cndXC = mWidth - mPenWidth
							cndYH = TopHeader + (cndVMax - m_Candle(cndI).HighPrice) * cndPriceK
							cndYL = TopHeader + (cndVMax - m_Candle(cndI).LowPrice) * cndPriceK
							Canvas.PathMoveTo MarginLeft + cndXC, cndYH
							Canvas.PathLineTo MarginLeft + cndXC, cndYL
						Next
						Canvas.StrokePath(RGBtoARGB(cndDirColor, 100), mPenWidth, 100)
						Canvas.PathDiscard
					Next
				End If

				'--- The volume bars, also grouped by direction
				If cndShowVol Then
					For cndJ = 0 To 1
						cndDirColor = IIf(cndJ = 0, cndUpColor, cndDownColor)
						Canvas.PathStart
						For cndI = cndFirst To cndLastIdx
							cndLastUp = m_Candle(cndI).ClosePrice >= m_Candle(cndI).OpenPrice
							If (cndJ = 0) <> cndLastUp Then Continue For
							cndBodyH = m_Candle(cndI).Volume * cndVolK
							If cndBodyH < mPenWidth Then cndBodyH = mPenWidth
							cndBodyTop = TopHeader + mHeight - cndBodyH
							If PtDistance >= 1 Then
								cndXC = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
								Canvas.PathMoveTo cndXC - cndBodyW / 2, cndBodyTop
								Canvas.PathLineTo cndXC + cndBodyW / 2, cndBodyTop
								Canvas.PathLineTo cndXC + cndBodyW / 2, TopHeader + mHeight
								Canvas.PathLineTo cndXC - cndBodyW / 2, TopHeader + mHeight
							Else
								XX = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
								cndXC = Int(XX - MarginLeft)
								If cndXC > mWidth - mPenWidth Then cndXC = mWidth - mPenWidth
								Canvas.PathMoveTo MarginLeft + cndXC, cndBodyTop
								Canvas.PathLineTo MarginLeft + cndXC + mPenWidth, cndBodyTop
								Canvas.PathLineTo MarginLeft + cndXC + mPenWidth, TopHeader + mHeight
								Canvas.PathLineTo MarginLeft + cndXC, TopHeader + mHeight
							End If
							Canvas.PathClose
						Next
						Canvas.FillPath(RGBtoARGB(cndDirColor, 60), 60)
						Canvas.PathDiscard
					Next
				End If

				'--- The moving average lines over the price pane
				If m_ShowMA Then
					LW = m_LinesWidth * nScale
					If LW < 1 Then LW = 1
					For cndP = 0 To 5
						Canvas.PathStart
						cndMAStarted = False
						For cndI = cndFirst To cndLastIdx
							If cndI >= cndMAPeriod(cndP) - 1 Then
								'Sum over the closes of the last Period candles
								cndMAV = 0
								For cndJ = cndI - cndMAPeriod(cndP) + 1 To cndI
									cndMAV = cndMAV + m_Candle(cndJ).ClosePrice
								Next
								cndMAV = cndMAV / cndMAPeriod(cndP)
								cndXC = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
								YY = TopHeader + (cndVMax - cndMAV) * cndPriceK
								If cndMAStarted Then
									Canvas.PathLineTo cndXC, YY
								Else
									Canvas.PathMoveTo cndXC, YY
									cndMAStarted = True
								End If
							End If
						Next
						If cndMAStarted Then
							Canvas.StrokePath(RGBtoARGB(cndMACol(cndP), 100), LW, 100)
						End If
						Canvas.PathDiscard
					Next
				End If

				'--- The last close as a horizontal line and an axis tag
				cndLastUp = m_Candle(cndLastIdx).ClosePrice >= m_Candle(cndLastIdx).OpenPrice
				cndDirColor = IIf(cndLastUp, cndUpColor, cndDownColor)
				cndLastY = TopHeader + (cndVMax - m_Candle(cndLastIdx).ClosePrice) * cndPriceK
				Canvas.PathStart
				Canvas.PathMoveTo MarginLeft, cndLastY
				Canvas.PathLineTo MarginLeft + mWidth, cndLastY
				Canvas.StrokePath(RGBtoARGB(cndDirColor, 60), mPenWidth, 60)
				Canvas.PathDiscard
				'Axis tag with a background box
				sDisplay = CandleNumText(m_Candle(cndLastIdx).ClosePrice)
				Canvas.PathStart
				Canvas.PathMoveTo 0, cndLastY - cndLblH / 2
				Canvas.PathLineTo MarginLeft - 2 * nScale, cndLastY - cndLblH / 2
				Canvas.PathLineTo MarginLeft - 2 * nScale, cndLastY + cndLblH / 2
				Canvas.PathLineTo 0, cndLastY + cndLblH / 2
				Canvas.PathClose
				Canvas.FillPath(RGBtoARGB(FBackColor, 100), 100)
				Canvas.PathDiscard
				DrawText sDisplay, 0, cndLastY - cndLblH / 2, MarginLeft - 8 * nScale, cndLblH, This.Font, RGBtoARGB(cndDirColor, 100), cRight, cMiddle

				'--- The date axis labels, thinned, anchored at the last candle
				If m_AxisXVisible Then
					cndLblStep = 1
					If AxisX.Width > 0 AndAlso PtDistance > 0 Then cndLblStep = CInt(AxisX.Width / PtDistance) + 1
					cndLblW = PtDistance * cndLblStep
					cndI = cndLastIdx
					Do While cndI >= cndFirst
						cndXC = MarginLeft + PtDistance * (cndI - cndFirst + 0.5)
						sDisplay = *m_Candle(cndI).CandleDate
						DrawText sDisplay, cndXC - cndLblW / 2, TopHeader + mHeight + 2 * nScale, cndLblW, Footer, This.Font, lForeColor, cCenter, cTop
						cndI = cndI - cndLblStep
					Loop
				End If

				'--- The MA legend values, at the hot candle or the last visible one
				If m_ShowMA Then
					cndRef = cndLastIdx
					YY = TopHeader + 2 * nScale
					If mHotBar >= cndFirst AndAlso mHotBar < cndFirst + cndN Then
						cndRef = mHotBar
						YY = YY + cndLblH * 1.7
					End If
					XX = MarginLeft + 2 * nScale
					For cndP = 0 To 5
						cndMAV = CandleMA(cndRef, cndMAPeriod(cndP))
						sDisplay = "MA" & WStr(cndMAPeriod(cndP)) & ":"
						If cndMAV > 0 Then
							sDisplay = sDisplay & CandleNumText(cndMAV)
						Else
							sDisplay = sDisplay & "-"
						End If
						cndMAW = ScaleX(Canvas.TextWidth(sDisplay)) * 1.3
						DrawText sDisplay, XX, YY, cndMAW, cndLblH * 1.6, This.Font, RGBtoARGB(cndMACol(cndP), 100), cLeft, cTop
						XX = XX + cndMAW + 6 * nScale
					Next
				End If

				'--- The crosshair and the OHLC info of the hot candle
				If mHotBar >= cndFirst AndAlso mHotBar < cndFirst + cndN Then
					cndXC = MarginLeft + PtDistance * (mHotBar - cndFirst + 0.5)
					Canvas.PathStart
					Canvas.PathMoveTo cndXC, TopHeader
					Canvas.PathLineTo cndXC, TopHeader + mHeight
					If m_PT.Y > TopHeader AndAlso m_PT.Y < TopHeader + cndPriceH Then
						Canvas.PathMoveTo MarginLeft, m_PT.Y
						Canvas.PathLineTo MarginLeft + mWidth, m_PT.Y
					End If
					Canvas.StrokePath(RGBtoARGB(FForeColor, 40), mPenWidth, 100)
					Canvas.PathDiscard
					'Price tag of the crosshair
					If m_PT.Y > TopHeader AndAlso m_PT.Y < TopHeader + cndPriceH Then
						sDisplay = CandleNumText(cndVMax - (m_PT.Y - TopHeader) / cndPriceK)
						Canvas.PathStart
						Canvas.PathMoveTo 0, m_PT.Y - cndLblH / 2
						Canvas.PathLineTo MarginLeft - 2 * nScale, m_PT.Y - cndLblH / 2
						Canvas.PathLineTo MarginLeft - 2 * nScale, m_PT.Y + cndLblH / 2
						Canvas.PathLineTo 0, m_PT.Y + cndLblH / 2
						Canvas.PathClose
						Canvas.FillPath(RGBtoARGB(FBackColor, 100), 100)
						Canvas.PathDiscard
						DrawText sDisplay, 0, m_PT.Y - cndLblH / 2, MarginLeft - 8 * nScale, cndLblH, This.Font, lForeColor, cRight, cMiddle
					End If
					'Info line: date, OHLC, change percent and volume
					cndInfo = *m_Candle(mHotBar).CandleDate & "  开:" & Format(m_Candle(mHotBar).OpenPrice, "0.00") & "  高:" & Format(m_Candle(mHotBar).HighPrice, "0.00") & "  低:" & Format(m_Candle(mHotBar).LowPrice, "0.00") & "  收:" & Format(m_Candle(mHotBar).ClosePrice, "0.00") & "  涨跌:" & Format(m_Candle(mHotBar).ChangePercent, "0.00") & "%  量:" & Format(m_Candle(mHotBar).Volume, "#,##0")
					DrawText cndInfo, MarginLeft + 2 * nScale, TopHeader + 2 * nScale, mWidth, cndLblH * 1.6, This.Font, lForeColor, cLeft, cTop
				End If

			End If

		Case CS_GroupedColumn To CS_StackedBarsPercent
			If m_ChartOrientation = CO_Vertical Then
				
				'PT16 = 16 * nScale
				PT16 = (ScaleX(This.ClientWidth) + ScaleY(This.ClientHeight)) * 2.5 / 100
				
				PT24 = 24 * nScale
				mPenWidth = 1 * nScale
				LW = m_LinesWidth * nScale
				lForeColor = RGBtoARGB(FForeColor, 100)
				
				If SerieCount > 1 Then BarSpace = LW * 4
				
				Max = IIf(m_AxisMax <> 0, m_AxisMax, GetMax())
				Min = IIf(m_AxisMin <> 0, m_AxisMin, GetMin())
				
				Canvas.Font = This.Font
				
				If m_AxisXVisible Then
					If cAxisItem Then
						For i = 0 To cAxisItem->Count - 1
							TextWidth = ScaleX(Canvas.TextWidth(cAxisItem->Item(i))) * 1.3
							TextHeight = ScaleY(Canvas.TextHeight(cAxisItem->Item(i))) * 1.3
							If TextWidth > AxisX.Width Then AxisX.Width = TextWidth
							If TextHeight > AxisX.Height Then AxisX.Height = TextHeight
						Next
					End If
					
					If m_AxisAngle <> 0 Then
						With AxisX
							Select Case m_AxisAngle
							Case Is <= 90
								.Height = .Height + m_AxisAngle * (.Width - .Height) / 90
							Case Is < 180
								.Height = .Height + (180 - m_AxisAngle) * (.Width - .Height) / 90
							Case Is < 270
								.Height = .Height + (m_AxisAngle Mod 90) * (.Width - .Height) / 90
							Case Else
								.Height = .Height + (360 - m_AxisAngle) * (.Width - .Height) / 90
							End Select
						End With
					End If
				End If
				
				If m_AxisYVisible Then
					Value = IIf(Len(WStr(Max)) > Len(WStr(Min)), Max, Min)
					sDisplay = Replace(m_LabelsFormats, "{V}", WStr(Value))
					sDisplay = Replace(sDisplay, "{LF}", Chr(10))
					If Len(sDisplay) = 1 Then sDisplay = "0.9"
					AxisY.Width = ScaleX(Canvas.TextWidth(WStr(sDisplay))) * 1.5
					AxisY.Height = ScaleY(Canvas.TextHeight(WStr(sDisplay))) * 1.5
				End If
				
				
				If m_LegendVisible Then
					For i = 0 To SerieCount - 1
						m_Serie(i).TextHeight = ScaleY(Canvas.TextHeight(m_Serie(i).SerieName)) * 1.5
						m_Serie(i).TextWidth = ScaleX(Canvas.TextWidth(m_Serie(i).SerieName)) * 1.5 + m_Serie(i).TextHeight
					Next
				End If
				
				If Len(m_Title) Then
					GetTextSize(m_Title, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
				End If
				
				MarginRight = PT16
				TopHeader = PT16 + TitleSize.Height
				MarginLeft = PT16 + AxisY.Width
				Footer = PT16 + AxisX.Height
				
				mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
				mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer
				
				If m_LegendVisible Then
					ColRow = 1
					Select Case m_LegendAlign
					Case LA_RIGHT, LA_LEFT
						With LabelsRect
							TextWidth = 0
							TextHeight = 0
							For i = 0 To SerieCount - 1
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									.Right = .Right + TextWidth
									ColRow = ColRow + 1
									TextWidth = 0
									TextHeight = 0
								End If
								
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Bottom = .Bottom + m_Serie(i).TextHeight
								
								If TextWidth < m_Serie(i).TextWidth Then
									TextWidth = m_Serie(i).TextWidth '+ PT16
								End If
							Next
							.Right = .Right + TextWidth
							If m_LegendAlign = LA_LEFT Then
								MarginLeft = MarginLeft + .Right
							Else
								MarginRight = MarginRight + .Right
							End If
							mWidth = mWidth - .Right
						End With
						
					Case LA_BOTTOM, LA_TOP
						With LabelsRect
							
							.Bottom = m_Serie(0).TextHeight + PT16 / 2
							TextWidth = 0
							For i = 0 To SerieCount - 1
								If TextWidth + m_Serie(i).TextWidth > mWidth Then
									.Bottom = .Bottom + m_Serie(i).TextHeight
									ColRow = ColRow + 1
									TextWidth = 0
								End If
								TextWidth = TextWidth + m_Serie(i).TextWidth
								.Right = .Right + m_Serie(i).TextWidth
							Next
							If m_LegendAlign = LA_TOP Then
								TopHeader = TopHeader + .Bottom
							End If
							mHeight = mHeight - .Bottom
						End With
					End Select
				End If
				
				If cAxisItem AndAlso cAxisItem->Count Then
					AxisDistance = (mWidth - mPenWidth) / cAxisItem->Count
				End If
				
				If SerieCount > 0 Then
					PtDistance = (mWidth - mPenWidth) / m_Serie(0).Values->Count
				End If
				
				If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
					BarWidth = (PtDistance / 2)
				Else
					BarWidth = (PtDistance / (SerieCount + 0.5))
				End If
				
				LineSpace = BarWidth * 20 / 100
				NumDecim = 1
				
				If m_AxisMin Then forLines = m_AxisMin
				If m_AxisMax Then toLines = m_AxisMax
				
				If m_ChartStyle = CS_StackedBarsPercent Then
					iStep = 10
					If Max > 0 Then toLines = 100
					If Min < 0 Then forLines = -100
					Do
						RangeHeight = (mHeight / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
						
						If RangeHeight < AxisY.Height Then
							Select Case iStep
							Case Is = 10: iStep = 20
							Case Is = 20: iStep = 50
							Case Is = 50: iStep = 100: Exit Do
							End Select
						Else
							Exit Do
						End If
					Loop
				Else
					nVal = Max + Abs(Min)
					
					Do While nVal > 9.5
						nVal = nVal / 9.99
						NumDecim = NumDecim * 10
					Loop
					
					Select Case nVal
					Case 0 To 1.999999
						iStep = 0.2
					Case 2 To 4.799999
						iStep = 0.5
					Case 4.8 To 9.599999
						iStep = 1
					End Select
					
					Dim nDec As Single
					nDec = 1
					Do
						If nDec * iStep * NumDecim > IIf(Max > Abs(Min), Max, Abs(Min)) * 3 Then Exit Do
						
						If Max > 0 Then
							If m_AxisMax = 0 Then
								toLines = CInt((Max / NumDecim + iStep) / iStep) * (iStep * NumDecim)
							End If
						End If
						
						If Min < 0 Then
							If m_AxisMin = 0 Then
								forLines = CInt((Min / (iStep * NumDecim)) - 1) * (iStep * NumDecim)
							End If
						End If
						
						RangeHeight = (mHeight / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
						
						Exit Do
						If RangeHeight < AxisY.Height Then
							
							
							Select Case iStep
							Case Is = 0.2 * nDec: iStep = 0.5 * nDec
							Case Is = 0.5 * nDec: iStep = 1 * nDec
							Case Is = 1 * nDec: nDec = nDec * 10: iStep = 0.2 * nDec
							End Select
						Else
							Exit Do
						End If
					Loop
				End If
				
				Dim RectF_ As RectF
				With RectF_
					.Width = ScaleX(This.ClientWidth) - 1 * nScale
					.Height = ScaleY(This.ClientHeight) - 1 * nScale
				End With
				
				RoundRect RectF_, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity
				
				'    'Background
				'    If m_BackColorOpacity > 0 Then
				'        GdipCreateSolidFill RGBtoARGB(m_BackColor, m_BackColorOpacity), hBrush
				'        GdipFillRectangleI hGraphics, hBrush, 0, 0, This.ClientWidth, This.ClientHeight
				'        GdipDeleteBrush hBrush
				'    End If
				'
				'    'Border
				'    If m_Border Then
				'        Call GdipCreatePen1(RGBtoARGB(m_BorderColor, 50), mPenWidth, &H2, hPen)
				'        GdipDrawRectangleI hGraphics, hPen, mPenWidth / 2, mPenWidth / 2, This.ClientWidth - mPenWidth, This.ClientHeight - mPenWidth
				'        GdipDeletePen hPen
				'    End If
				
				'HORIZONTAL LINES AND vertical axis
				#ifdef __USE_GTK__
					Var PenColor = RGBtoARGB(m_LinesColor, 100)
					cairo_set_line_width(cr, mPenWidth)
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					Var PenColor = RGBtoARGB(m_LinesColor, 100)
					mcairo_set_line_width(cr, mPenWidth)
				#elseif defined(__USE_WINAPI__)
					GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), mPenWidth, &H2, @hPen)
				#endif
				
				YY = TopHeader + mHeight
				yRange = forLines
				
				If toLines = 0 And forLines = 0 Then toLines = 1
				RangeHeight = (mHeight / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
				ZeroPoint = TopHeader + mHeight - RangeHeight * (Abs(forLines) / (iStep * NumDecim))
				
				For i = forLines / (iStep * NumDecim) To toLines / (iStep * NumDecim)
					If m_HorizontalLines Then
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							cairo_move_to(cr, MarginLeft, YY)
							cairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, YY)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							mcairo_move_to(cr, MarginLeft, YY)
							mcairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, YY)
						#elseif defined(__USE_WINAPI__)
							GdipDrawLine hGraphics, hPen, MarginLeft, YY, ScaleX(This.ClientWidth) - MarginRight - mPenWidth, YY
						#endif
					End If
					
					If m_AxisYVisible Then
						sDisplay = Replace(m_LabelsFormats, "{V}", WStr(yRange))
						sDisplay = Replace(sDisplay, "{LF}", Chr(10))
						DrawText sDisplay, 0, YY - RangeHeight / 2, MarginLeft - 8 * nScale, RangeHeight, This.Font, lForeColor, cRight, cMiddle
					End If
					YY = YY - RangeHeight
					yRange = yRange + (iStep * NumDecim) 'CLng(iStep * NumDecim)
				Next
				
				If m_VerticalLines And SerieCount > 0 Then
					For i = 0 To m_Serie(0).Values->Count - 1
						XX = MarginLeft + PtDistance * i
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							cairo_move_to(cr, XX, TopHeader)
							cairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							mcairo_move_to(cr, XX, TopHeader)
							mcairo_line_to(cr, XX, TopHeader + mHeight + 4 * nScale)
						#elseif defined(__USE_WINAPI__)
							GdipDrawLine hGraphics, hPen, XX, TopHeader, XX, TopHeader + mHeight + 4 * nScale
						#endif
					Next
				End If
				
				#ifdef __USE_WINAPI__
					GdipDeletePen hPen
				#endif
				
				If ((m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent)) And SerieCount > 0 Then
					ReDim LastPositive(m_Serie(0).Values->Count - 1)
					ReDim LastNegative(m_Serie(0).Values->Count - 1)
					For i = 0 To m_Serie(0).Values->Count - 1
						LastPositive(i) = ZeroPoint
						LastNegative(i) = ZeroPoint
					Next
				End If
				
				For i = 0 To SerieCount - 1
					'Calculo
					ReDim (m_Serie(i).Rects)(m_Serie(i).Values->Count - 1)
					If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
						
						If m_ChartStyle = CS_StackedBarsPercent Then
							For j = 0 To m_Serie(i).Values->Count - 1
								Max = SumSerieValues(j, True) ' + 1
								Value = m_Serie(i).Values->Item(j) ' + 1
								
								With m_Serie(i).Rects(j)
									.Left = MarginLeft + PtDistance * j + BarWidth / 2
									
									If Value >= 0 Then
										.Bottom = (Value * (ZeroPoint - TopHeader) / Max)
										.Top = LastPositive(j) - .Bottom
										LastPositive(j) = .Top
									Else
										.Top = LastNegative(j)
										.Bottom = (Abs(Value) * (TopHeader + mHeight - ZeroPoint) / Max)
										LastNegative(j) = .Top + .Bottom
									End If
									
									.Right = BarWidth
								End With
								
							Next
						Else
							
							For j = 0 To m_Serie(i).Values->Count - 1
								Value = m_Serie(i).Values->Item(j) ' + 1
								
								With m_Serie(i).Rects(j)
									.Left = MarginLeft + PtDistance * j + BarWidth / 2
									If Value >= 0 Then
										.Bottom = (Value * (Max * (ZeroPoint - TopHeader) / toLines) / Max)
										.Top = LastPositive(j) - .Bottom
										LastPositive(j) = .Top
									Else
										.Top = LastNegative(j)
										.Bottom = (Value * (Min * (TopHeader + mHeight - ZeroPoint) / forLines) / Min)
										LastNegative(j) = .Top + .Bottom
									End If
									.Right = BarWidth
								End With
							Next
						End If
					Else
						For j = 0 To m_Serie(i).Values->Count - 1
							Value = m_Serie(i).Values->Item(j) ' + 1
							With m_Serie(i).Rects(j)
								.Left = MarginLeft + PtDistance * j + BarWidth / 4 + BarWidth * i + BarSpace / 2
								If Value >= 0 Then
									.Top = ZeroPoint - (Value * (ZeroPoint - TopHeader) / toLines)
									.Bottom = ZeroPoint - .Top
								Else
									.Top = ZeroPoint
									.Bottom = (Value * (TopHeader + mHeight - ZeroPoint) / forLines)
								End If
								.Right = BarWidth - BarSpace
							End With
						Next
					End If
					
					
					With RectL_
						.Top = TopHeader
						.Right = ScaleX(This.ClientWidth)
						.Bottom = ScaleY(This.ClientHeight)
					End With
					
					For j = 0 To UBound(m_Serie(i).Rects)
						
						If Not m_Serie(i).CustomColors = 0 Then
							lColor = m_Serie(i).CustomColors->Item(j) ' + 1
						Else
							lColor = m_Serie(i).SerieColor
						End If
						
						Dim As ULong PenColor
						If i = mHotSerie And (mHotBar = j Or mHotBar = -1) Then
							#ifdef __USE_GTK__
								PenColor = RGBtoARGB(lColor, 100)
								cairo_set_line_width(cr, LW * 2)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								PenColor = RGBtoARGB(lColor, 100)
								mcairo_set_line_width(cr, LW * 2)
							#elseif defined(__USE_WINAPI__)
								GdipCreatePen1 RGBtoARGB(lColor, 100), LW * 2, &H2, @hPen
							#endif
							lColor = ShiftColor(lColor, clWhite, 90)
						Else
							#ifdef __USE_GTK__
								PenColor = RGBtoARGB(lColor, 100)
								cairo_set_line_width(cr, LW)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								PenColor = RGBtoARGB(lColor, 100)
								mcairo_set_line_width(cr, LW)
							#elseif defined(__USE_WINAPI__)
								GdipCreatePen1 RGBtoARGB(lColor, 100), LW, &H2, @hPen
							#endif
						End If
						
						Dim As ULong BrushColor
						If m_FillGradient Then
							#ifdef __USE_GTK__
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WINAPI__)
								GdipCreateLineBrushFromRectWithAngleI Cast(GpRect Ptr, @RectL_), RGBtoARGB(lColor, m_FillOpacity), RGBtoARGB(clWhite, IIf(m_FillOpacity < 100, 0, 100)), 90, 0, WrapModeTile, Cast(GpLineGradient Ptr Ptr, @hBrush)
							#endif
						Else
							#ifdef __USE_GTK__
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(lColor, m_FillOpacity), Cast(GpSolidFill Ptr Ptr, @hBrush)
							#endif
						End If
						
						With m_Serie(i).Rects(j)
							#ifdef __USE_GTK__
								cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), m_FillOpacity / 100)
								cairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								cairo_fill(cr)
								cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
								cairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								cairo_stroke(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), m_FillOpacity / 100)
								mcairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								mcairo_fill(cr)
								mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
								mcairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								mcairo_stroke(cr)
							#elseif defined(__USE_WINAPI__)
								GdipFillRectangleI hGraphics, hBrush, .Left, .Top, .Right, .Bottom
								GdipDrawRectangleI hGraphics, hPen, .Left, .Top, .Right, .Bottom
							#endif
						End With
						
						#ifdef __USE_WINAPI__
							GdipDeleteBrush hBrush
							GdipDeletePen hPen
						#endif
					Next
					
					
					If m_LegendVisible Then
						Select Case m_LegendAlign
						Case LA_RIGHT, LA_LEFT
							With LabelsRect
								TextWidth = 0
								
								If .Left = 0 Then
									TextHeight = 0
									If m_LegendAlign = LA_LEFT Then
										.Left = PT16
									Else
										.Left = MarginLeft + mWidth + PT16
									End If
									If ColRow = 1 Then
										.Top = TopHeader + mHeight / 2 - .Bottom / 2
									Else
										.Top = TopHeader
									End If
								End If
								
								If TextWidth < m_Serie(i).TextWidth Then
									TextWidth = m_Serie(i).TextWidth '+ PT16
								End If
								
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									If i > 0 Then .Left = .Left + TextWidth
									.Top = TopHeader
									TextHeight = 0
								End If
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								
								#ifdef __USE_GTK__
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush hBrush
								#endif
								
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Top = .Top + m_Serie(i).TextHeight
								
							End With
							
						Case LA_BOTTOM, LA_TOP
							With LabelsRect
								If .Left = 0 Then
									If ColRow = 1 Then
										.Left = MarginLeft + mWidth / 2 - .Right / 2
									Else
										.Left = MarginLeft
									End If
									If m_LegendAlign = LA_TOP Then
										.Top = PT16 + TitleSize.Height
									Else
										.Top = TopHeader + mHeight + TitleSize.Height + PT16 / 2
									End If
								End If
								
								If .Left + m_Serie(i).TextWidth - MarginLeft > mWidth Then
									.Left = MarginLeft
									.Top = .Top + m_Serie(i).TextHeight
								End If
								
								#ifdef __USE_GTK__
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush hBrush
								#endif
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								.Left = .Left + m_Serie(i).TextWidth '+ m_Serie(i).TextHeight / 1.5
							End With
						End Select
					End If
					
				Next
				
				
				If m_LabelsVisible Then
					For i = 0 To SerieCount - 1
						For j = 0 To m_Serie(i).Values->Count - 1
							mRect = m_Serie(i).Rects(j)
							With mRect
								sDisplay = Replace(m_LabelsFormats, "{V}", FormatLabel(m_Serie(i).Values->Item(j), m_LabelsFormat)) ' + 1
								sDisplay = Replace(sDisplay, "{LF}", Chr(10))
								TextHeight = ScaleY(Canvas.TextHeight(sDisplay)) * 1.3
								TextWidth = ScaleX(Canvas.TextWidth(sDisplay)) * 1.5
								If (TextHeight > .Bottom Or m_LabelsPositions = LP_Outside) And m_ChartStyle = CS_GroupedColumn Then
									.Top = .Top - TextHeight
									.Bottom = TextHeight
									lColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								Else
									If Not m_Serie(i).CustomColors = 0 Then
										lColor = m_Serie(i).CustomColors->Item(j)
									Else
										lColor = FForeColor
									End If
									If IsDarkColor(lColor) Then
										lColor = RGBtoARGB(clWhite, 100)
									Else
										lColor = RGBtoARGB(clBlack, 100)
									End If
								End If
								
								If TextWidth > .Right Then
									.Left = .Left + .Right / 2 - TextWidth / 2
									.Right = TextWidth
								End If
								
								
								DrawText sDisplay, .Left, .Top, .Right, .Bottom, This.Font, lColor, cCenter, m_LabelsAlignments
							End With
						Next
					Next
				End If
				
				'a line to overlap the base of the rectangle
				
				#ifdef __USE_GTK__
					Var PenColor1 = RGBtoARGB(m_LinesColor, 100)
					cairo_set_line_width(cr, LW)
					cairo_set_source_rgb(cr, GetRedD(PenColor1), GetGreenD(PenColor1), GetBlueD(PenColor1))
					cairo_move_to(cr, MarginLeft, ZeroPoint)
					cairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, ZeroPoint)
					cairo_stroke(cr)
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					Var PenColor1 = RGBtoARGB(m_LinesColor, 100)
					mcairo_set_line_width(cr, LW)
					mcairo_set_source_rgb(cr, GetRedD(PenColor1), GetGreenD(PenColor1), GetBlueD(PenColor1))
					mcairo_move_to(cr, MarginLeft, ZeroPoint)
					mcairo_line_to(cr, This.ClientWidth - MarginRight - mPenWidth, ZeroPoint)
					mcairo_stroke(cr)
				#elseif defined(__USE_WINAPI__)
					GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), LW, &H2, @hPen)
					GdipDrawLine hGraphics, hPen, MarginLeft, ZeroPoint, ScaleX(This.ClientWidth) - MarginRight - mPenWidth, ZeroPoint
					GdipDeletePen hPen
				#endif
				
				'*-
				'Horizontal Axis
				If m_AxisXVisible Then
					If cAxisItem Then
						For i = 0 To cAxisItem->Count - 1
							XX = MarginLeft + AxisDistance * (i) ' - 1
							DrawText cAxisItem->Item(i), XX, TopHeader + mHeight, AxisDistance, Footer, This.Font, lForeColor, m_AxisAlign, cMiddle, m_WordWrap, m_AxisAngle
						Next
					End If
				End If
				
			Else
				
				'PT16 = 16 * nScale
				PT16 = (ScaleX(This.ClientWidth) + ScaleY(This.ClientHeight)) * 2.5 / 100
				
				PT24 = 24 * nScale
				mPenWidth = 1 * nScale
				LW = m_LinesWidth * nScale
				lForeColor = RGBtoARGB(FForeColor, 100)
				If SerieCount > 1 Then BarSpace = LW * 4
				
				Max = IIf(m_AxisMax <> 0, m_AxisMax, GetMax())
				Min = IIf(m_AxisMin <> 0, m_AxisMin, GetMin())
				
				Canvas.Font = This.Font
				
				If m_AxisYVisible Then
					If cAxisItem Then
						For i = 0 To cAxisItem->Count - 1
							TextWidth = ScaleX(Canvas.TextWidth(cAxisItem->Item(i))) * 1.3
							TextHeight = ScaleY(Canvas.TextHeight(cAxisItem->Item(i))) * 1.5
							If TextWidth > AxisY.Width Then AxisY.Width = TextWidth
							If TextHeight > AxisY.Height Then AxisY.Height = TextHeight
						Next
					End If
					
					If m_AxisAngle <> 0 Then
						With AxisY
							Select Case m_AxisAngle
							Case Is <= 90
								.Width = .Width + m_AxisAngle * (.Height - .Width) / 90
							Case Is < 180
								.Width = .Width + (180 - m_AxisAngle) * (.Height - .Width) / 90
							Case Is < 270
								.Width = .Width + (m_AxisAngle Mod 90) * (.Height - .Width) / 90
							Case Else
								.Width = .Width + (360 - m_AxisAngle) * (.Height - .Width) / 90
							End Select
						End With
					End If
				End If
				
				If m_AxisXVisible Then
					Value = IIf(Len(WStr(Max)) > Len(WStr(Min)), Max, Min)
					sDisplay = Replace(m_LabelsFormats, "{V}", WStr(Value))
					sDisplay = Replace(sDisplay, "{LF}", Chr(10))
					AxisX.Width = ScaleX(Canvas.TextWidth(WStr(sDisplay))) * 1.5
					AxisX.Height = ScaleY(Canvas.TextHeight(WStr(sDisplay))) * 1.5
				End If
				
				If m_LegendVisible Then
					For i = 0 To SerieCount - 1
						m_Serie(i).TextHeight = ScaleX(Canvas.TextHeight(m_Serie(i).SerieName)) * 1.5
						m_Serie(i).TextWidth = ScaleY(Canvas.TextWidth(m_Serie(i).SerieName)) * 1.5 + m_Serie(i).TextHeight
					Next
				End If
				
				If Len(m_Title) Then
					GetTextSize(m_Title, ScaleX(This.ClientWidth), 0, m_TitleFont, True, TitleSize)
				End If
				
				MarginRight = PT16
				TopHeader = PT16 + TitleSize.Height
				MarginLeft = PT16 + AxisY.Width
				Footer = PT16 + AxisX.Height
				
				mWidth = ScaleX(This.ClientWidth) - MarginLeft - MarginRight
				mHeight = ScaleY(This.ClientHeight) - TopHeader - Footer
				
				If m_LegendVisible Then
					ColRow = 1
					Select Case m_LegendAlign
					Case LA_RIGHT, LA_LEFT
						With LabelsRect
							TextWidth = 0
							TextHeight = 0
							For i = 0 To SerieCount - 1
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									.Right = .Right + TextWidth
									ColRow = ColRow + 1
									TextWidth = 0
									TextHeight = 0
								End If
								
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Bottom = .Bottom + m_Serie(i).TextHeight
								
								If TextWidth < m_Serie(i).TextWidth Then
									TextWidth = m_Serie(i).TextWidth '+ PT16
								End If
							Next
							.Right = .Right + TextWidth
							If m_LegendAlign = LA_LEFT Then
								MarginLeft = MarginLeft + .Right
							Else
								MarginRight = MarginRight + .Right
							End If
							mWidth = mWidth - .Right
						End With
						
					Case LA_BOTTOM, LA_TOP
						With LabelsRect
							
							.Bottom = m_Serie(0).TextHeight + PT16 / 2
							TextWidth = 0
							For i = 0 To SerieCount - 1
								If TextWidth + m_Serie(i).TextWidth > mWidth Then
									.Bottom = .Bottom + m_Serie(i).TextHeight
									ColRow = ColRow + 1
									TextWidth = 0
								End If
								TextWidth = TextWidth + m_Serie(i).TextWidth
								.Right = .Right + m_Serie(i).TextWidth
							Next
							If m_LegendAlign = LA_TOP Then
								TopHeader = TopHeader + .Bottom
							End If
							mHeight = mHeight - .Bottom
						End With
					End Select
				End If
				
				If cAxisItem AndAlso cAxisItem->Count Then
					AxisDistance = (mHeight - mPenWidth) / cAxisItem->Count
				End If
				
				If SerieCount > 0 Then
					PtDistance = (mHeight - mPenWidth) / m_Serie(0).Values->Count
				End If
				
				If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
					BarWidth = (PtDistance / 2)
				Else
					BarWidth = (PtDistance / (SerieCount + 0.5))
				End If
				
				LineSpace = BarWidth * 20 / 100
				NumDecim = 1
				
				If m_AxisMin Then forLines = m_AxisMin
				If m_AxisMax Then toLines = m_AxisMax
				
				If m_ChartStyle = CS_StackedBarsPercent Then
					iStep = 10
					
					If Max > 0 Then toLines = 100
					If Min < 0 Then forLines = -100
					Do
						RangeHeight = (mWidth / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
						If RangeHeight < AxisX.Width Then
							Select Case iStep
							Case Is = 10: iStep = 20
							Case Is = 20: iStep = 50
							Case Is = 50: iStep = 100: Exit Do
							End Select
						Else
							Exit Do
						End If
					Loop
				Else
					nVal = Max + Abs(Min)
					
					Do While nVal > 9.5
						nVal = nVal / 9.99
						NumDecim = NumDecim * 10
					Loop
					
					Select Case nVal
					Case 0 To 1.999999
						iStep = 0.2
					Case 2 To 4.799999
						iStep = 0.5
					Case 4.8 To 9.599999
						iStep = 1
					End Select
					
					Dim nDec As Single
					nDec = 1
					Do
						If nDec * iStep * NumDecim > IIf(Max > Abs(Min), Max, Abs(Min)) Then Exit Do
						
						If Max > 0 Then
							If m_AxisMax = 0 Then
								toLines = CInt((Max / NumDecim + iStep) / iStep) * (iStep * NumDecim)
							End If
						End If
						
						If Min < 0 Then
							If m_AxisMin = 0 Then
								forLines = CInt((Min / (iStep * NumDecim)) - 1) * (iStep * NumDecim)
							End If
						End If
						
						RangeHeight = (mWidth / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
						
						Exit Do
						
						If RangeHeight < AxisX.Width Then
							
							
							Select Case iStep
							Case Is = 0.2 * nDec: iStep = 0.5 * nDec
							Case Is = 0.5 * nDec: iStep = 1 * nDec
							Case Is = 1 * nDec: nDec = nDec * 10: iStep = 0.2 * nDec
							End Select
						Else
							Exit Do
						End If
					Loop
					
				End If
				
				Dim RectF_ As RectF
				With RectF_
					.Width = ScaleX(This.ClientWidth) - 1 * nScale
					.Height = ScaleY(This.ClientHeight) - 1 * nScale
				End With
				RoundRect RectF_, RGBtoARGB(FBackColor, m_BackColorOpacity), RGBtoARGB(m_BorderColor, 100), m_BorderRound * nScale, m_Border, m_BackColorOpacity
				
				'     'Background
				'     If m_BackColorOpacity > 0 Then
				'         GdipCreateSolidFill RGBtoARGB(m_BackColor, m_BackColorOpacity), hBrush
				'         GdipFillRectangleI hGraphics, hBrush, 0, 0, This.ClientWidth, This.ClientHeight
				'         GdipDeleteBrush hBrush
				'     End If
				'
				'     'Border
				'     If m_Border Then
				'         Call GdipCreatePen1(RGBtoARGB(m_LinesColor, 50), mPenWidth, &H2, hPen)
				'         GdipDrawRectangleI hGraphics, hPen, mPenWidth / 2, mPenWidth / 2, This.ClientWidth - mPenWidth, This.ClientHeight - mPenWidth
				'         GdipDeletePen hPen
				'     End If
				
				'vertical LINES AND vertical axis
				#ifdef __USE_GTK__
					Var PenColor = RGBtoARGB(m_LinesColor, 100)
					cairo_set_line_width(cr, mPenWidth)
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					Var PenColor = RGBtoARGB(m_LinesColor, 100)
					mcairo_set_line_width(cr, mPenWidth)
				#elseif defined(__USE_WINAPI__)
					GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), mPenWidth, &H2, @hPen)
				#endif
				
				YY = TopHeader + mHeight
				XX = MarginLeft
				yRange = forLines
				If toLines = 0 And forLines = 0 Then toLines = 1
				
				RangeHeight = (mWidth / ((toLines + Abs(forLines)) / (iStep * NumDecim)))
				
				ZeroPoint = MarginLeft + RangeHeight * (Abs(forLines) / (iStep * NumDecim))
				
				Dim LabelStep As Integer
				LabelStep = 1
				Do While (AxisX.Width / LabelStep) > RangeHeight * 1.1
					LabelStep = LabelStep + 1
					If LabelStep > 50 Then Exit Do
				Loop
				Dim LineIdx As Integer = 0
				For i = forLines / (iStep * NumDecim) To toLines / (iStep * NumDecim)
					If m_VerticalLines Then
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							cairo_move_to(cr, XX, TopHeader)
							cairo_line_to(cr, XX, TopHeader + mHeight - mPenWidth)
							cairo_stroke(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							mcairo_move_to(cr, XX, TopHeader)
							mcairo_line_to(cr, XX, TopHeader + mHeight - mPenWidth)
							mcairo_stroke(cr)
						#elseif defined(__USE_WINAPI__)
							GdipDrawLine hGraphics, hPen, XX, TopHeader, XX, TopHeader + mHeight - mPenWidth
						#endif
					End If
					
					If m_AxisXVisible Then
						If LineIdx Mod LabelStep = 0 Then
							sDisplay = Replace(m_LabelsFormats, "{V}", WStr(yRange))
							sDisplay = Replace(sDisplay, "{LF}", Chr(10))
							Var LblW = IIf(RangeHeight > AxisX.Width, RangeHeight, AxisX.Width)
							DrawText sDisplay, XX - LblW / 2, YY + 8 * nScale, LblW, Footer, This.Font, lForeColor, cCenter, cTop
							'DrawText hGraphics, sDisplay, 0, Yy - RangeHeight / 2, MarginLeft - 8 * nScale, RangeHeight, This.Font, lForeColor, cRight, cMiddle
						End If
					End If
					LineIdx = LineIdx + 1
					XX = XX + RangeHeight
					yRange = yRange + CLng(iStep * NumDecim)
				Next
				
				
				If m_HorizontalLines And SerieCount > 0 Then
					For i = 0 To m_Serie(0).Values->Count
						YY = TopHeader + PtDistance * i
						#ifdef __USE_GTK__
							cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							cairo_move_to(cr, MarginLeft, YY)
							cairo_line_to(cr, MarginLeft + mWidth, YY)
							cairo_stroke(cr)
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
							mcairo_move_to(cr, MarginLeft, YY)
							mcairo_line_to(cr, MarginLeft + mWidth, YY)
							mcairo_stroke(cr)
						#elseif defined(__USE_WINAPI__)
							GdipDrawLine hGraphics, hPen, MarginLeft, YY, MarginLeft + mWidth, YY
						#endif
					Next
				End If
				
				#ifdef __USE_WINAPI__
					GdipDeletePen hPen
				#endif
				
				If ((m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent)) And SerieCount > 0 Then
					ReDim LastPositive(m_Serie(0).Values->Count - 1)
					ReDim LastNegative(m_Serie(0).Values->Count - 1)
					For i = 0 To m_Serie(0).Values->Count - 1
						LastPositive(i) = ZeroPoint
						LastNegative(i) = ZeroPoint
					Next
				End If
				
				For i = 0 To SerieCount - 1
					'Calculo
					ReDim (m_Serie(i).Rects)(m_Serie(i).Values->Count - 1)
					If (m_ChartStyle = CS_StackedBars) Or (m_ChartStyle = CS_StackedBarsPercent) Then
						
						If m_ChartStyle = CS_StackedBarsPercent Then
							For j = 0 To m_Serie(i).Values->Count - 1
								Max = This.SumSerieValues(j, True) ' + 1
								Value = m_Serie(i).Values->Item(j) ' + 1
								
								With m_Serie(i).Rects(j)
									.Top = TopHeader + PtDistance * j + BarWidth / 2
									
									If Value >= 0 Then
										.Left = LastPositive(j)
										.Right = (Value * (MarginLeft + mWidth - ZeroPoint) / Max)
										
										LastPositive(j) = .Left + .Right
									Else
										.Right = (Abs(Value) * (ZeroPoint - MarginLeft) / Max)
										.Left = LastNegative(j) - .Right
										LastNegative(j) = .Left
									End If
									
									.Bottom = BarWidth
								End With
								
							Next
						Else
							
							For j = 0 To m_Serie(i).Values->Count - 1
								Value = m_Serie(i).Values->Item(j) ' + 1
								
								With m_Serie(i).Rects(j)
									.Top = TopHeader + PtDistance * j + BarWidth / 2
									
									If Value >= 0 Then
										.Left = LastPositive(j)
										.Right = (Value * (Max * (MarginLeft + mWidth - ZeroPoint) / toLines) / Max)
										LastPositive(j) = .Left + .Right
										
									Else
										.Right = (Value * (Min * (ZeroPoint - MarginLeft) / forLines) / Min)
										.Left = LastNegative(j) - .Right
										LastNegative(j) = .Left
										
									End If
									
									.Bottom = BarWidth
								End With
							Next
						End If
					Else
						For j = 0 To m_Serie(i).Values->Count - 1
							Value = m_Serie(i).Values->Item(j) ' + 1
							
							With m_Serie(i).Rects(j)
								.Top = TopHeader + PtDistance * j + BarWidth / 4 + BarSpace / 2 + BarWidth * i
								If Value >= 0 Then
									.Left = ZeroPoint
									.Right = (Value * (MarginLeft + mWidth - ZeroPoint) / toLines)
								Else
									.Left = ZeroPoint - (Value * (ZeroPoint - MarginLeft) / forLines)
									.Right = ZeroPoint - .Left
								End If
								.Bottom = BarWidth - BarSpace
							End With
						Next
					End If
					
					With RectL_
						.Top = TopHeader
						.Right = ScaleX(This.ClientWidth) - MarginRight
						.Bottom = ScaleY(This.ClientHeight)
					End With
					
					For j = 0 To UBound(m_Serie(i).Rects)
						
						If Not m_Serie(i).CustomColors = 0 Then
							lColor = m_Serie(i).CustomColors->Item(j) ' + 1
						Else
							lColor = m_Serie(i).SerieColor
						End If
						
						Dim As ULong PenColor
						If i = mHotSerie And (mHotBar = j Or mHotBar = -1) Then
							#ifdef __USE_GTK__
								PenColor = RGBtoARGB(lColor, 100)
								cairo_set_line_width(cr, LW * 2)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								PenColor = RGBtoARGB(lColor, 100)
								mcairo_set_line_width(cr, LW * 2)
							#elseif defined(__USE_WINAPI__)
								GdipCreatePen1 RGBtoARGB(lColor, 100), LW * 2, &H2, @hPen
							#endif
							lColor = ShiftColor(lColor, clWhite, 90)
						Else
							#ifdef __USE_GTK__
								PenColor = RGBtoARGB(lColor, 100)
								cairo_set_line_width(cr, LW)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								PenColor = RGBtoARGB(lColor, 100)
								mcairo_set_line_width(cr, LW)
							#elseif defined(__USE_WINAPI__)
								GdipCreatePen1 RGBtoARGB(lColor, 100), LW, &H2, @hPen
							#endif
						End If
						
						Dim As ULong BrushColor
						If m_FillGradient Then
							#ifdef __USE_GTK__
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WINAPI__)
								GdipCreateLineBrushFromRectWithAngleI Cast(GpRect Ptr, @RectL_), RGBtoARGB(lColor, m_FillOpacity), RGBtoARGB(clWhite, IIf(m_FillOpacity < 100, 0, 100)), 180, 0, WrapModeTile, Cast(GpLineGradient Ptr Ptr, hBrush)
							#endif
						Else
							#ifdef __USE_GTK__
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								BrushColor = RGBtoARGB(lColor, m_FillOpacity)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(lColor, m_FillOpacity), Cast(GpSolidFill Ptr Ptr, @hBrush)
							#endif
						End If
						
						With m_Serie(i).Rects(j)
							#ifdef __USE_GTK__
								cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), m_FillOpacity / 100)
								cairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								cairo_fill(cr)
								cairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
								cairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								cairo_stroke(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), m_FillOpacity / 100)
								mcairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								mcairo_fill(cr)
								mcairo_set_source_rgb(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor))
								mcairo_rectangle(cr, .Left, .Top, .Right, .Bottom)
								mcairo_stroke(cr)
							#elseif defined(__USE_WINAPI__)
								GdipFillRectangleI hGraphics, hBrush, .Left, .Top, .Right, .Bottom
								GdipDrawRectangleI hGraphics, hPen, .Left, .Top, .Right, .Bottom
							#endif
						End With
						
						#ifdef __USE_WINAPI__
							GdipDeleteBrush hBrush
							GdipDeletePen hPen
						#endif
					Next
					
					If m_LegendVisible Then
						Select Case m_LegendAlign
						Case LA_RIGHT, LA_LEFT
							With LabelsRect
								TextWidth = 0
								
								If .Left = 0 Then
									TextHeight = 0
									If m_LegendAlign = LA_LEFT Then
										.Left = PT16
									Else
										.Left = MarginLeft + mWidth + PT16
									End If
									If ColRow = 1 Then
										.Top = TopHeader + mHeight / 2 - .Bottom / 2
									Else
										.Top = TopHeader
									End If
								End If
								
								If TextWidth < m_Serie(i).TextWidth Then
									TextWidth = m_Serie(i).TextWidth '+ PT16
								End If
								
								If TextHeight + m_Serie(i).TextHeight > mHeight Then
									If i > 0 Then .Left = .Left + TextWidth
									.Top = TopHeader
									TextHeight = 0
								End If
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								
								#ifdef __USE_GTK__
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
									GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush hBrush
								#endif
								
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								TextHeight = TextHeight + m_Serie(i).TextHeight
								.Top = .Top + m_Serie(i).TextHeight
								
							End With
							
						Case LA_BOTTOM, LA_TOP
							With LabelsRect
								If .Left = 0 Then
									If ColRow = 1 Then
										.Left = MarginLeft + mWidth / 2 - .Right / 2
									Else
										.Left = MarginLeft
									End If
									If m_LegendAlign = LA_TOP Then
										.Top = PT16 + TitleSize.Height
									Else
										.Top = TopHeader + mHeight + TitleSize.Height + PT16 / 2
									End If
								End If
								
								If .Left + m_Serie(i).TextWidth - MarginLeft > mWidth Then
									.Left = MarginLeft
									.Top = .Top + m_Serie(i).TextHeight
								End If
								
								#ifdef __USE_GTK__
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									cairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									cairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									cairo_fill(cr)
								#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
									Var BrushColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
									mcairo_set_source_rgb(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor))
									mcairo_rectangle(cr, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2)
									mcairo_fill(cr)
								#elseif defined(__USE_WINAPI__)
									GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, hBrush)
									GdipFillRectangleI hGraphics, hBrush, .Left, .Top + m_Serie(i).TextHeight / 4, m_Serie(i).TextHeight / 2, m_Serie(i).TextHeight / 2
									GdipDeleteBrush hBrush
								#endif
								m_Serie(i).LegendRect.Left = .Left
								m_Serie(i).LegendRect.Top = .Top
								m_Serie(i).LegendRect.Right = m_Serie(i).TextWidth
								m_Serie(i).LegendRect.Bottom = m_Serie(i).TextHeight
								
								DrawText m_Serie(i).SerieName, .Left + m_Serie(i).TextHeight / 1.5, .Top, m_Serie(i).TextWidth, m_Serie(i).TextHeight, This.Font, lForeColor, cLeft, cMiddle
								.Left = .Left + m_Serie(i).TextWidth '+ m_Serie(i).TextHeight / 1.5
							End With
						End Select
					End If
					
				Next
				
				If m_LabelsVisible Then
					For i = 0 To SerieCount - 1
						For j = 0 To m_Serie(i).Values->Count - 1
							mRect = m_Serie(i).Rects(j)
							With mRect
								sDisplay = Replace(m_LabelsFormats, "{V}", FormatLabel(m_Serie(i).Values->Item(j), m_LabelsFormat)) ' + 1
								sDisplay = Replace(sDisplay, "{LF}", Chr(10))
								TextHeight = ScaleX(Canvas.TextHeight(sDisplay)) * 1.3
								TextWidth = ScaleY(Canvas.TextWidth(sDisplay)) * 1.5
								If (TextWidth > .Right Or m_LabelsPositions = LP_Outside) And m_ChartStyle = CS_GroupedColumn Then
									.Left = .Left + .Right + PT16 / 10
									.Right = TextWidth
									lColor = RGBtoARGB(m_Serie(i).SerieColor, 100)
								Else
									If Not m_Serie(i).CustomColors = 0 Then
										lColor = m_Serie(i).CustomColors->Item(j)
									Else
										lColor = FForeColor
									End If
									If IsDarkColor(lColor) Then
										lColor = RGBtoARGB(clWhite, 100)
									Else
										lColor = RGBtoARGB(clBlack, 100)
									End If
								End If
								
								If TextHeight > .Bottom Then
									.Top = .Top + .Bottom / 2 - TextHeight / 2
									.Bottom = TextHeight
								End If
								
								
								DrawText sDisplay, .Left, .Top, .Right, .Bottom, This.Font, lColor, m_LabelsAlignments, cMiddle
							End With
						Next
					Next
				End If
				
				
				
				'a line to overlap the base of the rectangle
				#ifdef __USE_GTK__
					cairo_set_line_width(cr, LW)
					Var PenColor1 = RGBtoARGB(m_LinesColor, 100)
					cairo_set_source_rgb(cr, GetRedD(PenColor1), GetGreenD(PenColor1), GetBlueD(PenColor1))
					cairo_move_to(cr, ZeroPoint, TopHeader)
					cairo_line_to(cr, ZeroPoint, TopHeader + mHeight - mPenWidth)
					cairo_stroke(cr)
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					mcairo_set_line_width(cr, LW)
					Var PenColor1 = RGBtoARGB(m_LinesColor, 100)
					mcairo_set_source_rgb(cr, GetRedD(PenColor1), GetGreenD(PenColor1), GetBlueD(PenColor1))
					mcairo_move_to(cr, ZeroPoint, TopHeader)
					mcairo_line_to(cr, ZeroPoint, TopHeader + mHeight - mPenWidth)
					mcairo_stroke(cr)
				#elseif defined(__USE_WINAPI__)
					GdipCreatePen1(RGBtoARGB(m_LinesColor, 100), LW, &H2, @hPen)
					GdipDrawLine hGraphics, hPen, ZeroPoint, TopHeader, ZeroPoint, TopHeader + mHeight - mPenWidth
					GdipDeletePen hPen
				#endif
				
				'vertical Axis
				If m_AxisYVisible Then
					If cAxisItem Then
						For i = 0 To cAxisItem->Count - 1
							YY = TopHeader + AxisDistance * (i) ' - 1
							If m_LegendAlign = LA_LEFT Then
								XX = LabelsRect.Left + LabelsRect.Right
							Else
								XX = PT16
							End If
							
							DrawText cAxisItem->Item(i), XX, YY, MarginLeft - XX - PT16 / 10, AxisDistance, This.Font, lForeColor, m_AxisAlign, cMiddle, m_WordWrap, m_AxisAngle
						Next
					End If
				End If
				
			End If
		End Select
		
		'Title
		If Len(m_Title) Then
			DrawText m_Title, 0, PT16 / 2, ScaleX(This.ClientWidth), TopHeader, m_TitleFont, RGBtoARGB(m_TitleForeColor, 100), cCenter, cTop, True
		End If
		
		Select Case ChartStyle
		Case CS_Pie To CS_Area
			ShowToolTips
		Case CS_GroupedColumn To CS_StackedBarsPercent
			ShowToolTips BarWidth
		End Select
		
		#ifdef __USE_WINAPI__
			'Delete only a graphics this Draw created: the Canvas graphics belongs
			'to the Canvas and is released by Canvas.UnSetHandle
			If hGraphics <> Canvas.GdipGraphics Then GdipDeleteGraphics(hGraphics)
			hGraphics = 0
		#endif
		
		Exit Sub
		ErrorHandler:
		MsgBox ErrDescription(Err) & " (" & Err & ") " & _
		"in line " & Erl() & " (Handler line: " & __LINE__ & ") " & _
		"in function " & ZGet(Erfn()) & " (Handler function: " & __FUNCTION__ & ") " & _
		"in module " & ZGet(Ermn()) & " (Handler file: " & __FILE__ & ") "
	End Sub
	
	'*3
	Private Sub Chart.ShowToolTips(BarWidth As Single = 0)
		Select Case ChartStyle
		Case CS_Pie To CS_Donut
			Dim i As Long, j As Long
			Dim sDisplay As String
			Dim bBold As Boolean
			Dim RectF_ As RectF
			Dim LW As Single
			Dim lForeColor As Long
			Dim sText As String
			Dim TM As Single
			Dim PT As PointF
			Dim SZ As SizeF
			
			If cAxisItem <> 0 AndAlso cAxisItem->Count > 0 AndAlso SerieCount > 0 Then
				'=================== MULTI PIE / DONUT (cAxisItem) ===================
				If mHotSerie > -1 And mHotPie > -1 Then
					If mHotPie <= UBound(m_Serie(mHotSerie).hPath) AndAlso m_Serie(mHotSerie).hPath(mHotPie) <> 0 Then
						
						lForeColor = RGBtoARGB(FForeColor, 100)
						LW = m_LinesWidth * nScale
						TM = ScaleY(Canvas.TextHeight("Aj")) / 4
						
						sText = cAxisItem->Item(mHotPie) & Chr(13, 10)
						
						Var PieTotal = 0
						For d As Integer = 0 To SerieCount - 1
							Var Val_ = m_Serie(d).Values->Item(mHotPie)
							If Val_ > 0 Then PieTotal = PieTotal + Val_
						Next
						
						Var Percent = RoundInteger(100 * m_Serie(mHotSerie).Values->Item(mHotPie) / PieTotal, 1)
						sDisplay = Replace(m_LabelsFormats, "{A}", m_Serie(mHotSerie).SerieName)
						sDisplay = Replace(sDisplay, "{P}", WStr(Percent))
						sDisplay = Replace(sDisplay, "{V}", FormatLabel(m_Serie(mHotSerie).Values->Item(mHotPie), m_ToolTipsFormat))
						sDisplay = Replace(sDisplay, "{LF}", Chr(10))
						sText = sText & m_Serie(mHotSerie).SerieName & ": " & sDisplay
						
						'sText = cAxisItem->Item(mHotPie) & Chr(13, 10) & m_Serie(mHotSerie).SerieName & ": " & WStr(m_Serie(mHotSerie).Values->Item(mHotPie))
						
						GetTextSize sText, 0, 0, This.Font, False, SZ
						
						With RectF_
							#ifdef __USE_GTK__
								Dim As cairo_path_t Ptr path = m_Serie(mHotSerie).hPath(mHotPie)
								Dim As cairo_path_data_t Ptr pData
								Dim As Integer k = 0
								While k < path->num_data
									pData = @path->data[k]
									k += path->data[k].header.length
								Wend
								PT.X = pData[1].point.X
								PT.Y = pData[1].point.Y
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								Dim As Double LastX, LastY
								mcairo_path_last_point m_Serie(mHotSerie).hPath(mHotPie), LastX, LastY
								PT.X = LastX
								PT.Y = LastY
							#elseif defined(__USE_WINAPI__)
								GdipGetPathLastPoint m_Serie(mHotSerie).hPath(mHotPie), Cast(GpPointF Ptr, @PT)
							#endif
							.X = PT.X
							.Y = PT.Y
							.Width = SZ.Width + TM * 2
							.Height = SZ.Height + TM * 2
							
							If .X < 0 Then .X = LW
							If .Y < 0 Then .Y = LW
							If .X + .Width >= ScaleX(This.ClientWidth) - LW Then .X = ScaleX(This.ClientWidth) - .Width - LW
							If .Y + .Height >= ScaleY(This.ClientHeight) - LW Then .Y = ScaleY(This.ClientHeight) - .Height - LW
						End With
						
						RoundRect RectF_, RGBtoARGB(FBackColor, 90), RGBtoARGB(m_Serie(mHotSerie).SerieColor, 80), TM, True, 90, 80
						
						With RectF_
							.X = .X + TM
							.Y = .Y + TM
							DrawText cAxisItem->Item(mHotPie), .X, .Y, .Width, 0, This.Font, lForeColor, cLeft, cTop
							GetTextSize cAxisItem->Item(mHotPie), 0, 0, This.Font, False, SZ
							.Y = .Y + TM
							
							'sDisplay = cAxisItem->Item(mHotPie) & Chr(13, 10) & m_Serie(mHotSerie).SerieName & ": "
							DrawText m_Serie(i).SerieName & ": ", .X, .Y, .Width, .Height, This.Font, lForeColor, cLeft, cMiddle
							GetTextSize m_Serie(i).SerieName & ": ", 0, 0, This.Font, False, SZ
							.X = .X + SZ.Width
							bBold = Canvas.Font.Bold
							Canvas.Font.Bold = True
							DrawText sDisplay, .X, .Y, .Width, .Height, Canvas.Font, lForeColor, cLeft, cMiddle
							Canvas.Font.Bold = bBold
						End With
						
					End If
				End If
				
			Else
				If HotItem > -1 Then
					lForeColor = RGBtoARGB(FForeColor, 100)
					LW = m_LinesWidth * nScale
					TM = ScaleY(Canvas.TextHeight("Aj")) / 4
					
					sText = m_Item(HotItem).ItemName & ": " & m_Item(HotItem).text
					GetTextSize sText, 0, 0, This.Font, False, SZ
					
					With RectF_
						#ifdef __USE_GTK__
							Dim As cairo_path_t Ptr path = m_Item(HotItem).hPath
							Dim As cairo_path_data_t Ptr pData
							Dim As Integer i = 0
							While i < path->num_data
								pData = @path->data[i]
								i += path->data[i].header.length
							Wend
							PT.X = pData[1].point.X
							PT.Y = pData[1].point.Y
						#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							Dim As Double LastX, LastY
							mcairo_path_last_point m_Item(HotItem).hPath, LastX, LastY
							PT.X = LastX
							PT.Y = LastY
						#elseif defined(__USE_WINAPI__)
							GdipGetPathLastPoint m_Item(HotItem).hPath, Cast(GpPointF Ptr, @PT)
						#endif
						.X = PT.X
						.Y = PT.Y
						.Width = SZ.Width + TM * 2
						.Height = SZ.Height + TM * 2
						
						If .X < 0 Then .X = LW
						If .Y < 0 Then .Y = LW
						If .X + .Width >= ScaleX(This.ClientWidth) - LW Then .X = ScaleX(This.ClientWidth) - .Width - LW
						If .Y + .Height >= ScaleY(This.ClientHeight) - LW Then .Y = ScaleY(This.ClientHeight) - .Height - LW
					End With
					
					RoundRect RectF_, RGBtoARGB(FBackColor, 90), RGBtoARGB(m_Item(HotItem).ItemColor, 80), TM, True, 90, 80
					
					With RectF_
						.X = .X + TM
						.Y = .Y
						DrawText m_Item(HotItem).ItemName & ": ", .X, .Y, .Width, .Height, This.Font, lForeColor, cLeft, cMiddle
						GetTextSize m_Item(HotItem).ItemName & ": ", 0, 0, This.Font, False, SZ
						
						bBold = Canvas.Font.Bold
						Canvas.Font.Bold = True
						DrawText m_Item(HotItem).text, .X + SZ.Width, .Y, .Width, .Height, Canvas.Font, lForeColor, cLeft, cMiddle
						Canvas.Font.Bold = bBold
					End With
					
				End If
			End If
		Case CS_Area
			Dim i As Long, j As Long
			Dim sDisplay As UString
			Dim bBold As Boolean
			Dim RectF_ As RectF
			Dim LW As Single
			Dim lForeColor As Long
			Dim sText As String
			#ifdef __USE_WINAPI__
				Dim hBrush As GpBrush Ptr
			#endif
			Dim TM As Single
			Dim SZ As SizeF
			Dim Max As Single
			Dim IndexMax As Long
			
			If mHotBar > -1 Then
				lForeColor = RGBtoARGB(FForeColor, 100)
				LW = m_LinesWidth * nScale
				TM = ScaleY(Canvas.TextHeight("Aj")) / 4
				bBold = This.Font.Bold

				If SerieCount = 0 Then Exit Sub
				'Build the tooltip text from the hot index directly: a per-item scan
				'would cost 100000 iterations per frame on large series
				If mHotBar > m_Serie(0).Values->Count - 1 Then mHotBar = m_Serie(0).Values->Count - 1
				If cAxisItem <> 0 AndAlso cAxisItem->Count = m_Serie(0).Values->Count Then
					sText = cAxisItem->Item(mHotBar) & Chr(13, 10) ' + 1
				End If

				For i = 0 To SerieCount - 1
					If Max < m_Serie(i).Values->Item(mHotBar) Then ' + 1
						Max = m_Serie(i).Values->Item(mHotBar) ' + 1
						IndexMax = i
					End If

					sDisplay = Replace(m_LabelsFormats, "{V}", FormatLabel(m_Serie(i).Values->Item(mHotBar), m_ToolTipsFormat))
					sDisplay = Replace(sDisplay, "{LF}", Chr(10))
					sText = sText & m_Serie(i).SerieName & ": " & sDisplay & Chr(13, 10)
				Next
				sText = ..Left(sText, Len(sText) - 2)
				
				GetTextSize sText, 0, 0, This.Font, False, SZ

				With RectF_
					If mHotBar > m_Serie(IndexMax).Values->Count - 1 Then mHotBar = m_Serie(IndexMax).Values->Count - 1
					If mHotBar >= 0 AndAlso UBound(m_Serie(IndexMax).PT) >= mHotBar Then
						.X = m_Serie(IndexMax).PT(mHotBar).x - SZ.Width / 2
						.Y = m_Serie(IndexMax).PT(mHotBar).y - SZ.Height - 10 * nScale - TM
					Else
						'Pixel-column mode: the per-point PT array is not built, anchor
						'the tooltip at the mouse position recorded by MouseMove
						.X = m_PT.X - SZ.Width / 2
						.Y = m_PT.Y - SZ.Height - 10 * nScale - TM
					End If
					.Width = SZ.Width + TM * 5
					.Height = SZ.Height + TM * 2
					
					If .X < 0 Then .X = LW
					If .Y < 0 Then .Y = LW
					If .X + .Width > ScaleX(This.ClientWidth) Then .X = ScaleX(This.ClientWidth) - .Width - LW
					If .Y + .Height > ScaleY(This.ClientHeight) Then .Y = ScaleY(This.ClientHeight) - .Height - LW
				End With
				
				RoundRect RectF_, RGBtoARGB(FBackColor, 90), RGBtoARGB(m_LinesColor, 80), TM, , 90, 80
				
				RectF_.X = RectF_.X + TM
				RectF_.Y = RectF_.Y + TM

				If cAxisItem <> 0 AndAlso cAxisItem->Count = m_Serie(0).Values->Count AndAlso mHotBar >= 0 Then
					sText = cAxisItem->Item(mHotBar) ' + 1
					With RectF_
						GetTextSize sText, 0, 0, This.Font, False, SZ
						DrawText sText, .X, .Y, .Width, 0, This.Font, lForeColor, cLeft, cTop
						.Y = .Y + SZ.Height
					End With
				End If
				
				For i = 0 To SerieCount - 1
					If mHotBar <= m_Serie(i).Values->Count - 1 Then
						j = mHotBar

						sDisplay = Replace(m_LabelsFormats, "{V}", FormatLabel(m_Serie(i).Values->Item(j), m_ToolTipsFormat))
						sDisplay = Replace(sDisplay, "{LF}", Chr(10))

						With RectF_
							sText = m_Serie(i).SerieName & ": "
							GetTextSize sText, 0, 0, This.Font, False, SZ
							#ifdef __USE_GTK__
								cairo_set_source_rgba(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor), 1)
								cairo_rectangle(cr, .X, .Y + SZ.Height / 4, SZ.Height / 2, SZ.Height / 2)
								cairo_fill(cr)
							#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
								mcairo_set_source_rgba(cr, GetRedD(m_Serie(i).SerieColor), GetGreenD(m_Serie(i).SerieColor), GetBlueD(m_Serie(i).SerieColor), 1)
								mcairo_rectangle(cr, .X, .Y + SZ.Height / 4, SZ.Height / 2, SZ.Height / 2)
								mcairo_fill(cr)
							#elseif defined(__USE_WINAPI__)
								GdipCreateSolidFill RGBtoARGB(m_Serie(i).SerieColor, 100), Cast(GpSolidFill Ptr Ptr, @hBrush)
								GdipFillRectangleI hGraphics, hBrush, .X, .Y + SZ.Height / 4, SZ.Height / 2, SZ.Height / 2
								GdipDeleteBrush hBrush
							#endif

							DrawText sText, .X + SZ.Height / 1.5, .Y, .Width, 0, This.Font, lForeColor, cLeft, cTop

							Canvas.Font.Bold = True
							DrawText sDisplay, .X + SZ.Height / 1.5 + SZ.Width, .Y, .Width, 0, Canvas.Font, lForeColor, cLeft, cTop
							Canvas.Font.Bold = False

							.Y = .Y + SZ.Height
						End With

					End If
				Next
				Canvas.Font.Bold = bBold
			End If
		Case CS_GroupedColumn To CS_StackedBarsPercent
			Dim i As Long, j As Long
			Dim sDisplay As String
			Dim bBold As Boolean
			Dim RectF_ As RectF
			Dim LW As Single
			Dim lForeColor As Long
			Dim TM As Single
			Dim SZ As SizeF
			
			If mHotBar > -1 Then
				TM = ScaleY(Canvas.TextHeight("Aj")) / 4
				lForeColor = RGBtoARGB(FForeColor, 100)
				LW = m_LinesWidth * nScale
				
				For i = 0 To SerieCount - 1
					For j = 0 To m_Serie(i).Values->Count - 1
						
						Dim sText As String
						If mHotSerie = i And mHotBar = j Then ' - 1
							
							If cAxisItem->Count = m_Serie(i).Values->Count Then
								sText = cAxisItem->Item(j) & Chr(13, 10)
							End If
							sDisplay = Replace(m_LabelsFormats, "{V}", FormatLabel(m_Serie(i).Values->Item(j), m_ToolTipsFormat))
							sDisplay = Replace(sDisplay, "{LF}", Chr(10))
							sText = sText & m_Serie(i).SerieName & ": " & sDisplay
							
							GetTextSize sText, 0, 0, This.Font, False, SZ
							
							With RectF_
								
								.X = m_Serie(i).Rects(j).Left + BarWidth / 2 - SZ.Width / 2 ' - 1
								.Y = m_Serie(i).Rects(j).Top - SZ.Height - 10 * nScale ' - 1
								.Width = SZ.Width + TM * 2
								.Height = SZ.Height + TM * 2
								
								If .X < 0 Then .X = LW
								If .Y < 0 Then .Y = LW
								If .X + .Width >= ScaleX(This.ClientWidth) - LW Then .X = ScaleX(This.ClientWidth) - .Width - LW
								If .Y + .Height >= ScaleY(This.ClientHeight) - LW Then .Y = ScaleY(This.ClientHeight) - .Height - LW
							End With
							
							RoundRect RectF_, RGBtoARGB(FBackColor, 90), RGBtoARGB(m_Serie(i).SerieColor, 80), TM, , 90, 80
							
							
							With RectF_
								.X = .X + TM
								.Y = .Y + TM
								If cAxisItem->Count = m_Serie(i).Values->Count Then
									DrawText cAxisItem->Item(j), .X, .Y, .Width, 0, This.Font, lForeColor, cLeft, cTop
									GetTextSize cAxisItem->Item(j), 0, 0, This.Font, False, SZ
									.Y = .Y + SZ.Height
								End If
								
								DrawText m_Serie(i).SerieName & ": ", .X, .Y, .Width, 0, This.Font, lForeColor, cLeft, cTop
								GetTextSize m_Serie(i).SerieName & ": ", 0, 0, This.Font, False, SZ
								.X = .X + SZ.Width
								bBold = Canvas.Font.Bold
								Canvas.Font.Bold = True
								DrawText sDisplay, .X, .Y, .Width, 0, Canvas.Font, lForeColor, cLeft, cTop
								Canvas.Font.Bold = bBold
							End With
							
						End If
					Next
				Next
			End If
		End Select
	End Sub
	
	Private Sub Chart.RoundRect(Rect_ As RectF, ByVal BackColor As Long, ByVal lBorderColor As Long, ByVal Round As Single, bBorder As Boolean = True, BackColorAlpha As Integer = 100, BorderColorAlpha As Integer = 100)
		#ifdef __USE_WINAPI__
			Dim hPen As GpPen Ptr, hBrush As GpBrush Ptr
			Dim mPath As GpPath Ptr
		#endif
		
		#ifdef __USE_GTK__
			Dim As Long BrushColor = BackColor
			Dim As Long PenColor = lBorderColor
			cairo_set_line_width(cr, 1 * nScale)
			cairo_new_path(cr)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim As Long BrushColor = BackColor
			Dim As Long PenColor = lBorderColor
			mcairo_set_line_width(cr, 1 * nScale)
			mcairo_new_path(cr)
		#elseif defined(__USE_WINAPI__)
			GdipCreateSolidFill BackColor, Cast(GpSolidFill Ptr Ptr, @hBrush)
			If bBorder Then GdipCreatePen1 lBorderColor, 1 * nScale, &H2, @hPen
		#endif
		
		If Round = 0 Then
			With Rect_
				#ifdef __USE_GTK__
					cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BackColorAlpha / 100)
					cairo_rectangle(cr, .X, .Y, .Width, .Height)
					cairo_fill(cr)
					If bBorder Then
						cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), BorderColorAlpha / 100)
						cairo_rectangle(cr, .X, .Y, .Width, .Height)
						cairo_stroke(cr)
					End If
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BackColorAlpha / 100)
					mcairo_rectangle(cr, .X, .Y, .Width, .Height)
					mcairo_fill(cr)
					If bBorder Then
						mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), BorderColorAlpha / 100)
						mcairo_rectangle(cr, .X, .Y, .Width, .Height)
						mcairo_stroke(cr)
					End If
				#elseif defined(__USE_WINAPI__)
					GdipFillRectangleI hGraphics, hBrush, .X, .Y, .Width, .Height
					If hPen Then GdipDrawRectangleI hGraphics, hPen, .X, .Y, .Width, .Height
				#endif
			End With
		Else
			#ifdef __USE_GTK__
				Round = Round * 2
				With Rect_
					Var x = .X, y = .Y, nWidth = .Width, nHeight = .Height
					Var radius = Round / 2
					cairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BackColorAlpha / 100)
					cairo_arc (cr, x + radius + 0.5, y + radius + 0.5, radius, G_PI, -G_PI / 2)
					cairo_line_to (cr, x + nWidth - radius * 2 + 0.5, y + 0.5)
					cairo_arc (cr, x + nWidth - radius + 0.5, y + radius + 0.5, radius, -G_PI / 2, 0)
					cairo_line_to (cr, x + nWidth + 0.5, y + nHeight - radius + 0.5)
					cairo_arc (cr, x + nWidth - radius + 0.5, y + nHeight - radius + 0.5, radius, 0, G_PI / 2)
					cairo_line_to (cr, x + nWidth - radius + 0.5, y + nHeight + 0.5)
					cairo_arc (cr, x + radius + 0.5, y + nHeight - radius + 0.5, radius, G_PI / 2, G_PI)
					cairo_close_path cr
					cairo_fill(cr)
					If bBorder Then
						cairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), BorderColorAlpha / 100)
						cairo_arc (cr, x + radius + 0.5, y + radius + 0.5, radius, G_PI, -G_PI / 2)
						cairo_line_to (cr, x + nWidth - radius * 2 + 0.5, y + 0.5)
						cairo_arc (cr, x + nWidth - radius + 0.5, y + radius + 0.5, radius, -G_PI / 2, 0)
						cairo_line_to (cr, x + nWidth + 0.5, y + nHeight - radius + 0.5)
						cairo_arc (cr, x + nWidth - radius + 0.5, y + nHeight - radius + 0.5, radius, 0, G_PI / 2)
						cairo_line_to (cr, x + nWidth - radius + 0.5, y + nHeight + 0.5)
						cairo_arc (cr, x + radius + 0.5, y + nHeight - radius + 0.5, radius, G_PI / 2, G_PI)
						cairo_close_path cr
						cairo_stroke(cr)
					End If
				End With
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'Like GTK: the rounded rectangle is filled, then its border is stroked (fill and stroke begin a new path)
				With Rect_
					Var x = .X, y = .Y, nWidth = .Width, nHeight = .Height
					Var radius = Min(Round, Min(nWidth, nHeight) / 2)
					For Pass As Integer = 0 To IIf(bBorder, 1, 0)
						If Pass = 0 Then
							mcairo_set_source_rgba(cr, GetRedD(BrushColor), GetGreenD(BrushColor), GetBlueD(BrushColor), BackColorAlpha / 100)
						Else
							mcairo_set_source_rgba(cr, GetRedD(PenColor), GetGreenD(PenColor), GetBlueD(PenColor), BorderColorAlpha / 100)
						End If
						mcairo_new_path(cr)
						mcairo_arc(cr, x + radius, y + radius, radius, G_PI, 3 * G_PI / 2)
						mcairo_line_to(cr, x + nWidth - radius, y)
						mcairo_arc(cr, x + nWidth - radius, y + radius, radius, -G_PI / 2, 0)
						mcairo_line_to(cr, x + nWidth, y + nHeight - radius)
						mcairo_arc(cr, x + nWidth - radius, y + nHeight - radius, radius, 0, G_PI / 2)
						mcairo_line_to(cr, x + radius, y + nHeight)
						mcairo_arc(cr, x + radius, y + nHeight - radius, radius, G_PI / 2, G_PI)
						mcairo_close_path(cr)
						If Pass = 0 Then mcairo_fill(cr) Else mcairo_stroke(cr)
					Next
				End With
			#elseif defined(__USE_WINAPI__)
				If GdipCreatePath(&H0, @mPath) = 0 Then
					Round = Round * 2
					With Rect_
						GdipAddPathArcI mPath, .X, .Y, Round, Round, 180, 90
						GdipAddPathArcI mPath, .X + .Width - Round, .Y, Round, Round, 270, 90
						GdipAddPathArcI mPath, .X + .Width - Round, .Y + .Height - Round, Round, Round, 0, 90
						GdipAddPathArcI mPath, .X, .Y + .Height - Round, Round, Round, 90, 90
						GdipClosePathFigure mPath
					End With
					GdipFillPath hGraphics, hBrush, mPath
					If hPen Then GdipDrawPath hGraphics, hPen, mPath
					GdipDeletePath(mPath)
				End If
			#endif
		End If
		
		#ifdef __USE_WINAPI__
			GdipDeleteBrush(hBrush)
			If hPen Then GdipDeletePen(hPen)
		#endif
		
	End Sub
	
	Private Function Chart.ShiftColor(ByVal clrFirst As Long, ByVal clrSecond As Long, ByVal lAlpha As Long) As Long
		Dim lShiftColor As Long
		#ifdef __USE_GTK__
			Dim clrFore(3)         As ULong = {GetRed(clrFirst), GetGreen(clrFirst), GetBlue(clrFirst)}
			Dim clrBack(3)         As ULong = {GetRed(clrSecond), GetGreen(clrSecond), GetBlue(clrSecond)}
			
			clrFore(0) = (clrFore(0) * lAlpha + clrBack(0) * (255 - lAlpha)) / 255
			clrFore(1) = (clrFore(1) * lAlpha + clrBack(1) * (255 - lAlpha)) / 255
			clrFore(2) = (clrFore(2) * lAlpha + clrBack(2) * (255 - lAlpha)) / 255
			
			lShiftColor = RGB(clrFore(0), clrFore(1), clrFore(2))
			lShiftColor = (Cast(ULong, 100 / 100 * 255) Shl 24) + (Cast(ULong, GetRed(lShiftColor)) Shl 16) + (Cast(ULong, GetGreen(lShiftColor)) Shl 8) + (Cast(ULong, GetBlue(lShiftColor)))
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Dim clrFore(3)         As ULong = {GetRed(clrFirst), GetGreen(clrFirst), GetBlue(clrFirst)}
			Dim clrBack(3)         As ULong = {GetRed(clrSecond), GetGreen(clrSecond), GetBlue(clrSecond)}
			
			clrFore(0) = (clrFore(0) * lAlpha + clrBack(0) * (255 - lAlpha)) / 255
			clrFore(1) = (clrFore(1) * lAlpha + clrBack(1) * (255 - lAlpha)) / 255
			clrFore(2) = (clrFore(2) * lAlpha + clrBack(2) * (255 - lAlpha)) / 255
			
			lShiftColor = RGB(clrFore(0), clrFore(1), clrFore(2))
			lShiftColor = (Cast(ULong, 100 / 100 * 255) Shl 24) + (Cast(ULong, GetRed(lShiftColor)) Shl 16) + (Cast(ULong, GetGreen(lShiftColor)) Shl 8) + (Cast(ULong, GetBlue(lShiftColor)))
		#elseif defined(__USE_WINAPI__)
			Dim clrFore(3)         As ColorREF
			Dim clrBack(3)         As ColorREF
			
			OleTranslateColor clrFirst, 0, VarPtr(clrFore(0))
			OleTranslateColor clrSecond, 0, VarPtr(clrBack(0))
			
			clrFore(0) = (clrFore(0) * lAlpha + clrBack(0) * (255 - lAlpha)) / 255
			clrFore(1) = (clrFore(1) * lAlpha + clrBack(1) * (255 - lAlpha)) / 255
			clrFore(2) = (clrFore(2) * lAlpha + clrBack(2) * (255 - lAlpha)) / 255
			
			memcpy @lShiftColor, VarPtr(clrFore(0)), 4
		#endif
		
		Return lShiftColor
		
	End Function
	
	Private Function Chart.IsDarkColor(ByVal lColor As Long) As Boolean
		Dim bBGRA(0 To 3) As Byte
		#ifdef __USE_WINAPI__
			OleTranslateColor lColor, 0, VarPtr(lColor)
			CopyMemory(@bBGRA(0), @lColor, 4&)
		#endif
		
		IsDarkColor = ((CLng(bBGRA(0)) + (CLng(bBGRA(1) * 3)) + CLng(bBGRA(2))) / 2) < 382
		
	End Function
	
	Private Function Chart.FormatLabel(ByVal numerical_expression As Double, ByRef formatting_expression As WString = "") As UString
		If formatting_expression = "" Then
			Return WStr(numerical_expression)
		Else
			Return Format(numerical_expression, formatting_expression)
		End If
	End Function
	
	Private Sub Chart.Example()
		If ChartStyle = CS_CandleStick Then
			Me.AddCandle "2024-01-02", 2974.94, 2978.44, 2959.57, 2967.25, 278588100
			Me.AddCandle "2024-01-03", 2967.25, 2979.30, 2955.80, 2969.60, 250928700
			Me.AddCandle "2024-01-04", 2969.60, 2975.10, 2962.30, 2968.40, 240512000
			Me.AddCandle "2024-01-05", 2968.40, 2976.50, 2950.20, 2954.35, 258756300
			Me.AddCandle "2024-01-08", 2954.35, 2971.90, 2949.80, 2971.10, 269846200
			Me.AddCandle "2024-01-09", 2971.10, 2992.30, 2968.70, 2989.75, 305438900
			Me.AddCandle "2024-01-10", 2989.75, 2995.60, 2970.10, 2972.55, 322164500
			Exit Sub
		End If
		Me.AddItem "Juan", 70, clRed
		Me.AddItem "Adan", 20, clGreen
		Me.AddItem "Pedro", 10, clBlue
		
		m_WStringList = _New(WStringList)
		
		m_WStringList->Add "2018"
		m_WStringList->Add "2019"
		m_WStringList->Add "2020"
		Me.AddAxisItems m_WStringList
		
		m_DoubleList1 = _New(DoubleList)
		With *m_DoubleList1
			.Add 10
			.Add 15
			.Add 5
		End With
		This.AddSerie "Juan", clRed, m_DoubleList1
		m_DoubleList2 = _New(DoubleList)
		With *m_DoubleList2
			.Add 8
			.Add 4
			.Add 12
		End With
		Me.AddSerie "Pedro", clBlue, m_DoubleList2
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub Chart.HandleIsAllocated(ByRef Sender As My.Sys.Forms.Control)
			With QChart(@Sender)
				.HotItem = -1
				.nScale = .GetWindowsDPI
				'.m_TitleFont = New My.SYs.FornFont
				If .Parent <> 0 Then .c_lhWnd = .Parent->Handle
				.m_FontSize = .Font.Size
				.m_TitleFontSize = .m_TitleFont.Size
				.m_Width = .Width
				.m_Height = .Height
				.m_SeparatorLineWidth2 = .m_SeparatorLineWidth
				.m_DonutWidth2 = .m_DonutWidth
				'If .DesignMode Then .Example
				.ManageGDIToken(.c_lhWnd)
				'.cAxisItem = New WStringList
				.mHotBar = -1
				.mHotSerie = -1
			End With
		End Sub
		
		Private Sub Chart.WndProc(ByRef Message As Message)
		End Sub
	#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		'The designed size, before the anchors resize the chart to the screen: the fonts follow the size in CM_PAINT
		Private Sub Chart.HandleIsAllocated(ByRef Sender As My.Sys.Forms.Control)
			With QChart(@Sender)
				'The font which is not set has the size 0 (DefaultFont of Android is empty), it is drawn with 9
				.m_FontSize = IIf(.Font.Size > 0, .Font.Size, 9)
				.m_TitleFontSize = IIf(.m_TitleFont.Size > 0, .m_TitleFont.Size, 9)
				.m_Width = .Width
				.m_Height = .Height
				.m_SeparatorLineWidth2 = .m_SeparatorLineWidth
				.m_DonutWidth2 = .m_DonutWidth
			End With
		End Sub
	#endif
	
	Private Sub Chart.ProcessMessage(ByRef Message As Message)
		Static DownButton As Integer = -1
		Dim As Integer HitResult
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Select Case Message.Msg
			Case CM_PAINT
				'The first paint: like HandleIsAllocated (Windows) / OnDraw (GTK)
				If nScale = 0 Then
					HotItem = -1
					nScale = GetWindowsDPI
					If m_Width = 0 OrElse m_Height = 0 Then HandleIsAllocated This
					mHotBar = -1
					mHotSerie = -1
					mHotPie = -1
				End If
				'Like WM_SIZE (Windows): the fonts and the lines follow the size which the anchors give to the chart
				'The margins, the lines and the donut (nScale) too: the chart keeps its proportions in a smaller screen
				If m_Width > 0 AndAlso m_Height > 0 AndAlso This.Width > 0 AndAlso This.Height > 0 Then
					Dim As Single ScaleFactor = Min(This.Width / m_Width, This.Height / m_Height)
					If Font.Size <> CInt(m_FontSize * ScaleFactor) Then Font.Size = Max(1, CInt(m_FontSize * ScaleFactor))
					If m_TitleFont.Size <> CInt(m_TitleFontSize * ScaleFactor) Then m_TitleFont.Size = Max(1, CInt(m_TitleFontSize * ScaleFactor))
					nScale = GetWindowsDPI * ScaleFactor
				End If
				cr = Canvas.Handle
				This.Paint
				cr = 0
			Case CM_MOUSEDOWN: DownButton = Message.wParam
			Case CM_MOUSEUP: MouseUp Message.wParam, 0, MffPointX(Message.lParam), MffPointY(Message.lParam): DownButton = -1
			Case CM_MOUSEMOVE: MouseMove Message.wParam, 0, MffPointX(Message.lParam), MffPointY(Message.lParam)
			Case CM_MOUSELEAVE: MouseMove -1, 0, -10000, -10000
			End Select
		#endif
		#ifdef __USE_GTK4__
			Dim As GdkEvent Ptr e = Message.Event
			Dim As gdouble ex, ey
			gtk4compat_event_get_widget_position(widget, e, @ex, @ey)
			Select Case gtk4compat_event_type(e)
			Case GDK_BUTTON_PRESS: DownButton = gdk_button_event_get_button(e) - 1
			Case GDK_BUTTON_RELEASE: MouseUp gdk_button_event_get_button(e) - 1, gdk_event_get_modifier_state(e), ex, ey: DownButton = -1
			Case GDK_MOTION_NOTIFY: MouseMove(DownButton, gdk_event_get_modifier_state(e), ex, ey)
			End Select
		#elseif defined(__USE_GTK__)
			Dim As GdkEvent Ptr e = Message.Event
			Select Case Message.Event->type
			Case GDK_BUTTON_PRESS: DownButton = e->button.button - 1
			Case GDK_BUTTON_RELEASE: MouseUp e->button.button - 1, e->button.state, e->button.x, e->button.y: DownButton = -1
			Case GDK_MOTION_NOTIFY: MouseMove(DownButton, e->motion.state, e->motion.x, e->motion.y)
			End Select
		#elseif defined(__USE_WINAPI__)
			Select Case Message.Msg
			Case WM_ERASEBKGND
				Message.Result = 0
				Exit Sub
			Case WM_PAINT
				Dim ps As PAINTSTRUCT
				Dim Dc As HDC
				'Dim As HDC bufDC
				Dim As HBITMAP bufBMP
				Dim As Integer mClientWidth = ScaleX(This.ClientWidth), mClientHeight = ScaleY(This.ClientHeight)
				Dc = BeginPaint(This.Handle, @ps)
				hd = CreateCompatibleDC(Dc)
				bufBMP = CreateCompatibleBitmap(Dc, mClientWidth, mClientHeight)
				SelectObject(hd, bufBMP)
				'The new bitmap is black: the antialiased edges of the background (without Border) were a dark frame
				Dim As .RECT rcBuf = Type(0, 0, mClientWidth, mClientHeight)
				Dim As HBRUSH hBufBrush = CreateSolidBrush(IIf(FParent, Cast(Control Ptr, FParent)->BackColor, GetSysColor(COLOR_BTNFACE)))
				FillRect hd, @rcBuf, hBufBrush
				DeleteObject hBufBrush
				'The paint output goes through the control Canvas: it creates the GDI+ (or
				'Direct2D) graphics on the buffer DC and releases them after This.Paint
				Canvas.SetHandle(hd)
				This.Paint
				Canvas.UnSetHandle
				BitBlt(Dc, 0, 0, mClientWidth, mClientHeight, hd, 0, 0, SRCCOPY)
				DeleteDC hd
				DeleteObject bufBMP
				EndPaint(This.Handle, @ps)
				Message.Result = 0
				Exit Sub
			Case WM_SIZE:
				Dim As Single ScaleFactor
				
				ScaleFactor = Min(This.Width / m_Width, This.Height / m_Height)
				
				Font.Size = m_FontSize * ScaleFactor
				'Font.Size = Max(m_FontSize, m_FontSize * This.Height / m_Height)
				m_TitleFont.Size = Max(m_TitleFontSize, (m_TitleFontSize) * This.Height / m_Height)
				m_SeparatorLineWidth = m_SeparatorLineWidth2 * This.Height / m_Height
				m_DonutWidth = m_DonutWidth2 * This.Height / m_Height
			Case WM_KEYDOWN
				'Arrow keys while the chart has the focus: Up/Down zoom the
				'visible slice, Left/Right pan it
				If ChartStyle = CS_CandleStick AndAlso m_CandleCount > 0 Then
					Dim cndStep As Long = m_CandleVisible
					If cndStep <= 0 Then cndStep = m_CandleCount - m_CandleStart
					cndStep = Max(1, cndStep \ 10)
					Select Case LoWord(Message.wParam)
					Case VK_UP
						CandleZoom 1 / 1.3, -1
						Message.Result = 0
						Exit Sub
					Case VK_DOWN
						CandleZoom 1.3, -1
						Message.Result = 0
						Exit Sub
					Case VK_LEFT
						CandlePan -cndStep
						Message.Result = 0
						Exit Sub
					Case VK_RIGHT
						CandlePan cndStep
						Message.Result = 0
						Exit Sub
					End Select
				End If
			Case WM_MOUSEWHEEL
				'Wheel: zoom anchored at the candle under the mouse
				If ChartStyle = CS_CandleStick AndAlso m_CandleCount > 0 Then
					Dim wDelta As Integer = CInt((Message.wParam \ &H10000) And &HFFFF)
					If wDelta > &H7FFF Then wDelta = wDelta - &H10000
					Dim ptW As ..POINT
					ptW.x = GET_X_LPARAM(Message.lParam)
					ptW.y = GET_Y_LPARAM(Message.lParam)
					..ScreenToClient(FHandle, @ptW)
					Dim anchorIdx As Long = -1
					If PtDistance > 0 AndAlso ptW.x > MarginLeft AndAlso ptW.x < MarginLeft + mWidth Then
						anchorIdx = m_CandleStart + Int((ptW.x - MarginLeft) / PtDistance)
					End If
					If wDelta > 0 Then
						CandleZoom 1 / 1.3, anchorIdx
					Else
						CandleZoom 1.3, anchorIdx
					End If
					Message.Result = 0
					Exit Sub
				End If
			Case WM_LBUTTONDOWN
				DownButton = 0
				'Grab point for the drag-panning of the candlestick chart
				m_CandleDragX = Message.lParamLo
				m_CandleDragMoved = False
				m_CandleDragIdx = -1
				If ChartStyle = CS_CandleStick AndAlso m_CandleCount > 0 AndAlso PtDistance > 0 Then
					m_CandleDragIdx = m_CandleStart + Int((Message.lParamLo - MarginLeft) / PtDistance)
					Dim cndVEnd As Long = m_CandleCount
					If m_CandleVisible > 0 AndAlso m_CandleStart + m_CandleVisible < cndVEnd Then cndVEnd = m_CandleStart + m_CandleVisible
					If m_CandleDragIdx > cndVEnd - 1 Then m_CandleDragIdx = cndVEnd - 1
					If m_CandleDragIdx < m_CandleStart Then m_CandleDragIdx = m_CandleStart
					This.SetFocus
				End If
			Case WM_RBUTTONDOWN: DownButton = 1
			Case WM_MBUTTONDOWN: DownButton = 2
			Case WM_LBUTTONUP: MouseUp DownButton, Message.wParam And &HFFFF, Message.lParamLo, Message.lParamHi: DownButton = -1
			Case WM_RBUTTONUP: MouseUp DownButton, Message.wParam And &HFFFF, Message.lParamLo, Message.lParamHi: DownButton = -1
			Case WM_MBUTTONUP: MouseUp DownButton, Message.wParam And &HFFFF, Message.lParamLo, Message.lParamHi: DownButton = -1
			Case WM_MOUSEMOVE: MouseMove DownButton, Message.wParam And &HFFFF, Message.lParamLo, Message.lParamHi
			Case WM_NCHITTEST: HitTest Message.lParamLo, Message.lParamHi, HitResult
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Operator Chart.Cast As My.Sys.Forms.Control Ptr
		Return Cast(My.Sys.Forms.Control Ptr, @This)
	End Operator
	
	#ifdef __USE_GTK__
		Private Function Chart.OnDraw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As gpointer) As gboolean
			Dim As Chart Ptr chrt = Cast(Any Ptr, data1)
			chrt->Canvas.HandleSetted = True
			chrt->Canvas.Handle = cr
			If chrt->cr = 0 Then
				chrt->cr = cr
				chrt->Canvas.Font.Name = chrt->Font.Name
				chrt->Canvas.Font.Size = chrt->Font.Size
				chrt->Canvas.layout = chrt->layout
				With *chrt
					.HotItem = -1
					.nScale = .GetWindowsDPI
					'.m_TitleFont = New My.SYs.FornFont
					'If .Parent <> 0 Then .c_lhWnd = .Parent->Handle
					.m_FontSize = .Font.Size
					.m_TitleFontSize = .m_TitleFont.Size
					.m_Width = .Width
					.m_Height = .Height
					.m_SeparatorLineWidth2 = .m_SeparatorLineWidth
					.m_DonutWidth2 = .m_DonutWidth
					'If .DesignMode Then .Example
					'.ManageGDIToken(.c_lhWnd)
					'.cAxisItem = New WStringList
					.mHotBar = -1
					.mHotSerie = -1
				End With
			End If
			#ifndef __USE_GTK2__
				chrt->cr = cr
			#else
				chrt->cr = cr
			#endif
			chrt->Draw
			chrt->Canvas.Handle = 0
			chrt->Canvas.HandleSetted = False
			Return False
		End Function
		
		Private Function Chart.OnExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As gpointer) As gboolean
			#ifndef __USE_GTK4__
				Dim As Chart Ptr chrt = Cast(Any Ptr, data1)
				Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
				chrt->win = Event->window
				chrt->OnDraw widget, cr, data1
				cairo_destroy(cr)
			#endif
			Return False
		End Function
		
		Private Sub Chart.OnSizeAllocate Cdecl(widget As GtkWidget Ptr, allocation As GdkRectangle Ptr, user_data As Any Ptr)
			Dim As Chart Ptr chrt = Cast(Any Ptr, user_data)
			With *chrt
				If .cr <> 0 Then
					'.Font.Size = Max(.m_FontSize, .m_FontSize * .Height / .m_Height)
					.m_TitleFont.Size = Max(.m_TitleFontSize, (.m_TitleFontSize) * .Height / .m_Height)
					.m_SeparatorLineWidth = .m_SeparatorLineWidth2 * .Height / .m_Height
					.m_DonutWidth = .m_DonutWidth2 * .Height / .m_Height
				End If
			End With
		End Sub
	#endif
	
	Private Constructor Chart
		With This
			WLet(FClassName, "Chart")
			#ifdef __USE_GTK__
				widget = gtk_layout_new(NULL, NULL)
				.RegisterClass "Chart", @This
				gtk_widget_set_events(widget, _
				GDK_EXPOSURE_MASK Or _
				GDK_SCROLL_MASK Or _
				GDK_STRUCTURE_MASK Or _
				GDK_KEY_PRESS_MASK Or _
				GDK_KEY_RELEASE_MASK Or _
				GDK_FOCUS_CHANGE_MASK Or _
				GDK_LEAVE_NOTIFY_MASK Or _
				GDK_BUTTON_PRESS_MASK Or _
				GDK_BUTTON_RELEASE_MASK Or _
				GDK_POINTER_MOTION_MASK Or _
				GDK_POINTER_MOTION_HINT_MASK)
				#ifdef __USE_GTK4__
					mff_widget_set_size_allocate_func(widget, @OnSizeAllocate, @This)
					mff_widget_set_draw_func(widget, @OnDraw, @This)
				#else
					g_signal_connect(widget, "size-allocate", G_CALLBACK(@OnSizeAllocate), @This)
					#ifndef __USE_GTK2__
						#ifdef __USE_GTK4__
							gtk4compat_signal_connect(widget, "draw", G_CALLBACK(@OnDraw), @This)
						#else
							g_signal_connect(widget, "draw", G_CALLBACK(@OnDraw), @This)
						#endif
					#else
						g_signal_connect(widget, "expose-event", G_CALLBACK(@OnExposeEvent), @This)
					#endif
				#endif
				pcontext = gtk_widget_create_pango_context(widget)
				layout = pango_layout_new(pcontext)
				Dim As PangoFontDescription Ptr desc
				#ifdef __FB_WIN32__
					desc = pango_font_description_from_string ("Sans 8")
				#else
					desc = pango_font_description_from_string ("Noto Mono 8")
				#endif
				pango_layout_set_font_description (layout, desc)
				pango_font_description_free (desc)
				'Canvas.Font = Font
			#elseif defined(__USE_WINAPI__)
				.Style        = WS_CHILD
				.ExStyle      = 0
				.RegisterClass "Chart", ""
				.ChildProc    = @WndProc
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'The hot item under the mouse / touch and OnItemClick (CM_MOUSE*)
				FMouseEvents = True
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			.Width        = 175
			.Height       = 21
			.Child        = @This
			.Canvas.Ctrl = @This
			#ifdef __USE_WINAPI__
				'The chart renders with GDI+ through its Canvas (WM_PAINT -> Canvas.SetHandle)
				.Canvas.UsingGdip = True
			#endif
			.InitProperties()
			.tmrMOUSEOVER.Designer = @This
			.tmrMOUSEOVER.Interval = 0
			.tmrMOUSEOVER.OnTimer = @tmrMOUSEOVER_Timer_
			.tmrMOUSEOVER.Enabled = True
		End With
	End Constructor
	
	Private Destructor Chart
		
		Dim i As Long, j As Long
		For i = 0 To ItemsCount - 1
			#ifdef __USE_GTK__
				If m_Item(i).hPath <> 0 Then cairo_path_destroy(m_Item(i).hPath)
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				If m_Item(i).hPath <> 0 Then mcairo_path_destroy(m_Item(i).hPath)
			#elseif defined(__USE_WINAPI__)
				If m_Item(i).hPath <> 0 Then GdipDeletePath m_Item(i).hPath
			#endif
		Next
		For i = 0 To SerieCount - 1
			For j = 0 To UBound(m_Serie(i).hPath)
				#ifdef __USE_GTK__
					If m_Serie(i).hPath(j) <> 0 Then cairo_path_destroy(m_Serie(i).hPath(j))
				#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					If m_Serie(i).hPath(j) <> 0 Then mcairo_path_destroy(m_Serie(i).hPath(j))
				#elseif defined(__USE_WINAPI__)
					If m_Serie(i).hPath(j) <> 0 Then GdipDeletePath m_Serie(i).hPath(j)
				#endif
			Next
			If m_Serie(i).ValuesCache <> 0 Then DeAllocate(m_Serie(i).ValuesCache)
		Next
		For i = 0 To m_CandleCount - 1
			If m_Candle(i).CandleDate <> 0 Then WDeAllocate(m_Candle(i).CandleDate)
		Next
		If m_WStringList <> 0 Then _Delete(m_WStringList)
		If m_DoubleList1 <> 0 Then _Delete(m_DoubleList1)
		If m_DoubleList2 <> 0 Then _Delete(m_DoubleList2)
		#ifdef __USE_WINAPI__
			If gToken Then
				GdiplusShutdown(gToken)
			End If
			'UnregisterClass "Chart", GetModuleHandle(NULL)
		#endif
	End Destructor
End Namespace
