'################################################################################
'#  RichTextBox.bi                                                              #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov(2018-2019)  Liu XiaLin                          #
'################################################################################

#include once "RichTextBox.bi"
#ifdef __USE_WINAPI__
	#include once "win/richole.bi"
#endif

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function RichTextBox.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "editstyle": Return @FEditStyle
			Case "selalignment": FSelIntVal = SelAlignment: Return @FSelIntVal
			Case "selbackcolor": FSelIntVal = SelBackColor: Return @FSelIntVal
			Case "selbold": FSelBoolVal = SelBold: Return @FSelBoolVal
			Case "selbullet": FSelBoolVal = SelBullet: Return @FSelBoolVal
			Case "selcharoffset": FSelIntVal = SelCharOffset: Return @FSelIntVal
			Case "selcharset": FSelIntVal = SelCharSet: Return @FSelIntVal
			Case "selcolor": FSelIntVal = SelColor: Return @FSelIntVal
			Case "selfontname": SelFontName: Return FSelFontName
			Case "selfontsize": FSelIntVal = SelFontSize: Return @FSelIntVal
			Case "selindent": FSelIntVal = SelIndent: Return @FSelIntVal
			Case "selitalic": FSelBoolVal = SelItalic: Return @FSelBoolVal
			Case "selprotected": FSelBoolVal = SelProtected: Return @FSelBoolVal
			Case "selrightindent": FSelIntVal = SelRightIndent: Return @FSelIntVal
			Case "selhangingindent": FSelIntVal = SelHangingIndent: Return @FSelIntVal
			Case "seltabcount": FSelIntVal = SelTabCount: Return @FSelIntVal
			Case "selunderline": FSelBoolVal = SelUnderline: Return @FSelBoolVal
			Case "selstrikeout": FSelBoolVal = SelStrikeout: Return @FSelBoolVal
			Case "tabindex": Return @FTabIndex
			Case "textrtf": TextRTF: Return FTextRTF
			Case "zoom": Return @FZoom
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function RichTextBox.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "editstyle": EditStyle = QBoolean(Value)
				Case "selalignment": SelAlignment = *Cast(AlignmentConstants Ptr, Value)
				Case "selbackcolor": SelBackColor = QInteger(Value)
				Case "selbold": SelBold = QBoolean(Value)
				Case "selbullet": SelBullet = QBoolean(Value)
				Case "selcharoffset": SelCharOffset = QInteger(Value)
				Case "selcharset": SelCharSet = QInteger(Value)
				Case "selcolor": SelColor = QInteger(Value)
				Case "selfontname": SelFontName = QWString(Value)
				Case "selfontsize": SelFontSize = QInteger(Value)
				Case "selindent": SelIndent = QInteger(Value)
				Case "selitalic": SelItalic = QBoolean(Value)
				Case "selprotected": SelProtected = QBoolean(Value)
				Case "selrightindent": SelRightIndent = QInteger(Value)
				Case "selhangingindent": SelHangingIndent = QInteger(Value)
				Case "seltabcount": SelTabCount = QInteger(Value)
				Case "selunderline": SelUnderline = QBoolean(Value)
				Case "selstrikeout": SelStrikeout = QBoolean(Value)
				Case "tabindex": TabIndex = QInteger(Value)
				Case "textrtf": TextRTF = QWString(Value)
				Case "zoom": Zoom = QInteger(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Property RichTextBox.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property RichTextBox.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property RichTextBox.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property RichTextBox.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	Private Function RichTextBox.GetTextRange(cpMin As Integer, cpMax As Integer) ByRef As WString
		Dim cpMax2 As Integer = cpMax
		#ifdef __USE_GTK__
			Dim As GtkTextIter _start, _end
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, cpMin)
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_end, cpMax)
			WLet(FSelText, WStr(*gtk_text_buffer_get_text(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, @_end, True)))
		#elseif defined(__USE_WINAPI__)
			Dim txtrange As TEXTRANGE
			If cpMax2 = -1 Then cpMax2 = This.GetTextLength
			FTextRange = _Reallocate(FTextRange, (cpMax - cpMin + 2) * SizeOf(WString))
			txtrange.chrg.cpMin = cpMin
			txtrange.chrg.cpMax = cpMax
			txtrange.lpstrText = FTextRange
			SendMessage(FHandle, EM_GETTEXTRANGE, 0, CInt(@txtrange))
		#elseif defined(__USE_WASM__)
			Dim As UString sRange = WebCmd("gettextrange", WStr(cpMin) & "," & WStr(cpMax2))
			WLet(FTextRange, *sRange.vptr)
		#endif
		If FTextRange> 0 Then Return *FTextRange Else Return ""
	End Function
	
	Private Property RichTextBox.SelAlignment As AlignmentConstants
		#ifdef __USE_GTK__
			Dim As Integer iAlignment = GetIntProperty("justification")
			Return IIf(iAlignment = GTK_JUSTIFY_CENTER, AlignmentConstants.taCenter, IIf(iAlignment = GTK_JUSTIFY_RIGHT, AlignmentConstants.taRight, AlignmentConstants.taLeft))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_ALIGNMENT
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.wAlignment - 1
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getalignment"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelAlignment(Value As AlignmentConstants)
		#ifdef __USE_GTK__
			SetIntProperty "justification", IIf(Value = AlignmentConstants.taLeft, GTK_JUSTIFY_LEFT, IIf(Value = AlignmentConstants.taCenter, GTK_JUSTIFY_CENTER, IIf(Value = AlignmentConstants.taRight, GTK_JUSTIFY_RIGHT, 0)))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_ALIGNMENT
				Select Case Value
				Case AlignmentConstants.taLeft
					Pf.wAlignment = PFA_LEFT
				Case AlignmentConstants.taCenter
					Pf.wAlignment = PFA_CENTER
				Case AlignmentConstants.taRight
					Pf.wAlignment = PFA_RIGHT
				End Select
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "alignment", WStr(CInt(Value))
		#endif
	End Property
	
	Private Property RichTextBox.SelBullet As Boolean
		#ifdef __USE_GTK__
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As Boolean bBullet
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While(list)
			Dim As GtkTextTag Ptr TextTag = list->data
			Dim intval1 As gint, intval2 As gint, ptab_array As PangoTabArray Ptr
			g_object_get(TextTag, "indent", @intval1, "left-margin", @intval2, "tabs", @ptab_array, NULL)
			If intval1 <> -14 AndAlso intval2 = -14 AndAlso ptab_array <> 0 Then bBullet = True
			list = g_slist_next(list)
		Wend
		g_slist_free(list)
		Return bBullet
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_NUMBERING
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.wNumbering = PFN_BULLET
			End If
		#elseif defined(__USE_WASM__)
			Return WebCmd("getbullet") = "1"
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelBullet(Value As Boolean)
		#ifdef __USE_GTK__
			Dim As GtkTextTagTable Ptr TextTagTable = gtk_text_buffer_get_tag_table(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)))
			Dim As GtkTextTag Ptr NeedTextTag, NotNeedTextTag, TrueTextTag, FalseTextTag
			Dim As String NeedTagName, TrueTagName = "Bullet1", FalseTagName = "Bullet0"
			TrueTextTag = gtk_text_tag_table_lookup(TextTagTable, TrueTagName)
			FalseTextTag = gtk_text_tag_table_lookup(TextTagTable, FalseTagName)
			If Value Then
				NeedTextTag = TrueTextTag
				NotNeedTextTag = FalseTextTag
				NeedTagName = TrueTagName
			Else
				NeedTextTag = FalseTextTag
				NotNeedTextTag = TrueTextTag
				NeedTagName = FalseTagName
			End If
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			If NeedTextTag = 0 Then
				NeedTextTag = gtk_text_tag_new(NeedTagName)
				If Value Then
					Dim As PangoTabArray Ptr ptab_array = pango_tab_array_new(2, True)
					pango_tab_array_set_tab(ptab_array, 0, PANGO_TAB_LEFT, 0)
					pango_tab_array_set_tab(ptab_array, 1, PANGO_TAB_LEFT, 14)
					g_object_set(NeedTextTag, "indent", -14, "left-margin", 14, "wrap-mode", GTK_WRAP_WORD, "tabs", ptab_array, NULL)
				Else
					g_object_set(NeedTextTag, "indent", 0, "left-margin", 0, "wrap-mode", GTK_WRAP_WORD, "tabs", 0, NULL)
				End If
				gtk_text_tag_table_add(TextTagTable, NeedTextTag)
			Else
				gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
			End If
			If NotNeedTextTag <> 0 Then gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NotNeedTextTag, @FStart, @FEnd)
			gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_NUMBERING
				Pf.wNumbering = IIf(Value, PFN_BULLET, 0)
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "bullet", WStr(Abs(CInt(Value)))
		#endif
	End Property
	
	Private Property RichTextBox.SelIndent As Integer
		#ifdef __USE_GTK__
			Return gtk_text_view_get_indent(GTK_TEXT_VIEW(widget))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_STARTINDENT
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.dxStartIndent
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getindent"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelIndent(Value As Integer)
		#ifdef __USE_GTK__
			gtk_text_view_set_indent(GTK_TEXT_VIEW(widget), Value)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_STARTINDENT
				Pf.dxStartIndent = Value
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "indent", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelRightIndent As Integer
		#ifdef __USE_GTK__
			Return GetIntProperty("right-margin")
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_RIGHTINDENT
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.dxRightIndent
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getrightindent"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelRightIndent(Value As Integer)
		#ifdef __USE_GTK__
			SetIntProperty("right-margin", Value)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_RIGHTINDENT
				Pf.dxRightIndent = Value
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "rightindent", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelHangingIndent As Integer
		#ifdef __USE_GTK__
			Return GetIntProperty("indent") - SelIndent
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_OFFSET
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.dxOffset
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("gethangingindent"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelHangingIndent(Value As Integer)
		#ifdef __USE_GTK__
			SetIntProperty("indent", SelIndent + Value)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_OFFSET
				Pf.dxOffset = Value
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "hangingindent", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelTabCount As Integer
		#ifdef __USE_GTK__
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As PangoTabArray Ptr ptab_array
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While(list)
			Dim As GtkTextTag Ptr TextTag = list->data
			list = g_slist_next(list)
			g_object_get(TextTag, "tabs", @ptab_array, NULL)
			If ptab_array <> 0 Then Exit While
		Wend
		g_slist_free(List)
		If ptab_array = 0 Then Return 0
		Dim As Integer sTabCount = pango_tab_array_get_size(ptab_array)
		pango_tab_array_free(ptab_array)
		Return sTabCount
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_TABSTOPS
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Return Pf.cTabCount
			End If
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelTabCount(Value As Integer)
		#ifdef __USE_GTK__
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As PangoTabArray Ptr ptab_array
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While(list)
			Dim As GtkTextTag Ptr TextTag = list->data
			list = g_slist_next(list)
			g_object_get(TextTag, "tabs", @ptab_array, NULL)
			If ptab_array <> 0 Then Exit While
		Wend
		g_slist_free(List)
		If ptab_array = 0 Then
			ptab_array = pango_tab_array_new(Value, True)
		Else
			pango_tab_array_resize(ptab_array, Value)
		End If
		Dim As GtkTextTag Ptr TextTag = gtk_text_tag_new("Tabs")
		g_object_set(TextTag, "tabs", ptab_array, NULL)
		gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), TextTag, @FStart, @FEnd)
		g_object_unref(TextTag)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Pf.dwMask = PFM_TABSTOPS
				Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				Pf.cTabCount = Value
				Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
			End If
		#endif
	End Property
	
	Private Property RichTextBox.SelTabs(sElement As Integer) As Integer
		#ifdef __USE_GTK__
			If sElement >= 0 AndAlso sElement < SelTabCount Then
				Dim As GtkTextIter FStart, FEnd
				gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
				Dim As PangoTabArray Ptr ptab_array
				Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
				While(list)
				Dim As GtkTextTag Ptr TextTag = list->data
				list = g_slist_next(list)
				g_object_get(TextTag, "tabs", @ptab_array, NULL)
				If ptab_array <> 0 Then Exit While
			Wend
			g_slist_free(List)
			If ptab_array = 0 Then Return 0
			Dim As gint Value
			pango_tab_array_get_tab(ptab_array, sElement, PANGO_TAB_LEFT, @Value)
			Return Value
		End If
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				If sElement >= 0 AndAlso sElement <= 31 Then
					Pf.dwMask = PFM_TABSTOPS
					Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
					Return Pf.rgxTabs(sElement)
				End If
			End If
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelTabs(sElement As Integer, Value As Integer)
		#ifdef __USE_GTK__
			If sElement >= 0 AndAlso sElement < SelTabCount Then
				Dim As GtkTextIter FStart, FEnd
				gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
				Dim As PangoTabArray Ptr ptab_array
				Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
				While(list)
				Dim As GtkTextTag Ptr TextTag = list->data
				list = g_slist_next(list)
				g_object_get(TextTag, "tabs", @ptab_array, NULL)
				If ptab_array <> 0 Then Exit While
			Wend
			g_slist_free(List)
			If ptab_array = 0 Then ptab_array = pango_tab_array_new(sElement + 1, True)
			pango_tab_array_set_tab(ptab_array, sElement, PANGO_TAB_LEFT, Value)
			gtk_text_view_set_tabs(GTK_TEXT_VIEW(widget), ptab_array)
			Dim As GtkTextTag Ptr TextTag = gtk_text_tag_new("Tabs")
			g_object_set(TextTag, "tabs", ptab_array, NULL)
			gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), TextTag, @FStart, @FEnd)
			g_object_unref(TextTag)
		End If
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				If sElement >= 0 AndAlso sElement <= 31 Then
					Pf.dwMask = PFM_TABSTOPS
					Perform(EM_GETPARAFORMAT, 0, Cast(LPARAM, @Pf))
					Pf.rgxTabs(sElement) = Value
					Perform(EM_SETPARAFORMAT, 0, Cast(LPARAM, @Pf))
				End If
			End If
		#endif
	End Property
	
	Private Property RichTextBox.SelBackColor As Integer
		#ifdef __USE_GTK__
			Return BGRToRGBA(ValInt(GetStrProperty("background")))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf2.dwMask = CFM_BACKCOLOR
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf2))
				Return BGRToRGBA(Cf2.crBackColor)
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getbackcolor"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelBackColor(Value As Integer)
		#ifdef __USE_GTK__
			'SetStrProperty "background", "#" & Hex(RGBAToBGR(Value), 6), True
			SetStrProperty "background", "#" & Hex(Value, 6), True
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf2.dwMask = CFM_BACKCOLOR
				Cf2.dwEffects = 0
				'Cf2.crBackColor = RGBAToBGR(Value)
				Cf2.crBackColor = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf2))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "backcolor", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelColor As Integer
		#ifdef __USE_GTK__
			Return BGRToRGBA(ValInt(GetStrProperty("foreground")))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_COLOR
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return BGRToRGBA(Cf.crTextColor)
			End If
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getcolor"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelColor(Value As Integer)
		#ifdef __USE_GTK__
			'SetStrProperty "foreground", "#" & Hex(RGBAToBGR(Value), 6), True
			SetStrProperty "foreground", "#" & Hex(Value, 6), True
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				'Dim As CHARFORMAT2 Cf
				'Cf.cbSize = SizeOf(Cf)
				'Cf.dwMask = CFM_COLOR
				'Cf.crTextColor = RGBAToBGR(Value)
				'SendMessage(FHandle, EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				'Cf.cbSize = SizeOf(Cf)
				Cf.dwMask = CFM_COLOR
				Cf.dwEffects = 0
				'Cf.crTextColor = RGBAToBGR(Value)
				Cf.crTextColor = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "color", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelFontName ByRef As WString
		#ifdef __USE_GTK__
			Return GetStrProperty("family")
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_FACE
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				WLet(FSelFontName, Cf.szFaceName)
				Return *FSelFontName
			End If
		#elseif defined(__USE_WASM__)
			Dim As UString sName = WebCmd("getfontname")
			WLet(FSelFontName, *sName.vptr)
			Return *FSelFontName
		#endif
		Return Font.Name
	End Property
	
	Private Property RichTextBox.SelFontName(ByRef Value As WString)
		#ifdef __USE_GTK__
			SetStrProperty("family", Value)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_FACE
				Cf.szFaceName = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "fontname", Value
		#endif
	End Property
	
	Private Property RichTextBox.SelFontSize As Integer
		#ifdef __USE_GTK__
			Return GetIntProperty("size")
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_SIZE
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.yHeight
			End If
		#elseif defined(__USE_WASM__)
			'The size is in twips like on Windows (yHeight of CHARFORMAT)
			Return ValInt(WebCmd("getfontsize")) * 20
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelFontSize(Value As Integer)
		#ifdef __USE_GTK__
			SetIntProperty "size", Value
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_SIZE
				Cf.yHeight = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "fontsize", WStr(Value / 20)
		#endif
	End Property
	
	#ifdef __USE_GTK__
		Private Function RichTextBox.GetStrProperty(sProperty As String) ByRef As WString
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While (list)
				Dim As GtkTextTag Ptr TextTag = list->data
				Dim As gchar Ptr strval
				g_object_get(TextTag, sProperty, @strval, NULL)
				If *strval <> "" Then WLet(FSelWStrVal, WStr(*strval))
				list = g_slist_next(list)
			Wend
			g_slist_free(list)
			If FSelWStrVal > 0 Then Return *FSelWStrVal Else Return ""
		End Function
		
		Private Sub RichTextBox.SetStrProperty(sProperty As String, ByRef Value As WString, WithoutPrevValue As Boolean = False)
			Dim As GtkTextTagTable Ptr TextTagTable = gtk_text_buffer_get_tag_table(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)))
			Dim As GtkTextTag Ptr NeedTextTag, NotNeedTextTag
			Dim As String NeedTagName = sProperty & Value, NotNeedTagName = sProperty & IIf(WithoutPrevValue, "", GetStrProperty(sProperty))
			NeedTextTag = gtk_text_tag_table_lookup(TextTagTable, NeedTagName)
			NotNeedTextTag = gtk_text_tag_table_lookup(TextTagTable, NotNeedTagName)
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			If NeedTextTag = 0 Then
				NeedTextTag = gtk_text_tag_new(NeedTagName)
				g_object_set(NeedTextTag, sProperty, ToUtf8(Value), NULL)
				gtk_text_tag_table_add(TextTagTable, NeedTextTag)
			Else
				gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
			End If
			If NotNeedTextTag <> 0 Then gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NotNeedTextTag, @FStart, @FEnd)
			gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
		End Sub
		
		Private Function RichTextBox.GetIntProperty(sProperty As String) As Integer
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As Integer iResult
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While (list)
				Dim As GtkTextTag Ptr TextTag = list->data
				Dim As gint intval
				g_object_get(TextTag, sProperty, @intval, NULL)
				If intval <> 0 Then iResult = intval
				list = g_slist_next(list)
			Wend
			g_slist_free(list)
			Return iResult
		End Function
		
		Private Sub RichTextBox.SetIntProperty(sProperty As String, Value As Integer)
			Dim As GtkTextTagTable Ptr TextTagTable = gtk_text_buffer_get_tag_table(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)))
			Dim As GtkTextTag Ptr NeedTextTag, NotNeedTextTag
			Dim As String NeedTagName = sProperty & Str(Value), NotNeedTagName = sProperty & Str(GetIntProperty(sProperty))
			NeedTextTag = gtk_text_tag_table_lookup(TextTagTable, NeedTagName)
			NotNeedTextTag = gtk_text_tag_table_lookup(TextTagTable, NotNeedTagName)
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			If NeedTextTag = 0 Then
				NeedTextTag = gtk_text_tag_new(NeedTagName)
				g_object_set(NeedTextTag, sProperty, Value, NULL)
				gtk_text_tag_table_add(TextTagTable, NeedTextTag)
			Else
				gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
			End If
			If NotNeedTextTag <> 0 Then gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NotNeedTextTag, @FStart, @FEnd)
			gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
		End Sub
		
		Private Function RichTextBox.GetBoolProperty(sProperty As String, NeedValue As Integer) As Boolean
			Dim As GtkTextTagTable Ptr TextTagTable = gtk_text_buffer_get_tag_table(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)))
			Dim As GtkTextTag Ptr NeedTextTag
			Dim As String NeedTagName = sProperty & Str(NeedValue)
			NeedTextTag = gtk_text_tag_table_lookup(TextTagTable, NeedTagName)
			If NeedTextTag = 0 Then Return False
			Dim As GtkTextIter FStart, FEnd
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Dim As Boolean bResult
			Dim As GSList Ptr list = gtk_text_iter_get_tags(@FStart)
			While (list)
				Dim As GtkTextTag Ptr TextTag = list->data
				If NeedTextTag = TextTag Then bResult = True: Exit While
				list = g_slist_next(list)
			Wend
			g_slist_free(list)
			Return bResult
		End Function
		
		Private Sub RichTextBox.SetBoolProperty(sProperty As String, Value As Boolean, TrueValue As Integer, FalseValue As Integer, StartChar As Integer = -1, EndChar As Integer = -1)
			Dim As GtkTextTagTable Ptr TextTagTable = gtk_text_buffer_get_tag_table(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)))
			Dim As GtkTextTag Ptr NeedTextTag, NotNeedTextTag, TrueTextTag, FalseTextTag
			Dim As String NeedTagName, TrueTagName = sProperty & Str(TrueValue), FalseTagName = sProperty & Str(FalseValue)
			TrueTextTag = gtk_text_tag_table_lookup(TextTagTable, TrueTagName)
			FalseTextTag = gtk_text_tag_table_lookup(TextTagTable, FalseTagName)
			If Value Then
				NeedTextTag = TrueTextTag
				NotNeedTextTag = FalseTextTag
				NeedTagName = TrueTagName
			Else
				NeedTextTag = FalseTextTag
				NotNeedTextTag = TrueTextTag
				NeedTagName = FalseTagName
			End If
			Dim As GtkTextIter FStart, FEnd
			If StartChar = -1 OrElse EndChar = -1 Then
				gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @FStart, @FEnd)
			Else
				Dim As GtkTextBuffer Ptr buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget))
				gtk_text_buffer_get_iter_at_offset(buffer, @FStart, StartChar)
				gtk_text_buffer_get_iter_at_offset(buffer, @FEnd, EndChar)
			End If
			If NeedTextTag = 0 Then
				NeedTextTag = gtk_text_tag_new(NeedTagName)
				g_object_set(NeedTextTag, sProperty, IIf(Value, TrueValue, FalseValue), NULL)
				gtk_text_tag_table_add(TextTagTable, NeedTextTag)
			Else
				gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
			End If
			If NotNeedTextTag <> 0 Then gtk_text_buffer_remove_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NotNeedTextTag, @FStart, @FEnd)
			gtk_text_buffer_apply_tag(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), NeedTextTag, @FStart, @FEnd)
		End Sub
	#endif
	
	Private Property RichTextBox.SelBold As Boolean
		#ifdef __USE_GTK__
			Return GetBoolProperty("weight", PANGO_WEIGHT_BOLD)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_BOLD
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.dwEffects And CFE_BOLD
			End If
		#elseif defined(__USE_WASM__)
			Return WebCmd("getbold") = "1"
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelBold(Value As Boolean)
		#ifdef __USE_GTK__
			SetBoolProperty "weight", Value, PANGO_WEIGHT_BOLD, PANGO_WEIGHT_NORMAL
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_BOLD
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				If Value Then
					Cf.dwEffects = Cf.dwEffects Or CFE_BOLD
				Else
					Cf.dwEffects = Cf.dwEffects And Not CFE_BOLD
				End If
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "bold", WStr(Abs(CInt(Value)))
		#endif
	End Property
	
	Private Property RichTextBox.SelItalic As Boolean
		#ifdef __USE_GTK__
			Return GetBoolProperty("style", PANGO_STYLE_ITALIC)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_ITALIC
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.dwEffects And CFE_ITALIC
			End If
		#elseif defined(__USE_WASM__)
			Return WebCmd("getitalic") = "1"
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelItalic(Value As Boolean)
		#ifdef __USE_GTK__
			SetBoolProperty "style", Value, PANGO_STYLE_ITALIC, PANGO_STYLE_NORMAL
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_ITALIC
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				If Value Then
					Cf.dwEffects = Cf.dwEffects Or CFE_ITALIC
				Else
					Cf.dwEffects = Cf.dwEffects And Not CFE_ITALIC
				End If
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "italic", WStr(Abs(CInt(Value)))
		#endif
	End Property
	
	Private Property RichTextBox.SelUnderline As Boolean
		#ifdef __USE_GTK__
			Return GetBoolProperty("underline", PANGO_UNDERLINE_SINGLE)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_UNDERLINE
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.dwEffects And CFE_UNDERLINE
			End If
		#elseif defined(__USE_WASM__)
			Return WebCmd("getunderline") = "1"
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelUnderline(Value As Boolean)
		#ifdef __USE_GTK__
			SetBoolProperty "style", Value, PANGO_UNDERLINE_SINGLE, PANGO_UNDERLINE_NONE
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_UNDERLINE
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				If Value Then
					Cf.dwEffects = Cf.dwEffects Or CFE_UNDERLINE
				Else
					Cf.dwEffects = Cf.dwEffects And Not CFE_UNDERLINE
				End If
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "underline", WStr(Abs(CInt(Value)))
		#endif
	End Property
	
	Private Property RichTextBox.SelStrikeout As Boolean
		#ifdef __USE_GTK__
			Return GetBoolProperty("strikethrough", True)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_STRIKEOUT
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.dwEffects And CFE_STRIKEOUT
			End If
		#elseif defined(__USE_WASM__)
			Return WebCmd("getstrikeout") = "1"
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelStrikeout(Value As Boolean)
		#ifdef __USE_GTK__
			SetBoolProperty "strikethrough", Value, True, False
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_STRIKEOUT
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				If Value Then
					Cf.dwEffects = Cf.dwEffects Or CFE_STRIKEOUT
				Else
					Cf.dwEffects = Cf.dwEffects And Not CFE_STRIKEOUT
				End If
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "strikeThrough", WStr(Abs(CInt(Value)))
		#endif
	End Property
	
	Private Property RichTextBox.SelProtected As Boolean
		#ifdef __USE_GTK__
			Return GetBoolProperty("editable", True)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_PROTECTED
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.dwEffects And CFE_PROTECTED
			End If
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelProtected(Value As Boolean)
		#ifdef __USE_GTK__
			SetBoolProperty "editable", Value, True, False
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_PROTECTED
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				If Value Then
					Cf.dwEffects = Cf.dwEffects Or CFE_PROTECTED
				Else
					Cf.dwEffects = Cf.dwEffects And Not CFE_PROTECTED
				End If
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#endif
	End Property
	
	Private Property RichTextBox.SelCharOffset As Integer
		#ifdef __USE_GTK__
			Return GetIntProperty("rise")
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_OFFSET
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.yOffset
			End If
		#elseif defined(__USE_WASM__)
			'Superscript (> 0) or subscript (< 0), in twips like on Windows
			Return ValInt(WebCmd("getcharoffset"))
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelCharOffset(Value As Integer)
		#ifdef __USE_GTK__
			SetIntProperty("rise", Value)
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Cf.dwMask = CFM_OFFSET
				Cf.yOffset = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#elseif defined(__USE_WASM__)
			WebCmd "charoffset", WStr(Value)
		#endif
	End Property
	
	Private Property RichTextBox.SelCharSet As Integer
		#ifdef __USE_WINAPI__
			If FHandle Then
				Cf.dwMask = CFM_CHARSET
				Perform(EM_GETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
				Return Cf.bCharSet
			End If
		#endif
		Return 0
	End Property
	
	Private Property RichTextBox.SelCharSet(Value As Integer)
		#ifdef __USE_WINAPI__
			If FHandle Then
				Cf.dwMask = CFM_CHARSET
				Cf.bCharSet = Value
				Perform(EM_SETCHARFORMAT, SCF_SELECTION, Cast(LPARAM, @Cf))
			End If
		#endif
	End Property
	
	Private Function RichTextBox.GetCharIndexFromPos(p As My.Sys.Drawing.Point) As Integer
		#ifdef __USE_WINAPI__
			Return Perform(EM_CHARFROMPOS, 0, CInt(@p))
		#elseif defined(__USE_GTK__)
			Dim As GtkTextIter TextIter
			gtk_text_view_get_iter_at_position(GTK_TEXT_VIEW(widget), @TextIter, 0, p.X, p.Y)
			Return gtk_text_iter_get_offset(@TextIter)
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getcharindexfrompos", WStr(p.X) & "," & WStr(p.Y)))
		#else
			Return 0
		#endif
	End Function
	
	Private Property RichTextBox.Zoom As Integer
		#ifdef __USE_WINAPI__
			If Handle Then
				FZoom = 100
				Perform(EM_GETZOOM, CInt(@FZoomWP), CInt(@FZoomLP))
				If (FZoomLP > 0) Then FZoom = MulDiv(100, FZoomWP, FZoomLP)
			End If
		#endif
		Return FZoom
	End Property
	
	Private Property RichTextBox.Zoom(Value As Integer)
		FZoom = Value
		#ifdef __USE_WINAPI__
			If Value = 0 Then
				Perform(EM_SETZOOM, 0, 0)
			Else
				Perform(EM_SETZOOM, Value, 100)
			End If
		#elseif defined(__USE_WASM__)
			If FHandle Then WebCmd "zoom", WStr(IIf(Value = 0, 100, Value))
		#endif
	End Property
	
	Private Function RichTextBox.BottomLine As Integer
		#ifdef __USE_WINAPI__
			Dim r As ..Rect, i As Integer
			Perform(EM_GETRECT, 0, CInt(@r))
			r.Left = r.Left + 1
			r.Top  = r.Bottom - 2
			i = Perform(EM_CHARFROMPOS, 0, CInt(@r))
			Return Perform(EM_EXLINEFROMCHAR, 0, i)
		#elseif defined(__USE_GTK__)
			Return 0
		#elseif defined(__USE_WASM__)
			Return ValInt(WebCmd("getbottomline"))
		#else
			Return 0
		#endif
	End Function
	
	Private Function RichTextBox.CanRedo As Boolean
		#ifdef __USE_WINAPI__
			If FHandle Then
				Return (Perform(EM_CANREDO, 0, 0) <> 0)
			Else
				Return 0
			End If
		#elseif defined(__USE_GTK__)
			Return 0
		#elseif defined(__USE_WASM__)
			Return WebCmd("getcanredo") = "1"
		#else
			Return False
		#endif
	End Function
	
	Private Sub RichTextBox.Undo
		#ifdef __USE_WINAPI__
			If FHandle Then Perform(EM_UNDO, 0, 0)
		#elseif defined(__USE_WASM__)
			WebCmd "undo"
		#endif
	End Sub
	
	Private Sub RichTextBox.Redo
		#ifdef __USE_WINAPI__
			If FHandle Then Perform(EM_REDO, 0, 0)
		#elseif defined(__USE_WASM__)
			WebCmd "redo"
		#endif
	End Sub
	
	Private Function RichTextBox.Find(ByRef Value As WString) As Boolean
		#ifdef __USE_WINAPI__
			If FHandle = 0 Then Return False
			Dim ft As FINDTEXTEX, Result As Integer
			FFindText = _Reallocate(FFindText, (Len(Value) + 1) * SizeOf(FFindText))
			*FFindText = Value
			ft.lpstrText = FFindText
			ft.chrg.cpMin = 0
			ft.chrg.cpMax = -1
			Result = Perform(EM_FINDTEXTEX, FR_DOWN, Cast(LPARAM, @ft))
			If Result = -1 Then
				Return False
			Else
				Perform(EM_EXSETSEL, 0, Cast(LPARAM, @ft.chrgText))
				Return True
			End If
		#elseif defined(__USE_GTK__)
			Dim As GtkTextIter _start, _end, match_start, match_end
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, 0)
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_end, gtk_text_buffer_get_char_count(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget))))
			Dim As Boolean bResult = gtk_text_iter_forward_search(@_start, ToUtf8(Value), GTK_TEXT_SEARCH_TEXT_ONLY, @match_start, @match_end, @_end)
			If bResult Then gtk_text_buffer_select_range(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @match_start, @match_end)
			Return bResult
		#elseif defined(__USE_WASM__)
			WLet(FFindText, Value)
			Return ValInt(WebCmd("find", "0,0," & Value)) >= 0
		#else
			Return False
		#endif
	End Function
	
	Private Function RichTextBox.FindNext(ByRef Value As WString = "") As Boolean
		#ifdef __USE_WINAPI__
			If FHandle = 0 Then Return False
			Dim ft As FINDTEXTEX, Result As Integer
			If Value <> "" Then
				FFindText = _Reallocate(FFindText, (Len(Value) + 1) * SizeOf(FFindText))
				*FFindText = Value
			End If
			If FFindText = 0 Then Return False
			Perform(EM_EXGETSEL, 0, Cast(LPARAM, @ft.chrg))
			ft.lpstrText = FFindText
			If ft.chrg.cpMin <> ft.chrg.cpMax Then
				ft.chrg.cpMin = ft.chrg.cpMax
			End If
			ft.chrg.cpMax = -1
			Result = Perform(EM_FINDTEXTEX, FR_DOWN, Cast(LPARAM, @ft))
			If Result = -1 Then
				Return False
			Else
				Perform(EM_EXSETSEL, 0, Cast(LPARAM, @ft.chrgText))
				Return True
			End If
		#elseif defined(__USE_GTK__)
			Dim As GtkTextIter _start, _end, sel_start, sel_end, match_start, match_end
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, 0)
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_end, gtk_text_buffer_get_char_count(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget))))
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @sel_start, @sel_end)
			Dim As Boolean bResult = gtk_text_iter_forward_search(@sel_end, ToUtf8(Value), GTK_TEXT_SEARCH_TEXT_ONLY, @match_start, @match_end, @_end)
			If bResult Then gtk_text_buffer_select_range(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @match_start, @match_end)
			Return bResult
		#elseif defined(__USE_WASM__)
			If Value <> "" Then WLet(FFindText, Value)
			If FFindText = 0 Then Return False
			'From the end of the selection
			Dim As UString sSel = WebCmd("getsel")
			Dim As Integer iFrom = ValInt(Mid(*sSel.vptr, InStr(*sSel.vptr, ",") + 1))
			Return ValInt(WebCmd("find", WStr(iFrom) & ",0," & *FFindText)) >= 0
		#else
			Return False
		#endif
	End Function
	
	Private Function RichTextBox.FindPrev(ByRef Value As WString = "") As Boolean
		#ifdef __USE_WINAPI__
			If FHandle = 0 Then Return False
			Dim ft As FINDTEXTEX, Result As Integer
			If Value <> "" Then
				FFindText = _Reallocate(FFindText, (Len(Value) + 1) * SizeOf(FFindText))
				*FFindText = Value
			End If
			If FFindText = 0 Then Return False
			Perform(EM_EXGETSEL, 0, Cast(LPARAM, @ft.chrg))
			ft.lpstrText = FFindText
			ft.chrg.cpMax = 0
			Result = Perform(EM_FINDTEXTEX, 0, Cast(LPARAM, @ft))
			If Result = -1 Then
				Return False
			Else
				Perform(EM_EXSETSEL, 0, Cast(LPARAM, @ft.chrgText))
				Return True
			End If
		#elseif defined(__USE_GTK__)
			Dim As GtkTextIter _start, _end, sel_start, sel_end, match_start, match_end
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, 0)
			gtk_text_buffer_get_iter_at_offset(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_end, gtk_text_buffer_get_char_count(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget))))
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @sel_start, @sel_end)
			Dim As Boolean bResult = gtk_text_iter_backward_search(@sel_start, ToUtf8(Value), GTK_TEXT_SEARCH_TEXT_ONLY, @match_start, @match_end, @_start)
			If bResult Then gtk_text_buffer_select_range(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @match_start, @match_end)
			Return bResult
		#elseif defined(__USE_WASM__)
			If Value <> "" Then WLet(FFindText, Value)
			If FFindText = 0 Then Return False
			'Before the start of the selection
			Dim As UString sSel = WebCmd("getsel")
			Return ValInt(WebCmd("find", WStr(ValInt(*sSel.vptr)) & ",1," & *FFindText)) >= 0
		#else
			Return False
		#endif
	End Function
	
	#ifdef __USE_WINAPI__
		Private Sub RichTextBox.WndProc(ByRef message As Message)
		End Sub
	#endif
	
	Private Property RichTextBox.Enabled As Boolean
		If FDarkMode Then
			Return FEnabled
		Else
			Return Base.Enabled
		End If
	End Property
	
	Private Property RichTextBox.Enabled(Value As Boolean)
		If FDarkMode Then
			FEnabled = Value
			#ifdef __USE_WINAPI__
				If Value Then
					ChangeStyle WS_TABSTOP, FTabStop
				Else
					ChangeStyle WS_TABSTOP, False
					If Not IsWindowEnabled(FHandle) Then EnableWindow FHandle, True
				End If
			#endif
		Else
			Base.Enabled = Value
		End If
	End Property
	
	Private Sub RichTextBox.ProcessMessage(ByRef message As Message)
		#ifdef __USE_WINAPI__
			Select Case message.Msg
			Case CM_COMMAND
				Select Case message.wParamHi
				Case EN_SELCHANGE
					If OnSelChange Then OnSelChange(*Designer, This)
					message.Result = 0
				Case EN_REQUESTRESIZE
					With Cast(REQRESIZE Ptr, message.lParam)->rc
						If OnResize Then OnResize(*Designer, This, UnScaleX(.Right - .Left), UnScaleY(.Bottom - .Top))
					End With
				Case EN_PROTECTED
					Static As Boolean AllowChange  = 1
					With Cast(ENPROTECTED Ptr, message.lParam)->chrg
						If OnProtectChange Then
							OnProtectChange(*Designer, This, .cpMin, .cpMax, AllowChange)
							If Not AllowChange Then message.Result = 1
						End If
					End With
				End Select
			Case WM_PASTE
				Dim Action As Integer = 1
				If OnPaste Then OnPaste(*Designer, This, Action)
				Select Case Action
				Case 0: message.Result = -1
				Case 1: message.Result = 0
				Case 2: message.Result = -2
					Dim As REPASTESPECIAL reps
					reps.dwAspect = 0
					reps.dwParam = 0
					message.Msg = EM_PASTESPECIAL
					message.wParam = CF_TEXT
					message.lParam = Cast(LPARAM, @reps)
				End Select
			Case WM_DPICHANGED
				Base.ProcessMessage message
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					If FDarkMode Then
						SetDark True
					End If
				Else
					If Not FDarkMode Then
						SetDark False
					End If
				End If
				If ReadOnly AndAlso FTextRTF <> 0 Then TextRTF = *FTextRTF
				Return
			Case WM_SETCURSOR
				If m_bMenuOpen OrElse FDarkMode AndAlso Not FEnabled Then
					message.Result = Cast(LRESULT, SetCursor(LoadCursor(NULL, IDC_ARROW)))
				End If
			Case WM_MOUSEACTIVATE
				If FDarkMode AndAlso Not FEnabled Then
					message.Result = MA_NOACTIVATEANDEAT
					Return
				End If
			Case WM_KEYDOWN
				If FDarkMode AndAlso Not FEnabled Then
					message.Result = -1
					Return
				End If
			Case WM_SETFOCUS
				If FDarkMode AndAlso Not FEnabled Then
					message.Result = -1
					Return
				End If
			Case WM_RBUTTONUP
				If ContextMenu Then
					If ContextMenu->Handle Then
						DownButton = -1
						Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(message.lParam))
						Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(message.lParam))
						If OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseUp(*Designer, This, 1, MouseX, MouseY, message.wParam And &HFFFF)
						Dim As ..Point P
						P.X = GET_X_LPARAM(message.lParam)
						P.Y = GET_Y_LPARAM(message.lParam)
						.ClientToScreen(FHandle, @P)
						m_bMenuOpen = True
						ContextMenu->ParentWindow = @This
						ContextMenu->Popup(P.X, P.Y)
						m_bMenuOpen = False
						Return
					End If
				End If
			Case WM_PAINT
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					If Not FDarkMode Then
						SetDark True
					End If
				Else
					If FDarkMode Then
						SetDark False
					End If
				End If
				Dim As Any Ptr cp = GetClassProc(message.hWnd)
				If cp <> 0 Then
					message.Result = CallWindowProc(cp, message.hWnd, message.Msg, message.wParam, message.lParam)
				End If
				Dim As HDC Dc
				Dc = GetWindowDC(Handle)
				Dim As Rect r = Type( 0 )
				GetWindowRect(message.hWnd, @r)
				r.Right -= r.Left
				r.Bottom -= r.Top
				r.Left = 0
				r.Top = 0
				Dim As HPEN NewPen
				Dim As HPEN PrevPen
				Dim As HBRUSH PrevBrush
				NewPen = CreatePen(PS_SOLID, 1, BGR(130, 135, 144))
				PrevPen = SelectObject(Dc, NewPen)
				PrevBrush = SelectObject(Dc, GetStockObject(NULL_BRUSH))
				Rectangle Dc, r.Left, r.Top, r.Right, r.Bottom
				DeleteObject NewPen
				r.Right -= 1
				r.Bottom -= 1
				r.Left = 1
				r.Top = 1
				If FDarkMode Then
					NewPen = CreatePen(PS_SOLID, 1, darkBkColor)
				Else
					NewPen = CreatePen(PS_SOLID, 1, FBackColor)
				End If
				SelectObject(Dc, NewPen)
				Rectangle Dc, r.Left, r.Top, r.Right, r.Bottom
				SelectObject(Dc, PrevPen)
				SelectObject(Dc, PrevBrush)
				ReleaseDC(FHandle, Dc)
				DeleteObject NewPen
				message.Result = 0
				Return
			End Select
		#endif
		Base.ProcessMessage(message)
	End Sub
	
	Private Property RichTextBox.EditStyle As Boolean
		Return FEditStyle
	End Property
	
	Private Property RichTextBox.EditStyle(Value As Boolean)
		FEditStyle = Value
		#ifdef __USE_WINAPI__
			If FHandle Then
				If FEditStyle Then Perform(EM_SETEDITSTYLE, 1, 1)
			End If
		#endif
	End Property
	
	Private Property RichTextBox.SelText ByRef As WString
		Dim As Integer LStart, LEnd
		#ifdef __USE_GTK__
			Dim As GtkTextIter _start, _end
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, @_end)
			WLet(FSelText, WStr(*gtk_text_buffer_get_text(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, @_end, True)))
		#elseif defined(__USE_WINAPI__)
			If FHandle Then
				Dim charArr As CHARRANGE
				SendMessage(FHandle, EM_GETSEL, CInt(@LStart), CInt(@LEnd))
				If LEnd - LStart <= 0 Then
					FSelText = _Reallocate(FSelText, SizeOf(WString))
					*FSelText = ""
				Else
					FSelText = _Reallocate(FSelText, (LEnd - LStart + 1 + 1) * SizeOf(WString))
					*FSelText = String(LEnd - LStart + 1, 0)
					SendMessage(FHandle, EM_GETSELTEXT, 0, Cast(LPARAM, FSelText))
				End If
			End If
		#elseif defined(__USE_WASM__)
			Dim As UString sSel = WebCmd("getseltext")
			WLet(FSelText, *sSel.vptr)
		#endif
		If FSelText > 0 Then Return *FSelText Else Return ""
	End Property
	
	Private Property RichTextBox.SelText(ByRef Value As WString)
		WLet(FSelText, Value)
		#ifdef __USE_GTK__
			Dim As GtkTextIter _start, _end
			' An empty FreeBASIC String passes a NULL pointer, GTK rejects it
			If Value <> "" Then gtk_text_buffer_insert_at_cursor(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), ToUtf8(Value), -1)
		#elseif defined(__USE_WINAPI__)
			Dim stSetText As SETTEXTEX
			stSetText.flags = ST_KEEPUNDO
			stSetText.codepage = 1200
			SendMessage(FHandle, EM_REPLACESEL, Cast(WPARAM, @stSetText), Cast(LPARAM, FSelText))
		#elseif defined(__USE_WASM__)
			WebCmd "seltext", Value
		#endif
	End Property
	
	#ifdef __USE_WINAPI__
		Private Function RichTextBox.StreamInProc(hFile As ..HANDLE, pBuffer As PVOID, NumBytes As Integer, pBytesRead As Integer Ptr) As BOOL
			Dim As Integer length
			ReadFile(hFile, pBuffer, NumBytes, Cast(LPDWORD, @length), 0)
			*pBytesRead = length
			If length = 0 Then
				Return 1
			End If
		End Function
		
		Private Function RichTextBox.StreamOutProc (hFile As ..HANDLE, pBuffer As PVOID, NumBytes As Integer, pBytesWritten As Integer Ptr) As BOOL
			Dim As Integer length
			WriteFile(hFile, pBuffer, NumBytes, Cast(LPDWORD, @length), 0)
			*pBytesWritten = length
			If length = 0 Then
				Return 1
			End If
		End Function
		
		Private Function RichTextBox.GetTextCallback(dwCookie As DWORD_PTR, pbBuff As Byte Ptr, cb As Long, pcb As Long Ptr) As DWORD
			'The bytes of the RTF (EM_STREAMOUT, SF_RTF: 7-bit text, the other characters are \'xx and \uN) go to a String
			Dim As String Ptr pText = Cast(String Ptr, dwCookie)
			If pText <> 0 AndAlso cb > 0 Then
				Dim As Integer OldLen = Len(*pText)
				*pText &= Space(cb)
				memcpy(StrPtr(*pText) + OldLen, pbBuff, cb)
			End If
			*pcb = cb
			Return 0
		End Function
	#endif
	
	#ifdef __USE_GTK__
		'GTK: the RTF in the buffer of the text view. The groups keep their formatting (a stack of the states); the tables of
		'the fonts and of the colors are read, the other destinations ({\* ...}, info, stylesheet) are left out. The text
		'gets the tags of its formatting: bold, italic, underline, strikeout, the font (\f), the size (\fs), the color (\cf),
		'the background (\highlight, \cb) and the left indent (\li); the cells of a table are divided by a line, the PNG and
		'JPEG pictures (\pict) are put into the text
		Type MffRtfState
			Bold As Boolean
			Italic As Boolean
			Underline As Boolean
			Strike As Boolean
			FontIndex As Integer
			HalfPoints As Integer
			Fore As Integer
			Back As Integer
			LeftTwips As Integer
			FirstTwips As Integer
			'0 - text, 1 - the table of the fonts, 2 - the table of the colors, 3 - a picture, 4 - left out
			Dest As Integer
		End Type

		Private Function MffRtfLum(C As Long) As Double
			Return (((C Shr 16) And &HFF) * 0.299 + ((C Shr 8) And &HFF) * 0.587 + (C And &HFF) * 0.114) / 255
		End Function

		Private Function MffRtfHex(C As Long) As String
			Return "#" & Hex(C And &HFFFFFF, 6)
		End Function

		'The tag of the formatting (made once in the table of the tags of the buffer)
		Private Function MffRtfTag(buffer As GtkTextBuffer Ptr, ByRef S As MffRtfState, Fonts() As String, RtfColors() As Long, ThemeLum As Double, ByRef RowTabs As String) As GtkTextTag Ptr
			Dim As String Family, Fore, Back
			If S.FontIndex >= 0 AndAlso S.FontIndex <= UBound(Fonts) Then Family = Fonts(S.FontIndex)
			Dim As Long ForeColor = -1, BackColor = -1
			If S.Fore > 0 AndAlso S.Fore <= UBound(RtfColors) Then ForeColor = RtfColors(S.Fore)
			If S.Back > 0 AndAlso S.Back <= UBound(RtfColors) Then BackColor = RtfColors(S.Back)
			If ForeColor >= 0 AndAlso BackColor >= 0 AndAlso Abs(MffRtfLum(ForeColor) - MffRtfLum(BackColor)) > 0.2 Then
				'The text on its own background (the band of the title of a message)
				Fore = MffRtfHex(ForeColor): Back = MffRtfHex(BackColor)
			Else
				'A color which is not seen on the background of the theme (the black of a light theme on a dark theme) is
				'not used
				If ForeColor >= 0 AndAlso Abs(MffRtfLum(ForeColor) - (1 - ThemeLum)) > 0.3 Then Fore = MffRtfHex(ForeColor)
				If BackColor >= 0 AndAlso Abs(MffRtfLum(BackColor) - IIf(Fore <> "", MffRtfLum(ForeColor), ThemeLum)) > 0.35 Then Back = MffRtfHex(BackColor)
			End If
			If (Not S.Bold) AndAlso (Not S.Italic) AndAlso (Not S.Underline) AndAlso (Not S.Strike) AndAlso Family = "" AndAlso S.HalfPoints <= 0 AndAlso Fore = "" AndAlso Back = "" AndAlso S.LeftTwips <= 0 AndAlso S.FirstTwips = 0 AndAlso RowTabs = "" Then Return 0
			Dim As String Key = "mffrtf|" & IIf(S.Bold, "b", "") & IIf(S.Italic, "i", "") & IIf(S.Underline, "u", "") & IIf(S.Strike, "s", "") & "|" & Family & "|" & S.HalfPoints & "|" & Fore & "|" & Back & "|" & S.LeftTwips & "|" & S.FirstTwips & "|" & RowTabs
			Dim As GtkTextTagTable Ptr Table = gtk_text_buffer_get_tag_table(buffer)
			Dim As GtkTextTag Ptr Tag = gtk_text_tag_table_lookup(Table, Key)
			If Tag Then Return Tag
			Tag = gtk_text_tag_new(Key)
			If S.Bold Then g_object_set(Tag, "weight", PANGO_WEIGHT_BOLD, NULL)
			If S.Italic Then g_object_set(Tag, "style", PANGO_STYLE_ITALIC, NULL)
			If S.Underline Then g_object_set(Tag, "underline", PANGO_UNDERLINE_SINGLE, NULL)
			'gboolean TRUE is 1 (True of FreeBASIC is -1)
			If S.Strike Then g_object_set(Tag, "strikethrough", 1, NULL)
			If Family <> "" Then g_object_set(Tag, "family", StrPtr(Family), NULL)
			If S.HalfPoints > 0 Then g_object_set(Tag, "size-points", CDbl(S.HalfPoints / 2), NULL)
			If Fore <> "" Then g_object_set(Tag, "foreground", StrPtr(Fore), NULL)
			If Back <> "" Then g_object_set(Tag, "background", StrPtr(Back), NULL)
			If S.LeftTwips > 0 Then g_object_set(Tag, "left-margin", CInt(S.LeftTwips / 15), NULL)
			If S.FirstTwips <> 0 Then g_object_set(Tag, "indent", CInt(S.FirstTwips / 15), NULL)
			'A row of a table: the cells (after the tabs) begin at the right borders of the cells before them
			If RowTabs <> "" Then
				Dim As String Stops()
				Split(RowTabs, ",", Stops())
				Dim As PangoTabArray Ptr Tabs = pango_tab_array_new(UBound(Stops) + 1, True)
				For k As Integer = 0 To UBound(Stops)
					pango_tab_array_set_tab(Tabs, k, PANGO_TAB_LEFT, Val(Stops(k)))
				Next
				g_object_set(Tag, "tabs", Tabs, NULL)
				pango_tab_array_free(Tabs)
			End If
			gtk_text_tag_table_add(Table, Tag)
			g_object_unref(Tag)
			Return Tag
		End Function

		'A picture of the RTF (its bytes in hex) in its size (\picwgoal, \pichgoal in twips)
		Private Sub MffRtfInsertPicture(buffer As GtkTextBuffer Ptr, iter As GtkTextIter Ptr, ByRef HexData As String, GoalW As Integer, GoalH As Integer)
			Dim As Integer n = Len(HexData) \ 2
			If n < 8 Then Exit Sub
			Dim As UByte Ptr Bytes = Allocate(n)
			If Bytes = 0 Then Exit Sub
			For k As Integer = 0 To n - 1
				Bytes[k] = ValInt("&H" & Mid(HexData, k * 2 + 1, 2))
			Next
			Dim As GdkPixbufLoader Ptr Loader = gdk_pixbuf_loader_new()
			Dim As GdkPixbuf Ptr Pix
			If gdk_pixbuf_loader_write(Loader, Bytes, n, NULL) AndAlso gdk_pixbuf_loader_close(Loader, NULL) Then
				Pix = gdk_pixbuf_loader_get_pixbuf(Loader)
				If Pix Then g_object_ref(Pix)
			Else
				gdk_pixbuf_loader_close(Loader, NULL)
			End If
			g_object_unref(Loader)
			Deallocate(Bytes)
			If Pix = 0 Then Exit Sub
			Dim As Integer W = gdk_pixbuf_get_width(Pix), H = gdk_pixbuf_get_height(Pix)
			If GoalW > 0 AndAlso GoalH > 0 AndAlso (GoalW \ 15 <> W OrElse GoalH \ 15 <> H) Then
				Dim As GdkPixbuf Ptr Scaled = gdk_pixbuf_scale_simple(Pix, Max(1, GoalW \ 15), Max(1, GoalH \ 15), GDK_INTERP_BILINEAR)
				If Scaled Then g_object_unref(Pix): Pix = Scaled
			End If
			#ifdef __USE_GTK4__
				Dim As GdkTexture Ptr Texture = gdk_texture_new_for_pixbuf(Pix)
				If Texture Then gtk_text_buffer_insert_paintable(buffer, iter, GDK_PAINTABLE(Texture)): g_object_unref(Texture)
			#else
				gtk_text_buffer_insert_pixbuf(buffer, iter, Pix)
			#endif
			g_object_unref(Pix)
		End Sub

		'The text of the same formatting is put at once
		Private Sub MffRtfPut(buffer As GtkTextBuffer Ptr, iter As GtkTextIter Ptr, ByRef RunText As UString, Tag As GtkTextTag Ptr)
			If Len(RunText) = 0 Then Exit Sub
			Dim As String U = ToUtf8(RunText)
			If Tag Then
				gtk_text_buffer_insert_with_tags(buffer, iter, StrPtr(U), Len(U), Tag, NULL)
			Else
				gtk_text_buffer_insert(buffer, iter, StrPtr(U), Len(U))
			End If
			RunText = ""
		End Sub
		
		Private Sub MffRtfToBuffer(widget As GtkWidget Ptr, ByRef Value As WString)
			Dim As GtkTextBuffer Ptr buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget))
			Dim As GtkTextIter iter
			gtk_text_buffer_set_text(buffer, "", 0)
			gtk_text_buffer_get_end_iter(buffer, @iter)
			'The brightness of the text of the theme (a dark theme has a light text)
			Dim As Double ThemeLum
			#ifdef __USE_GTK2__
				Dim As GtkStyle Ptr Style = gtk_widget_get_style(widget)
				If Style Then ThemeLum = (Style->text(GTK_STATE_NORMAL).red * 0.299 + Style->text(GTK_STATE_NORMAL).green * 0.587 + Style->text(GTK_STATE_NORMAL).blue * 0.114) / 65535
			#else
				Dim As GdkRGBA FgColor
				#ifdef __USE_GTK4__
					gtk4compat_widget_get_color(widget, @FgColor)
				#else
					gtk_style_context_get_color(gtk_widget_get_style_context(widget), GTK_STATE_FLAG_NORMAL, @FgColor)
				#endif
				ThemeLum = FgColor.red * 0.299 + FgColor.green * 0.587 + FgColor.blue * 0.114
			#endif
			Dim As MffRtfState States(Any), Cur
			Dim As Integer Depth, i, c, LenValue = Len(Value), UcSkip = 1, PendingSkip
			Dim As String Fonts(Any), FontName, PicHex
			Dim As Long RtfColors(Any)
			Dim As Integer CR = -1, CG = -1, CB = -1, FontNo = -1, PicW, PicH, PicKind
			'The borders of the cells of the row (pixels) and the tabs of its cells
			Dim As String RowCells, RowTabs
			Dim As Boolean RowEnd
			Dim As UString RunText
			Dim As GtkTextTag Ptr RunTag
			Dim As Long HighSurrogate
			ReDim States(0)
			Do While i < LenValue
				c = Value[i]
				If c = 123 Then '{
					ReDim Preserve States(Depth + 1)
					States(Depth) = Cur
					Depth += 1
					i += 1
					Continue Do
				ElseIf c = 125 Then '}
					If Cur.Dest = 3 Then
						MffRtfPut(buffer, @iter, RunText, RunTag)
						If PicKind > 0 Then MffRtfInsertPicture(buffer, @iter, PicHex, PicW, PicH)
						PicHex = "": PicKind = 0: PicW = 0: PicH = 0
					ElseIf Cur.Dest = 1 AndAlso FontNo >= 0 Then
						If FontNo > UBound(Fonts) Then ReDim Preserve Fonts(FontNo)
						FontName = Trim(FontName, Any "; ")
						'The fonts of Windows for the code: the monospace font of the system after them
						Dim As String LF = LCase(FontName)
						If InStr(LF, "consolas") OrElse InStr(LF, "courier") OrElse InStr(LF, "mono") OrElse InStr(LF, "lucida console") Then FontName &= ",Monospace"
						Fonts(FontNo) = FontName
						FontNo = -1: FontName = ""
					End If
					If Depth > 0 Then
						Depth -= 1
						Dim As Integer OldDest = Cur.Dest
						Cur = States(Depth)
						'The font of the table of the fonts ends with its group
						If OldDest = 1 AndAlso Cur.Dest = 1 Then FontNo = -1
					End If
					i += 1
					Continue Do
				End If
				Dim As UString Chars
				If c = 92 Then '\
					i += 1
					If i >= LenValue Then Exit Do
					c = Value[i]
					If c = 92 OrElse c = 123 OrElse c = 125 Then
						Chars = WChr(c)
						i += 1
					ElseIf c = 39 Then '\'hh
						Chars = WChr(Val("&H" & Mid(Value, i + 2, 2)))
						i += 3
					ElseIf c = 126 Then '\~
						Chars = WChr(160)
						i += 1
					ElseIf c = 95 Then '\_
						Chars = "-"
						i += 1
					ElseIf c = 42 Then '\*: a destination which is not known
						Cur.Dest = 4
						i += 1
					ElseIf c = 10 OrElse c = 13 Then '\ and the new line: a new paragraph
						Chars = WChr(10)
						i += 1
					ElseIf (c >= 97 AndAlso c <= 122) OrElse (c >= 65 AndAlso c <= 90) Then
						Dim As String sWord, sNumber
						Do While i < LenValue AndAlso ((Value[i] >= 97 AndAlso Value[i] <= 122) OrElse (Value[i] >= 65 AndAlso Value[i] <= 90))
							sWord &= Chr(Value[i])
							i += 1
						Loop
						Do While i < LenValue AndAlso (Value[i] = 45 OrElse (Value[i] >= 48 AndAlso Value[i] <= 57))
							sNumber &= Chr(Value[i])
							i += 1
						Loop
						'The space after a control word is a part of it
						If i < LenValue AndAlso Value[i] = 32 Then i += 1
						Dim As Integer N = ValInt(sNumber)
						Dim As Boolean bOn = sNumber <> "0"
						Select Case sWord
						Case "fonttbl": Cur.Dest = 1
						Case "colortbl": Cur.Dest = 2: Erase RtfColors
						Case "stylesheet", "info", "header", "footer", "nonshppict", "object", "themedata", "listtable", "listoverridetable"
							Cur.Dest = 4
						Case "pict"
							Cur.Dest = 3: PicHex = "": PicKind = 0: PicW = 0: PicH = 0
						Case "pngblip", "jpegblip": If Cur.Dest = 3 Then PicKind = 1
						Case "picwgoal": PicW = N
						Case "pichgoal": PicH = N
						Case "f"
							If Cur.Dest = 1 Then
								FontNo = N: FontName = ""
							Else
								Cur.FontIndex = N
							End If
						Case "red": CR = N
						Case "green": CG = N
						Case "blue": CB = N
						Case "par", "line"
							Chars = WChr(10)
						Case "tab": Chars = WChr(9)
						Case "trowd": RowCells = "": RowTabs = ""
						Case "cellx"
							RowTabs = RowCells
							RowCells &= IIf(RowCells <> "", ",", "") & Str(N \ 15)
						Case "cell": Chars = WChr(9)
						Case "row": Chars = WChr(10): RowEnd = True
						Case "uc": UcSkip = N
						Case "u"
							Dim As Long Code = N
							If Code < 0 Then Code += 65536
							If Code >= &HD800 AndAlso Code <= &HDBFF Then
								HighSurrogate = Code
							ElseIf Code >= &HDC00 AndAlso Code <= &HDFFF AndAlso HighSurrogate <> 0 Then
								#ifdef __FB_WIN32__
									Chars = WChr(HighSurrogate, Code)
								#else
									Chars = WChr(((HighSurrogate - &HD800) Shl 10) + (Code - &HDC00) + &H10000)
								#endif
								HighSurrogate = 0
							Else
								Chars = WChr(Code)
							End If
							PendingSkip = UcSkip
						Case "b": Cur.Bold = bOn
						Case "i": Cur.Italic = bOn
						Case "ul": Cur.Underline = bOn
						Case "ulnone": Cur.Underline = False
						Case "strike": Cur.Strike = bOn
						Case "fs": Cur.HalfPoints = N
						Case "cf": Cur.Fore = N
						Case "highlight", "cb": Cur.Back = N
						Case "li": Cur.LeftTwips = N
						Case "fi": Cur.FirstTwips = N
						Case "bullet": Chars = WChr(&H2022)
						Case "emdash": Chars = WChr(&H2014)
						Case "endash": Chars = WChr(&H2013)
						Case "lquote": Chars = WChr(&H2018)
						Case "rquote": Chars = WChr(&H2019)
						Case "ldblquote": Chars = WChr(&H201C)
						Case "rdblquote": Chars = WChr(&H201D)
						Case "plain"
							Cur.Bold = False: Cur.Italic = False: Cur.Underline = False: Cur.Strike = False
							Cur.HalfPoints = 0: Cur.Fore = 0: Cur.Back = 0
						Case "pard": Cur.LeftTwips = 0: Cur.FirstTwips = 0
						End Select
					Else
						i += 1
					End If
				Else
					i += 1
					If c = 13 OrElse c = 10 Then Continue Do
					'The characters for the readers without Unicode after \uN
					If PendingSkip > 0 Then PendingSkip -= 1: Continue Do
					Select Case Cur.Dest
					Case 1
						FontName &= WChr(c)
					Case 2
						If c = 59 Then ';
							Dim As Integer nc = UBound(RtfColors) + 1
							ReDim Preserve RtfColors(nc)
							RtfColors(nc) = IIf(CR >= 0, (CR Shl 16) Or (Max(CG, 0) Shl 8) Or Max(CB, 0), -1)
							CR = -1: CG = -1: CB = -1
						End If
					Case 3
						If (c >= 48 AndAlso c <= 57) OrElse (c >= 97 AndAlso c <= 102) OrElse (c >= 65 AndAlso c <= 70) Then PicHex &= Chr(c)
					Case 0
						If c = 32 Then
							'Many spaces (the band of a title in RichEdit) would be wrapped on the new lines: they are left
							'out
							Dim As Integer SpaceEnd = i
							Do While SpaceEnd < LenValue AndAlso Value[SpaceEnd] = 32
								SpaceEnd += 1
							Loop
							If SpaceEnd - i >= 19 Then i = SpaceEnd: Continue Do
						End If
						Chars = WChr(c)
					End Select
				End If
				If Len(Chars) = 0 OrElse Cur.Dest <> 0 Then Continue Do
				Dim As GtkTextTag Ptr Tag = MffRtfTag(buffer, Cur, Fonts(), RtfColors(), ThemeLum, RowTabs)
				If Tag <> RunTag Then
					MffRtfPut(buffer, @iter, RunText, RunTag)
					RunTag = Tag
				End If
				RunText &= Chars
				'The text after the row is not in the table
				If RowEnd Then RowEnd = False: RowCells = "": RowTabs = ""
			Loop
			MffRtfPut(buffer, @iter, RunText, RunTag)
		End Sub
	#endif

	Private Property RichTextBox.TextRTF ByRef As WString
		#ifdef __USE_WINAPI__
			If FHandle Then
				Dim As String RTFBytes
				Dim editstream As EDITSTREAM
				editstream.dwCookie = Cast(DWORD_PTR, @RTFBytes)
				editstream.pfnCallback = Cast(EDITSTREAMCALLBACK, @GetTextCallback)
				SendMessage(FHandle, EM_STREAMOUT, SF_RTF, Cast(LPARAM, @editstream))
				WLet(FTextRTF, RTFBytes)
			End If
		#elseif defined(__USE_WASM__)
			If FHandle Then
				Dim As UString sRTF = WebCmd("getrtf")
				WLet(FTextRTF, *sRTF.vptr)
			End If
		#endif
		If FTextRTF = 0 Then Return "" Else Return *FTextRTF
	End Property
	
	Private Property RichTextBox.TextRTF(ByRef Value As WString)
		WLet(FTextRTF, Value)
		#ifdef __USE_APPLE__
			If FHandle Then mffTextSetRTF(FHandle, ToUtf8(Value))
		#endif
		#ifdef __USE_WINAPI__
			If FHandle Then
				Dim As String Buffer
				If StartsWith(Value, "{\rtf") Then
					Buffer = Value
				ElseIf StartsWith(Value, "{\urtf") Then
					Buffer = ToUtf8(Value)
				Else
					Buffer = "{\urtf1" & ToUtf8(Value) & "}"
				End If
				Dim bb As SETTEXTEX
				bb.flags = ST_DEFAULT
				bb.codepage = CP_ACP
				Perform(EM_GETZOOM, CInt(@FZoomWP), CInt(@FZoomLP))
				'A read-only RichEdit drops the pictures (\pict) of the RTF: it is not read-only while the RTF is set
				Dim As Boolean WasReadOnly = (GetWindowLong(FHandle, GWL_STYLE) And ES_READONLY) <> 0
				If WasReadOnly Then Perform(EM_SETREADONLY, False, 0)
				Perform(EM_SETTEXTEX, Cast(WPARAM, @bb), Cast(LPARAM, StrPtr(Buffer)))
				If WasReadOnly Then Perform(EM_SETREADONLY, True, 0)
				Perform(EM_SETZOOM, FZoomWP, FZoomLP)
			End If
		#elseif defined(__USE_GTK__)
			If StartsWith(Value, "{\rtf") OrElse StartsWith(Value, "{\urtf") Then
				MffRtfToBuffer(widget, Value)
			Else
				Base.Text = Value
			End If
		#elseif defined(__USE_WASM__)
			'Web: the element is a <div contenteditable> (RichTextBox constructor), the RTF is shown as HTML with its formatting
			If FHandle Then SetInnerHTML(FHandle, ToUtf8(GetContent))
		#elseif defined(__USE_JNI__)
			'Android: a text view without formatting gets the text of the RTF
			If StartsWith(Value, "{\rtf") OrElse StartsWith(Value, "{\urtf") Then Base.Text = RtfToText(Value, False) Else Base.Text = Value
		#endif
	End Property

	#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		'The text of an RTF: Html - with the formatting as HTML (\b, \i, \ul, \strike, their ends \b0, \i0, \ulnone, \strike0;
		'a group {} keeps its formatting inside it), otherwise only the text. \par and \line are new lines, \tab a tab,
		'\'hh and \uN characters; the groups of \* and of the tables of fonts and colors are left out
		Private Function RichTextBox.RtfToText(ByRef Value As WString, Html As Boolean) As UString
			Dim As UString sText
			Dim As Integer i = 0, LenValue = Len(Value), Depth = 0, SkipDepth = 0, c
			'The formatting (1 - bold, 2 - italic, 4 - underline, 8 - strikeout) of each group and the one of the open <span>
			Dim As Integer States(Any), State, RunState = 0
			ReDim States(0)
			Do While i < LenValue
				c = Value[i]
				If c = 123 Then '{
					ReDim Preserve States(Depth + 1)
					States(Depth + 1) = States(Depth)
					Depth += 1
					i += 1
					Continue Do
				ElseIf c = 125 Then '}
					If SkipDepth > 0 AndAlso Depth <= SkipDepth Then SkipDepth = 0
					If Depth > 0 Then Depth -= 1
					i += 1
					Continue Do
				End If
				Dim As UString sChars
				If c = 92 Then '\
					i += 1
					If i >= LenValue Then Exit Do
					c = Value[i]
					If c = 92 OrElse c = 123 OrElse c = 125 Then
						sChars = WChr(c)
						i += 1
					ElseIf c = 39 Then '\'hh
						sChars = WChr(Val("&H" & Mid(Value, i + 2, 2)))
						i += 3
					ElseIf c = 42 Then '\*: a group which is not shown
						If SkipDepth = 0 Then SkipDepth = Depth
						i += 1
					ElseIf (c >= 97 AndAlso c <= 122) OrElse (c >= 65 AndAlso c <= 90) Then
						Dim As String sWord, sNumber
						Do While i < LenValue AndAlso ((Value[i] >= 97 AndAlso Value[i] <= 122) OrElse (Value[i] >= 65 AndAlso Value[i] <= 90))
							sWord &= Chr(Value[i])
							i += 1
						Loop
						Do While i < LenValue AndAlso (Value[i] = 45 OrElse (Value[i] >= 48 AndAlso Value[i] <= 57))
							sNumber &= Chr(Value[i])
							i += 1
						Loop
						'The space after a control word is a part of it
						If i < LenValue AndAlso Value[i] = 32 Then i += 1
						Dim As Boolean bOn = sNumber <> "0"
						Select Case sWord
						Case "fonttbl", "colortbl", "stylesheet", "info", "pict"
							If SkipDepth = 0 Then SkipDepth = Depth
						Case "par", "line"
							sChars = WChr(10)
						Case "tab"
							sChars = WChr(9)
						Case "u"
							sChars = WChr(ValInt(sNumber) And &HFFFF)
							'The character for the readers without Unicode
							If i < LenValue AndAlso Value[i] = 63 Then i += 1
						Case "b": States(Depth) = IIf(bOn, States(Depth) Or 1, States(Depth) And Not 1)
						Case "i": States(Depth) = IIf(bOn, States(Depth) Or 2, States(Depth) And Not 2)
						Case "ul": States(Depth) = IIf(bOn, States(Depth) Or 4, States(Depth) And Not 4)
						Case "ulnone": States(Depth) = States(Depth) And Not 4
						Case "strike": States(Depth) = IIf(bOn, States(Depth) Or 8, States(Depth) And Not 8)
						Case "plain": States(Depth) = 0
						End Select
					Else
						i += 1
					End If
				Else
					If c <> 13 AndAlso c <> 10 Then sChars = WChr(c)
					i += 1
				End If
				If SkipDepth > 0 OrElse Len(sChars) = 0 Then Continue Do
				If Html Then
					'A new <span> when the formatting of the text changes
					State = States(Depth)
					If State <> RunState Then
						If RunState <> 0 Then sText &= "</span>"
						If State <> 0 Then
							'(If and not IIf: a chain of IIf of string literals gives wrong strings)
							Dim As String sStyle
							If State And 1 Then sStyle &= "font-weight: bold;"
							If State And 2 Then sStyle &= "font-style: italic;"
							If State And 12 Then
								sStyle &= "text-decoration:"
								If State And 4 Then sStyle &= " underline"
								If State And 8 Then sStyle &= " line-through"
								sStyle &= ";"
							End If
							sText &= "<span style=""" & sStyle & """>"
						End If
						RunState = State
					End If
					Select Case sChars
					Case "&": sText &= "&amp;"
					Case "<": sText &= "&lt;"
					Case ">": sText &= "&gt;"
					Case WChr(10): sText &= "<br>"
					Case Else: sText &= sChars
					End Select
				Else
					If sChars = WChr(10) Then sText &= WChr(13, 10) Else sText &= sChars
				End If
			Loop
			If Html AndAlso RunState <> 0 Then sText &= "</span>"
			Return sText
		End Function
	#endif

	#ifdef __USE_WASM__
		Private Function RichTextBox.WebCmd(Cmd As String, ByRef Value As WString = "") As UString
			If FHandle = 0 Then Return ""
			Dim As ZString Ptr pResult = RichTextCmd(FHandle, Cmd, ToUtf8(Value))
			If pResult = 0 Then Return ""
			Dim As WString Ptr pText = FromUtf8(pResult)
			Deallocate(pResult)
			Dim As UString sResult
			If pText Then sResult = *pText: WDeAllocate(pText)
			Return sResult
		End Function

		'The HTML of the element: the RTF with its formatting (TextRTF), otherwise the text (the new lines of the text are kept
		'by white-space: pre-wrap of .mffrichtext of mff.html)
		Private Function RichTextBox.GetContent() As UString
			If FTextRTF <> 0 AndAlso (StartsWith(*FTextRTF, "{\rtf") OrElse StartsWith(*FTextRTF, "{\urtf")) Then Return RtfToText(*FTextRTF, True)
			'FText and not Text: CreateWnd sets FHandle before it asks for the content, Text would read the element
			'which is not made yet
			Dim As UString sText = IIf(FText = 0, "", *FText)
			sText = Replace(Replace(Replace(sText, "&", "&amp;"), "<", "&lt;"), ">", "&gt;")
			Return sText
		End Function
	#endif

	Private Function RichTextBox.AddImageFromFile(ByRef File As WString) As Boolean
		#ifdef __USE_WASM__
			'Web: an <img> of the file of the file system of the page at the place of the selection
			If FHandle = 0 Then Return False
			WebCmd "image", File
			Return True
		#endif
		Dim As My.Sys.Drawing.BitmapType Bitm
		Bitm.LoadFromFile(File)
		Return AddImage(Bitm)
	End Function
	
	Private Function RichTextBox.AddImage(ByRef ResName As WString) As Boolean
		#ifdef __USE_WASM__
			'Web: an <img> of the picture of the resource (the first URL of FindResourceFile)
			If FHandle = 0 Then Return False
			Dim As String sURL = FindResourceFile(ResName)
			If InStr(sURL, "|") Then sURL = ..Left(sURL, InStr(sURL, "|") - 1)
			WebCmd "image", sURL
			Return True
		#endif
		Dim As My.Sys.Drawing.BitmapType Bitm
		Bitm.LoadFromResourceName(ResName)
		Return AddImage(Bitm)
	End Function
	
	Private Function RichTextBox.AddImage(ByRef Ico As My.Sys.Drawing.Icon) As Boolean
		Dim As My.Sys.Drawing.BitmapType Bitm
		#ifdef __USE_GTK__
			Bitm.Handle = Ico.Handle
		#elseif defined(__USE_WINAPI__)
			Bitm.Handle = Ico.ToBitmap
		#endif
		Return AddImage(Bitm)
	End Function
	
	Private Function RichTextBox.AddImage(ByRef Cur As My.Sys.Drawing.Cursor) As Boolean
		Dim As My.Sys.Drawing.BitmapType Bitm
		#ifdef __USE_WINAPI__
			Bitm.Handle = Cur.ToBitmap
		#endif
		Return AddImage(Bitm)
	End Function
	
	Private Function RichTextBox.AddImage(ByRef Bitm As My.Sys.Drawing.BitmapType) As Boolean
		#ifdef __USE_GTK__
			Dim As GtkWidget Ptr img
			Dim As GtkTextIter _start, _end
			'Dim As GtkTextChildAnchor Ptr ChildAnchor
			gtk_text_buffer_get_selection_bounds(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, @_end)
			gtk_text_buffer_delete(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, @_end)
			'ChildAnchor = gtk_text_buffer_create_child_anchor(gtk_text_view_get_buffer(gtk_text_view(widget)), @_start)
			'img = gtk_image_new_from_pixbuf(Bitm.Handle)
			'gtk_text_view_add_child_at_anchor(gtk_text_view(widget), img, ChildAnchor)
			gtk_text_buffer_insert_pixbuf(gtk_text_view_get_buffer(GTK_TEXT_VIEW(widget)), @_start, Bitm.Handle)
			'gtk_widget_show(img)
		#elseif defined(__USE_WINAPI__)
			Dim As HRESULT hr
			
			Dim As LPRICHEDITOLE pRichEditOle
			SendMessage(FHandle, EM_GETOLEINTERFACE, 0, Cast(LPARAM, @pRichEditOle))
			
			If (pRichEditOle = NULL) Then
				Return False
			End If
			
			Dim As IDataObject Ptr pDataObject
			
			'CoInitialize(NULL)
			If (OpenClipboard(NULL)) Then
				EmptyClipboard()
				SetClipboardData(CF_BITMAP, Bitm.Handle)
				CloseClipboard()
			Else
				Return False
			End If
			OleGetClipboard(@pDataObject)
			If (pDataObject = NULL) Then
				Return 0
			End If
			
			Dim As LPLOCKBYTES pLockBytes = NULL
			hr = CreateILockBytesOnHGlobal(NULL, True, @pLockBytes)
			
			If (FAILED(hr)) Then
				Return False
			End If
			
			Dim As LPSTORAGE pStorage
			hr = StgCreateDocfileOnILockBytes(pLockBytes, _
			STGM_SHARE_EXCLUSIVE Or STGM_CREATE Or STGM_READWRITE, _
			0, @pStorage)
			
			If (FAILED(hr)) Then
				Return False
			End If
			
			Dim As FORMATETC formatEtc
			formatEtc.cfFormat = 0
			formatEtc.ptd = NULL
			formatEtc.dwAspect = DVASPECT_CONTENT
			formatEtc.lindex = -1
			formatEtc.tymed = TYMED_NULL
			
			Dim As LPOLECLIENTSITE pClientSite
			hr = pRichEditOle->lpVtbl->GetClientSite(pRichEditOle, @pClientSite)
			
			If (FAILED(hr)) Then
				Return False
			End If
			
			Dim As LPUNKNOWN pUnk
			Dim As CLSID clsid_ = CLSID_NULL
			
			'hr = OleCreateFromFile(@clsid_, Cast(LPCOLESTR, @File), @IID_IUnknown, OLERENDER_DRAW, _
			'@formatEtc, pClientSite, pStorage, Cast(LPVOID Ptr, @pUnk))
			hr = OleCreateStaticFromData(pDataObject, @IID_IUnknown, OLERENDER_DRAW, _
			@formatEtc, pClientSite, pStorage, Cast(LPVOID Ptr, @pUnk))
			
			pClientSite->lpVtbl->Release(pClientSite)
			
			If (FAILED(hr)) Then
				Return False
			End If
			
			Dim As LPOLEOBJECT pObject
			hr = pUnk->lpVtbl->QueryInterface(pUnk, @IID_IOleObject, Cast(LPVOID Ptr, @pObject))
			pUnk->lpVtbl->Release(pUnk)
			
			If (FAILED(hr)) Then
				Return False
			End If
			
			OleSetContainedObject(Cast(LPUNKNOWN, pObject), True)
			Dim As REOBJECT reobject
			reobject.cbStruct = SizeOf(reobject)
			hr = pObject->lpVtbl->GetUserClassID(pObject, @clsid_)
			
			If (FAILED(hr)) Then
				pObject->lpVtbl->Release(pObject)
				Return False
			End If
			
			reobject.clsid = clsid_
			reobject.cp = REO_CP_SELECTION
			reobject.dvaspect = DVASPECT_CONTENT 'DVASPECT_THUMBNAIL, DVASPECT_ICON, DVASPECT_DOCPRINT
			'reobject.dvaspect = DVASPECT_DOCPRINT
			reobject.dwFlags = REO_BELOWBASELINE 'Or REO_RESIZABLE 'Or REO_USEASBACKGROUND
			reobject.dwUser = 0
			reobject.poleobj = pObject
			reobject.polesite = pClientSite
			reobject.pstg = pStorage
			Dim As SIZEL sizel
			sizel.cx = 0
			reobject.sizel = sizel
			
			'			SendMessage(FHandle, EM_SETSEL, 0, -1)
			'			Dim As DWORD dwStart, dwEnd
			'			SendMessage(FHandle, EM_GETSEL, Cast(WPARAM, @dwStart), Cast(LPARAM, @dwEnd))
			'			SendMessage(FHandle, EM_SETSEL, dwEnd + 1, dwEnd + 1)
			SendMessage(FHandle, EM_REPLACESEL, True, Cast(WPARAM, @""))
			
			hr = pRichEditOle->lpVtbl->InsertObject(pRichEditOle, @reobject)
			pObject->lpVtbl->Release(pObject)
			pRichEditOle->lpVtbl->Release(pRichEditOle)
			'CoUninitialize()
			
			If (FAILED(hr)) Then
				Return False
			End If
			
		#endif
		Return True
	End Function
	
	Private Sub RichTextBox.LoadFromFile(ByRef Value As WString, bRTF As Boolean)
		#ifdef __USE_WINAPI__
			If FHandle Then
				Dim hFile As ..HANDLE
				hFile = CreateFile(@Value, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0)
				If hFile <> INVALID_HANDLE_VALUE Then
					Dim editstream As EDITSTREAM
					editstream.dwCookie = Cast(DWORD_PTR, hFile)
					editstream.pfnCallback = Cast(EDITSTREAMCALLBACK, @StreamInProc)
					SendMessage(FHandle, EM_STREAMIN, IIf(bRTF, SF_RTF, SF_TEXT), Cast(LPARAM, @editstream))
					SendMessage(FHandle, EM_SETMODIFY, False, 0)
					CloseHandle(hFile)
				End If
			End If
		#elseif defined(__USE_WASM__)
			'The file of the file system of the page: RTF or UTF-8 text
			Dim As Integer Fn = FreeFile
			If Open(Value For Binary Access Read As #Fn) = 0 Then
				Dim As String sData = Space(LOF(Fn))
				If Len(sData) Then Get #Fn, , sData
				Close #Fn
				If bRTF Then
					TextRTF = sData
				Else
					Dim As WString Ptr pText = FromUtf8(StrPtr(sData))
					If pText Then Text = *pText: WDeAllocate(pText) Else Text = ""
				End If
			End If
		#endif
	End Sub
	
	Private Sub RichTextBox.SaveToFile(ByRef Value As WString, bRTF As Boolean)
		#ifdef __USE_WINAPI__
			If Not bRTF Then
				Base.SaveToFile(Value)
			ElseIf FHandle Then
				Dim hFile As ..HANDLE
				hFile = CreateFile(@Value, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0)
				If hFile <> INVALID_HANDLE_VALUE Then
					Dim editstream As EDITSTREAM
					editstream.dwCookie = Cast(DWORD_PTR,hFile)
					editstream.pfnCallback= Cast(EDITSTREAMCALLBACK,@StreamOutProc)
					SendMessage(FHandle, EM_STREAMOUT, IIf(bRTF, SF_RTF, SF_TEXT), Cast(LPARAM, @editstream))
					SendMessage(FHandle, EM_SETMODIFY, False, 0)
					CloseHandle(hFile)
				End If
			End If
		#elseif defined(__USE_WASM__)
			If Not bRTF Then
				Base.SaveToFile(Value)
			Else
				'The RTF of the element is ASCII (\uN for the other characters)
				Dim As String sData = TextRTF
				Dim As Integer Fn = FreeFile
				If Open(Value For Output As #Fn) = 0 Then
					Print #Fn, sData;
					Close #Fn
				End If
			End If
		#endif
	End Sub
	
	Private Function RichTextBox.SelPrint(ByRef Canvas As My.Sys.Drawing.Canvas) As Boolean
		#if defined(__USE_WINAPI__) AndAlso Not defined(__USE_CAIRO__)
			Dim di As DOCINFO, sz As WString * 64 = This.Name
			di.cbSize = SizeOf(DOCINFO)
			di.lpszDocName = VarPtr(sz)
			Dim hdc As HDC = Canvas.Handle
			If StartDoc(hdc, @di) <= 0 Then
				Return False
			End If
			
			Dim As Integer cxPhysOffset = GetDeviceCaps(hdc, PHYSICALOFFSETX)
			Dim As Integer cyPhysOffset = GetDeviceCaps(hdc, PHYSICALOFFSETY)
			
			Dim As Integer cxPhys = GetDeviceCaps(hdc, PHYSICALWIDTH)
			Dim As Integer cyPhys = GetDeviceCaps(hdc, PHYSICALHEIGHT)
			
			' Create "print preview".
			SendMessage(FHandle, EM_SETTARGETDEVICE, Cast(WPARAM, hdc), cxPhys / 2)
			
			Dim As FORMATRANGE fr
			
			fr.hdc       = hdc
			fr.hdcTarget = hdc
			
			' Set page rect To physical page size in twips.
			fr.rcPage.Top    = 0
			fr.rcPage.Left   = 0
			fr.rcPage.Right  = MulDiv(cxPhys, 1440, GetDeviceCaps(hdc, LOGPIXELSX))
			fr.rcPage.Bottom = MulDiv(cyPhys, 1440, GetDeviceCaps(hdc, LOGPIXELSY))
			
			' Set the rendering rectangle To the pintable area of the page.
			fr.rc.Left   = cxPhysOffset
			fr.rc.Right  = cxPhysOffset + cxPhys
			fr.rc.Top    = cyPhysOffset
			fr.rc.Bottom = cyPhysOffset + cyPhys
			
			'SendMessage(FHandle, EM_SETSEL, 0, Cast(LPARAM, -1))          ' Select the entire contents.
			SendMessage(FHandle, EM_EXGETSEL, 0, Cast(LPARAM, @fr.chrg))  ' Get the selection into a CHARRANGE.
			
			Dim As Boolean fSuccess = True
			
			' Use GDI To Print successive pages.
			While (fr.chrg.cpMin < fr.chrg.cpMax AndAlso fSuccess)
				fSuccess = StartPage(hdc) > 0
				
				If (Not fSuccess) Then Exit While
				
				Dim As Integer cpMin = SendMessage(FHandle, EM_FORMATRANGE, True, Cast(LPARAM, @fr))
				
				If (cpMin <= fr.chrg.cpMin) Then
					fSuccess = False
					Exit While
				End If
				
				fr.chrg.cpMin = cpMin
				fSuccess = EndPage(hdc) > 0
			Wend
			
			SendMessage(FHandle, EM_FORMATRANGE, False, 0)
			
			If (fSuccess) Then
				EndDoc(hdc)
			Else
				AbortDoc(hdc)
			End If
			
			Return fSuccess
		#else
			Return False
		#endif
	End Function
	
	#ifdef __USE_APPLE__
		'The settings of TextBox, then TextRTF which was set before the view was made
		Private Sub RichTextBox.HandleIsAllocated(ByRef Sender As Control)
			TextBox.HandleIsAllocated(Sender)
			If Sender.Child Then
				With QRichTextBox(Sender.Child)
					If .FTextRTF <> 0 AndAlso *.FTextRTF <> "" Then mffTextSetRTF(.FHandle, ToUtf8(*.FTextRTF))
				End With
			End If
		End Sub
	#endif

	#ifdef __USE_WINAPI__
		Private Sub RichTextBox.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QRichTextBox(Sender.Child)
					If .MaxLength <> 0 Then
						.MaxLength = .MaxLength
					Else
						.Perform(EM_EXLIMITTEXT, 0, -1)
					End If
					
					If .EditStyle Then
						.EditStyle = .EditStyle
					End If
					If .FZoom Then
						.Zoom = .FZoom
					End If
					If .ReadOnly Then .Perform(EM_SETREADONLY, True, 0)
					.Perform(EM_SETEVENTMASK, 0, .Perform(EM_GETEVENTMASK, 0, 0) Or ENM_CHANGE Or ENM_SCROLL Or ENM_SELCHANGE Or ENM_CLIPFORMAT Or ENM_MOUSEEVENTS)
					.SetDark .FDarkMode
				End With
			End If
		End Sub
		
		Private Sub RichTextBox.SetDark(Value As Boolean)
			Base.SetDark Value
			If Value Then
				SendMessage(FHandle, EM_SETBKGNDCOLOR, 0, darkBkColor)
				Dim As CHARFORMAT2 Cf
				Cf.cbSize = SizeOf(Cf)
				Cf.dwMask = CFM_COLOR Or CFM_BACKCOLOR
				Cf.crTextColor = darkTextColor
				Cf.crBackColor = darkBkColor
				SendMessage(FHandle, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @Cf))
			Else
				SendMessage(FHandle, EM_SETBKGNDCOLOR, 0, FBackColor)
				Dim As CHARFORMAT2 Cf
				Cf.cbSize = SizeOf(Cf)
				Cf.dwMask = CFM_COLOR Or CFM_BACKCOLOR
				Cf.crTextColor = FForeColor
				Cf.crBackColor = FBackColor
				SendMessage(FHandle, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @Cf))
			End If
			Enabled = FEnabled
		End Sub
	#endif
	
	Private Operator RichTextBox.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	Private Constructor RichTextBox
		With This
			#ifdef __USE_GTK__
				widget = gtk_text_view_new()
			#elseif defined(__USE_WINAPI__)
				Dim hRichEditCls As String
				hRichTextBox = LoadLibrary("msftedit.dll")
				If hRichTextBox = NULL Then
					hRichTextBox = LoadLibrary("riched20.dll")
					If hRichTextBox = NULL Then
						Print "Can not load msftedit.dll and riched20.dll"
					Else
						hRichEditCls = "RichEdit20W"
					End If
				Else
					hRichEditCls = "RICHEDIT50W"
				End If
				If hRichEditCls <> "" Then
				Pf.cbSize = SizeOf(Pf)
				Pf2.cbSize = SizeOf(Pf2)
				Cf.cbSize = SizeOf(Cf)
				Cf2.cbSize = SizeOf(Cf2)
				.RegisterClass "RichTextBox", hRichEditCls
				.OnHandleIsAllocated = @HandleIsAllocated
				.ChildProc		= @WndProc
				WLet(.FClassAncestor, hRichEditCls)
				End If
			#endif
			.FHideSelection    = False
			FTabIndex          = -1
			FTabStop           = True
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'A multiline text box without the formatting of a rich edit
				.Multiline = True
			#endif
			#ifdef __USE_APPLE__
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			#ifdef __USE_WASM__
				'Web: a <div contenteditable> (.mffrichtext of mff.html, CREATEELEMENT of mff_lib.js) shows the formatting of
				'TextRTF; ReadOnly switches the editing off (SETREADONLY)
				WLet(.FClassAncestor, "div")
				.FType = ""
				.FClass = "mffrichtext"
			#endif
			WLet(.FClassName, "RichTextBox")
			.Child       = @This
			.DoubleBuffered = True
			.SetBounds 0, 0, 121, 121
		End With
	End Constructor
	
	Private Destructor RichTextBox
		If FFindText Then _Deallocate(FFindText)
		If FTextRange Then _Deallocate(FTextRange)
		If FSelWStrVal Then _Deallocate(FSelWStrVal)
		If FSelFontName Then _Deallocate(FSelFontName)
		If FTextRTF Then _Deallocate(FTextRTF)
		#ifdef __USE_WINAPI__
			DestroyWindow FHandle
			FreeLibrary(hRichTextBox)
		#endif
	End Destructor
End Namespace