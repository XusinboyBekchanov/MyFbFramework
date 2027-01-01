'###############################################################################
'#  RadioButton.bi                                                             #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                     #
'#  Based on:                                                                  #
'#   TRadioButton.bi                                                           #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.0                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov(2018-2019)  Liu XiaLin                               #
'###############################################################################

#include once "RadioButton.bi"
#ifdef __USE_WINAPI__
	#include once "win\tmschema.bi"
#endif

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function RadioButton.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "alignment": Return @FAlignment
			Case "caption": Return Cast(Any Ptr, This.FText)
			Case "checked": Return @FChecked
			Case "tabindex": Return @FTabIndex
			Case "text": Return Cast(Any Ptr, This.FText)
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function RadioButton.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "alignment": Alignment = *Cast(CheckAlignmentConstants Ptr, Value)
			Case "caption": If Value <> 0 Then This.Caption = *Cast(WString Ptr, Value)
			Case "checked": Checked = QBoolean(Value)
			Case "tabindex": If Value <> 0 Then TabIndex = QInteger(Value)
			Case "text": If Value <> 0 Then This.Text = *Cast(WString Ptr, Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	Private Property RadioButton.Alignment As CheckAlignmentConstants
		Return FAlignment
	End Property
	
	Private Property RadioButton.Alignment(Value As CheckAlignmentConstants)
		If Value <> FAlignment Then
			FAlignment = Value
			#ifdef __USE_WINAPI__
				ChangeStyle BS_LEFT, False
				ChangeStyle BS_RIGHTBUTTON, False
				Select Case Value
				Case chLeft: ChangeStyle BS_LEFT, True
				Case chRight: ChangeStyle BS_RIGHTBUTTON, True
				End Select
				RecreateWnd
			#endif
		End If
	End Property
	
	Private Property RadioButton.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property RadioButton.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property RadioButton.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property RadioButton.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	'Grouped is declared again here to keep the designer surface stable; the
	'WS_GROUP logic itself lives in Control.Grouped
	Private Property RadioButton.Grouped As Boolean
		Return Cast(Control Ptr, @This)->Grouped
	End Property
	
	Private Property RadioButton.Grouped(Value As Boolean)
		Cast(Control Ptr, @This)->Grouped = Value
	End Property
	
	Private Property RadioButton.Caption ByRef As WString
		Return Text
	End Property
	
	Private Property RadioButton.Caption(ByRef Value As WString)
		Text = Value
	End Property
	
	Private Property RadioButton.Parent As Control Ptr
		Return Base.Parent
	End Property
	
	Private Property RadioButton.Parent(Value As Control Ptr)
		#ifdef __USE_GTK__
			For i As Integer = 0 To Value->ControlCount - 1
				If Value->Controls[i]->ClassName = "RadioButton" Then
					#ifndef __USE_GTK2__
						gtk_radio_button_join_group(GTK_RADIO_BUTTON(widget), GTK_RADIO_BUTTON(Value->Controls[i]->widget))
					#else
						gtk_radio_button_set_group(GTK_RADIO_BUTTON(widget), gtk_radio_button_get_group(GTK_RADIO_BUTTON(Value->Controls[i]->widget)))
					#endif
					Exit For
				End If
			Next
		#endif
		Base.Parent = Value
	End Property
	Private Property RadioButton.Text ByRef As WString
		Return Base.Text
	End Property
	
	Private Property RadioButton.Text(ByRef Value As WString)
		Base.Text = Value
		#ifdef __USE_GTK__
			#ifdef __USE_GTK4__
				gtk_check_button_set_use_underline(GTK_CHECK_BUTTON(widget), True): gtk_check_button_set_label(GTK_CHECK_BUTTON(widget), ToUtf8(Replace(Value, "&", "_")))
			#else
				If Value = "" Then
					gtk_label_set_text_with_mnemonic(GTK_LABEL(gtk_bin_get_child(GTK_BIN(widget))), !"\0")
				Else
					gtk_label_set_text_with_mnemonic(GTK_LABEL(gtk_bin_get_child(GTK_BIN(widget))), ToUtf8(Replace(Value, "&", "_")))
				End If
			#endif
		#elseif defined(__USE_JNI__)
			If FHandle Then
				Dim As JNILocalFrame LocalFrame
				(*env)->CallVoidMethod(env, FHandle, GetMethodID(*FClassAncestor, "setText", "(Ljava/lang/CharSequence;)V"), (*env)->NewStringUTF(env, ToUtf8(RemoveMnemonic(*FText))))
			End If
		#elseif defined(__USE_WASM__)
			If FHandle Then SetInnerTextByStringId(Trim(Str(FHandle)) & "label", ToUtf8(RemoveMnemonic(*FText)))
		#endif
	End Property
	
	Private Property RadioButton.Checked As Boolean
		If FHandle Then
			#ifdef __USE_GTK__
				#ifdef __USE_GTK4__
					FChecked = gtk_check_button_get_active(GTK_CHECK_BUTTON(widget))
				#else
					FChecked = gtk_toggle_button_get_active(GTK_TOGGLE_BUTTON(widget))
				#endif
			#elseif defined(__USE_WINAPI__)
				FChecked = Perform(BM_GETCHECK, 0, 0)
			#elseif defined(__USE_JNI__)
				FChecked = (*env)->CallBooleanMethod(env, FHandle, GetMethodID(*FClassAncestor, "isChecked", "()Z"))
			#elseif defined(__USE_WASM__)
				FChecked = GetChecked(Trim(Str(FHandle)) & "radio")
			#elseif defined(__USE_APPLE__)
				FChecked = mffViewGetChecked(FHandle) <> 0
			#endif
		End If
		Return FChecked
	End Property
	
	Private Property RadioButton.Checked(Value As Boolean)
		FChecked = Value
		If FHandle Then
			#ifdef __USE_GTK__
				'Setting Checked does not raise OnClick, like BM_SETCHECK on Windows: "toggled" is emitted here too
				'(the button of the group which becomes unchecked is skipped by RadioButton_Toggled)
				g_signal_handlers_block_by_func(G_OBJECT(widget), G_CALLBACK(@RadioButton_Toggled), @This)
				#ifdef __USE_GTK4__
					gtk_check_button_set_active(GTK_CHECK_BUTTON(widget), Value)
				#else
					gtk_toggle_button_set_active(GTK_TOGGLE_BUTTON(widget), Value)
				#endif
				g_signal_handlers_unblock_by_func(G_OBJECT(widget), G_CALLBACK(@RadioButton_Toggled), @This)
			#elseif defined(__USE_WINAPI__)
				Perform(BM_SETCHECK, FChecked, 0)
				If FChecked Then
					If FParent Then
						For i As Integer = 0 To This.Parent->ControlCount - 1
							If This.Parent->Controls[i]->ClassName = "RadioButton" Then
								If This.Parent->Controls[i] <> @This Then
									This.Parent->Controls[i]->Perform(BM_SETCHECK, 0, 0)
								End If
							End If
						Next
					End If
				End If
			#elseif defined(__USE_JNI__)
				(*env)->CallVoidMethod(env, FHandle, GetMethodID(*FClassAncestor, "setChecked", "(Z)V"), _Abs(Value))
				If FChecked AndAlso FParent <> 0 Then
					For i As Integer = 0 To This.Parent->ControlCount - 1
						If This.Parent->Controls[i] <> @This AndAlso *This.Parent->Controls[i] Is RadioButton Then
							Cast(RadioButton Ptr, This.Parent->Controls[i])->Checked = False
						End If
					Next
				End If
			#elseif defined(__USE_WASM__)
				SetChecked(Trim(Str(FHandle)) & "radio", Value)
			#elseif defined(__USE_APPLE__)
				mffViewSetChecked(FHandle, IIf(Value, 1, 0))
				If FChecked AndAlso FParent <> 0 Then
					For i As Integer = 0 To This.Parent->ControlCount - 1
						If This.Parent->Controls[i] <> @This AndAlso *This.Parent->Controls[i] Is RadioButton Then
							Cast(RadioButton Ptr, This.Parent->Controls[i])->Checked = False
						End If
					Next
				End If
			#endif
		End If
	End Property
	
	Private Sub RadioButton.HandleIsAllocated(ByRef Sender As Control)
		#ifdef __USE_WINAPI__
			If Sender.Child Then
				With QRadioButton(Sender.Child)
					.Perform(BM_SETCHECK, .FChecked, 0)
				End With
			End If
		#elseif defined(__USE_JNI__)
			With QRadioButton(@Sender)
				If .FChecked Then .Checked = .FChecked
			End With
		#elseif defined(__USE_WASM__)
			'Checked set before the element (a form before Show)
			With QRadioButton(@Sender)
				If .FChecked Then SetChecked(Trim(Str(.FHandle)) & "radio", True)
			End With
		#elseif defined(__USE_APPLE__)
			'Checked set before the view (a form before Show)
			With QRadioButton(@Sender)
				If .FChecked Then mffViewSetChecked(.FHandle, 1)
			End With
		#endif
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub RadioButton.WndProc(ByRef Message As Message)
			If Message.Sender Then
				
			End If
		End Sub
	#endif
	
	#ifdef __USE_WASM__
		Private Function RadioButton.GetContent() As UString
			'margin-block: the browser gives a radio button a top margin without a bottom one, it would be lower than its text
			Return "<input type=""radio"" style=""margin-block: 0"" id=""" & Trim(Str(@This)) & "radio"" name=""" & IIf(FParent, FParent->Name, "") & """ value=""" & *FName & """/>" & !"\r" & "<label for=""" & Trim(Str(@This)) & "radio"" id=""" & Trim(Str(@This)) & "label"">" & HtmlMnemonic(FText) & "</label>"
		End Function
	#endif
	
	Private Sub RadioButton.ProcessMessage(ByRef Message As Message)
		#ifdef __USE_APPLE__
			'The radio buttons of the same parent are a group (the other ones are unchecked by Checked)
			If Message.Msg = CM_CLICK Then
				Checked = True
				If OnClick Then OnClick(*Designer, This)
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_JNI__
			If Message.Msg = CM_CLICK Then
				Checked = True
				If OnClick Then OnClick(*Designer, This)
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_WASM__
			Select Case Message.Msg
			Case CM_CLICK
				'The click on the label is followed by a change of the radio button, which raises OnClick
				Message.Handled = True
			Case CM_CHANGE
				FChecked = GetChecked(Trim(Str(FHandle)) & "radio")
				If OnClick Then OnClick(*Designer, This)
				Message.Handled = True
			End Select
		#endif
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case CM_CTLCOLOR
				Static As HDC Dc
				Dc = Cast(HDC,Message.wParam)
				SetBkMode Dc, TRANSPARENT
				SetTextColor Dc,Font.Color
				SetBkColor Dc,This.BackColor
				SetBkMode Dc,OPAQUE
			Case CM_COMMAND
				If Message.wParamHi = BN_CLICKED Then
					Checked = True
					If OnClick Then OnClick(*Designer, This)
				End If
			Case CM_NOTIFY
				If (g_darkModeSupported AndAlso g_darkModeEnabled OrElse FForeColor <> 0) AndAlso Message.lParam <> 0 AndAlso Cast(LPNMHDR, Message.lParam)->code = NM_CUSTOMDRAW Then
					Dim As NMCUSTOMDRAW Ptr pnm = Cast(LPNMCUSTOMDRAW, Message.lParam)
					Select Case pnm->dwDrawStage
					Case CDDS_PREERASE
						Dim As HRESULT hr = DrawThemeParentBackground(pnm->hdr.hwndFrom, pnm->hdc, @pnm->rc)
						If FAILED(hr) Then ' If failed draw without theme
							SetWindowLongPtr(Message.hWnd, DWLP_MSGRESULT, Cast(LONG_PTR, CDRF_DODEFAULT))
							Message.Result = True
							Return
						End If
						
						Dim As HTHEME hTheme = OpenThemeData(pnm->hdr.hwndFrom, "BUTTON")
						
						If hTheme = 0 Then ' If failed draw without theme
							CloseThemeData(hTheme)
							SetWindowLongPtr(Message.hWnd, DWLP_MSGRESULT, Cast(LONG_PTR, CDRF_DODEFAULT))
							Message.Result = True
							Return
						End If
						
						Dim As LRESULT state = SendMessage(pnm->hdr.hwndFrom, BM_GETSTATE, 0, 0)
						
						Dim As Integer stateID ' parameter for DrawThemeBackground
						
						Dim As UINT uiItemState = pnm->uItemState
						Dim As bool bChecked = This.Checked
						
						If (uiItemState And CDIS_DISABLED) Then
							stateID = IIf(bChecked, RBS_CHECKEDDISABLED, RBS_UNCHECKEDDISABLED)
						ElseIf (uiItemState And CDIS_SELECTED) Then
							stateID = IIf(bChecked, RBS_CHECKEDPRESSED, RBS_UNCHECKEDPRESSED)
						Else
							If (uiItemState And CDIS_HOT) Then
								stateID = IIf(bChecked, RBS_CHECKEDHOT, RBS_UNCHECKEDHOT)
							Else
								stateID = IIf(bChecked, RBS_CHECKEDNORMAL, RBS_UNCHECKEDNORMAL)
							End If
						End If
						
						Dim As ..RECT r
						Dim As ..SIZE s
						
						' Get check box dimensions so we can calculate
						' rectangle dimensions For text
						GetThemePartSize(hTheme, pnm->hdc, BP_RADIOBUTTON, stateID, NULL, TS_TRUE, @s)
						
						r.left = pnm->rc.left
						r.top = pnm->rc.top ' + 2
						r.right = pnm->rc.Left + s.cx
						r.bottom = pnm->rc.Bottom ' r.top + s.cy
						
						DrawThemeBackground(hTheme, pnm->hdc, BP_RADIOBUTTON, stateID, @r, NULL)
						
						' adjust rectangle for text drawing
						'pnm->rc.top += r.top - 2
						pnm->rc.Left += 3 + s.cx
						
						SelectObject(pnm->hdc, Font.Handle)
						If (uiItemState And CDIS_DISABLED) Then
							SetTextColor(pnm->hdc, darkHlBkColor)
						End If
						DrawText(pnm->hdc, This.Text, -1, @pnm->rc, DT_SINGLELINE Or DT_VCENTER)
						If (uiItemState And CDIS_FOCUS) Then
							Dim Sz As ..Size
							GetTextExtentPoint32(pnm->hdc, @This.Text, Len(This.Text), @Sz)
							pnm->rc.Left -= 1
							pnm->rc.Top = (pnm->rc.Bottom - r.top - (s.cy + 2)) / 2
							pnm->rc.Right = pnm->rc.Left + Sz.cx + 2
							pnm->rc.Bottom = pnm->rc.Top + s.cy + 2
							DrawFocusRect(pnm->hdc, @pnm->rc)
						End If
						CloseThemeData(hTheme)
						Message.Result = Cast(LONG_PTR, CDRF_SKIPDEFAULT)
						Return
					End Select
				End If
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Operator RadioButton.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	#ifdef __USE_GTK__
		Private Sub RadioButton.RadioButton_Toggled Cdecl(widget As GtkToggleButton Ptr, user_data As Any Ptr)
			Dim As RadioButton Ptr but = user_data
			'"toggled" is emitted also for the button of the group which becomes unchecked; on Windows only
			'the clicked button gets BN_CLICKED
			#ifdef __USE_GTK4__
				If gtk_check_button_get_active(GTK_CHECK_BUTTON(widget)) = 0 Then Exit Sub
			#else
				If gtk_toggle_button_get_active(widget) = 0 Then Exit Sub
			#endif
			If but->OnClick Then but->OnClick(*but->Designer, *but)
		End Sub
	#endif
	
	Private Constructor RadioButton
		With This
			.Child       = @This
			#ifdef __USE_GTK__
				widget = gtk_radio_button_new_with_label (NULL, "")
				g_signal_connect(widget, "toggled", G_CALLBACK(@RadioButton_Toggled), @This)
				.RegisterClass "RadioButton", @This
			#elseif defined(__USE_WINAPI__)
				.RegisterClass "RadioButton","Button"
				.ChildProc   = @WndProc
				.ExStyle     = 0
				.Style       = WS_CHILD Or BS_AUTORADIOBUTTON
				.BackColor       = GetSysColor(COLOR_BTNFACE)
				FDefaultBackColor = .BackColor
				.DoubleBuffered = True
				WLet(FClassAncestor, "Button")
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "android/widget/RadioButton")
			#elseif defined(__USE_WASM__)
				WLet(FClassAncestor, "div")
				FType = ""
				FElementStyle = "display: flex; align-items: center"
			#endif
			.OnHandleIsAllocated = @HandleIsAllocated
			FTabIndex          = -1
			FTabStop = True
			WLet(FClassName, "RadioButton")
			.Width       = 90
			.Height      = 17
		End With
	End Constructor
	
	Private Destructor RadioButton
	End Destructor
End Namespace
