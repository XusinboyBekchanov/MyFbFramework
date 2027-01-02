'###############################################################################
'#  Control.bas                                                                #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                     #
'#  Based on:                                                                  #
'#   TControl.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.1                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov(2018-2019)  Liu XiaLin                               #
'###############################################################################

#include once "Control.bi"

Namespace My.Sys.Forms
	#ifndef Control_Off
		Private Function SizeConstraints.ToString ByRef As WString
			WLet(FTemp, This.Left & "; " & This.Top & "; " & This.Width & "; " & This.Height)
			Return *FTemp
		End Function
		
		Private Function AnchorType.ToString ByRef As WString
			WLet(FTemp, This.Left & "; " & This.Top & "; " & This.Right & "; " & This.Bottom)
			Return *FTemp
		End Function
		
		#ifndef ReadProperty_Off
			Private Function Control.ReadProperty(ByRef PropertyName As String) As Any Ptr
				FTempString = LCase(PropertyName)
				Select Case FTempString
				Case "align": Return @FAlign
				Case "allowdrop": Return @FAllowDrop
				Case "allowdropfiles": Return @FAllowDropFiles
				Case "anchor": Return @Anchor
				Case "anchor.left": Return @Anchor.Left
				Case "anchor.right": Return @Anchor.Right
				Case "anchor.top": Return @Anchor.Top
				Case "anchor.bottom": Return @Anchor.Bottom
				Case "borderstyle": Return @FBorderStyle
				Case "backcolor": Return @FBackColor
				Case "canvas": Return @Canvas
				Case "constraints": Return @Constraints
				Case "constraints.left": Return @Constraints.Left
				Case "constraints.top": Return @Constraints.Top
				Case "constraints.width": Return @Constraints.Width
				Case "constraints.height": Return @Constraints.Height
				Case "contextmenu": Return ContextMenu
				Case "controlindex": FControlIndex = ControlIndex: Return @FControlIndex
				Case "controlcount": Return @FControlCount
				Case "cursor": Return @This.Cursor
				Case "doublebuffered": Return @DoubleBuffered
				Case "grouped": Return @FGrouped
				Case "helpcontext": Return @HelpContext
				Case "location": WLet(FTemp, WStr(FLeft) & ", " & WStr(FTop)): Return FTemp
				Case "location.x": Return @FLeft
				Case "location.y": Return @FTop
				Case "size": WLet(FTemp, WStr(FWidth) & ", " & WStr(FHeight)): Return FTemp
				Case "size.width": Return @FWidth
				Case "size.height": Return @FHeight
					#ifdef __USE_GTK__
					Case "parentwidget": Return FParentWidget
					#elseif defined(__USE_WINAPI__)
					Case "parenthandle": Return @FParentHandle
					#endif
				Case "enabled": Return @FEnabled
				Case "forecolor": Return @FForeColor
				Case "font": Return @This.Font
				Case "id": Return @FID
				Case "ischild": Return @FIsChild
				Case "parent": Return FParent
				Case "showhint": Return @FShowHint
				Case "showcaption": Return @FShowCaption
				Case "hint": Return FHint
				Case "hovertime": Return @FHoverTime
				Case "subclass": Return @SubClass
				Case "tabstop": Return @FTabStop
				Case "text": Return FText
				Case "visible": Return @FVisible
				Case Else: Return Base.ReadProperty(PropertyName)
				End Select
				Return 0
			End Function
		#endif
		
		#ifndef WriteProperty_Off
			Private Function Control.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
				If Value = 0 Then
					Select Case LCase(PropertyName)
					Case "parent": This.Parent = Value
					Case Else: Return Base.WriteProperty(PropertyName, Value)
					End Select
				Else
					Select Case LCase(PropertyName)
					Case "align": This.Align = *Cast(DockStyle Ptr, Value)
					Case "allowdrop": This.AllowDrop = QBoolean(Value)
					Case "allowdropfiles": This.AllowDropFiles = QBoolean(Value)
					Case "anchor.left": This.Anchor.Left = QInteger(Value)
					Case "anchor.right": This.Anchor.Right = QInteger(Value)
					Case "anchor.top": This.Anchor.Top = QInteger(Value)
					Case "anchor.bottom": This.Anchor.Bottom = QInteger(Value)
					Case "cursor": This.Cursor = QWString(Value)
					Case "doublebuffered": This.DoubleBuffered = QBoolean(Value)
					Case "borderstyle": This.BorderStyle = *Cast(BorderStyles Ptr, Value)
					Case "backcolor": This.BackColor = QInteger(Value)
					Case "constraints.left": This.Constraints.Left = QInteger(Value)
					Case "constraints.top": This.Constraints.Top = QInteger(Value)
					Case "constraints.width": This.Constraints.Width = QInteger(Value)
					Case "constraints.height": This.Constraints.Height = QInteger(Value)
					Case "controlindex": This.ControlIndex = QInteger(Value)
					Case "contextmenu": This.ContextMenu = Cast(PopupMenu Ptr, Value)
					Case "enabled": This.Enabled = QBoolean(Value)
					Case "grouped": This.Grouped = QBoolean(Value)
					Case "helpcontext": This.HelpContext = QInteger(Value)
					Case "hovertime": This.HoverTime = QInteger(Value)
					Case "font": This.Font = *Cast(My.Sys.Drawing.Font Ptr, Value)
					Case "id": This.ID = QInteger(Value)
					Case "ischild": This.IsChild = QBoolean(Value)
					Case "forecolor": This.ForeColor = QInteger(Value)
					Case "location.x": This.Left = QInteger(Value)
					Case "location.y": This.Top = QInteger(Value)
					Case "size.width": This.Width = QInteger(Value)
					Case "size.height": This.Height = QInteger(Value)
					Case "parent": This.Parent = Value
						#ifdef __USE_GTK__
						Case "parentwidget": This.ParentWidget = Value
						#elseif defined(__USE_WINAPI__)
						Case "parenthandle": This.ParentHandle = *Cast(HWND Ptr, Value)
						#endif
					Case "tabstop": ChangeTabStop QBoolean(Value)
					Case "text": This.Text = QWString(Value)
					Case "visible": This.Visible = QBoolean(Value)
					Case "showhint": This.ShowHint = QBoolean(Value)
					Case "showcaption": This.ShowCaption = QBoolean(Value)
					Case "hint": This.Hint = QWString(Value)
					Case "subclass": This.SubClass = QBoolean(Value)
					Case Else: Return Base.WriteProperty(PropertyName, Value)
					End Select
				End If
				Return True
			End Function
		#endif
		
		'Sub Requests(Cpnt As Component Ptr)
		'	If Cpnt AndAlso *Cpnt Is Control Then
		'		Dim Ctrl As Control Ptr = Cast(Control Ptr, Cpnt)
		'		If Ctrl->Controls Then
		'			Ctrl->RequestAlign
		'			For i As Integer = 0 To Ctrl->ControlCount - 1
		'				Requests Ctrl->Controls[i]
		'			Next i
		'			Ctrl->RequestAlign
		'		End If
		'		If Ctrl->OnReSize Then Ctrl->OnReSize(*Ctrl)
		'	End If
		'End Sub
		
		'    Property Control.Location As LocationType
		'        Return FLocation
		'    End Property
		'
		'    Property Control.Location(Value As LocationType)
		'        FLocation = Value
		'        FLeft = Value.X
		'        FTop = Value.Y
		'        If FHandle Then Move
		'    End Property
		Private Property Control.Current As My.Sys.Drawing.Point
			Return FCurrent
		End Property
		
		Private Property Control.Current(Value As My.Sys.Drawing.Point)
			FCurrent = Value
		End Property
		
		Private Property Control.Location As My.Sys.Drawing.Point
			Return Type(This.Left, This.Top)
		End Property
		
		Private Property Control.Location(Value As My.Sys.Drawing.Point)
			This.SetBounds Value.X, Value.Y, This.Width, This.Height
		End Property
		
		Private Property Control.HoverTime As Integer
			Return FHoverTime
		End Property
		
		Private Property Control.HoverTime(Value As Integer)
			FHoverTime = Value
		End Property
		
		Private Property Control.Size As My.Sys.Drawing.Size
			Return Type(This.Width, This.Height)
		End Property
		
		Private Property Control.Size(Value As My.Sys.Drawing.Size)
			This.SetBounds This.Left, This.Top, Value.Width, Value.Height
		End Property
		
		Private Property Control.AllowDrop As Boolean
			Return FAllowDrop
		End Property
		
		Private Property Control.AllowDrop(Value As Boolean)
			FAllowDrop = Value
			#ifdef __USE_GTK4__
				UpdateDropTarget FAllowDrop OrElse FAllowDropFiles
			#elseif defined(__USE_GTK__)
				If Value Then
					If GTK_IS_ENTRY(widget) OrElse GTK_IS_TEXT_VIEW(widget) Then
						#ifdef __USE_GTK2__
							Dim As GtkTargetEntry mytargets
							mytargets.target = _Allocate(SizeOf(gchar) * 14)
							*mytargets.target = "text/uri-list"
							gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_HIGHLIGHT, @mytargets, 1, GDK_ACTION_COPY)
							_Deallocate(mytargets.target)
						#else
							gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_HIGHLIGHT, gtk_target_entry_new("text/uri-list", 4, 0), 1, GDK_ACTION_COPY)
						#endif
						'gtk_drag_dest_add_text_targets(widget)
					Else
						Dim As GtkTargetEntry target_table(0)
						target_table(0).target = Cast(gchar Ptr, @"text/uri-list")
						target_table(0).flags = 4
						target_table(0).info  = 0
						gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_ALL, @target_table(0), 1, GDK_ACTION_COPY)
						gtk_drag_dest_add_text_targets(widget)
					End If
					g_signal_connect(widget, "drag-data-received", G_CALLBACK(@DragDataReceived), @This)
				Else
					gtk_drag_dest_unset(widget)
				End If
			#elseif defined(__USE_WINAPI__)
				If FHandle AndAlso CInt(Not FDesignMode) Then
					FDropTarget.m_hWnd = FHandle
					FDropTarget.AllowDrop Value
				End If
			#endif
		End Property
		
		Private Property Control.AllowDropFiles As Boolean
			Return FAllowDropFiles
		End Property
		
		Private Property Control.AllowDropFiles(Value As Boolean)
			FAllowDropFiles = Value
			#ifdef __USE_GTK4__
				UpdateDropTarget FAllowDrop OrElse FAllowDropFiles
			#elseif defined(__USE_GTK__)
				If Value Then
					If GTK_IS_ENTRY(widget) OrElse GTK_IS_TEXT_VIEW(widget) Then
						#ifdef __USE_GTK2__
							Dim As GtkTargetEntry mytargets
							mytargets.target = _Allocate(SizeOf(gchar) * 14)
							*mytargets.target = "text/uri-list"
							gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_HIGHLIGHT, @mytargets, 1, GDK_ACTION_COPY)
							_Deallocate(mytargets.target)
						#else
							gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_HIGHLIGHT, gtk_target_entry_new("text/uri-list", 4, 0), 1, GDK_ACTION_COPY)
						#endif
						'gtk_drag_dest_add_text_targets(widget)
					Else
						Dim As GtkTargetEntry target_table(0)
						target_table(0).target = Cast(gchar Ptr, @"text/uri-list")
						target_table(0).flags = 4
						target_table(0).info  = 0
						gtk_drag_dest_set(widget, GTK_DEST_DEFAULT_ALL, @target_table(0), 1, GDK_ACTION_COPY)
						gtk_drag_dest_add_text_targets(widget)
					End If
					g_signal_connect(widget, "drag-data-received", G_CALLBACK(@DragDataReceived), @This)
				Else
					gtk_drag_dest_unset(widget)
				End If
			#elseif defined(__USE_WINAPI__)
				ChangeExStyle WS_EX_ACCEPTFILES, Value
				If FHandle AndAlso CInt(Not FDesignMode) Then
					RecreateWnd
				End If
			#endif
		End Property
		
		#ifndef ControlCount_Off
			Private Function Control.ControlCount As Integer
				Return FControlCount
			End Function
		#endif
		
		#ifndef Focused_Off
			Private Function Control.Focused As Boolean
				#ifdef __USE_GTK__
					Return widget AndAlso gtk_widget_is_focus(widget)
				#elseif defined(__USE_WINAPI__)
					Return GetFocus = FHandle
				#elseif defined(__USE_APPLE__)
					Return FHandle <> 0 AndAlso mffViewHasFocus(FHandle) <> 0
				#elseif defined(__USE_WASM__)
					Return FHandle <> 0 AndAlso ElementHasFocus(FHandle) <> 0
				#elseif defined(__USE_JNI__)
					'The view which SetFocus gives the focus to (requestFocus)
					If env = 0 OrElse FHandle = 0 Then Return False
					Return (*env)->CallBooleanMethod(env, IIf(layoutview, layoutview, FHandle), GetMethodID("android/view/View", "isFocused", "()Z")) <> 0
				#else
					Return False
				#endif
			End Function
		#endif
		
		#ifndef Control_GetTextLength_Off
			Private Function Control.GetTextLength() As Integer
				#ifdef __USE_WINAPI__
					If FHandle Then
						Return Perform(WM_GETTEXTLENGTH, 0, 0)
					Else
						Return Len(FText)
					End If
				#else
					Return Len(This.Text)
				#endif
			End Function
		#endif
		
		#ifndef GetForm_Off
			Private Function Control.GetForm As Control Ptr
				If FParent = 0 OrElse WGet(FClassName) = "Form" OrElse WGet(FClassName) = "UserControl" Then
					Return @This
				Else
					Return QControl(FParent).GetForm()
				End If
			End Function
		#endif
		
		#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The active control of the form like WM_SETFOCUS on Windows (Control.ProcessMessage)
			Private Sub Control.SetActiveInForm()
				If FDesignMode Then Exit Sub
				Dim As Control Ptr FormCtrl = GetForm
				If FormCtrl = 0 OrElse FormCtrl->FActiveControl = @This Then Exit Sub
				FormCtrl->FActiveControl = @This
				If FormCtrl->OnActiveControlChanged Then FormCtrl->OnActiveControlChanged(*FormCtrl)
			End Sub
		#endif
		
		#ifndef Control_TopLevelControl_Off
			Private Function Control.TopLevelControl As Control Ptr
				If FParent = 0 Then
					Return @This
				Else
					Return QControl(FParent).TopLevelControl()
				End If
			End Function
		#endif
		
		#ifndef BorderStyle_Off
			Private Property Control.BorderStyle As BorderStyles
				Return FBorderStyle
			End Property
			
			Private Property Control.BorderStyle(Value As BorderStyles)
				FBorderStyle = Value
				#ifdef __USE_GTK__
					If scrolledwidget Then
						If Value Then
							gtk_scrolled_window_set_shadow_type(GTK_SCROLLED_WINDOW(scrolledwidget), GTK_SHADOW_OUT)
						Else
							gtk_scrolled_window_set_shadow_type(GTK_SCROLLED_WINDOW(scrolledwidget), GTK_SHADOW_NONE)
						End If
					End If
				#elseif defined(__USE_WINAPI__)
					ChangeExStyle WS_EX_CLIENTEDGE, Value
				#endif
			End Property
		#endif
		
		#ifndef Style_Off
			Private Property Control.Style As Integer
				#ifdef __USE_WINAPI__
					If FHandle Then
						FStyle = GetWindowLong(FHandle, GWL_STYLE)
					End If
				#endif
				Return FStyle
			End Property
			
			Private Property Control.Style(Value As Integer)
				FStyle = Value
				#ifdef __USE_WINAPI__
					If FHandle Then
						SetWindowLong(FHandle, GWL_STYLE, FStyle)
						'SetWindowPos(FHandle, 0, 0, 0, 0, 0, SWP_NOMOVE Or SWP_NOSIZE Or SWP_DRAWFRAME)
						'RecreateWnd
					End If
				#endif
			End Property
		#endif
		
		#ifndef ExStyle_Off
			Private Property Control.ExStyle As Integer
				#ifdef __USE_WINAPI__
					If FHandle Then
						FExStyle = GetWindowLong(FHandle, GWL_EXSTYLE)
					End If
				#endif
				Return FExStyle
			End Property
			
			Private Property Control.ExStyle(Value As Integer)
				FExStyle = Value
				'If FHandle Then RecreateWnd
			End Property
		#endif
		
		#ifndef IsChild_Off
			Private Property Control.IsChild As Boolean
				#ifdef __USE_GTK__
					FIsChild = gtk_widget_get_parent(IIf(containerwidget, containerwidget, IIf(scrolledwidget, scrolledwidget, IIf(eventboxwidget, eventboxwidget, widget)))) <> 0
				#elseif defined(__USE_WINAPI__)
					FIsChild = StyleExists(WS_CHILD)
				#endif
				Return FIsChild
			End Property
			
			Private Property Control.IsChild(Value As Boolean)
				FIsChild = Value
				#ifdef __USE_GTK__
					If FIsChild <> Value Then
						If Value Then
							If Parent AndAlso Parent->layoutwidget Then
								gtk_layout_put(GTK_LAYOUT(Parent->layoutwidget), IIf(containerwidget, containerwidget, IIf(scrolledwidget, scrolledwidget, IIf(layoutwidget, layoutwidget, IIf(eventboxwidget, eventboxwidget, widget)))), FLeft, FTop)
							End If
						Else
							Dim As GtkWidget Ptr CtrlWidget = IIf(containerwidget, containerwidget, IIf(scrolledwidget, scrolledwidget, IIf(overlaywidget, overlaywidget, IIf(layoutwidget AndAlso gtk_widget_get_parent(layoutwidget) <> widget, layoutwidget, IIf(eventboxwidget, eventboxwidget, widget)))))
							g_object_ref(G_OBJECT(CtrlWidget))
							gtk_widget_unparent(CtrlWidget)
						End If
					End If
				#elseif defined(__USE_WINAPI__)
					ChangeStyle WS_CHILD, Value
					If FHandle Then RecreateWnd
				#endif
			End Property
		#endif
		
		#ifndef ID_Off
			Private Property Control.ID As Integer
				#ifdef __USE_WINAPI__
					If FHandle Then
						FID = GetDlgCtrlID(FHandle)
					End If
				#endif
				Return FID
			End Property
			
			Private Property Control.ID(Value As Integer)
				FID = Value
			End Property
		#endif
		
		Private Property Control.ControlIndex As Integer
			If This.FParent Then
				Return Cast(Control Ptr, This.FParent)->IndexOf(@This)
			Else
				Return -1
			End If
		End Property
		
		Private Property Control.ControlIndex(Value As Integer)
			If This.FParent Then
				With *Cast(Control Ptr, This.FParent)
					.ChangeControlIndex @This, Value
					.RequestAlign
				End With
			End If
		End Property
		
		#ifndef Text_Off
			Private Property Control.Text ByRef As WString
				#ifdef __USE_WINAPI__
					If FHandle Then
						Dim As Integer L
						L = Perform(WM_GETTEXTLENGTH, 0, 0)
						FText = _Reallocate(FText, (L + 2) * SizeOf(WString))
						GetWindowText(FHandle, FText, L + 1)
					End If
				#endif
				If FText = 0 Then Return "" Else Return *FText
			End Property
			
			Private Property Control.Text(ByRef Value As WString)
				WLet(FText, Value)
				#ifdef __USE_GTK__
					If widget Then
						If GTK_IS_WINDOW(widget) Then
							If Value = "" Then
								gtk_window_set_title(GTK_WINDOW(widget), !"\0")
							Else
								gtk_window_set_title(GTK_WINDOW(widget), ToUtf8(Value))
							End If
						End If
					End If
				#elseif defined(__USE_WINAPI__)
					If FHandle Then
						'If Value = "" Then
						'    SetWindowTextA FHandle, TempString
						'Else
						SetWindowTextW FHandle, FText
						'End If
					End If
				#elseif defined(__USE_APPLE__)
					If FHandle Then mffViewSetText(FHandle, ToUtf8(Value))
				#endif
			End Property
		#endif
		
		#ifndef Hint_Off
			Private Property Control.Hint ByRef As WString
				If FHint = 0 Then Return "" Else Return *FHint
			End Property
			
			Private Property Control.Hint(ByRef Value As WString)
				WLet(FHint, Value)
				If FHint = 0 Then Return
				#ifdef __USE_GTK__
					If FShowHint Then
						If widget Then gtk_widget_set_tooltip_text(widget, ToUtf8(Value))
					End If
				#elseif defined(__USE_WINAPI__)
					If FHandle Then
						If ToolTipHandle Then
							SendMessage(ToolTipHandle, TTM_GETTOOLINFO, 0, CInt(@FToolInfo))
							FToolInfo.lpszText = FHint
							SendMessage(ToolTipHandle, TTM_UPDATETIPTEXT, 0, CInt(@FToolInfo))
						ElseIf FShowHint Then
							AllocateHint
						End If
					End If
				#elseif defined(__USE_APPLE__)
					If FHandle <> 0 AndAlso FShowHint Then mffViewSetHint(FHandle, ToUtf8(Value))
				#endif
			End Property
		#endif
		
		#ifndef Align_Off
			Private Property Control.Align As DockStyle
				Return FAlign
			End Property
			
			Private Property Control.Align(Value As DockStyle)
				FAlign = Value
				'                #IfDef __USE_GTK__
				'					If widget Then
				'						Select Case FAlign
				'						Case 0 'None
				'							gtk_widget_set_halign(widget, GTK_ALIGN_BASELINE)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_BASELINE)
				'						Case 1 'Left
				'							gtk_widget_set_halign(widget, GTK_ALIGN_START)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_FILL)
				'						Case 2 'Right
				'							gtk_widget_set_halign(widget, GTK_ALIGN_END)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_FILL)
				'						Case 3 'Top
				'							gtk_widget_set_halign(widget, GTK_ALIGN_FILL)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_START)
				'						Case 4 'Bottom
				'							gtk_widget_set_halign(widget, GTK_ALIGN_FILL)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_END)
				'						Case 5 'Client
				'							gtk_widget_set_halign(widget, GTK_ALIGN_FILL)
				'							gtk_widget_set_valign(widget, GTK_ALIGN_FILL)
				'						End Select
				'					End If
				'                #EndIf
				If FParent <> 0 Then QControl(FParent).RequestAlign
			End Property
		#endif
		
		#ifndef ClientWidth_Off
			Private Function Control.ClientWidth As Integer
				#ifdef __USE_GTK__
					Dim As GtkRequisition minimum, requisition
					If layoutwidget Then
						#ifndef __USE_GTK2__
							FClientWidth = gtk_widget_get_allocated_width(layoutwidget)
						#else
							FClientWidth = layoutwidget->allocation.width
						#endif
						FClientWidth = UnScaleX(FClientWidth)
						'ElseIf fixedwidget Then
						'	FClientWidth = gtk_widget_get_allocated_width(fixedwidget)
						
						'	Dim As guint width_, height_
						'gtk_widget_get_preferred_size(scrolledwidget, @minimum, @requisition)
						'	gtk_layout_get_size(GTK_LAYOUT(layoutwidget), @width_, @height_)
						'	FClientWidth = width_
						'If scrolledwidget Then
						'gtk_widget_get_preferred_size(scrolledwidget, @minimum, @requisition)
						'FClientWidth = gtk_widget_get_allocated_width(scrolledwidget)
						'FClientWidth = minimum.width
						'ElseIf fixedwidget Then
						'	FClientWidth = gtk_widget_get_allocated_width(fixedwidget)
					ElseIf widget Then
						'gtk_widget_get_preferred_size(widget, @minimum, @requisition)
						'FClientWidth = gtk_widget_get_allocated_width(widget)
						FClientWidth = This.Width
						'FClientWidth = minimum.width
					End If
				#elseif defined(__USE_WINAPI__)
					If FHandle Then
						Dim As ..Rect R
						GetClientRect FHandle , @R
						FClientWidth = UnScaleX(R.Right)
						'            If UCase(ClassName) = "SYSTABCONTROL32" OR UCase(ClassName) = "TABCONTROL" Then
						'                InflateRect @R, -4, -4
						'                If (FParent->StyleExists(TCS_VERTICAL)) Then
						'                    Perform(TCM_GETITEMRECT, 0, CInt(@RR))
						'                    FClientWidth = R.Right - (RR.Right - RR.Left) - 3
						'                else
						'                    FClientWidth = R.Right - 2
						'                End If
						'            End If
					End If
				#elseif defined(__USE_JNI__)
					If FHandle Then
						If layoutview Then
							FClientWidth = UnScaleX(CallIntMethod(layoutview, "android/view/View", "getWidth", "()I"))
						Else
							FClientWidth = This.Width
						End If
					End If
				#elseif defined(__USE_WASM__)
					'The client element (the pages of TabControl are under its tabs)
					Dim As Integer iClient = IIf(FHandle <> 0, GetClientSize(FHandle, 0), -1)
					FClientWidth = IIf(iClient > 0, UnScaleX(iClient), This.Width)
				#elseif defined(__USE_APPLE__)
					'The layout view (the content view of a window is without its title bar)
					Dim As Integer iClient = IIf(FHandle <> 0, mffViewClientSize(FHandle, 0), -1)
					FClientWidth = IIf(iClient > 0, iClient, This.Width)
				#else
					FClientWidth = This.Width
				#endif
				Return FClientWidth
			End Function
		#endif
		
		#ifndef ClientHeight_Off
			Private Function Control.ClientHeight As Integer
				#ifdef __USE_GTK__
					Dim As GtkRequisition minimum, requisition
					If layoutwidget Then
						#ifndef __USE_GTK2__
							FClientHeight = gtk_widget_get_allocated_height(layoutwidget)
						#else
							FClientHeight = layoutwidget->allocation.height
						#endif
						FClientHeight = UnScaleY(FClientHeight)
						'ElseIf fixedwidget Then
						'	FClientHeight = gtk_widget_get_allocated_height(fixedwidget)
						'	Dim As guint width_, height_
						'gtk_widget_get_preferred_size(scrolledwidget, @minimum, @requisition)
						'	gtk_layout_get_size(GTK_LAYOUT(layoutwidget), @width_, @height_)
						'	FClientHeight = height_
						'If scrolledwidget Then
						'gtk_widget_get_preferred_size(scrolledwidget, @minimum, @requisition)
						'	FClientHeight = gtk_widget_get_allocated_height(scrolledwidget) - 10
						'ElseIf fixedwidget Then
						'	FClientHeight = gtk_widget_get_allocated_height(fixedwidget)
					ElseIf widget Then
						'gtk_widget_get_preferred_size(widget, @minimum, @requisition)
						'FClientHeight = gtk_widget_get_allocated_height(widget) - 10
						FClientHeight = This.Height
					End If
				#elseif defined(__USE_WINAPI__)
					If FHandle Then
						Dim As ..Rect R
						GetClientRect FHandle, @R
						FClientHeight = UnScaleY(R.Bottom)
						'            If UCase(ClassName) = "SYSTABCONTROL32" OR UCase(ClassName) = "TABCONTROL" Then
						'                InflateRect @R,-4, -4
						'                If (Not FParent->StyleExists(TCS_VERTICAL)) Then
						'                    Perform(TCM_GETITEMRECT,0,CInt(@RR))
						'                    FClientHeight = R.Bottom - (RR.Bottom - RR.Top) - 3
						'                Else
						'                    FClientHeight = R.Bottom - 2
						'                End If
						'            End If
					End If
				#elseif defined(__USE_JNI__)
					If FHandle Then
						If layoutview Then
							FClientHeight = UnScaleY(CallIntMethod(layoutview, "android/view/View", "getHeight", "()I"))
						Else
							FClientHeight = This.Height
						End If
					End If
				#elseif defined(__USE_WASM__)
					'The client element (the pages of TabControl are under its tabs)
					Dim As Integer iClient = IIf(FHandle <> 0, GetClientSize(FHandle, 1), -1)
					FClientHeight = IIf(iClient > 0, UnScaleY(iClient), This.Height)
				#elseif defined(__USE_APPLE__)
					Dim As Integer iClient = IIf(FHandle <> 0, mffViewClientSize(FHandle, 1), -1)
					FClientHeight = IIf(iClient > 0, iClient, This.Height)
				#else
					FClientHeight = This.Height
				#endif
				Return FClientHeight
			End Function
		#endif
		
		#ifndef ShowCaption_Off
			Private Property Control.ShowCaption As Boolean
				Return FShowCaption
			End Property
			
			Private Property Control.ShowCaption(Value As Boolean)
				FShowCaption = Value
				#ifdef __USE_GTK__
					
				#elseif defined(__USE_WINAPI__)
					If ClassName = "Form" AndAlso FHandle Then
						ChangeStyle WS_CAPTION, Value
						If FHandle Then
							SetWindowLong(FHandle, GWL_STYLE, FStyle)
							SetWindowPos(FHandle, NULL, 0, 0, 0, 0, SWP_NOSIZE Or SWP_NOMOVE Or SWP_NOZORDER Or SWP_FRAMECHANGED)
						End If
					End If
				#endif
			End Property
		#endif
		
		#ifndef ShowHint_Off
			Private Property Control.ShowHint As Boolean
				Return FShowHint
			End Property
			
			Private Property Control.ShowHint(Value As Boolean)
				FShowHint = Value
				#ifdef __USE_GTK__
					If widget Then gtk_widget_set_has_tooltip(widget, Value)
					If WGet(FHint) <> "" Then
						If Value Then
							gtk_widget_set_tooltip_text(widget, ToUtf8(*FHint))
						Else
							gtk_widget_set_tooltip_text(widget, "")
						End If
					End If
				#elseif defined(__USE_WINAPI__)
					If FHandle Then
						If ToolTipHandle Then SendMessage(ToolTipHandle, TTM_ACTIVATE, FShowHint, 0)
					End If
				#endif
			End Property
		#endif
		
		#ifndef Color_Off
			Private Property Control.BackColor As Integer
				Return FBackColor
			End Property
			
			Private Property Control.BackColor(Value As Integer)
				FBackColor = Value
				FBackColorRed = GetRed(Value) / 255.0
				FBackColorGreen = GetGreen(Value) / 255.0
				FBackColorBlue = GetBlue(Value) / 255.0
				Brush.Color = FBackColor
				Canvas.BackColor = FBackColor
				#ifdef __USE_WINAPI__
					If ClassName = "RichTextBox" Then
						SendMessage(Handle, EM_SETBKGNDCOLOR, 0, FBackColor)
						Dim As CHARFORMAT2 Cf
						Cf.cbSize = SizeOf(Cf)
						Cf.dwMask = CFM_BACKCOLOR
						Cf.crBackColor = FBackColor
						SendMessage(FHandle, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @Cf))
					End If
				#elseif defined(__USE_WASM__)
					'The default white (a form) is the color of the window of the page, clBtnFace the face of its controls:
					'dark in its dark mode (mff.html)
					Dim As String sColor
					If Value < 0 Then
					ElseIf Value = clWhite AndAlso FDefaultBackColor = clWhite Then
						sColor = "var(--mff-window, white)"
					ElseIf Value = clBtnFace Then
						sColor = "var(--mff-face, rgb(240, 240, 240))"
					Else
						sColor = "rgb(" & GetRed(Value) & ", " & GetGreen(Value) & ", " & GetBlue(Value) & ")"
					End If
					If FHandle Then
						SetStyle(FHandle, "background-color", sColor)
					ElseIf sColor <> "" Then
						FElementStyle = FElementStyle & "background-color: " & sColor & ";"
					End If
				#elseif defined(__USE_JNI__)
					ApplyBackColor
				#elseif defined(__USE_APPLE__)
					'The default color keeps the look of the view of the system (and its dark appearance)
					If FHandle Then mffViewSetBackColor(FHandle, IIf(Value = FDefaultBackColor, -1, Value))
				#endif
				Invalidate
			End Property
			
			Private Property Control.ForeColor As Integer
				Return FForeColor
			End Property
			
			Private Property Control.ForeColor(Value As Integer)
				FForeColor = Value
				FForeColorRed = GetRed(Value) / 255.0
				FForeColorGreen = GetGreen(Value) / 255.0
				FForeColorBlue = GetBlue(Value) / 255.0
				Font.Color = FForeColor
				Canvas.Font.Color = FForeColor
				#ifdef __USE_WINAPI__
					If ClassName = "RichTextBox" Then
						Dim As CHARFORMAT2 Cf
						Cf.cbSize = SizeOf(Cf)
						Cf.dwMask = CFM_COLOR
						Cf.crTextColor = FForeColor
						SendMessage(FHandle, EM_SETCHARFORMAT, SCF_ALL, Cast(LPARAM, @Cf))
					End If
				#elseif defined(__USE_WASM__)
					If FHandle Then
						SetForeColor(FHandle, Value)
					Else
						FElementStyle = FElementStyle & "color: rgb(" & GetRed(Value) & ", " & GetGreen(Value) & ", " & GetBlue(Value) & ");"
					End If
				#elseif defined(__USE_APPLE__)
					If FHandle Then mffViewSetForeColor(FHandle, Value)
				#endif
				Invalidate
			End Property
		#endif
		
		#ifndef Control_Parent_Off
			#ifndef Control_Parent_Get_Off
				Private Property Control.Parent As Control Ptr
					Return Cast(Control Ptr, FParent)
				End Property
			#endif
			
			#ifndef Control_Parent_Set_Off
				Private Property Control.Parent(Value As Control Ptr)
					If FParent <> Value Then
						FParent = Value
						If Value Then Value->Add(@This)
					End If
				End Property
			#endif
		#endif
		
		'The colour the parent shows behind us: the parent's BackColor when it
		'set one, otherwise the theme's form background (dark = darkBkColor,
		'light = COLOR_BTNFACE). The corner band of every rounded owner-drawn
		'chrome fills with this so the rounding reads against the container.
				#ifndef Control_EffectiveParentBack_Off
					Private Function Control.EffectiveParentBack() As ULong
						'The nearest ancestor with an EXPLICIT colour paints the
						'surface behind us; auto containers in between only pass it
						'through, so walk over them before trusting any fallback
						Dim pAnc As Control Ptr = Cast(Control Ptr, FParent)
						#ifdef __USE_WINAPI__
							Dim bDark As Boolean = g_darkModeSupported AndAlso g_darkModeEnabled
							'A dark auto form PAINTS darkBkColor even though its stored
							'FBackColor still reads the light F0F0F0 - follow the paint
						If bDark Then
							While pAnc <> 0
								If pAnc->FDefaultBackColor <> pAnc->FBackColor Then Return pAnc->FBackColor
								pAnc = pAnc->Parent
							Wend
							Return darkBkColor
						End If
						#endif
						While pAnc <> 0
							Dim clr As ULong = pAnc->BackColor
							If clr <> Cast(ULong, -1) Then Return clr
							pAnc = pAnc->Parent
						Wend
						#ifdef __USE_WINAPI__
							Return GetSysColor(COLOR_BTNFACE)
						#else
							Return RGB(240, 240, 240)
						#endif
					End Function
				#endif

				#ifndef Control_ResolveCornerRadius_Off
					Private Function Control.ResolveCornerRadius(ByVal nOwn As Long, ByVal nBuiltIn As Long) As Long
						'An explicit own value wins; the -1 sentinel follows the
						'framework-wide default; with neither set, the control keeps
						'its built-in default. All three speak LOGICAL pixels.
						If nOwn >= 0 Then Return nOwn
						If g_DefaultCornerRadius >= 0 Then Return g_DefaultCornerRadius
						Return nBuiltIn
					End Function
				#endif

		#ifndef Control_ResolveCornerRadii_Off
				Function ResolveCornerRadii(ByVal nCtrl As CornerRadiusSet, ByVal nOwn As Long, ByVal nBuiltIn As Long) As CornerRadiusSet
					'Precedence for EACH corner (all values are LOGICAL-pixel radii):
					'  control's own per-corner value >= 0
					'  > control's own single radius (nOwn >= 0)
					'  > framework per-corner default >= 0
					'  > framework single radius / the control's built-in default.
					'With no override the four results are exactly equal.
					Dim nBase As Long = nOwn
					If nBase < 0 Then
						If g_DefaultCornerRadius >= 0 Then
							nBase = g_DefaultCornerRadius
						Else
							nBase = nBuiltIn
						End If
					End If
					If nBase < 0 Then nBase = 0
					Dim res As CornerRadiusSet
					res.TopLeft = IIf(nCtrl.TopLeft >= 0, nCtrl.TopLeft, IIf(nOwn >= 0, nBase, IIf(g_DefaultCornerRadii.TopLeft >= 0, g_DefaultCornerRadii.TopLeft, nBase)))
					res.TopRight = IIf(nCtrl.TopRight >= 0, nCtrl.TopRight, IIf(nOwn >= 0, nBase, IIf(g_DefaultCornerRadii.TopRight >= 0, g_DefaultCornerRadii.TopRight, nBase)))
					res.BottomRight = IIf(nCtrl.BottomRight >= 0, nCtrl.BottomRight, IIf(nOwn >= 0, nBase, IIf(g_DefaultCornerRadii.BottomRight >= 0, g_DefaultCornerRadii.BottomRight, nBase)))
					res.BottomLeft = IIf(nCtrl.BottomLeft >= 0, nCtrl.BottomLeft, IIf(nOwn >= 0, nBase, IIf(g_DefaultCornerRadii.BottomLeft >= 0, g_DefaultCornerRadii.BottomLeft, nBase)))
					Return res
				End Function
			#endif

			#ifndef Control_DrawCornerRadiiPath_Off
			Sub DrawCornerRadiiPath(ByRef TargetCanvas As My.Sys.Drawing.Canvas, ByVal nX As Double, ByVal nY As Double, ByVal nWidth As Double, ByVal nHeight As Double, ByRef Radii As CornerRadiusSet, ByVal nScale As Double, ByVal nExtra As Double)
				TargetCanvas.PathRoundRect(nX, nY, nWidth, nHeight, _
					Radii.TopLeft * nScale + nExtra, Radii.TopRight * nScale + nExtra, _
					Radii.BottomRight * nScale + nExtra, Radii.BottomLeft * nScale + nExtra)
			End Sub

			Sub DrawCornerRadiiPath(ByVal pCanvas As My.Sys.Drawing.Canvas Ptr, ByVal nX As Double, ByVal nY As Double, ByVal nWidth As Double, ByVal nHeight As Double, ByRef Radii As CornerRadiusSet, ByVal nScale As Double, ByVal nExtra As Double)
				If pCanvas = 0 Then Exit Sub
				DrawCornerRadiiPath(*pCanvas, nX, nY, nWidth, nHeight, Radii, nScale, nExtra)
			End Sub
		#endif

		#ifndef Control_DecodeMods_Off
		'Normalize the platform's own raw modifier mask (see the declaration
		'in Control.bi) to the isCtrl/isShift pair the family controls take.
		Sub DecodeMods(ByVal ShiftValue As Integer, ByRef isCtrl As Boolean, ByRef isShiftKey As Boolean)
			#ifdef __USE_WINAPI__
				isCtrl = (ShiftValue And 8) <> 0       'MK_CONTROL
				isShiftKey = (ShiftValue And 4) <> 0   'MK_SHIFT
			#elseif defined(__USE_GTK__)
				isCtrl = (ShiftValue And 4) <> 0       'GDK_CONTROL_MASK
				isShiftKey = (ShiftValue And 1) <> 0   'GDK_SHIFT_MASK
			#else
				isCtrl = (ShiftValue And 2) <> 0       'the host's Ctrl/Command
				isShiftKey = (ShiftValue And 1) <> 0   'the host's Shift
			#endif
		End Sub

		'The OnKeyDown hook's mask (see the declaration in Control.bi).
		Sub DecodeKeyMods(ByVal ShiftValue As Integer, ByRef isCtrl As Boolean, ByRef isShiftKey As Boolean)
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				isCtrl = (ShiftValue And 2) <> 0       'the host's Ctrl/Command
				isShiftKey = (ShiftValue And 1) <> 0   'the host's Shift
			#else
				isCtrl = (ShiftValue And 4) <> 0       'CtrlMask / GDK_CONTROL_MASK
				isShiftKey = (ShiftValue And 1) <> 0   'ShiftMask / GDK_SHIFT_MASK
			#endif
		End Sub
		#endif

		#ifndef Control_GetCornerRadii_Off
			Private Function Control.GetCornerRadii(ByVal nOwn As Long, ByVal nBuiltIn As Long) As CornerRadiusSet
				Return ResolveCornerRadii(FCornerRadii, nOwn, nBuiltIn)
			End Function
			
			Private Property Control.CornerRadii As CornerRadiusSet
				Return FCornerRadii
			End Property
			
			Private Property Control.CornerRadii(Value As CornerRadiusSet)
				FCornerRadii.TopLeft = IIf(Value.TopLeft < -1, -1, Value.TopLeft)
				FCornerRadii.TopRight = IIf(Value.TopRight < -1, -1, Value.TopRight)
				FCornerRadii.BottomRight = IIf(Value.BottomRight < -1, -1, Value.BottomRight)
				FCornerRadii.BottomLeft = IIf(Value.BottomLeft < -1, -1, Value.BottomLeft)
				#ifdef __USE_WINAPI__
					ApplyCornerRadiiRegion True
				#endif
				This.Repaint
			End Property
			
			'`CornerRadius` stays a single-value property on the controls that
			'have one (Button, TextBoxEx, DatePickerEx, ...). The four-corner
			'set is exposed as `CornerRadii` / SetCornerRadii / SetCornerRadius.
			
			Private Sub Control.SetCornerRadii(ByVal nTopLeft As Long, ByVal nTopRight As Long, ByVal nBottomRight As Long, ByVal nBottomLeft As Long)
				FCornerRadii.TopLeft = IIf(nTopLeft < -1, -1, nTopLeft)
				FCornerRadii.TopRight = IIf(nTopRight < -1, -1, nTopRight)
				FCornerRadii.BottomRight = IIf(nBottomRight < -1, -1, nBottomRight)
				FCornerRadii.BottomLeft = IIf(nBottomLeft < -1, -1, nBottomLeft)
				#ifdef __USE_WINAPI__
					ApplyCornerRadiiRegion True
				#endif
				This.Repaint
			End Sub
			
			Private Sub Control.SetCornerRadius(ByVal nRadius As Long)
				Dim nVal As Long = IIf(nRadius < -1, -1, nRadius)
				FCornerRadii.TopLeft = nVal
				FCornerRadii.TopRight = nVal
				FCornerRadii.BottomRight = nVal
				FCornerRadii.BottomLeft = nVal
				#ifdef __USE_WINAPI__
					ApplyCornerRadiiRegion True
				#endif
				This.Repaint
			End Sub
		#endif
		
		#ifdef __USE_WINAPI__
				#ifndef Control_CreateCornerRadiiRegion_Off
					Function CreateCornerRadiiRegion(ByVal nLeft As Long, ByVal nTop As Long, ByVal nRight As Long, ByVal nBottom As Long, ByRef Radii As CornerRadiusSet) As HRGN
						'GDI's CreateRoundRectRgn takes ONE ellipse size, so it cannot
						'express four different corners. Build the region from horizontal
						'bands: each row's left/right inset is taken from the circle of
						'whichever corner that row belongs to, and equal consecutive
						'rows are merged into one rectangle.
						Dim nWide As Long = nRight - nLeft
						Dim nHigh As Long = nBottom - nTop
						If nWide <= 0 OrElse nHigh <= 0 Then Return 0
						Dim radTL As Double = IIf(Radii.TopLeft < 0, 0, Radii.TopLeft)
						Dim radTR As Double = IIf(Radii.TopRight < 0, 0, Radii.TopRight)
						Dim radBR As Double = IIf(Radii.BottomRight < 0, 0, Radii.BottomRight)
						Dim radBL As Double = IIf(Radii.BottomLeft < 0, 0, Radii.BottomLeft)
						'Same proportional shrink as Canvas.PathRoundRect: neighbouring
						'radii must never overlap along an edge.
						Dim fScale As Double = 1
						If radTL + radTR > nWide Then fScale = IIf(nWide / (radTL + radTR) < fScale, nWide / (radTL + radTR), fScale)
						If radBL + radBR > nWide Then fScale = IIf(nWide / (radBL + radBR) < fScale, nWide / (radBL + radBR), fScale)
						If radTL + radBL > nHigh Then fScale = IIf(nHigh / (radTL + radBL) < fScale, nHigh / (radTL + radBL), fScale)
						If radTR + radBR > nHigh Then fScale = IIf(nHigh / (radTR + radBR) < fScale, nHigh / (radTR + radBR), fScale)
						If fScale < 1 Then
							radTL *= fScale : radTR *= fScale : radBR *= fScale : radBL *= fScale
						End If
						Dim hRegion As HRGN = 0
						Dim hBandRegion As HRGN = 0
						Dim nPrevL As Long = -1

						Dim nPrevR As Long = -1
						Dim yStart As Long = 0
						For yRow As Long = 0 To nHigh
							Dim nXL As Long = 0
							Dim nXR As Long = nWide - 1
							Dim dOff As Double
							If yRow < nHigh Then
								If yRow < radTL Then
									dOff = radTL - yRow
									nXL = Int(radTL - Sqr(IIf(radTL * radTL - dOff * dOff > 0, radTL * radTL - dOff * dOff, 0)))
								End If
								If yRow >= nHigh - radBL Then
									dOff = yRow - (nHigh - radBL)
									nXL = Int(radBL - Sqr(IIf(radBL * radBL - dOff * dOff > 0, radBL * radBL - dOff * dOff, 0)))
								End If
								If yRow < radTR Then
									dOff = radTR - yRow
									nXR = nWide - 1 - Int(radTR - Sqr(IIf(radTR * radTR - dOff * dOff > 0, radTR * radTR - dOff * dOff, 0)))
								End If
								If yRow >= nHigh - radBR Then
									dOff = yRow - (nHigh - radBR)
									nXR = nWide - 1 - Int(radBR - Sqr(IIf(radBR * radBR - dOff * dOff > 0, radBR * radBR - dOff * dOff, 0)))
								End If
								If nXR < nXL Then nXR = nXL
							End If
							If yRow = nHigh OrElse nXL <> nPrevL OrElse nXR <> nPrevR Then
								If yRow > yStart AndAlso nPrevL >= 0 Then
									hBandRegion = CreateRectRgn(nLeft + nPrevL, nTop + yStart, nLeft + nPrevR + 1, nTop + yRow)
									If hBandRegion <> 0 Then
										If hRegion = 0 Then
											hRegion = hBandRegion
										Else
											CombineRgn(hRegion, hRegion, hBandRegion, RGN_OR)
											DeleteObject(hBandRegion)
										End If
									End If
								End If

								yStart = yRow
								nPrevL = nXL
								nPrevR = nXR
							End If
						Next
						Return hRegion

					End Function
				#endif

				#ifndef Control_ApplyCornerRadiiRegion_Off
					'Clip the HWND itself to the four resolved radii. This is what
					'makes OLD controls (Panel, GroupBox, ...) round: their paint
					'code only fills a square GDI rectangle, but the region hides
					'the four corners and shows the parent background there.
					'GetCornerRadii(-1, 0) means: per-corner override first, then
					'the app-wide default; with neither set all four are 0 and
					'the control keeps its original square HWND.
					Private Sub Control.ApplyCornerRadiiRegion(ByVal bForce As Boolean = False)
						If FHandle = 0 Then Exit Sub
						Dim rad As CornerRadiusSet = GetCornerRadii(-1, 0)
						'The size of the window in pixels from its rectangle, not from the getters Width and
						'Height: they resync the design bounds from the rectangle, and this runs for messages
						'of hooked inner windows too (WM_PAINT of the combo box of a ComboBoxEx) while the
						'window is moved and still has its old size. The old width stayed in the bounds and the
						'layout of the parent moved the control back to it (cboClass of the IDE was narrow)
						Dim As ..Rect R
						GetWindowRect FHandle, @R
						Dim As Long nPixelWidth = R.Right - R.Left, nPixelHeight = R.Bottom - R.Top
						'SetWindowRgn itself repaints, so only touch it when the
						'radii or the window size really changed.
						If bForce = False AndAlso FRegionApplied Then
							If FRegionW = nPixelWidth AndAlso FRegionH = nPixelHeight AndAlso _
								rad.TopLeft = FRegionRadii.TopLeft AndAlso rad.TopRight = FRegionRadii.TopRight AndAlso _
								rad.BottomRight = FRegionRadii.BottomRight AndAlso rad.BottomLeft = FRegionRadii.BottomLeft Then Exit Sub
						End If
						FRegionW = nPixelWidth
						FRegionH = nPixelHeight
						FRegionRadii = rad
						Dim radDev As CornerRadiusSet
						radDev.TopLeft = CLng(rad.TopLeft * ScaleX(1))
						radDev.TopRight = CLng(rad.TopRight * ScaleX(1))
						radDev.BottomRight = CLng(rad.BottomRight * ScaleX(1))
						radDev.BottomLeft = CLng(rad.BottomLeft * ScaleX(1))
						If radDev.TopLeft <= 0 AndAlso radDev.TopRight <= 0 AndAlso radDev.BottomRight <= 0 AndAlso radDev.BottomLeft <= 0 Then
							If FRegionApplied Then
								SetWindowRgn(FHandle, 0, False)
								FRegionApplied = False
							End If
							Exit Sub
						End If
						Dim hRgn As HRGN = CreateCornerRadiiRegion(0, 0, nPixelWidth, nPixelHeight, radDev)
						If hRgn = 0 Then Exit Sub
						If SetWindowRgn(FHandle, hRgn, False) = 0 Then
							DeleteObject(hRgn)
							FRegionApplied = False
						Else
							FRegionApplied = True
						End If
					End Sub
				#endif
			#endif

		
		#ifndef Control_StyleExists_Off
			Private Function Control.StyleExists(iStyle As Integer) As Boolean
				Return (Style And iStyle) = iStyle
			End Function
		#endif
		
		#ifndef Control_ExStyleExists_Off
			Private Function Control.ExStyleExists(iStyle As Integer) As Boolean
				Return (ExStyle And iStyle) = iStyle
			End Function
		#endif
		
		#ifndef Control_ChangeStyle_Off
			Private Sub Control.ChangeStyle(iStyle As Integer, Value As Boolean)
				If Value Then
					If ((Style And iStyle) <> iStyle) Then Style = Style Or iStyle
				ElseIf ((Style And iStyle) = iStyle) Then
					Style = Style And Not iStyle
				End If
			End Sub
		#endif
		
		Private Sub Control.ChangeExStyle(iStyle As Integer, Value As Boolean)
			If Value Then
				If ((ExStyle And iStyle) <> iStyle) Then ExStyle = ExStyle Or iStyle
			ElseIf ((ExStyle And iStyle) = iStyle) Then
				ExStyle = ExStyle And Not iStyle
			End If
		End Sub
		
		#ifndef Control_ChangeControlIndex_Off
			Private Sub Control.ChangeControlIndex(Ctrl As Control Ptr, Index As Integer)
				Dim OldIndex As Integer = This.IndexOf(Ctrl)
				If OldIndex > -1 AndAlso OldIndex <> Index AndAlso Index <= FControlCount - 1 Then
					If Index < OldIndex Then
						For i As Integer = OldIndex - 1 To Index Step -1
							Controls[i + 1] = Controls[i]
						Next i
						Controls[Index] = Ctrl
					Else
						For i As Integer = OldIndex + 1 To Index
							Controls[i - 1] = Controls[i]
						Next i
						Controls[Index] = Ctrl
					End If
				End If
			End Sub
		#endif
		
		Private Sub Control.ChangeTabIndex(Value As Integer)
			FTabIndex = Value
			#ifdef __USE_WINAPI__
				If FHandle = 0 Then Exit Sub
			#endif
			Dim As Control Ptr ParentCtrl = GetForm
			Dim As Control Ptr Ctrl
			If ParentCtrl Then
				With *ParentCtrl
					.GetControls
					.FTabIndexList.Clear
					Dim As Integer Idx
					For i As Integer = 0 To .FControls.Count - 1
						Ctrl = .FControls.Item(i)
						If Ctrl <> @This AndAlso Ctrl->FTabIndex <> -2 Then .FTabIndexList.Add Ctrl->FTabIndex, Ctrl
					Next
					If FTabIndex = -1 OrElse FTabIndex > .FTabIndexList.Count Then FTabIndex = .FTabIndexList.Count
					.FTabIndexList.Sort
					If FTabIndex <> -2 Then .FTabIndexList.Insert FTabIndex, FTabIndex, @This
					For i As Integer = 0 To .FTabIndexList.Count - 1
						Ctrl = .FTabIndexList.Object(i)
						Ctrl->FTabIndex = i
					Next
				End With
			End If
		End Sub
		
		#ifdef __USE_GTK__
			Private Property Control.ParentWidget As GtkWidget Ptr
				Return FParentWidget
			End Property
			
			Private Property Control.ParentWidget(Value As GtkWidget Ptr)
				FParentWidget = Value
				If GTK_IS_WIDGET(widget) Then
					If GTK_IS_LAYOUT(Value) Then
						gtk_layout_put(GTK_LAYOUT(Value), widget, FLeft, FTop)
					ElseIf GTK_IS_FIXED(Value) Then
						gtk_fixed_put(GTK_FIXED(Value), widget, FLeft, FTop)
					ElseIf GTK_IS_CONTAINER(Value) Then
						gtk_container_add(GTK_CONTAINER(Value), widget)
					End If
				End If
			End Property
		#elseif defined(__USE_WINAPI__)
			Private Property Control.ParentHandle As HWND
				Return FParentHandle
			End Property
			
			Private Property Control.ParentHandle(Value As HWND)
				FParentHandle = Value
			End Property
		#endif
		
		#ifndef Control_ChangeTabStop_Off
			Private Sub Control.ChangeTabStop(Value As Boolean)
				FTabStop = Value
				#ifdef __USE_WINAPI__
					ChangeStyle WS_TABSTOP, Value
				#endif
			End Sub
		#endif
		
		Private Property Control.Grouped As Boolean
			#ifdef __USE_WINAPI__
				FGrouped = StyleExists(WS_GROUP)
			#endif
			Return FGrouped
		End Property
		
		Private Property Control.Grouped(Value As Boolean)
			FGrouped = Value
			#ifdef __USE_WINAPI__
				ChangeStyle WS_GROUP, Value
			#endif
		End Property
		
		Private Property Control.Enabled As Boolean
			#ifdef __USE_WINAPI__
				If FHandle Then FEnabled = IsWindowEnabled(FHandle)
			#endif
			Return FEnabled
		End Property
		
		Private Property Control.Enabled(Value As Boolean)
			FEnabled = Value
			#ifdef __USE_GTK__
				If widget Then gtk_widget_set_sensitive(widget, FEnabled)
			#elseif defined(__USE_WINAPI__)
				If FHandle Then EnableWindow FHandle, FEnabled
			#elseif defined(__USE_APPLE__)
				If FHandle Then mffViewSetEnabled(FHandle, FEnabled)
			#elseif defined(__USE_WASM__)
				If FHandle Then ElementSetEnabled(FHandle, FEnabled)
			#elseif defined(__USE_JNI__)
				'The view and its layout (a Form, a Panel): View.setEnabled, the view takes no touches and no keys
				If env <> 0 AndAlso FHandle <> 0 Then
					Dim As jmethodID setEnabled = GetMethodID("android/view/View", "setEnabled", "(Z)V")
					(*env)->CallVoidMethod(env, FHandle, setEnabled, CUByte(IIf(FEnabled, 1, 0)))
					If layoutview <> 0 AndAlso layoutview <> FHandle Then (*env)->CallVoidMethod(env, layoutview, setEnabled, CUByte(IIf(FEnabled, 1, 0)))
				End If
			#endif
		End Property
		
		Private Property Control.Visible() As Boolean
			#ifdef __USE_WINAPI__
				If FHandle Then Return IsWindowVisible(FHandle)
			#endif
			Return FVisible
		End Property
		
		#ifdef __USE_GTK4__
			' GTK4 has no gtk_widget_show_all: the widgets of the control inside its wrapper are shown too
			' (they can be hidden by Visible = False from before the wrapper was created)
			#macro ShowInnerWidgets
				If overlaywidget AndAlso overlaywidget <> containerwidget AndAlso overlaywidget <> scrolledwidget Then gtk_widget_set_visible(overlaywidget, True)
				If eventboxwidget AndAlso eventboxwidget <> containerwidget AndAlso eventboxwidget <> scrolledwidget Then gtk_widget_set_visible(eventboxwidget, True)
				If widget AndAlso widget <> containerwidget AndAlso widget <> scrolledwidget Then gtk_widget_set_visible(widget, True)
			#endmacro
		#endif

		Private Property Control.Visible(Value As Boolean)
			FVisible = Value
			If (Not FDesignMode) OrElse Value Then
				#ifdef __USE_GTK__
					'If Not gtk_widget_is_toplevel(widget) Then gtk_widget_set_child_visible(widget, Value)
					If containerwidget Then
						If Value Then
							#ifdef __USE_GTK4__
								gtk_widget_set_visible(containerwidget, True)
								ShowInnerWidgets
							#else
								gtk_widget_show_all(containerwidget)
							#endif
							'gtk_widget_set_no_show_all(widget, Not Value)
							If Value Then gtk_widget_queue_draw(containerwidget)
						Else
							gtk_widget_set_visible(containerwidget, Value)
						End If
					ElseIf scrolledwidget Then
						If Value Then
							#ifdef __USE_GTK4__
								gtk_widget_set_visible(scrolledwidget, True)
								ShowInnerWidgets
							#else
								gtk_widget_show_all(scrolledwidget)
							#endif
							'gtk_widget_set_no_show_all(widget, Not Value)
							If Value Then gtk_widget_queue_draw(scrolledwidget)
						Else
							gtk_widget_set_visible(scrolledwidget, Value)
						End If
					ElseIf widget Then
						gtk_widget_set_visible(widget, Value)
						'gtk_widget_set_no_show_all(widget, Not Value)
						If Value Then gtk_widget_queue_draw(widget)
					End If
				#elseif defined(__USE_WINAPI__)
					If Value AndAlso CBool((FHandle = 0) OrElse Not IsWindow(FHandle)) Then
						CreateWnd
					End If
					' radii may have been set before the HWND existed (designer)
					If Value Then ApplyCornerRadiiRegion
					'If FParent Then FParent->RequestAlign
					If FHandle Then
						If Value Then
							ShowWindow(FHandle, SW_SHOW)
							'UpdateWindow(FHandle)
						Else
							ShowWindow(FHandle, SW_HIDE)
						End If
					End If
				#elseif defined(__USE_WASM__)
					If FHandle = 0 And CInt(Value) Then
						CreateWnd
					End If
					If FHandle Then
						SetVisible(FHandle, Value)
					End If
				#elseif defined(__USE_JNI__)
					'View.VISIBLE = 0, View.GONE = 8 (a hidden control takes no place); the main Form is the Activity
					If env AndAlso FHandle AndAlso (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/view/View")) Then
						(*env)->CallVoidMethod(env, FHandle, GetMethodID("android/view/View", "setVisibility", "(I)V"), IIf(Value, 0, 8))
					End If
				#elseif defined(__USE_APPLE__)
					'A Form is shown by Form.Show (its window), the other controls are views in their parent
					If FHandle = 0 AndAlso CInt(Value) AndAlso *FClassName <> "Form" Then CreateWnd
					If FHandle AndAlso *FClassName <> "Form" Then mffViewSetVisible(FHandle, Value)
				#endif
			End If
		End Property
		
		Private Sub Control.Show
			Visible = True
		End Sub
		
		Private Sub Control.Hide '...'
			Visible = False
		End Sub
		
		#ifdef __USE_WINAPI__
			Private Sub Control.SetDark(Value As Boolean)
				FDarkMode = Value
				If Value Then
					If FDefaultBackColor = FBackColor Then
						Brush.Handle = hbrBkgnd
					End If
					SetWindowTheme(FHandle, "DarkMode_Explorer", nullptr)
					If ToolTipHandle <> 0 Then SetWindowTheme(ToolTipHandle, "DarkMode_Explorer", nullptr)
				Else
					SetWindowTheme(FHandle, NULL, NULL)
					If ToolTipHandle <> 0 Then SetWindowTheme(ToolTipHandle, NULL, NULL)
					If FBackColor = -1 Then
						Brush.Handle = 0
					Else
						Brush.Color = FBackColor
					End If
				End If
				AllowDarkModeForWindow(FHandle, g_darkModeEnabled)
				'SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
			End Sub
		#elseif defined(__USE_WASM__)
			Private Function Control.GetContent() As UString
				'A button and a label show their text without the & of the access keys (Windows underlines the letter)
				If FText <> 0 AndAlso (*FClassName = "CommandButton" OrElse *FClassName = "Label") Then Return HtmlMnemonic(FText)
				Return HtmlEscape(FText)
			End Function
		#endif
		
		#ifdef __USE_JNI__
			'The back color of the view (the color of FreeBasic is BGR, the one of Android ARGB)
			Private Sub Control.ApplyBackColor
				If env = 0 OrElse FHandle = 0 OrElse FBackColor < 0 Then Exit Sub
				If (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/view/View")) = 0 Then Exit Sub
				Dim As Long ARGB = &hFF000000 Or ((FBackColor And &hFF) Shl 16) Or (FBackColor And &hFF00) Or ((FBackColor Shr 16) And &hFF)
				(*env)->CallVoidMethod(env, FHandle, GetMethodID("android/view/View", "setBackgroundColor", "(I)V"), ARGB)
			End Sub
		#endif
		
		#ifdef __USE_WINAPI__
			'Adopts the DPI of the monitor the window sits on and rescales its size from
			'the design bounds: a window which was shown again can be on a monitor with
			'another DPI than its scale says (it was hidden during a move, or born on
			'another monitor). Without this the first Left/Top/Width/Height getter would
			'resync FLeft/FTop/FWidth/FHeight to a wrong design size, and forms which are
			'destroyed and created again on every Show would compound the error.
			Private Sub Control.SyncWindowDpi
				If FHandle = 0 Then Exit Sub
				Dim As HDC WndDc = GetDC(FHandle)
				Dim As Single NewXdpi = GetDeviceCaps(WndDc, LOGPIXELSX) / 96
				Dim As Single NewYdpi = GetDeviceCaps(WndDc, LOGPIXELSY) / 96
				ReleaseDC FHandle, WndDc
				If NewXdpi <= 0 OrElse NewYdpi <= 0 Then Exit Sub
				If NewXdpi = xdpi AndAlso NewYdpi = ydpi Then Exit Sub
				xdpi = NewXdpi
				ydpi = NewYdpi
				oldxdpi = NewXdpi
				oldydpi = NewYdpi
				Canvas.xdpi = NewXdpi
				Canvas.ydpi = NewYdpi
				Font.xdpi = NewXdpi
				Font.ydpi = NewYdpi
				Font.Size = Font.Size
				For i As Integer = 0 To ControlCount - 1
					Controls[i]->xdpi = NewXdpi
					Controls[i]->ydpi = NewYdpi
					Controls[i]->Font.xdpi = NewXdpi
					Controls[i]->Font.ydpi = NewYdpi
				Next i
				'The window stays where it is, only the size follows the new scale
				Dim As RECT rCur
				GetWindowRect FHandle, @rCur
				physXdpi = NewXdpi
				physYdpi = NewYdpi
				MoveWindow FHandle, rCur.left, rCur.top, ScaleX(FWidth), ScaleY(FHeight), True
				#ifdef MFF_DPIDEBUG
				DpiLog("DPILOG SyncWindowDpi " & This.Name & " xdpi=" & Str(NewXdpi) & " designW=" & FWidth)
				#endif
			End Sub
		#endif

		Private Sub Control.CreateWnd
			#ifdef __USE_JNI__
				StartEvents
				Dim As JNILocalFrame LocalFrame
			#endif
			If FParent Then
				xdpi = FParent->xdpi
				ydpi = FParent->ydpi
				Font.xdpi = FParent->xdpi
				Font.ydpi = FParent->ydpi
				Canvas.xdpi = FParent->xdpi
				Canvas.ydpi = FParent->ydpi
			End If
			Dim As Long nLeft   = ScaleX(FLeft)
			Dim As Long nTop    = ScaleY(FTop)
			Dim As Long nWidth  = ScaleX(FWidth)
			Dim As Long nHeight = ScaleY(FHeight)
			#ifdef __USE_WINAPI__
				If FHandle AndAlso IsWindow(FHandle) Then Exit Sub
				Dim As HWND HParent
				Dim As Integer ControlID = 0
				If (Style And WS_CHILD) = WS_CHILD Then
					If FParent Then
						HParent = FParent->Handle
						Handles.Add @This
						FID =  1000 + Handles.Count - 1 'Cast(Control Ptr, FParent)->ControlCount
						ControlID = FID
					ElseIf FOwner <> 0 AndAlso FOwner->Handle Then
						HParent = FOwner->Handle
					ElseIf FParentHandle <> 0 Then
						HParent = FParentHandle
					Else
						Exit Sub
					End If
				Else
					If FParent Then
						If Cast(Control Ptr, FParent)->FClient Then
							HParent = Cast(Control Ptr, FParent)->FClient
						Else
							HParent = FParent->Handle
						End If
					Else
						HParent = NULL
						'						If MainHandle Then
						'							HParent = MainHandle
						'						End If
						If FOwner Then
							HParent = FOwner->Handle
						End If
					End If
					ControlID = NULL
				End If
				#if __USE_X11__
					Dim As Display Ptr dpy
					Dim As Integer Screen
					Dim As Window win
					Dim As XEvent Event
					
					
					dpy = XOpenDisplay()
					
					
					If dpy = 0 Then
						Exit Sub
					End If
					
					
					Screen = DefaultScreen(dpy)
					
					
					win = XCreateSimpleWindow(dpy, RootWindow(dpy, Screen), FLeft, FTop, FWidth, FHeight, 1, BlackPixel(dpy, Screen), WhitePixel(dpy, Screen))
					
					
					XSelectInput(dpy, win, ExposureMask Or KeyPressMask)
					XMapWindow(dpy, win)
				#else
					Dim As RECT rOwnerWnd
					Dim As Boolean bHasOwnerWnd = (FParent <> 0) AndAlso (Cast(Control Ptr, FParent)->FHandle <> 0)
					If bHasOwnerWnd Then GetWindowRect Cast(Control Ptr, FParent)->FHandle, @rOwnerWnd
					Select Case FStartPosition
					Case 0 ' Manual
					Case 1, 4 ' CenterScreen, CenterParent
						If FStartPosition = 4 AndAlso FParent Then ' CenterParent
							With *Cast(Control Ptr, FParent)
								nLeft = ScaleX(.Left) + (ScaleX(.Width) - nWidth) \ 2: nTop  = ScaleY(.Top) + (ScaleY(.Height) - nHeight) \ 2
							End With
						ElseIf bHasOwnerWnd Then
							'CenterScreen with an owner: on the monitor of the owner (the
							'system metrics are of the primary monitor, the form would be
							'born on another monitor with another DPI)
							nLeft = rOwnerWnd.left + ((rOwnerWnd.right - rOwnerWnd.left) - nWidth) \ 2
							nTop = rOwnerWnd.top + ((rOwnerWnd.bottom - rOwnerWnd.top) - nHeight) \ 2
						Else ' CenterScreen
							nLeft = (GetSystemMetrics(SM_CXSCREEN) - nWidth) \ 2: nTop  = (GetSystemMetrics(SM_CYSCREEN) - nHeight) \ 2
						End If
					Case 2: ' WindowsDefaultLocation
						If bHasOwnerWnd Then
							'The default position of Windows can cascade onto a monitor with
							'another DPI: centered on the owner the form is born on the
							'monitor and with the scale of its owner
							nLeft = rOwnerWnd.left + ((rOwnerWnd.right - rOwnerWnd.left) - nWidth) \ 2
							nTop = rOwnerWnd.top + ((rOwnerWnd.bottom - rOwnerWnd.top) - nHeight) \ 2
						Else
							nLeft = CW_USEDEFAULT: nTop = CW_USEDEFAULT
						End If
					Case 3: nLeft = CW_USEDEFAULT: nTop = CW_USEDEFAULT: nWidth = CW_USEDEFAULT: nHeight = CW_USEDEFAULT ' WindowsDefaultBounds
					End Select
					Dim As Integer AControlParent(2) => {0, WS_EX_CONTROLPARENT}
					Dim As Integer ATabStop(2) = {0, WS_TABSTOP}, AGrouped(2) = {0, WS_GROUP}
					If ClassName = "WebBrowser" Then
						Style = WS_TABSTOP Or WS_CHILD Or WS_VISIBLE
						ExStyle = 0
						'					ElseIf ClassName = "IPAddress" Then
						'						Text = ""
						'						Style = WS_TABSTOP Or WS_CHILD Or WS_VISIBLE Or WS_OVERLAPPED
						'						ExStyle = 0
					Else
						If (Style And (WS_CLIPCHILDREN Or WS_CLIPSIBLINGS)) <> (WS_CLIPCHILDREN Or WS_CLIPSIBLINGS) Then
							Style = Style Or (WS_CLIPCHILDREN Or WS_CLIPSIBLINGS)
						End If
						If (Style And (ATabStop(abs_(FTabStop)) Or AGrouped(abs_(FGrouped)))) <> (ATabStop(abs_(FTabStop)) Or AGrouped(abs_(FGrouped))) Then
							Style = Style Or (ATabStop(abs_(FTabStop)) Or AGrouped(abs_(FGrouped)))
						End If
						If (ExStyle And AControlParent(abs_(FControlParent))) <> AControlParent(abs_(FControlParent)) Then
							ExStyle = ExStyle Or AControlParent(abs_(FControlParent))
						End If
					End If
					CreationControl = @This
					'RegisterClass ClassName, ClassAncestor
					Dim As DWORD dExStyle = FExStyle
					Dim As DWORD dStyle = FStyle
					'					If ExStyleExists(WS_EX_MDICHILD) Then
					'						Dim As MDICREATESTRUCT mdicreate
					'						mdicreate.szClass = FClassName
					'						mdicreate.szTitle = FText.vptr
					'						mdicreate.hOwner  = GetModuleHandle(0)
					'						mdicreate.x       = nLeft
					'						mdicreate.y       = nTop
					'						mdicreate.cx      = nWidth
					'						mdicreate.cy      = nHeight
					'						mdicreate.style   = dStyle
					'						mdicreate.lParam  = Cast(LPARAM, @This)
					'						FHandle = Cast(HWND, SendMessage(HParent, WM_MDICREATE, 0, Cast(LPARAM, @mdicreate)))
					'					Else
					'The window is realized with the current scale: the getters divide its
					'rectangle by it (CreateWnd of the fixup below sets the adopted one)
					physXdpi = xdpi
					physYdpi = ydpi
					'The window class: FClassName unless the control registered its own
					'under another name (a ClassName that is a Win32 predefined class,
					'like the owner-drawn Button)
					Dim As WString Ptr pWinClass = FClassName
					If WGet(FWindowClassName) > "" Then pWinClass = FWindowClassName
					#ifdef __MFF_WINDOW_CLASS_PREFIX__
						'The class registered by Control.RegisterClass has the prefix of the program
						Dim As WString * 256 WindowClassName = MFFWindowClassName(*pWinClass)
						Dim As WNDCLASSEX WcPrefixed
						WcPrefixed.cbSize = SizeOf(WNDCLASSEX)
						If GetClassInfoEx(Instance, @WindowClassName, @WcPrefixed) <> 0 Then pWinClass = @WindowClassName
					#endif
					If InStr(*FClassAncestor, "AtlAxWin") Then pWinClass = FClassAncestor
					'The last parameter: AtlAxWin takes it as the data for the control, a WORD with
					'the size and the bytes after it. With @This it copied up to 64 KB from the
					'address of the object and the program crashed, depending on the build
					FHandle = CreateWindowExW(dExStyle, _
					pWinClass, _
					IIf((CInt(*FClassName = "WebBrowser") OrElse CInt(*FClassName = "ComControl")) AndAlso CInt(FParent <> 0) AndAlso CInt(FParent->FDesignMode), 0, IIf(InStr(*FClassAncestor, "AtlAxWin"), FProgID, FText)), _
					dStyle, _
					nLeft, _
					nTop, _
					nWidth, _
					nHeight, _
					HParent, _
					Cast(HMENU, ControlID), _
					Instance, _
					IIf(InStr(*FClassAncestor, "AtlAxWin"), Cast(Any Ptr, 0), Cast(Any Ptr, @This))) ' '
					'End If
					'The designer sets radii before the HWND exists: apply the
					'four-corner clip as soon as it is real. Cached and a no-op
					'while all radii are 0, so old controls stay square.
					ApplyCornerRadiiRegion True
					'Per-monitor DPI: ScaleX initialized xdpi from the primary
					'monitor, but a top-level window may live on a monitor with
					'another DPI and no WM_DPICHANGED arrives for the creation
					'itself. Adopt the real DPI and rescale the window, fonts and
					'children with the new factor.
					'Only a top-level window (a root of its parent chain, owned dialogs
					'included) adopts: a child window has the scale of its parent (the
					'same monitor) - the rectangle of a hidden or off-screen child (a
					'design panel at Top = -500) is on another monitor and its device
					'context would return the DPI of that one, mixing two scales
					'inside one window tree.
					If FHandle <> 0 AndAlso GetAncestor(FHandle, GA_ROOT) = FHandle Then
						Dim As HDC WndDc = GetDC(FHandle)
						Dim As Single NewXdpi = GetDeviceCaps(WndDc, LOGPIXELSX) / 96
						Dim As Single NewYdpi = GetDeviceCaps(WndDc, LOGPIXELSY) / 96
						ReleaseDC FHandle, WndDc
						#ifdef MFF_DPIDEBUG
						Dim As RECT Rw
						GetWindowRect FHandle, @Rw
						DpiLog("DPILOG CreateWnd " & This.Name & " design " & FLeft & "," & FTop & "," & FWidth & "," & FHeight & " made " & (Rw.right - Rw.left) & "x" & (Rw.bottom - Rw.top) & " xdpi=" & Str(xdpi) & " adopt=" & Str(NewXdpi) & " top=" & (GetParent(FHandle) = 0))
						#endif
						If NewXdpi > 0 AndAlso NewYdpi > 0 AndAlso (NewXdpi <> xdpi OrElse NewYdpi <> ydpi) Then
							xdpi = NewXdpi
							ydpi = NewYdpi
							oldxdpi = NewXdpi
							oldydpi = NewYdpi
							Canvas.xdpi = NewXdpi
							Canvas.ydpi = NewYdpi
							Font.xdpi = NewXdpi
							Font.ydpi = NewYdpi
							Font.Size = Font.Size
							For i As Integer = 0 To ControlCount - 1
								Controls[i]->xdpi = NewXdpi
								Controls[i]->ydpi = NewYdpi
								Controls[i]->Font.xdpi = NewXdpi
								Controls[i]->Font.ydpi = NewYdpi
							Next i
							'The size must follow the adopted scale even when Windows chose the
							'position (CW_USEDEFAULT): the window was made with the scale of its
							'owner (a default position can be on a monitor with another DPI) and
							'staying at that physical size would make the next Left/Top/Width/
							'Height getter resync FLeft/FWidth to a wrong design size. Dialogs
							'are destroyed and created again on every Show, so the error would
							'compound with every open (the form shrinks or grows each time).
							Dim As RECT rMade
							GetWindowRect FHandle, @rMade
							'The window stays where it was born (the place of Windows or the
							'owner-centered one): only the size follows the adopted scale -
							'the design position would override the placement computed for
							'this monitor (an owner-centered dialog would jump to 0,0)
							If nWidth <> CW_USEDEFAULT AndAlso nHeight <> CW_USEDEFAULT Then
								physXdpi = NewXdpi
								physYdpi = NewYdpi
								MoveWindow FHandle, rMade.left, rMade.top, ScaleX(FWidth), ScaleY(FHeight), True
							End If
						End If
					End If
				#endif
			#elseif defined(__USE_JNI__)
				If env = 0 OrElse Instance = 0 Then Exit Sub
				'The view was made already and is in its parent (the control was added to a parent with a view, then the parent
				'made the views of its controls): like an existing window on Windows. The main Form is the Activity, not a View
				If FHandle AndAlso (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/view/View")) AndAlso CallObjectMethod(FHandle, "android/view/View", "getParent", "()Landroid/view/ViewParent;") <> 0 Then Exit Sub
				'A control without an Android class (no class or a Windows class name like "SysPager") becomes an
				'AbsoluteLayout: it has its bounds, colors and events and hosts its child controls
				Dim As String sClassAncestor = *FClassAncestor
				If sClassAncestor = "" OrElse (InStr(sClassAncestor, "/") = 0 AndAlso Mid(sClassAncestor, 1, 4) <> "mff:") Then sClassAncestor = "mff:Layout"
				If sClassAncestor = "android/widget/AbsoluteLayout" Then sClassAncestor = "mff:Layout"
				'Only the main Form is the Activity (onCreate gives its handle). Another Form would be a new Activity object
				'without a window: it is a layout which is not shown yet
				'A second form (not the form of the designer) scrolls its controls when it is smaller than in the designer
				If EndsWith(sClassAncestor, "/mffActivity") Then sClassAncestor = IIf(FMainForm OrElse FDesignMode OrElse DesignCaptionHeight <> 0, "mff:Layout", "mff:ScrollLayout")
				If FHandle = 0 AndAlso Activity <> 0 AndAlso (sClassAncestor = "android/widget/Button" OrElse sClassAncestor = "android/widget/CheckBox" OrElse sClassAncestor = "android/widget/RadioButton") Then
					'The Material (AppCompat) widget of the theme is made by mffActivity.createView; an older
					'mffActivity.java returns another view and the Android class is used
					Dim As jstring jKind = (*env)->NewStringUTF(env, Mid(sClassAncestor, 16))
					FHandle = (*env)->CallObjectMethod(env, Activity, ActivityMethodID("createView", "(Ljava/lang/String;)Landroid/view/View;"), jKind)
					(*env)->DeleteLocalRef(env, jKind)
					If FHandle AndAlso (*env)->IsInstanceOf(env, FHandle, FindJNIClass(sClassAncestor)) = 0 Then
						(*env)->DeleteLocalRef(env, FHandle)
						FHandle = 0
					End If
				End If
				If FHandle = 0 AndAlso Mid(sClassAncestor, 1, 4) <> "mff:" Then
					Dim As jclass class_object = FindJNIClass(sClassAncestor)
					If class_object = 0 OrElse (*env)->ExceptionCheck(env) Then
						(*env)->ExceptionClear(env)
						Print "MyFbFramework: Android class not found: " & sClassAncestor & " (" & *FClassName & "), AbsoluteLayout is used"
						sClassAncestor = "mff:Layout"
					Else
						Dim As jmethodID ConstructorMethod = (*env)->GetMethodID(env, class_object, "<init>", "(Landroid/content/Context;)V")
						FHandle = (*env)->NewObject(env, class_object, ConstructorMethod, IIf(Activity, Activity, Instance))
						'Containers (Panel, GroupBox, ...) host their child controls
						If layoutview = 0 AndAlso sClassAncestor = "android/widget/AbsoluteLayout" Then layoutview = FHandle
					End If
				End If
				If FHandle = 0 AndAlso Mid(sClassAncestor, 1, 4) = "mff:" AndAlso Activity <> 0 Then
					'Widgets which need more than the (Context) constructor are made by mffActivity.createView
					Dim As jstring jKind = (*env)->NewStringUTF(env, Mid(sClassAncestor, 5))
					FHandle = (*env)->CallObjectMethod(env, Activity, ActivityMethodID("createView", "(Ljava/lang/String;)Landroid/view/View;"), jKind)
					(*env)->DeleteLocalRef(env, jKind)
					If (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/widget/AbsoluteLayout")) Then layoutview = FHandle
				End If
				Text = *FText
			#elseif defined(__USE_WASM__)
				'The element exists already (the parent created it, Control.Add, Visible): a second one would have the same id
				If FHandle Then Exit Sub
				'The parent element does not exist yet (Visible = True before the parent is shown): the parent creates
				'this element with its own one, otherwise it would be put into the body over the whole page
				If FParent AndAlso FParent->Handle = 0 Then Exit Sub
				'Without a parent yet (Visible = True before Parent = ... in the constructor of a form) only a form is
				'an element of the page: the control is created with its parent
				If FParent = 0 AndAlso *FClassName <> "Form" Then Exit Sub
				Dim As String HClassName = *FClassAncestor
				Dim As Any Ptr HParent
				'A Windows class name ("Static", "SysTabControl32", "msctls_hotkey32", ...) is not an HTML tag: a div is used
				If HClassName = "" OrElse HClassName <> LCase(HClassName) OrElse InStr(HClassName, "_") > 0 Then HClassName = "div"
				If FParent Then HParent = FParent->Handle
				FHandle = @This
				Select Case FStartPosition
				Case 0 ' Manual
				Case 1, 4 ' CenterScreen, CenterParent
					If FStartPosition = 4 AndAlso FParent Then ' CenterParent
						With *Cast(Control Ptr, FParent)
							nLeft = ScaleX(.Left) + (ScaleX(.Width) - nWidth) \ 2: nTop  = ScaleY(.Top) + (ScaleY(.Height) - nHeight) \ 2
						End With
					Else ' CenterScreen
						nLeft = (GetDocumentWidth() - nWidth) \ 2: nTop  = (GetDocumentHeight() - nHeight) \ 2
					End If
				Case 2: nLeft = 10: nTop = 10 ' WindowsDefaultLocation
				Case 3: nLeft = 10: nTop = 10: nWidth = 350: nHeight = 300 ' WindowsDefaultBounds
				End Select
				Dim As String sLeft = IIf(FAlign = alRight, "", IIf(Anchor.Left <> asAnchor AndAlso Anchor.Right = asAnchor, "", nLeft & "px"))
				Dim As String sTop = IIf(FAlign = alBottom, "", IIf(Anchor.Top <> asAnchor AndAlso Anchor.Bottom = asAnchor, "", nTop & "px"))
				Dim As String sWidth = IIf(FAlign = alClient OrElse FAlign = alTop OrElse FAlign = alBottom, "100%", IIf(Anchor.Left = asAnchor AndAlso Anchor.Right = asAnchor, "", nWidth & "px"))
				Dim As String sHeight = IIf(FAlign = alClient OrElse FAlign = alLeft OrElse FAlign = alRight, "100%", IIf(Anchor.Top = asAnchor AndAlso Anchor.Bottom = asAnchor, "", nHeight & "px"))
				Dim As String sRight = IIf(FAlign = alRight, "0px", IIf(Anchor.Right = asAnchor AndAlso FParent <> 0, (FParent->Width - nLeft - nWidth) & "px", ""))
				Dim As String sBottom = IIf(FAlign = alBottom, "0px", IIf(Anchor.Bottom = asAnchor AndAlso FParent <> 0, (FParent->Height - nTop - nHeight) & "px", ""))
				'GetContent first: it can set FClass (Form)
				Dim As String sContent = ToUtf8(GetContent)
				CreateElement(IIf(FMainForm, "afterbegin", "beforeend"), HClassName, FClass, FType, FHandle, *FName, sContent, FElementStyle, IIf(FMainForm, "relative", "absolute"), sLeft, sTop, sWidth, sHeight, sRight, sBottom, HParent)
				SetClickEvent(FHandle)
				SetChangeEvent(FHandle)
				If OnDblClick Then SetDblClickEvent(FHandle)
				'A control in design mode gets all the mouse and key messages (the designer watches them, ControlMessageHook)
				Dim As Boolean bKeyEvents = FKeyEvents OrElse FDesignMode, bMouseEvents = FMouseEvents OrElse FDesignMode
				'A TextBox has its own OnGotFocus, OnLostFocus and OnActivate (Enter): it gets the focus and the keys always
				'(TextBox.ProcessMessage)
				Dim As Boolean bTextBox = *FClassName = "TextBox"
				If CBool(OnGotFocus <> 0) OrElse bKeyEvents OrElse bTextBox Then SetGotFocusEvent(FHandle)
				If CBool(OnLostFocus <> 0) OrElse bKeyEvents OrElse bTextBox Then SetLostFocusEvent(FHandle)
				If CBool(OnKeyDown <> 0) OrElse bKeyEvents OrElse bTextBox Then SetKeyDownEvent(FHandle)
				If OnKeyPress <> 0 OrElse bKeyEvents Then SetKeyPressEvent(FHandle)
				If OnKeyUp <> 0 OrElse bKeyEvents Then SetKeyUpEvent(FHandle)
				If OnMouseEnter Then SetMouseEnterEvent(FHandle)
				If OnMouseDown <> 0 OrElse bMouseEvents Then SetMouseDownEvent(FHandle)
				If CBool(OnMouseMove <> 0) OrElse CBool(OnMouseHover <> 0) OrElse bMouseEvents Then SetMouseMoveEvent(FHandle)
				If OnMouseUp <> 0 OrElse bMouseEvents Then SetMouseUpEvent(FHandle)
				If OnMouseLeave <> 0 OrElse bMouseEvents Then SetMouseLeaveEvent(FHandle)
				If OnMouseWheel <> 0 OrElse bMouseEvents Then SetMouseWheelEvent(FHandle)
				If OnDestroy Then SetUnloadEvent(FHandle)
			#elseif defined(__USE_APPLE__)
				'The view exists already (the parent made the views of its controls)
				If FHandle Then Exit Sub
				'The parent has no view yet: it makes the views of its controls when it gets its own one
				If FParent AndAlso FParent->Handle = 0 Then Exit Sub
				'Only a form is a window: a control without a parent is made with its parent
				If FParent = 0 AndAlso *FClassName <> "Form" Then Exit Sub
				'The kind of the view of the host is the class name of the control ("CommandButton", "Label", ...) or the one
				'of FClassAncestor "mff:Kind" (a TextBox with Multiline is a "TextArea"); an unknown kind is a plain view which
				'hosts the child controls and draws the Canvas of the control
				Dim As String sKind = *FClassAncestor
				If Mid(sKind, 1, 4) = "mff:" Then sKind = Mid(sKind, 5) Else sKind = *FClassName
				'A designed form is a plain view in the panel of the designer of the IDE, not a window
				If FDesignMode AndAlso sKind = "Form" Then sKind = "DesignedForm"
				'An MDI child is a plain view in its frame in the client area of its MDI form (Form.MDIShow)
				#ifdef __USE_UIKIT__
					'(iOS: the controls of a DesignedForm do not get the touches)
					If sKind = "Form" AndAlso FParent <> 0 AndAlso FParent->ClassName <> "Form" Then sKind = "MDIChild"
				#else
					If sKind = "Form" AndAlso FParent <> 0 AndAlso FParent->ClassName <> "Form" Then sKind = "DesignedForm"
				#endif
				FHandle = mffViewCreate(sKind, @This)
				If FHandle = 0 Then Exit Sub
				layoutview = mffViewLayout(FHandle)
				If FParent Then mffViewAddChild(FParent->Handle, FHandle)
				Select Case FStartPosition
				Case 1, 4 ' CenterScreen, CenterParent
					If FStartPosition = 4 AndAlso FParent Then
						FLeft = FParent->Left + (FParent->Width - FWidth) \ 2: FTop = FParent->Top + (FParent->Height - FHeight) \ 2
					Else
						FLeft = (mffScreenSize(0) - FWidth) \ 2: FTop = (mffScreenSize(1) - FHeight) \ 2
					End If
				Case 2, 3 ' WindowsDefaultLocation, WindowsDefaultBounds
					FLeft = 100: FTop = 100
					If FStartPosition = 3 Then FWidth = 350: FHeight = 300
				End Select
				mffViewSetBounds(FHandle, FLeft, FTop + DesignCaptionHeight, FWidth, FHeight)
				If FText AndAlso *FText <> "" Then mffViewSetText(FHandle, ToUtf8(*FText))
				If FHint <> 0 AndAlso FShowHint Then mffViewSetHint(FHandle, ToUtf8(*FHint))
				If Cursor.ToString <> "" Then mffViewSetCursor(FHandle, ToUtf8(Cursor.ToString))
			#endif
			#if defined(__USE_WINAPI__) OrElse defined(__USE_JNI__) OrElse defined(__USE_WASM__) OrElse defined(__USE_APPLE__)
				If FHandle Then
					#ifdef __USE_WINAPI__
						If GetWindowLongPtr(FHandle, GWLP_USERDATA) = 0 Then
							SetWindowLongPtr(FHandle, GWLP_USERDATA, CInt(Child))
						End If
						SetProp(FHandle, "MFFControl", @This)
						If SubClass Then
							PrevProc = Cast(Any Ptr, SetWindowLongPtr(FHandle, GWLP_WNDPROC, CInt(@CallWndProc)))
						End If
						If (g_darkModeSupported AndAlso g_darkModeEnabled) Then
							SetDark True
							'							If FDefaultBackColor = FBackColor Then
							'								Brush.Handle = hbrBkgnd
							'							End If
							'							SetWindowTheme(FHandle, "DarkMode_Explorer", nullptr)
							'							SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
						End If
					#elseif defined(__USE_JNI__)
						If env Then
							Handles.Add @This
							FHandle = (*env)->NewGlobalRef(env, FHandle)
							FID = Handles.Count - 1
							If layoutview Then
								layoutview = (*env)->NewGlobalRef(env, layoutview)
								'A Form is an Activity: its touches are the ones of its layout
								If CInt(FMouseEvents) OrElse CInt(FDesignMode) OrElse CInt(FContextMenu <> 0) OrElse OnMouseDown OrElse OnMouseMove OrElse OnMouseUp OrElse OnMouseLeave Then SetTouchEvent(layoutview)
							ElseIf CInt(FMouseEvents) OrElse CInt(FDesignMode) OrElse CInt(FContextMenu <> 0) OrElse OnMouseDown OrElse OnMouseMove OrElse OnMouseUp OrElse OnMouseLeave Then
								SetTouchEvent(FHandle)
							End If
							If CInt(FKeyEvents) OrElse CInt(FDesignMode) OrElse OnKeyDown OrElse OnKeyPress OrElse OnKeyUp OrElse OnGotFocus OrElse OnLostFocus Then
								SetKeyEvent(IIf(layoutview, layoutview, FHandle), FKeyEvents)
							End If
							If layoutview Then
								Dim As jclass class_view = FindJNIClass("android/view/View")
								(*env)->CallVoidMethod(env, layoutview, (*env)->GetMethodID(env, class_view, "setId", "(I)V"), FID)
								Dim As jmethodID setOnClickListener = (*env)->GetMethodID(env, class_view, "setOnClickListener", "(Landroid/view/View$OnClickListener;)V")
								(*env)->CallVoidMethod(env, layoutview, setOnClickListener, AppMainForm->Handle)
								Dim As jmethodID addOnLayoutChangeListener = (*env)->GetMethodID(env, class_view, "addOnLayoutChangeListener", "(Landroid/view/View$OnLayoutChangeListener;)V")
								(*env)->CallVoidMethod(env, layoutview, addOnLayoutChangeListener, AppMainForm->Handle)
							End If
							'A Form in a parent is the Activity, not a View: it is not added to the layout of the parent
							If This.Parent AndAlso This.Parent->layoutview AndAlso (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/view/View")) Then
								(*env)->CallVoidMethod(env, FHandle, GetMethodID("android/view/View", "setId", "(I)V"), FID)
								'A color which was set before the view was made (the default color keeps the style of the Android widget)
								If FBackColor <> FDefaultBackColor Then ApplyBackColor
								'A control hidden before its view was made (a page of a TabControl, ...)
								If FVisible = False Then (*env)->CallVoidMethod(env, FHandle, GetMethodID("android/view/View", "setVisibility", "(I)V"), 8)
								Dim As jclass class_viewgroup = FindJNIClass("android/view/ViewGroup")
								Dim As jmethodID addviewMethod = (*env)->GetMethodID(env, class_viewgroup, "addView", "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V")
								Dim As jclass class_MarginLayoutParams = FindJNIClass("android/widget/AbsoluteLayout$LayoutParams")
								Dim As jmethodID ConstructorMethod = (*env)->GetMethodID(env, class_MarginLayoutParams, "<init>", "(IIII)V")
								'The edges in pixels like Component.Move (the controls next to each other have no gap)
								Dim As jobject MarginLayoutParams = (*env)->NewObject(env, class_MarginLayoutParams, ConstructorMethod, ScaleX(FLeft + FWidth) - ScaleX(FLeft), _
									ScaleY(FTop + DesignCaptionHeight + FHeight) - ScaleY(FTop + DesignCaptionHeight), ScaleX(FLeft), ScaleY(FTop + DesignCaptionHeight))
								'								Dim As jfieldID LeftField = (*env)->GetFieldID(env, class_MarginLayoutParams, "leftMargin", "I")
								'								(*env)->SetIntField(env, MarginLayoutParams, LeftField, FLeft)
								'								Dim As jfieldID TopField = (*env)->GetFieldID(env, class_MarginLayoutParams, "topMargin", "I")
								'								(*env)->SetIntField(env, MarginLayoutParams, TopField, FTop)
								(*env)->CallVoidMethod(env, This.Parent->layoutview, addviewMethod, FHandle, MarginLayoutParams)
								'The designed form has its title bar above the view and its border around it
								If DesignCaptionHeight Then FormDesignFrame(FHandle, ToUtf8(WGet(FText)), ScaleY(DesignCaptionHeight))
								'Text = Str(1)
								'AdapterView (Spinner, ListView) does not allow a click listener; it reports through onListChange
								If (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/widget/AdapterView")) = 0 Then
									Dim As jclass class_view = FindJNIClass("android/view/View")
									Dim As jmethodID setOnClickListener = (*env)->GetMethodID(env, class_view, "setOnClickListener", "(Landroid/view/View$OnClickListener;)V")
									(*env)->CallVoidMethod(env, FHandle, setOnClickListener, AppMainForm->Handle)
									Dim As jmethodID addOnLayoutChangeListener = (*env)->GetMethodID(env, class_view, "addOnLayoutChangeListener", "(Landroid/view/View$OnLayoutChangeListener;)V")
									(*env)->CallVoidMethod(env, FHandle, addOnLayoutChangeListener, AppMainForm->Handle)
								End If
								'								Dim As jclass class_MarginLayoutParams = (*env)->FindClass(env, "android/view/ViewGroup$MarginLayoutParams")
								'								Dim As jmethodID ConstructorMethod = (*env)->GetMethodID(env, class_MarginLayoutParams, "<init>", "(II)V")
								'								Dim As jobject MarginLayoutParams = (*env)->NewObject(env, class_MarginLayoutParams, ConstructorMethod, FWidth, FHeight)
								'								Dim As jfieldID LeftField = (*env)->GetFieldID(env, class_MarginLayoutParams, "leftMargin", "I")
								'								(*env)->SetIntField(env, MarginLayoutParams, LeftField, FLeft)
								'								Dim As jfieldID TopField = (*env)->GetFieldID(env, class_MarginLayoutParams, "topMargin", "I")
								'								(*env)->SetIntField(env, MarginLayoutParams, TopField, FTop)
								'								(*env)->CallVoidMethod(env, This.Parent->layoutview, addviewMethod, FHandle, MarginLayoutParams)
								'								Dim As jclass class_view = (*env)->FindClass(env, "android/view/View")
								'								Dim As jmethodID setLeftMethod = (*env)->GetMethodID(env, class_view, "setLeft", "(I)V")
								'								Dim As jmethodID setTopMethod = (*env)->GetMethodID(env, class_view, "setTop", "(I)V")
								'								(*env)->CallVoidMethod(env, FHandle, setLeftMethod, FLeft)
								'								(*env)->CallVoidMethod(env, FHandle, setTopMethod, FTop)
							End If
						End If
					#endif
					BringToFront
					This.Font.Parent = @This 'If This.Font Then
					#ifdef __USE_WINAPI__
						SendMessage FHandle, CM_CREATE, 0, 0
						If ShowHint AndAlso Hint <> "" Then AllocateHint
					#elseif defined(__USE_WASM__)
						If Cursor.ToString <> "" Then SetStyle(FHandle, "cursor", ToUtf8(Cursor.ToString))
						'Font.Size is in points like on Windows (8 pt are about 11 px); CSS: [italic] [bold] size family
						If This.Font.Name <> "" Then
							SetFont(FHandle, IIf(Font.Italic, "italic ", "") & IIf(Font.Bold, "bold ", "") & Str(IIf(Font.Size > 0, Font.Size, 9)) & "pt '" & Font.Name & "', sans-serif")
						ElseIf This.Font.Size <> 0 Then
							SetFont(FHandle, Str(Font.Size) & "pt sans-serif")
						End If
						'Font.Color set before the element was created (0, black, is the color of the page anyway)
						If This.Font.Color <> 0 Then SetForeColor(FHandle, This.Font.Color)
					#elseif defined(__USE_APPLE__)
						'The default font keeps the font of the system of the view
						If CBool(This.Font.Name <> DefaultFont.Name) OrElse CBool(This.Font.Size <> DefaultFont.Size) OrElse This.Font.Bold OrElse This.Font.Italic OrElse This.Font.Underline OrElse This.Font.StrikeOut Then
							Dim As String sFontName
							If This.Font.Name <> DefaultFont.Name Then sFontName = ToUtf8(This.Font.Name)
							mffViewSetFont(FHandle, sFontName, This.Font.Size, IIf(Font.Bold, 1, 0) Or IIf(Font.Italic, 2, 0) Or IIf(Font.Underline, 4, 0) Or IIf(Font.StrikeOut, 8, 0))
						End If
						'The colors set before the view was made (the default ones keep the look of the system)
						If FBackColor <> FDefaultBackColor Then mffViewSetBackColor(FHandle, FBackColor)
						If This.Font.Color <> 0 Then mffViewSetForeColor(FHandle, This.Font.Color)
					#elseif defined(__USE_JNI__)
						'Font.Color (ForeColor) set before the view was made: the text color of the TextView (Font.Color)
						If This.Font.Color <> 0 Then This.Font.Color = This.Font.Color
					#endif
					If FParent Then
						FAnchoredParentWidth = Cast(Control Ptr, FParent)->Width
						FAnchoredParentHeight = Cast(Control Ptr, FParent)->Height
						#ifdef __USE_JNI__
							'The controls are in the layout of the form (without the title bar), RequestAlign uses its size
							If Cast(Control Ptr, FParent)->ClientWidth > 0 AndAlso Cast(Control Ptr, FParent)->ClientHeight > 0 Then
								FAnchoredParentWidth = Cast(Control Ptr, FParent)->ClientWidth
								FAnchoredParentHeight = Cast(Control Ptr, FParent)->ClientHeight
							End If
						#endif
						FAnchoredLeft = FLeft
						FAnchoredTop = FTop
						FAnchoredRight = FAnchoredParentWidth - FWidth - FLeft
						FAnchoredBottom = FAnchoredParentHeight - FHeight - FTop
					End If
					Dim i As Integer
					This.RequestAlign
					For i = 0 To This.ControlCount - 1
						This.Controls[i]->RequestAlign
						This.Controls[i]->CreateWnd
					Next i
					This.RequestAlign
					If This.ContextMenu Then This.ContextMenu->ParentWindow = @This
					For i = 0 To This.FComponents.Count - 1
						If *Cast(My.Sys.Object Ptr, This.FComponents.Item(i)) Is NotifyIcon Then
							With *Cast(NotifyIcon Ptr, This.FComponents.Item(i))
								If .Visible Then
									.Visible = True
								End If
							End With
						End If
					Next i
					If OnHandleIsAllocated Then OnHandleIsAllocated(This)
					If OnCreate Then OnCreate(*Designer, This)
					If Not FEnabled Then Enabled = FEnabled
					#ifdef __USE_WINAPI__
						If FVisible Then If ClassName = "Form" Then This.Show Else ShowWindow(FHandle, SW_SHOWNORMAL)
						Update
						If FAllowDrop Then
							FDropTarget.m_hWnd = FHandle
							FDropTarget.AllowDrop True
						End If
					#elseif defined(__USE_JNI__)
						If FVisible Then This.Show
					#elseif defined(__USE_WASM__)
						If *FClassName = "Form" Then
							'The element of a form is visible: its OnShow comes with the load event of the element (ONLOAD,
							'SetLoadEvent of Form.HandleIsAllocated) when the program does not run (a modal form shown in
							'OnShow waits then out of main, which ends with End: fb_End would stop the program in the wait)
						ElseIf FVisible Then
							This.Show
						Else
							'A hidden control (Visible = False before the element was made, pnlIntellisense of EditControl)
							'is not shown: its new element is hidden
							SetVisible(FHandle, False)
						End If
						PaintCanvas
					#elseif defined(__USE_APPLE__)
						'A Form is shown by Form.Show; a control hidden before its view was made (a page of a TabControl, ...)
						If *FClassName <> "Form" AndAlso FVisible = False Then mffViewSetVisible(FHandle, False)
					#endif
				Else
					'Print ClassName, GetErrorString(GetLastError, , True)
				End If
			#endif
		End Sub
		
		#ifndef Control_RecreateWnd_Off
			Private Sub Control.RecreateWnd
				Dim As Integer i
				#if (Not defined(__USE_GTK__)) AndAlso (Not defined(__USE_WASM__))
					If FHandle = 0 Then Exit Sub
					'For i = 0 To ControlCount -1
					'    Controls[i]->FreeWnd
					'Next i
					FreeWnd
					CreateWnd
					For i = 0 To ControlCount -1
						Controls[i]->RecreateWnd
						Controls[i]->RequestAlign
					Next i
					RequestAlign
				#endif
			End Sub
		#endif
		
		Private Sub Control.FreeWnd
			#ifdef __USE_GTK__
				FreeWidget()
				'For i As Integer = 0 To ControlCount - 1
				'	Controls[i]->FreeWnd
				'Next
			#elseif defined(__USE_WINAPI__)
				If OnHandleIsDestroyed Then OnHandleIsDestroyed(This)
				If FHandle Then
					'					For i As Integer = 0 To ControlCount - 1
					'						Controls[i]->FreeWnd
					'					Next
					If ClassName <> "IPAddress" Then DestroyWindow FHandle
					Handle = 0
				End If
				If ToolTipHandle Then
					DestroyWindow ToolTipHandle
					ToolTipHandle = 0
				End If
			#elseif defined(__USE_JNI__)
				'The view leaves its layout (a closed page of a TabControl, ...); its events find no control any more
				If FHandle AndAlso env <> 0 Then
					If OnHandleIsDestroyed Then OnHandleIsDestroyed(This)
					If ControlFreeHook Then ControlFreeHook(@This)
					If (*env)->IsInstanceOf(env, FHandle, FindJNIClass("android/view/View")) Then
						Dim As jobject ParentView = CallObjectMethod(FHandle, "android/view/View", "getParent", "()Landroid/view/ViewParent;")
						If ParentView <> 0 AndAlso (*env)->IsInstanceOf(env, ParentView, FindJNIClass("android/view/ViewGroup")) Then
							(*env)->CallVoidMethod(env, ParentView, GetMethodID("android/view/ViewGroup", "removeView", "(Landroid/view/View;)V"), FHandle)
						End If
						If ParentView Then (*env)->DeleteLocalRef(env, ParentView)
						If FID > 0 AndAlso FID < Handles.Count AndAlso Handles.Item(FID) = @This Then Handles.Item(FID) = 0
						If layoutview <> 0 AndAlso layoutview <> FHandle Then (*env)->DeleteGlobalRef(env, layoutview)
						layoutview = 0
						(*env)->DeleteGlobalRef(env, FHandle)
						FHandle = 0
					End If
				End If
			#elseif defined(__USE_WASM__)
				'The element leaves the page with the elements of the children (a closed TabWindow of the IDE: its editor and
				'its ComboBoxes stayed); a new control at this address would get the same id
				If FHandle Then
					If OnHandleIsDestroyed Then OnHandleIsDestroyed(This)
					If ControlFreeHook Then ControlFreeHook(@This)
					DeleteElement(FHandle)
					FHandle = 0
				End If
			#elseif defined(__USE_APPLE__)
				'The views of the children are released first; the host does not call the control any more
				If FHandle Then
					If OnHandleIsDestroyed Then OnHandleIsDestroyed(This)
					If ControlFreeHook Then ControlFreeHook(@This)
					For i As Integer = 0 To ControlCount - 1
						Controls[i]->FreeWnd
					Next
					mffViewFree(FHandle)
					FHandle = 0
					layoutview = 0
				End If
			#endif
		End Sub
		
		Private Property Control.ContextMenu As PopupMenu Ptr
			Return FContextMenu
		End Property
		
		Private Property Control.ContextMenu(Value As PopupMenu Ptr)
			FContextMenu = Value
			If FContextMenu Then FContextMenu->ParentWindow = @This
			#ifdef __USE_JNI__
				'Android: the long press (or the right button of a mouse) opens the menu, so the view sends its touches
				If FContextMenu <> 0 AndAlso FHandle <> 0 Then SetTouchEvent(IIf(layoutview, layoutview, FHandle))
			#endif
		End Property
		
		#ifdef __USE_GTK__
			Private Function Control.hover_cb Cdecl(ByVal user_data As gpointer) As gboolean
				_Delete(Cast(Boolean Ptr, user_data))
				If hover_timer_id Then
					If user_data = MouseHoverMessage.pBoolean Then
						Dim As Control Ptr Ctrl = MouseHoverMessage.Sender
						If Ctrl->OnMouseHover Then Ctrl->OnMouseHover(*Ctrl->Designer, *Ctrl, Ctrl->DownButton, MouseHoverMessage.X, MouseHoverMessage.Y, MouseHoverMessage.State)
					End If
				End If
				Return False
			End Function
		#endif
		
		Private Sub Control.ProcessMessage(ByRef Message As Message)
			Static bShift As Boolean, bCtrl As Boolean, bAlt As Boolean
			If OnMessage Then OnMessage(*Designer, This, Message)
			#ifdef __USE_GTK4__
				' GdkEvent is opaque in GTK4. Map, unmap, destroy, focus and crossing are separate signals (see RegisterClass)
				Dim As GdkEvent Ptr e = Message.Event
				If e = 0 Then Exit Sub
				Dim As gdouble ex, ey
				Dim As GdkModifierType State = gdk_event_get_modifier_state(e)
				gtk4compat_event_get_widget_position(IIf(layoutwidget, layoutwidget, widget), e, @ex, @ey)
				Select Case gtk4compat_event_type(e)
				Case GDK_BUTTON_PRESS
					If IsEventForThis(e) Then
						Dim As guint Button = gdk_button_event_get_button(e)
						DownButton = Button - 1
						If OnMouseDown Then OnMouseDown(*Designer, This, Button - 1, ex, ey, State)
						'The menu of the control is opened when the button is released: not the own menu of the widget
						'(the menu of GtkTextView)
						If CBool(Button = 3) AndAlso CBool(ContextMenu <> 0) AndAlso Not FDesignMode Then Message.Result = True
					End If
				Case GDK_2BUTTON_PRESS
					If OnDblClick Then OnDblClick(*Designer, This)
					Message.Result = True
				Case GDK_BUTTON_RELEASE
					Dim As Boolean WasDown = DownButton >= 0
					DownButton = -1
					If WasDown OrElse IsEventForThis(e) Then
						Dim As guint Button = gdk_button_event_get_button(e)
						If GTK_IS_BUTTON(widget) = 0 Then
							If OnClick Then OnClick(*Designer, This)
						End If
						If OnMouseUp Then OnMouseUp(*Designer, This, Button - 1, ex, ey, State)
						If Button = 3 AndAlso ContextMenu Then
							Message.Result = True
							If ContextMenu->Widget Then
								ContextMenu->Popup(ex, ey, @Message)
							End If
						End If
					End If
				Case GDK_MOTION_NOTIFY
					If DownButton >= 0 OrElse IsEventForThis(e) Then
						If OnMouseMove Then OnMouseMove(*Designer, This, DownButton, ex, ey, State)
						hover_timer_id = 0
						If OnMouseHover Then
							Dim As Boolean Ptr pBoolean = _New(Boolean)
							MouseHoverMessage = Type(@This, ex, ey, State, pBoolean, widget)
							hover_timer_id = g_timeout_add(IIf(FHoverTime = 0, 400, FHoverTime), Cast(GSourceFunc, @hover_cb), pBoolean)
							Message.Result = True
						End If
					End If
				Case GDK_KEY_PRESS
					Dim As guint KeyVal = gdk_key_event_get_keyval(e)
					If OnKeyDown Then OnKeyDown(*Designer, This, KeyVal, State)
					If CInt(OnKeyPress) AndAlso CInt(Not Message.Result) Then
						Dim As guint32 KeyChar = gdk_keyval_to_unicode(KeyVal)
						If KeyChar <> 0 Then OnKeyPress(*Designer, This, KeyChar)
					End If
				Case GDK_KEY_RELEASE
					If OnKeyUp Then OnKeyUp(*Designer, This, gdk_key_event_get_keyval(e), State)
				Case GDK_SCROLL
					If IsEventForThis(e) Then
						Dim As Integer Delta
						Select Case gdk_scroll_event_get_direction(e)
						Case GDK_SCROLL_UP: Delta = -1
						Case GDK_SCROLL_DOWN: Delta = 1
						Case GDK_SCROLL_SMOOTH
							Dim As gdouble dx, dy
							gdk_scroll_event_get_deltas(e, @dx, @dy)
							Delta = Sgn(dy)
						End Select
						If Delta <> 0 AndAlso OnMouseWheel <> 0 Then OnMouseWheel(*Designer, This, Delta, ex, ey, State)
					End If
				Case GDK_TOUCH_BEGIN, GDK_TOUCH_UPDATE, GDK_TOUCH_END, GDK_TOUCH_CANCEL
					Dim pe As PointerEventArgs
					pe.id = Cast(Integer, gdk_event_get_event_sequence(e))
					pe.x = ex
					pe.y = ey
					pe.buttons = 1
					pe.primary = 1
					pe.modifiers = State
					pe.pointerType = ptTouch
					Select Case gdk_event_get_event_type(e)
					Case GDK_TOUCH_BEGIN
						pe.phase = PointerPhase.ppBegin
						If OnPointerDown Then OnPointerDown(*Designer, This, pe)
					Case GDK_TOUCH_UPDATE
						pe.phase = PointerPhase.ppMove
						If OnPointerUpdate Then OnPointerUpdate(*Designer, This, pe)
					Case Else
						pe.phase = PointerPhase.ppEnd
						If OnPointerUp Then OnPointerUp(*Designer, This, pe)
					End Select
				End Select
			#elseif defined(__USE_GTK__)
				Dim As GdkEvent Ptr e = Message.Event
				'Synthetic framework messages (CM_*, Perform) arrive without a GdkEvent:
				'the GTK4 branch guards them the same way.
				If e = 0 Then Exit Sub
				Select Case Message.Event->type
				Case GDK_NOTHING
				Case GDK_BUTTON_PRESS
					'Message.Result = True
					DownButton = e->button.button - 1
					'The menu of the control is opened when the button is released: not the own menu of the widget (the
					'menu of GtkTextView, it is opened by the press)
					If CBool(e->button.button = 3) AndAlso CBool(ContextMenu <> 0) AndAlso Not FDesignMode Then Message.Result = True
					#ifdef __USE_GTK4__
						If gtk_widget_get_window(widget) = e->motion.window Then
							If OnMouseDown Then OnMouseDown(*Designer, This, e->button.button - 1, e->button.x, e->button.y, e->button.state)
						End If
					#else
						If gtk_widget_get_window(widget) = e->motion.window OrElse (layoutwidget AndAlso gtk_layout_get_bin_window(GTK_LAYOUT(layoutwidget)) = e->motion.window) Then
							If OnMouseDown Then OnMouseDown(*Designer, This, e->button.button - 1, e->button.x, e->button.y, e->button.state)
						End If
					#endif
				Case GDK_BUTTON_RELEASE
					'Message.Result = True
					DownButton = -1
					If GTK_IS_BUTTON(widget) = 0 Then
						If OnClick Then OnClick(*Designer, This)
					End If
					#ifdef __USE_GTK4__
						If gtk_widget_get_window(widget) = e->motion.window Then
							If OnMouseUp Then OnMouseUp(*Designer, This, e->button.button - 1, e->button.x, e->button.y, e->button.state)
						End If
					#else
						If gtk_widget_get_window(widget) = e->motion.window OrElse (layoutwidget AndAlso gtk_layout_get_bin_window(GTK_LAYOUT(layoutwidget)) = e->motion.window) Then
							If OnMouseUp Then OnMouseUp(*Designer, This, e->button.button - 1, e->button.x, e->button.y, e->button.state)
						End If
					#endif
					If e->button.button = 3 AndAlso ContextMenu Then
						Message.Result = True
						If ContextMenu->Widget Then
							ContextMenu->Popup(e->button.x, e->button.y, @Message)
						End If
					End If
					#ifndef __USE_GTK2__
					Case GDK_2BUTTON_PRESS, GDK_DOUBLE_BUTTON_PRESS
					#else
					Case GDK_2BUTTON_PRESS
					#endif
					If OnDblClick Then OnDblClick(*Designer, This)
					'In the designer the double click goes on to the hook of the designer (connected after this
					'handler): it opens the code of the default event of the control
					If Not FDesignMode Then Message.Result = True
					#ifndef __USE_GTK2__
					Case GDK_3BUTTON_PRESS, GDK_TRIPLE_BUTTON_PRESS
					#else
					Case GDK_3BUTTON_PRESS
					#endif
				Case GDK_MOTION_NOTIFY
					'Message.Result = True
					#ifndef __USE_GTK4__
						'With GDK_POINTER_MOTION_HINT_MASK the next motions come only when they are asked (else the mouse moves
						'in jumps: the selection by the mouse is not smooth)
						If e->motion.is_hint Then gdk_event_request_motions(@e->motion)
					#endif
					#ifdef __USE_GTK4__
						If gtk_widget_get_window(widget) = e->motion.window Then
					#else
						If gtk_widget_get_window(widget) = e->motion.window OrElse (layoutwidget AndAlso gtk_layout_get_bin_window(GTK_LAYOUT(layoutwidget)) = e->motion.window) Then
					#endif
						If OnMouseMove Then OnMouseMove(*Designer, This, DownButton, e->motion.x, e->motion.y, e->motion.state)
						hover_timer_id = 0
						If OnMouseHover Then
							Dim As Boolean Ptr pBoolean = _New(Boolean)
							MouseHoverMessage = Type(@This, e->motion.x, e->motion.y, e->motion.state, pBoolean, widget)
							hover_timer_id = g_timeout_add(IIf(FHoverTime = 0, 400, FHoverTime), Cast(GSourceFunc, @hover_cb), pBoolean)
							Message.Result = True
						End If
					End If
				Case GDK_KEY_PRESS
					'Message.Result = True
					If OnKeyDown Then OnKeyDown(*Designer, This, e->key.keyval, e->key.state)
					If CInt(OnKeyPress) AndAlso CInt(Not Message.Result) Then OnKeyPress(*Designer, This, Asc(*e->key.string))
				Case GDK_KEY_RELEASE
					'Message.Result = True
					If OnKeyUp Then OnKeyUp(*Designer, This, e->key.keyval, e->key.state)
				Case GDK_ENTER_NOTIFY
					If OnMouseEnter Then OnMouseEnter(*Designer, This)
				Case GDK_LEAVE_NOTIFY
					If OnMouseLeave Then OnMouseLeave(*Designer, This)
				Case GDK_CONFIGURE
					'					If Constraints.Left <> 0 OrElse Constraints.Top <> 0 OrElse Constraints.Width <> 0 OrElse Constraints.Height <> 0 Then
					'						g_signal_handlers_block_by_func(G_OBJECT(Message.widget), G_CALLBACK(@EventProc), @This)
					'						SetBounds(IIf(Constraints.Left, Constraints.Left, e->configure.x), IIf(Constraints.Top, Constraints.Top, e->configure.y), IIf(Constraints.Width, Constraints.Width, e->configure.Width), IIf(Constraints.Height, Constraints.Height, e->configure.Height))
					'						g_signal_handlers_unblock_by_func(G_OBJECT (Message.widget), G_CALLBACK(@EventProc), @This)
					'						g_signal_stop_emission_by_name(G_OBJECT(Message.widget), "event")
					'						Message.Result = True
					'					End If
					'					If gtk_is_window(widget) Then
					'						If Constraints.Left <> 0 Then gtk_window_move(gtk_window(widget), Constraints.Left, e->configure.y): Message.Result = True: Return
					'						If Constraints.Top <> 0 Then gtk_window_move(gtk_window(widget), e->configure.x, Constraints.Top): Message.Result = True: Return
					'						If Constraints.Width <> 0 Then gtk_window_resize(gtk_window(widget), Constraints.Width, e->configure.height): Message.Result = True: Return
					'						If Constraints.Height <> 0 Then gtk_window_resize(gtk_window(widget), e->configure.width, Constraints.Height): Message.Result = True: Return
					'					End If
					If OnMove Then OnMove(*Designer, This)
					'If OnResize Then OnResize(This)
					'RequestAlign
					'Requests @This
					'Message.Result = True
				Case GDK_DRAG_ENTER
				Case GDK_DRAG_LEAVE
					'Case GDK_DRAG_MOTION
					'Case GDK_DRAG_STATUS
				Case GDK_DROP_START
				Case GDK_DROP_FINISHED
					#ifndef __USE_GTK2__
					Case GDK_TOUCH_BEGIN, GDK_TOUCH_UPDATE, GDK_TOUCH_END, GDK_TOUCH_CANCEL
						Dim pe As PointerEventArgs
						pe.id = Cast(Integer, Message.Event->touch.sequence)
						pe.x = Message.Event->touch.x
						pe.y = Message.Event->touch.y
						pe.buttons = 1
						pe.primary = 1
						pe.modifiers = Message.Event->touch.state
						pe.pointerType = ptTouch
						Select Case Message.Event->type
						Case GDK_TOUCH_BEGIN
							pe.phase = PointerPhase.ppBegin
							If OnPointerDown Then OnPointerDown(*Designer, This, pe)
						Case GDK_TOUCH_UPDATE
							pe.phase = PointerPhase.ppMove
							If OnPointerUpdate Then OnPointerUpdate(*Designer, This, pe)
						Case GDK_TOUCH_END, GDK_TOUCH_CANCEL
							pe.phase = PointerPhase.ppEnd
							If OnPointerUp Then OnPointerUp(*Designer, This, pe)
						End Select
					#endif
					#ifdef __USE_GTK4__
					Case GDK_TOUCHPAD_SWIPE
					Case GDK_TOUCHPAD_PINCH
					Case GDK_PAD_BUTTON_PRESS
					Case GDK_PAD_BUTTON_RELEASE
					Case GDK_PAD_RING
					Case GDK_PAD_STRIP
					Case GDK_PAD_GROUP_MODE
					#endif
				Case GDK_MAP
					If Not FCreated Then
						If OnCreate Then OnCreate(*Designer, This)
						FCreated = True
						#ifndef __USE_GTK2__
							If OnGesture Then
								GestureDrag = gtk_gesture_drag_new(widget)
								g_signal_connect(GestureDrag, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureDrag, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureDrag, "end", G_CALLBACK(@GestureEnd), @This)
								GestureLongPress = gtk_gesture_long_press_new(widget)
								g_signal_connect(GestureLongPress, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureLongPress, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureLongPress, "end", G_CALLBACK(@GestureEnd), @This)
								GestureMultiPress = gtk_gesture_multi_press_new(widget)
								g_signal_connect(GestureMultiPress, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureMultiPress, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureMultiPress, "end", G_CALLBACK(@GestureEnd), @This)
								GesturePanHorizontal = gtk_gesture_pan_new(widget, GTK_ORIENTATION_HORIZONTAL)
								g_signal_connect(GesturePanHorizontal, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GesturePanHorizontal, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GesturePanHorizontal, "end", G_CALLBACK(@GestureEnd), @This)
								GesturePanVertical = gtk_gesture_pan_new(widget, GTK_ORIENTATION_VERTICAL)
								g_signal_connect(GesturePanVertical, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GesturePanVertical, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GesturePanVertical, "end", G_CALLBACK(@GestureEnd), @This)
								GestureRotate = gtk_gesture_rotate_new(widget)
								g_signal_connect(GestureRotate, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureRotate, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureRotate, "end", G_CALLBACK(@GestureEnd), @This)
								GestureSwipe = gtk_gesture_swipe_new(widget)
								g_signal_connect(GestureSwipe, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureSwipe, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureSwipe, "end", G_CALLBACK(@GestureEnd), @This)
								GestureZoom = gtk_gesture_zoom_new(widget)
								g_signal_connect(GestureZoom, "begin", G_CALLBACK(@GestureBegin), @This)
								g_signal_connect(GestureZoom, "update", G_CALLBACK(@GestureUpdate), @This)
								g_signal_connect(GestureZoom, "end", G_CALLBACK(@GestureEnd), @This)
							End If
						#endif
					End If
					If OnShow Then OnShow(*Designer, This)
				Case GDK_UNMAP
					If OnHide Then OnHide(*Designer, This)
				Case GDK_VISIBILITY_NOTIFY
				Case GDK_PROPERTY_NOTIFY
				Case GDK_SELECTION_CLEAR
				Case GDK_SELECTION_REQUEST
				Case GDK_SELECTION_NOTIFY
				Case GDK_PROXIMITY_IN
				Case GDK_PROXIMITY_OUT
				Case GDK_CLIENT_EVENT
				Case GDK_DAMAGE
				Case GDK_GRAB_BROKEN
				Case GDK_OWNER_CHANGE
				Case GDK_SETTING
				Case GDK_WINDOW_STATE
					'Requests @This
					'RequestAlign
				Case GDK_SCROLL
					#ifndef __USE_GTK2__
						'The direction like in GTK4: -1 up, 1 down (delta_x was 0 for the wheel)
						Dim As Integer WheelDelta
						Select Case e->scroll.direction
						Case GDK_SCROLL_UP: WheelDelta = -1
						Case GDK_SCROLL_DOWN: WheelDelta = 1
						Case GDK_SCROLL_SMOOTH: WheelDelta = Sgn(e->scroll.delta_y)
						End Select
						If WheelDelta <> 0 AndAlso OnMouseWheel <> 0 Then OnMouseWheel(*Designer, This, WheelDelta, e->scroll.x, e->scroll.y, e->scroll.state)
					#else
						If e->scroll.direction = GDK_SCROLL_UP Then
							If OnMouseWheel Then OnMouseWheel(*Designer, This, -1, e->scroll.x, e->scroll.y, e->scroll.state)
						Else
							If OnMouseWheel Then OnMouseWheel(*Designer, This, 1, e->scroll.x, e->scroll.y, e->scroll.state)
						End If
					#endif
				Case GDK_FOCUS_CHANGE
					If Cast(GdkEventFocus Ptr, e)->in Then
						If OnGotFocus Then OnGotFocus(*Designer, This)
						If Not FDesignMode Then
							Dim frm As Control Ptr = GetForm
							If frm Then
								frm->FActiveControl = @This
								If frm->OnActiveControlChanged Then frm->OnActiveControlChanged(*frm)
							End If
						End If
					Else
						If OnLostFocus Then OnLostFocus(*Designer, This)
					End If
				Case GDK_DELETE
				Case GDK_DESTROY
					If OnDestroy Then OnDestroy(*Designer, This)
					widget = 0
				Case GDK_EXPOSE
					If OnPaint Then OnPaint(*Designer, This, Canvas)
				Case GDK_EVENT_LAST
				End Select
			#elseif defined(__USE_WINAPI__)
				Select Case Message.Msg
				Case WM_NCHITTEST
					If FDesignMode Then
						If ClassName <> "Form" AndAlso ClassName <> "GroupBox" Then
							Message.Result = HTTRANSPARENT
						End If
					End If
				Case WM_SHOWWINDOW
					If Message.wParam Then
						If OnShow Then OnShow(*Designer, This)
					Else
						If OnHide Then OnHide(*Designer, This)
					End If
				Case WM_ERASEBKGND
					If ClassName <> "ListControl" AndAlso Not FCreated Then
						FCreated = True
						UpdateWindow Message.hWnd
						Message.Result = 0
						Return
					End If
				Case WM_PAINT ', WM_ERASEBKGND ', WM_NCPAINT
					#ifdef __USE_WINAPI__
						'Pick up radii set before the HWND existed, and window
						'resizes. Cached, so this is a no-op while unchanged.
						ApplyCornerRadiiRegion
					#endif
					If g_darkModeSupported AndAlso g_darkModeEnabled Then
						If Not FDarkMode Then
							SetDark True
							'							FDarkMode = True
							'							SetWindowTheme(FHandle, "DarkMode_Explorer", nullptr)
							'							If FDefaultBackColor = FBackColor Then
							'								Brush.Handle = hbrBkgnd
							'							End If
							'							SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
							'							_AllowDarkModeForWindow(FHandle, g_darkModeEnabled)
							Repaint
						End If
					Else
						If FDarkMode Then
							SetDark False
							'							FDarkMode = False
							'							SetWindowTheme(FHandle, NULL, NULL)
							'							If FBackColor = -1 Then
							'								Brush.Handle = 0
							'							Else
							'								Brush.Color = FBackColor
							'							End If
							'							_AllowDarkModeForWindow(FHandle, g_darkModeEnabled)
							'							SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
							Repaint
						End If
					End If
					If OnPaint Then
						Dim As HDC DC = GetDC(FHandle)
						'Dim ps As PAINTSTRUCT
						'Dim DC As HDC = BeginPaint(FHandle, @ps)
						Canvas.SetHandle DC
						OnPaint(*Designer, This, Canvas)
						Canvas.UnSetHandle
						'EndPaint(FHandle, @ps)
						'Message.Result = 0
						'Message.Handled = True
						ReleaseDC FHandle, DC
					End If
				Case WM_SETCURSOR
					If CInt(This.Cursor.Handle <> 0) AndAlso CInt(LoWord(Message.lParam) = HTCLIENT) AndAlso CInt(Not FDesignMode) Then
						Message.Result = Cast(LRESULT, SetCursor(This.Cursor.Handle))
					End If
				Case WM_HSCROLL
					If Not Message.lParam = NULL Then
						SendMessage Cast(HWND, Message.lParam), CM_HSCROLL, Cast(WPARAM, Message.wParam), Cast(LPARAM, Message.lParam)
					Else
						If OnScroll Then OnScroll(*Designer, This)
					End If
				Case WM_VSCROLL
					If Not Message.lParam = NULL Then
						SendMessage Cast(HWND, Message.lParam), CM_VSCROLL, Cast(WPARAM, Message.wParam), Cast(LPARAM, Message.lParam)
					Else
						If OnScroll Then OnScroll(*Designer, This)
					End If
				Case WM_CTLCOLORMSGBOX To WM_CTLCOLORSTATIC, WM_CTLCOLORBTN
					If Message.Msg = WM_CTLCOLORSTATIC Then
						If (GetWindowLong(CPtr(HWND, Message.lParam), GWL_STYLE) And SS_SIMPLE) = SS_SIMPLE Then
							Exit Select
						End If
					End If
					
					Dim As Component Ptr ChildComponent
					ChildComponent = GetProp(CPtr(HWND, Message.lParam), "MFFControl")
					If ChildComponent AndAlso *ChildComponent Is Control Then
						Dim As Control Ptr Child = Cast(Control Ptr, ChildComponent)
						With *Child
							If (g_darkModeSupported AndAlso g_darkModeEnabled AndAlso .FDefaultBackColor = .FBackColor) Then
								If .ClassAncestor <> "ScrollBar" Then
									Dim As HDC hd = Cast(HDC, Message.wParam)
									'SetBkMode hd, TRANSPARENT
									SetTextColor(hd, darkTextColor)
									SetBkColor(hd, darkBkColor)
									'SetBkMode hd, OPAQUE
									If .Brush.Handle <> hbrBkgnd Then
										.Brush.Handle = hbrBkgnd
									End If
									Message.Result = Cast(LRESULT, .Brush.Handle)
								End If
							Else
								Var Result = SendMessage(CPtr(HWND, Message.lParam), CM_CTLCOLOR, Message.wParam, Message.lParam)
								'								If .Brush.Handle = hbrBkgnd Then
								'									.Brush.Color = .FBackColor
								'									SetWindowTheme(.FHandle, NULL, NULL)
								'								End If
								If Result <> 0 Then
									Message.Result = Cast(LRESULT, Result)
								Else
									Message.Result = Cast(LRESULT, .Brush.Handle)
								End If
							End If
							Return
						End With
					Else
						Dim As HDC DC
						DC = Cast(HDC, Message.wParam)
						'Child = Cast(Control Ptr, GetWindowLongPtr(Message.hWnd, GWLP_USERDATA))
						'If Child Then
						If (g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor) Then
							Dim As HDC hd = Cast(HDC, Message.wParam)
							SetTextColor(hd, darkTextColor)
							SetBkColor(hd, darkBkColor)
							If Brush.Handle <> hbrBkgnd Then
								Brush.Handle = hbrBkgnd
							End If
						Else
							SetBkMode(DC, TRANSPARENT)
							SetBkColor(DC, BackColor)
							SetTextColor(DC, Font.Color)
							SetBkMode(DC, OPAQUE)
							'								If Brush.Handle = hbrBkgnd Then
							'									Brush.Color = FBackColor
							'									SetWindowTheme(FHandle, NULL, NULL)
							'								End If
						End If
						Message.Result = Cast(LRESULT, Brush.Handle)
						Return
						'End If
					End If
				Case WM_SETTINGCHANGE
					If g_darkModeSupported AndAlso CBool(IsColorSchemeChangeMessage(Message.lParam)) Then
						SendMessageW(Message.hWnd, WM_THEMECHANGED, 0, 0)
					End If
				Case WM_DPICHANGED
					#ifdef MFF_DPIDEBUG
					Dim As .Rect Ptr rctLog = Cast(Any Ptr, Message.lParam)
					If rctLog Then
						DpiLog("DPILOG WM_DPICHANGED " & This.Name & " newdpi=" & (Message.wParamLo / 96) & " oldxdpi=" & Str(oldxdpi) & " xdpi=" & Str(xdpi) & " suggest " & (rctLog->Right - rctLog->Left) & "x" & (rctLog->Bottom - rctLog->Top) & " designW=" & FWidth)
					Else
						DpiLog("DPILOG WM_DPICHANGED " & This.Name & " newdpi=" & (Message.wParamLo / 96) & " oldxdpi=" & Str(oldxdpi) & " xdpi=" & Str(xdpi) & " designW=" & FWidth & " (no rect)")
					End If
					#endif
					'Windows also sends this message to the child windows of a rescaled
					'window (per-monitor V2), before the parent propagates the change: a
					'plain control has no scale update of its own, so it must adopt the
					'new scale here, otherwise every following read of its bounds would
					'use the factor of the old monitor (a Form has adopted it already)
					If Message.lParam <> 0 AndAlso Message.wParamLo > 0 AndAlso Message.wParamHi > 0 Then
						xdpi = Message.wParamLo / 96
						ydpi = Message.wParamHi / 96
						If xdpi = 0 Then xdpi = 1
						If ydpi = 0 Then ydpi = 1
					End If
					'From here to the end of the rescale the getters divide the window
					'rectangles by the scale they were realized with (physXdpi/physYdpi),
					'so the design bounds cannot be resynced from a rectangle of the
					'old scale while the scale members are of the new monitor already
					' Rescaling the tree rebuilds the font of every control and moves it: like in
					'a layout pass only the outermost call repaints the container. The moves are
					'not deferred: the tree spans many parents, and a nested pass must read the
					'real bounds of the controls rescaled before it
					Dim As Integer iSavedAlignLock = AlignLock
					AlignLock = iSavedAlignLock + 1
					' A rescale always repaints: the fonts and the bounds changed
					If iSavedAlignLock = 0 Then AlignClear: AlignMoved = 2
					' Every control of the tree changes its size and requests a layout of its
					'parent: in the pass these requests are collected (see RequestAlign)
					DpiPass += 1
					Canvas.xdpi = xdpi
					Canvas.ydpi = ydpi
					' The point size does not change when only the screen changes: the font must be
					'rebuilt only if the scale it is mapped with really changed
					Dim As Boolean bScaleChanged = (oldxdpi <> xdpi OrElse oldydpi <> ydpi)
					If bScaleChanged Then
						Font.xdpi = xdpi
						Font.ydpi = ydpi
						Font.Size = Font.Size
					End If
					If oldxdpi = 0 OrElse oldydpi = 0 Then
						oldxdpi = 1 OrElse oldydpi = 1
					End If
					If Message.lParam <> 0 Then
						Dim As .Rect Ptr rct = Cast(Any Ptr, Message.lParam)
						'Keep the suggested position (it keeps the window on the monitor) but
						'take the size from the design bounds: the suggested size scales the
						'current physical size which can be out of sync with FWidth/FHeight
						'(a window born on a monitor with another DPI than its scale) - using
						'it would resync the design size wrongly at the next getter
						physXdpi = xdpi
						physYdpi = ydpi
						MoveWindow FHandle, rct->Left, rct->Top, ScaleX(FWidth), ScaleY(FHeight), False
					Else
						If FParent = 0 OrElse FParent->ClassName <> "ReBar" Then
							If FHandle = GetCapture Then
								SetBounds Left, Top, FWidth, FHeight
							Else
								SetBounds FLeft, FTop, FWidth, FHeight
							End If
						End If
					End If
					If oldxdpi <> xdpi OrElse oldydpi <> ydpi Then
						oldxdpi = xdpi
						oldydpi = ydpi
						For i As Integer = 0 To ControlCount - 1
							Controls[i]->xdpi = xdpi
							Controls[i]->ydpi = ydpi
							Controls[i]->Perform(WM_DPICHANGED, Message.wParam, 0)
						Next
					End If
					DpiPass -= 1
					' The outermost rescale lays out the noted containers once, the parents first
					If DpiPass = 0 Then DpiAlignFlush
					AlignLock = iSavedAlignLock
					If iSavedAlignLock = 0 Then AlignRedraw FHandle
					Message.Result = 0
					Return
				Case WM_THEMECHANGED
					'					If g_darkModeSupported Then
					'						_AllowDarkModeForWindow(Message.hWnd, g_darkModeEnabled)
					'						RefreshTitleBarThemeColor(Message.hWnd)
					'						UpdateWindow(Message.hWnd)
					'					End If
				Case WM_CTLCOLORBTN
					'?1
				Case WM_SIZE
					If Controls Then
						RequestAlign
					End If
					If OnResize Then OnResize(*Designer, This, This.Width, This.Height)
				Case WM_WINDOWPOSCHANGING
					If Constraints.Left <> 0 Then Cast(WINDOWPOS Ptr, Message.lParam)->x  = ScaleX(Constraints.Left)
					If Constraints.Top <> 0 Then Cast(WINDOWPOS Ptr, Message.lParam)->y  = ScaleY(Constraints.Top)
					If Constraints.Width <> 0 Then Cast(WINDOWPOS Ptr, Message.lParam)->cx = ScaleX(Constraints.Width)
					If Constraints.Height <> 0 Then Cast(WINDOWPOS Ptr, Message.lParam)->cy = ScaleY(Constraints.Height)
				Case WM_WINDOWPOSCHANGED
					If OnMove Then OnMove(*Designer, This)
				Case WM_CANCELMODE
					SendMessage(FHandle, CM_CANCELMODE, 0, 0)
				Case WM_SHELLNOTIFY
					If Message.wParam >= 1000 AndAlso Message.wParam - 1000 < Handles.Count Then
						FLastNotifyIcon = Handles.Item(Message.wParam - 1000)
					Else
						FLastNotifyIcon = 0
					End If
					If FLastNotifyIcon Then
						Select Case Message.lParam
						Case WM_RBUTTONDOWN
							If FLastNotifyIcon->ContextMenu Then
								Dim As ..Point pt
								GetCursorPos(@pt)
								SetForegroundWindow(FHandle)
								FLastNotifyIcon->ContextMenu->ParentWindow = @This
								FLastNotifyIcon->ContextMenu->Popup pt.x, pt.y, @Message
								'TrackPopupMenuEx (ni->ContextMenu->Handle, TPM_LEFTALIGN Or TPM_RIGHTBUTTON, pt.x, pt.y, FHandle, NULL)
								PostMessage(FHandle, WM_NULL, 0, 0)
							End If
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseUp(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 1, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_RBUTTONUP
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseUp(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 1, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_LBUTTONDOWN
							If FLastNotifyIcon->OnClick Then FLastNotifyIcon->OnClick(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseDown AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseDown(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 0, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_LBUTTONUP
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseUp(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 0, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_MBUTTONDOWN
							If FLastNotifyIcon->OnClick Then FLastNotifyIcon->OnClick(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseDown AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseDown(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 2, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_MBUTTONUP
							Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
							Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
							If FLastNotifyIcon->OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then FLastNotifyIcon->OnMouseUp(*FLastNotifyIcon->Designer, *FLastNotifyIcon, 2, MouseX, MouseY, Message.wParam And &HFFFF)
						Case WM_MOUSEMOVE
							If FLastNotifyIcon->OnMouseMove Then FLastNotifyIcon->OnMouseMove(*Designer, *FLastNotifyIcon, 0, UnScaleX(GET_X_LPARAM(Message.lParam)), UnScaleY(GET_Y_LPARAM(Message.lParam)), Message.wParam And &HFFFF)
						Case WM_LBUTTONDBLCLK
							If FLastNotifyIcon->OnDblClick Then FLastNotifyIcon->OnDblClick(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
						Case NIN_BALLOONUSERCLICK
							If FLastNotifyIcon->OnBalloonTipClicked Then FLastNotifyIcon->OnBalloonTipClicked(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
						Case NIN_BALLOONSHOW
							If FLastNotifyIcon->OnBalloonTipShown Then FLastNotifyIcon->OnBalloonTipShown(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
						Case NIN_BALLOONHIDE
							If FLastNotifyIcon->OnBalloonTipClosed Then FLastNotifyIcon->OnBalloonTipClosed(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
						Case NIN_BALLOONTIMEOUT
							If FLastNotifyIcon->OnBalloonTipClosed Then FLastNotifyIcon->OnBalloonTipClosed(*FLastNotifyIcon->Designer, *FLastNotifyIcon)
						Case NIN_KEYSELECT
						Case NIN_SELECT
						End Select
					End If
				Case WM_LBUTTONDOWN
					DownButton = 0
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseDown AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseDown(*Designer, This, 0, MouseX, MouseY, Message.wParam And &HFFFF)
				Case WM_LBUTTONDBLCLK
					If OnDblClick Then OnDblClick(*Designer, This)
				Case WM_LBUTTONUP
					DownButton = -1
					If OnClick Then OnClick(*Designer, This)
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseUp(*Designer, This, 0, MouseX, MouseY, Message.wParam And &HFFFF)
				Case WM_MBUTTONDOWN
					DownButton = 2
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseDown AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseDown(*Designer, This, 2, MouseX, MouseY, Message.wParam And &HFFFF)
				Case WM_MBUTTONUP
					DownButton = -1
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseUp(*Designer, This, 2, MouseX, MouseY, Message.wParam And &HFFFF)
				Case WM_RBUTTONDOWN
					DownButton = 1
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseDown AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseDown(*Designer, This, 1, MouseX, MouseY, Message.wParam And &HFFFF)
				Case WM_RBUTTONUP
					DownButton = -1
					Dim As Integer MouseX = UnScaleX(GET_X_LPARAM(Message.lParam))
					Dim As Integer MouseY = UnScaleY(GET_Y_LPARAM(Message.lParam))
					If OnMouseUp AndAlso MouseX < 32000 AndAlso MouseY < 32000 AndAlso MouseX > -32000 AndAlso MouseY > -32000 Then OnMouseUp(*Designer, This, 1, MouseX, MouseY, Message.wParam And &HFFFF)
					If ContextMenu Then
						If ContextMenu->Handle Then
							Dim As ..Point P
							P.X = GET_X_LPARAM(Message.lParam)
							P.Y = GET_Y_LPARAM(Message.lParam)
							.ClientToScreen(This.Handle, @P)
							'One menu can be the menu of several controls: its window is this one (the last one can be destroyed)
							ContextMenu->ParentWindow = @This
							ContextMenu->Popup(P.X, P.Y)
						End If
					End If
				'Case WM_TOUCH
				Case WM_POINTERDOWN, WM_POINTERUPDATE, WM_POINTERUP
					If OnPointerDown = 0 AndAlso OnPointerUpdate = 0 AndAlso OnPointerUp = 0 Then
						Return
					End If
					#ifdef __MFF_DECLARE_POINTER_API__
						If GetPointerInfo = 0 Then
							Return
						End If
					#endif
					Dim info As POINTER_INFO
					GetPointerInfo(Message.wParamLo, @info)
					Dim e As PointerEventArgs
					e.id = info.pointerId
					e.x = info.ptPixelLocation.X
					e.y = info.ptPixelLocation.Y
					Select Case info.pointerType
					Case PT_MOUSE:      e.pointerType = ptMouse
					Case PT_TOUCH:      e.pointerType = ptTouch
					Case PT_PEN:        e.pointerType = ptPen
					Case PT_POINTER:    e.pointerType = ptUnknown
					End Select
					e.buttons = 0
					Select Case info.pointerType
					Case PT_MOUSE
						If info.pointerFlags And POINTER_FLAG_FIRSTBUTTON Then e.buttons = e.buttons Or 1
						If info.pointerFlags And POINTER_FLAG_SECONDBUTTON Then e.buttons = e.buttons Or 2
						If info.pointerFlags And POINTER_FLAG_THIRDBUTTON Then e.buttons = e.buttons Or 4
					Case PT_TOUCH
						e.buttons = 1 ' палец = одна кнопка
					Case PT_PEN
						e.buttons = 1 ' перо = основная кнопка
					End Select
					e.modifiers = Message.wParam And &HFFFF
					e.primary = IIf(info.pointerFlags And POINTER_FLAG_PRIMARY, 1, 0)
					Select Case Message.Msg
					Case WM_POINTERDOWN
						e.phase = PointerPhase.ppBegin
						If OnPointerDown Then OnPointerDown(*Designer, This, e)
					Case WM_POINTERUPDATE
						If info.pointerFlags And POINTER_FLAG_INCONTACT Then
							e.phase = PointerPhase.ppMove
						Else
							e.phase = PointerPhase.ppHover
						End If
						If OnPointerUpdate Then OnPointerUpdate(*Designer, This, e)
					Case WM_POINTERUP
						e.phase = PointerPhase.ppEnd
						If OnPointerUp Then OnPointerUp(*Designer, This, e)
					End Select
					If e.handled Then
						Message.Result = 0
					End If
				Case WM_GESTURENOTIFY
				Case WM_GESTURE
					If OnGesture = 0 Then
						Return
					End If
					#if Not _WIN32_WINNT >= &h0601
						If GetGestureInfo = 0 OrElse CloseGestureInfoHandle = 0 Then
							Return
						End If
					#endif
					Dim As GESTUREINFO gi
					gi.cbSize = SizeOf(GESTUREINFO)
					GetGestureInfo(Cast(HGESTUREINFO, Message.lParam), @gi)
					Dim e As GestureEventArgs
					If (gi.dwFlags And GF_BEGIN) = GF_BEGIN Then
						e.phase = GesturePhase.gpBegin
					ElseIf (gi.dwFlags And GF_INERTIA) = GF_INERTIA Then
						e.phase = GesturePhase.gpUpdate
					ElseIf(gi.dwFlags And GF_END) = GF_END Then
						e.phase = GesturePhase.gpEnd
					Else
						e.phase = GesturePhase.gpUpdate
					End If
					e.x = gi.ptsLocation.x
					e.y = gi.ptsLocation.y
					e.dx = LoWord(gi.ullArguments)
					e.dy = HiWord(gi.ullArguments)
					e.scale = gi.ullArguments / 100.0
					e.rotation = gi.ullArguments / 100.0
					Select Case gi.dwID
					Case GID_BEGIN:
					Case GID_END:
					Case GID_ZOOM: e.gestureType = GestureType.gtZoom
					Case GID_PAN: e.gestureType = GestureType.gtPan
					Case GID_ROTATE: e.gestureType = GestureType.gtRotate
					Case GID_TWOFINGERTAP: e.gestureType = GestureType.gtTwoFingerTap
					Case GID_PRESSANDTAP: e.gestureType = GestureType.gtPressAndTap
					End Select
					CloseGestureInfoHandle(Cast(HGESTUREINFO, Message.lParam))
					If OnGesture Then OnGesture(*Designer, This, e)
					If e.handled Then
						Message.Result = 0
					End If
				Case WM_MEASUREITEM
					Dim As MEASUREITEMSTRUCT Ptr miStruct
					miStruct = Cast(MEASUREITEMSTRUCT Ptr, Message.lParam)
					Select Case miStruct->CtlType
					Case ODT_MENU
						'miStruct->itemWidth = miStruct->itemWidth + 8
						'If miStruct->itemHeight < 18 Then miStruct->itemHeight = 18
					Case ODT_LISTBOX, ODT_COMBOBOX, ODT_BUTTON, ODT_HEADER, ODT_LISTVIEW, ODT_STATIC, ODT_TAB
						Dim As Control Ptr Ctrl = Cast(Any Ptr, GetWindowLongPtr(GetDlgItem(FHandle, Message.wParam), GWLP_USERDATA))
						If Ctrl = 0 Then
							If Message.wParam - 1000 < Handles.Count Then
								Ctrl = Handles.Item(Message.wParam - 1000)
								If Ctrl Then
									Ctrl->Handle = GetDlgItem(FHandle, Message.wParam)
									SetWindowLongPtr Ctrl->Handle, GWLP_USERDATA, CInt(Ctrl)
								End If
							End If
						End If
						SendMessage(GetDlgItem(FHandle, Message.wParam), CM_MEASUREITEM, Message.wParam, Message.lParam)
					End Select
				Case WM_DRAWITEM
					Dim As DRAWITEMSTRUCT Ptr diStruct
					diStruct = Cast(DRAWITEMSTRUCT Ptr, Message.lParam)
					Select Case diStruct->CtlType
					Case ODT_MENU
						'If This.ContextMenu AndAlso This.ContextMenu->ImagesList AndAlso This.ContextMenu->ImagesList->Handle AndAlso diStruct->itemData <> 0 Then
						'    ImageList_Draw(This.ContextMenu->ImagesList->Handle, Cast(MenuItem Ptr, diStruct->itemData)->ImageIndex, diStruct->hDC, 2, 2, ILD_NORMAL)
						'End If
					Case ODT_BUTTON,ODT_COMBOBOX,ODT_HEADER,ODT_LISTBOX,ODT_LISTVIEW,ODT_STATIC,ODT_TAB
						SendMessage(Cast(HWND,diStruct->hwndItem),CM_DRAWITEM,Message.wParam,Message.lParam)
					End Select
				Case WM_COMMAND
					GetPopupMenuItems
					Dim As MenuItem Ptr mi
					For i As Integer = 0 To FPopupMenuItems.Count -1
						mi = FPopupMenuItems.Items[i]
						If mi->Command = Message.wParamLo Then
							If mi->OnClick Then mi->OnClick(*mi->Designer, *mi)
							Exit For
						End If
					Next i
					SendMessage(Cast(HWND, Message.lParam), CM_COMMAND, Message.wParam, Message.lParam)
				Case WM_SYSCOMMAND
					If Message.wParam = SC_KEYMENU Then
						Dim As Control Ptr frm = GetForm
						If frm <> 0 Then
							With *frm
								.GetControls
								Dim As Control Ptr Ctrl
								Dim As String Key = "&" & LCase(Chr(Message.lParam))
								For i As Integer = 0 To .FControls.Count - 1
									Ctrl = .FControls.Item(i)
									If InStr(LCase(Ctrl->Text), Key) > 0 Then
										Select Case Ctrl->ClassName
										Case "CommandButton"
											If Ctrl->OnClick Then Ctrl->OnClick(*Ctrl->Designer, *Ctrl)
											Message.Result = -2
											Message.Msg = 0
										Case "CheckBox", "RadioButton"
											SendMessage(Ctrl->Handle, CM_COMMAND, MAKEWPARAM(Ctrl->ID, BN_CLICKED), Cast(LPARAM, Ctrl->Handle))
											Message.Result = -2
											Message.Msg = 0
										Case "GroupBox"
											.FActiveControl = Ctrl
											Ctrl->SelectNextControl
											Message.Result = -2
											Message.Msg = 0
										Case "Label"
											.FActiveControl = Ctrl
											Ctrl->SelectNextControl
											Message.Result = -2
											Message.Msg = 0
										End Select
										Exit For
									End If
								Next
							End With
						End If
					End If
				Case WM_MOUSEMOVE
					If Not This.FMouseInClient Then
						This.FMouseInClient = True
						If OnMouseEnter Then OnMouseEnter(*Designer, This)
					End If
					If OnMouseMove Then OnMouseMove(*Designer, This, IIf(Message.wParam And MK_LBUTTON, 0, IIf(Message.wParam And MK_RBUTTON, 1, IIf(Message.wParam And MK_MBUTTON, 2, -1))), UnScaleX(GET_X_LPARAM(Message.lParam)), UnScaleY(GET_Y_LPARAM(Message.lParam)), Message.wParam And &HFFFF)
					If CInt(This.Tracked = False) AndAlso CInt((OnMouseLeave OrElse OnMouseHover OrElse OnMouseEnter)) Then
						Dim As TRACKMOUSEEVENT event_
						event_.cbSize = SizeOf(TRACKMOUSEEVENT)
						event_.dwFlags = TME_LEAVE Or TME_HOVER
						event_.hwndTrack = FHandle
						event_.dwHoverTime = FHoverTime 'milliseconds
						TRACKMOUSEEVENT(@event_)
						This.Tracked = True
					End If
				Case WM_MOUSEWHEEL
					Static scrDirection As Integer
					#ifdef __FB_64BIT__
						If Message.wParam < 4000000000 Then
							scrDirection = 1
						Else
							scrDirection = -1
						End If
					#else
						scrDirection = Sgn(Message.wParam)
					#endif
					If OnMouseWheel Then OnMouseWheel(*Designer, This, scrDirection, UnScaleX(GET_X_LPARAM(Message.lParam)), UnScaleY(GET_Y_LPARAM(Message.lParam)), Message.wParam And &HFFFF)
				Case WM_MOUSELEAVE
					If OnMouseLeave Then OnMouseLeave(*Designer, This)
					This.FMouseInClient = False
					This.Tracked = False
				Case WM_MOUSEHOVER
					If OnMouseHover Then OnMouseHover(*Designer, This, DownButton, UnScaleX(GET_X_LPARAM(Message.lParam)), UnScaleY(GET_Y_LPARAM(Message.lParam)), Message.wParam And &HFFFF)
					This.Tracked = False
				Case WM_DROPFILES
					If OnDropFile Then
						Dim As HDROP iDrop = Cast(HDROP, Message.wParam)
						Dim As Integer filecount, length, i
						filecount = DragQueryFile(iDrop, -1, NULL, 0)
						Dim As WString Ptr filename
						For i = 0 To filecount - 1
							WReAllocate(filename, MAX_PATH)
							length = DragQueryFile(iDrop, i, filename, MAX_PATH)
							'*filename = Left(*filename, length)
							If OnDropFile Then OnDropFile(*Designer, This, *filename)
						Next
						_Deallocate( filename)
						DragFinish iDrop
					End If
				Case WM_CHAR
					If OnKeyPress Then OnKeyPress(*Designer, This, Message.wParam)
				Case WM_KEYDOWN
					bShift = GetKeyState(VK_SHIFT) And 8000
					bCtrl = GetKeyState(VK_CONTROL) And 8000
					bAlt = GetKeyState(VK_MENU) And 8000
					If OnKeyDown Then OnKeyDown(*Designer, This, Message.wParam, IIf(bShift, ShiftMask, 0) Or IIf(bCtrl, CtrlMask, 0) Or IIf(bAlt, AltMask, 0))
					If GetKeyState(VK_MENU) >= 0 Then
						Select Case LoWord(Message.wParam)
						Case VK_TAB
							'							Dim Frm As Control Ptr = GetForm
							'							If Frm Then
							'								Frm->SelectNextControl bShift
							'								Message.Result = -1:
							'								Exit Sub
							'							End If
						Case VK_RETURN
							Dim frm As Control Ptr = GetForm
							If frm AndAlso frm->FDefaultButton AndAlso frm->FDefaultButton->OnClick Then
								frm->FDefaultButton->OnClick(*frm->Designer, *frm->FDefaultButton)
								Message.Result = -1:
								Exit Sub
							End If
						Case VK_ESCAPE
							Dim frm As Control Ptr = GetForm
							If frm AndAlso frm->FCancelButton AndAlso frm->FCancelButton->OnClick Then
								frm->FCancelButton->OnClick(*frm->Designer, *frm->FCancelButton)
								Message.Result = -1:
								Exit Sub
							End If
						End Select
					End If
				Case WM_KEYUP
					If OnKeyUp Then OnKeyUp(*Designer, This, LoWord(Message.wParam), IIf(bShift, ShiftMask, 0) Or IIf(bCtrl, CtrlMask, 0) Or IIf(bAlt, AltMask, 0))
				Case WM_SETFOCUS
					If OnGotFocus Then OnGotFocus(*Designer, This)
					If Not FDesignMode Then
						Dim frm As Control Ptr = GetForm
						If frm Then
							frm->FActiveControl = @This
							If frm->OnActiveControlChanged Then frm->OnActiveControlChanged(*frm)
						End If
					End If
				Case WM_KILLFOCUS
					If OnLostFocus Then OnLostFocus(*Designer, This)
				Case WM_NOTIFY
					Dim As LPNMHDR NM
					Static As HWND FWindow
					NM = Cast(LPNMHDR, Message.lParam)
					If NM->code = TTN_NEEDTEXT Then
						If FWindow Then SendMessage FWindow,CM_NEEDTEXT,Message.wParam, Message.lParam
					Else
						FWindow = NM->hwndFrom
						Dim As Control Ptr Ctrl = Cast(Any Ptr, GetWindowLongPtr(FWindow, GWLP_USERDATA))
						If Ctrl <> 0 Then
							If IndexOf(Ctrl) <> -1 Then
								Message.Msg = CM_NOTIFY
								Ctrl->ProcessMessage(Message)
							Else
								SendMessage FWindow, CM_NOTIFY, Message.wParam, Message.lParam
							End If
						End If
					End If
				Case WM_HELP
					'If (GetWindowLong(message.hwnd,GWL_STYLE) And WS_CHILD) <> WS_CHILD Then SendMessage(message.hwnd,CM_HELP,message.wParam,message.LParam)
				Case WM_NEXTDLGCTL
					Dim As Control Ptr NextCtrl
					Dim As Control Ptr frm = GetForm
					If frm Then
						NextCtrl = frm->SelectNextControl()
						If NextCtrl Then NextCtrl->SetFocus
					End If
				Case WM_DESTROY
					If Brush.Handle = hbrBkgnd Then Brush.Handle = 0
					SetWindowLongPtr(FHandle, GWLP_USERDATA, 0)
					If OnDestroy Then OnDestroy(*Designer, This) Else Handle = 0
				Case WM_NCDESTROY
					Handle = 0
				End Select
			#endif
		End Sub
		
		Private Sub Control.ProcessMessageAfter(ByRef Message As Message)
			#ifdef __USE_GTK4__
				Message.Result = True
			#elseif defined(__USE_GTK__)
				Dim As GdkEvent Ptr e = Message.Event
				If e <> 0 Then
				Select Case Message.Event->type
				Case GDK_CONFIGURE
					
				Case GDK_WINDOW_STATE
					
				End Select
				End If
				Message.Result = True
			#elseif defined(__USE_WINAPI__)
				Select Case Message.Msg
				Case WM_NCHITTEST
					If FDesignMode Then
						If ClassName <> "Form" Then
							'Message.Result = HTTRANSPARENT
						End If
					End If
				Case WM_DESTROY
					SetWindowLongPtr(FHandle, GWLP_USERDATA, 0)
					If OnDestroy Then OnDestroy(*Designer, This)
					'Handle = 0
				End Select
			#endif
		End Sub
		
		Private Function Control.EnumPopupMenuItems(ByRef Item As MenuItem) As Boolean
			FPopupMenuItems.Add Item
			For i As Integer = 0 To Item.Count -1
				EnumPopupMenuItems *Item.Item(i)
			Next i
			Return True
		End Function
		
		Private Sub Control.GetPopupMenuItems
			FPopupMenuItems.Clear
			If ContextMenu Then
				For i As Integer = 0 To ContextMenu->Count - 1
					EnumPopupMenuItems *ContextMenu->Item(i)
				Next i
			End If
			If FLastNotifyIcon AndAlso FLastNotifyIcon->ContextMenu Then
				For i As Integer = 0 To FLastNotifyIcon->ContextMenu->Count - 1
					EnumPopupMenuItems *FLastNotifyIcon->ContextMenu->Item(i)
				Next i
			End If
		End Sub
		
		Private Function Control.EnumControls(Item As Control Ptr) As Boolean
			FControls.Add Item
			For i As Integer = 0 To Item->ControlCount - 1
				EnumControls Item->Controls[i]
			Next i
			Return True
		End Function
		
		Private Sub Control.GetControls
			FControls.Clear
			For i As Integer = 0 To ControlCount - 1
				EnumControls Controls[i]
			Next i
		End Sub
		
		#ifdef __USE_GTK__
			Private Function Control.EventProc Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				Dim Message As Message
				Dim As Control Ptr Ctrl = user_data
				Message = Type(Ctrl, widget, Event, False)
				If Ctrl Then
					'If Ctrl->DesignMode Then Return True
					Message.Sender = Ctrl
					#ifdef __USE_GTK4__
						Dim As Any Ptr OldEventWidget = gtk4compat_loops()->CurrentEventWidget
						gtk4compat_loops()->CurrentEventWidget = IIf(Ctrl->layoutwidget, Ctrl->layoutwidget, widget)
					#endif
					Ctrl->ProcessMessage(Message)
					#ifdef __USE_GTK4__
						' The second press of a double click comes once more as GDK_2BUTTON_PRESS
						If CBool(Event <> 0) AndAlso CBool(gdk_event_get_event_type(Event) = GDK_BUTTON_PRESS) AndAlso Ctrl->IsDoubleClick(Event) Then
							Dim Message2 As Typeof(Message)
							Message2 = Type(Ctrl, widget, Event, False)
							Message2.Sender = Ctrl
							gtk4compat_loops()->DoubleClickEvent = Event
							Ctrl->ProcessMessage(Message2)
							gtk4compat_loops()->DoubleClickEvent = 0
							Message.Result = Message.Result OrElse Message2.Result
						End If
						gtk4compat_loops()->CurrentEventWidget = OldEventWidget
					#endif
				End If
				Return Message.Result
			End Function
			
			Private Function Control.EventAfterProc Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				Dim Message As Message
				Dim As Control Ptr Ctrl = user_data
				Message = Type(Ctrl, widget, Event, False)
				If Ctrl Then
					'If Ctrl->DesignMode Then Return True
					Message.Sender = Ctrl
					Ctrl->ProcessMessageAfter(Message)
				End If
				Return Message.Result
			End Function

			#ifdef __USE_GTK4__
				' The "event" signal of GtkEventControllerLegacy
				Private Function Control.LegacyEventProc Cdecl(controller As GtkEventController Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean
					Dim Proc As Function Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean = g_object_get_data(G_OBJECT(controller), "mff-proc")
					Dim As GtkWidget Ptr widget = gtk_event_controller_get_widget(controller)
					If Proc Then Return Proc(widget, Event, user_data)
					Return EventProc(widget, Event, user_data)
				End Function

				' Checks the press for a double click (GTK4 has no double click events)
				Private Function Control.IsDoubleClick(e As GdkEvent Ptr) As Boolean
					If Not IsEventForThis(e) Then Return False
					Dim As gdouble ex, ey
					gtk4compat_event_get_widget_position(widget, e, @ex, @ey)
					Dim As guint Button = gdk_button_event_get_button(e)
					Dim As gint DblClickTime = 400, DblClickDistance = 5
					Dim As guint32 EventTime = gdk_event_get_time(e)
					g_object_get(gtk_settings_get_default(), "gtk-double-click-time", @DblClickTime, NULL)
					g_object_get(gtk_settings_get_default(), "gtk-double-click-distance", @DblClickDistance, NULL)
					If FLastPressTime <> 0 AndAlso FLastPressButton = Button AndAlso EventTime - FLastPressTime <= DblClickTime AndAlso Abs(ex - FLastPressX) <= DblClickDistance AndAlso Abs(ey - FLastPressY) <= DblClickDistance Then
						FLastPressTime = 0
						Return True
					End If
					FLastPressTime = EventTime
					FLastPressButton = Button
					FLastPressX = ex
					FLastPressY = ey
					Return False
				End Function

				' Mouse events belong to the nearest control under the pointer (GTK3 compared the event window)
				Private Function Control.IsEventForThis(e As GdkEvent Ptr) As Boolean
					Dim As GtkWidget Ptr Target = gtk4compat_event_get_target(widget, e)
					If Target = 0 Then Return True
					Dim As GtkWidget Ptr Owner = gtk4compat_widget_find_data_owner(Target, "MFFControl")
					If Owner = 0 Then Return True
					Return g_object_get_data(G_OBJECT(Owner), "MFFControl") = @This
				End Function

				Private Sub Control.DoMap()
					If Not FCreated Then
						If OnCreate Then OnCreate(*Designer, This)
						FCreated = True
						If OnGesture Then
							GestureDrag = GTK_GESTURE(gtk_gesture_drag_new())
							g_signal_connect(GestureDrag, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureDrag, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureDrag, "end", G_CALLBACK(@GestureEnd), @This)
							GestureLongPress = GTK_GESTURE(gtk_gesture_long_press_new())
							g_signal_connect(GestureLongPress, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureLongPress, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureLongPress, "end", G_CALLBACK(@GestureEnd), @This)
							GestureMultiPress = GTK_GESTURE(gtk_gesture_click_new())
							g_signal_connect(GestureMultiPress, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureMultiPress, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureMultiPress, "end", G_CALLBACK(@GestureEnd), @This)
							GesturePanHorizontal = GTK_GESTURE(gtk_gesture_pan_new(GTK_ORIENTATION_HORIZONTAL))
							g_signal_connect(GesturePanHorizontal, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GesturePanHorizontal, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GesturePanHorizontal, "end", G_CALLBACK(@GestureEnd), @This)
							GesturePanVertical = GTK_GESTURE(gtk_gesture_pan_new(GTK_ORIENTATION_VERTICAL))
							g_signal_connect(GesturePanVertical, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GesturePanVertical, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GesturePanVertical, "end", G_CALLBACK(@GestureEnd), @This)
							GestureRotate = GTK_GESTURE(gtk_gesture_rotate_new())
							g_signal_connect(GestureRotate, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureRotate, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureRotate, "end", G_CALLBACK(@GestureEnd), @This)
							GestureSwipe = GTK_GESTURE(gtk_gesture_swipe_new())
							g_signal_connect(GestureSwipe, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureSwipe, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureSwipe, "end", G_CALLBACK(@GestureEnd), @This)
							GestureZoom = GTK_GESTURE(gtk_gesture_zoom_new())
							g_signal_connect(GestureZoom, "begin", G_CALLBACK(@GestureBegin), @This)
							g_signal_connect(GestureZoom, "update", G_CALLBACK(@GestureUpdate), @This)
							g_signal_connect(GestureZoom, "end", G_CALLBACK(@GestureEnd), @This)
							Dim As GtkGesture Ptr Gestures(7) = {GestureDrag, GestureLongPress, GestureMultiPress, GesturePanHorizontal, GesturePanVertical, GestureRotate, GestureSwipe, GestureZoom}
							For i As Integer = 0 To 7
								gtk_widget_add_controller(widget, GTK_EVENT_CONTROLLER(Gestures(i)))
							Next
						End If
					End If
					If OnShow Then OnShow(*Designer, This)
				End Sub

				' Sends a removed event type (GDK_MAP...) to ProcessMessage, Message.Event is 0
				Private Sub Control.SendPseudoEvent(widget As GtkWidget Ptr, Ctrl As Control Ptr, EventType As Integer)
					Dim As Gtk4CompatLoops Ptr p = gtk4compat_loops()
					Dim As Integer OldType = p->PseudoEventType
					p->PseudoEventType = EventType
					Control.EventProc(widget, NULL, Ctrl)
					p->PseudoEventType = OldType
				End Sub

				Private Sub Control.Control_Map Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 Then Exit Sub
					Ctrl->DoMap
					SendPseudoEvent widget, Ctrl, GDK_MAP
				End Sub

				Private Sub Control.Control_Unmap Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 Then Exit Sub
					If Ctrl->OnHide Then Ctrl->OnHide(*Ctrl->Designer, *Ctrl)
					SendPseudoEvent widget, Ctrl, GDK_UNMAP
				End Sub

				Private Sub Control.Control_Destroy Cdecl(widget As GtkWidget Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 OrElse Ctrl->widget <> widget Then Exit Sub
					If Ctrl->OnDestroy Then Ctrl->OnDestroy(*Ctrl->Designer, *Ctrl)
					SendPseudoEvent widget, Ctrl, GDK_DESTROY
				End Sub

				Private Sub Control.Control_FocusEnter Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 Then Exit Sub
					gtk4compat_loops()->FocusIn = True
					SendPseudoEvent gtk_event_controller_get_widget(controller), Ctrl, GDK_FOCUS_CHANGE
					If Ctrl->OnGotFocus Then Ctrl->OnGotFocus(*Ctrl->Designer, *Ctrl)
					If Not Ctrl->FDesignMode Then
						Dim frm As Control Ptr = Ctrl->GetForm
						If frm Then
							frm->FActiveControl = Ctrl
							If frm->OnActiveControlChanged Then frm->OnActiveControlChanged(*frm)
						End If
					End If
				End Sub

				Private Sub Control.Control_FocusLeave Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 Then Exit Sub
					gtk4compat_loops()->FocusIn = False
					SendPseudoEvent gtk_event_controller_get_widget(controller), Ctrl, GDK_FOCUS_CHANGE
					If Ctrl AndAlso Ctrl->OnLostFocus Then Ctrl->OnLostFocus(*Ctrl->Designer, *Ctrl)
				End Sub

				Private Sub Control.Control_PointerEnter Cdecl(controller As GtkEventController Ptr, x As gdouble, y As gdouble, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl AndAlso Ctrl->OnMouseEnter Then Ctrl->OnMouseEnter(*Ctrl->Designer, *Ctrl)
				End Sub

				Private Sub Control.Control_PointerLeave Cdecl(controller As GtkEventController Ptr, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					If Ctrl AndAlso Ctrl->OnMouseLeave Then Ctrl->OnMouseLeave(*Ctrl->Designer, *Ctrl)
				End Sub

				' Dropped files (replaces gtk_drag_dest_set and "drag-data-received")
				Private Function Control.DropTarget_Drop Cdecl(target As GtkDropTarget Ptr, value As Const GValue Ptr, x As gdouble, y As gdouble, user_data As Any Ptr) As gboolean
					Dim As Control Ptr Ctrl = user_data
					If Ctrl = 0 OrElse Ctrl->OnDropFile = 0 Then Return False
					If G_VALUE_HOLDS(value, GDK_TYPE_FILE_LIST) = 0 Then Return False
					Dim As GSList Ptr Files = g_value_get_boxed(value)
					Dim As WString Ptr FileName
					While Files
						Dim As gchar Ptr FilePath = g_file_get_path(G_FILE(Files->data))
						If FilePath Then
							FileName = FromUtf8(FilePath)
							If FileName AndAlso Trim(*FileName) <> "" Then Ctrl->OnDropFile(*Ctrl->Designer, *Ctrl, *FileName)
							If FileName Then _Deallocate(FileName): FileName = 0
							g_free(FilePath)
						End If
						Files = Files->next
					Wend
					If FileName Then _Deallocate(FileName)
					Return True
				End Function

				Private Sub Control.UpdateDropTarget(Value As Boolean)
					If widget = 0 Then Exit Sub
					Dim As GtkEventController Ptr DropTarget = g_object_get_data(G_OBJECT(widget), "mff-drop-target")
					If Value Then
						If DropTarget Then Exit Sub
						DropTarget = GTK_EVENT_CONTROLLER(gtk_drop_target_new(GDK_TYPE_FILE_LIST, GDK_ACTION_COPY))
						g_signal_connect(DropTarget, "drop", G_CALLBACK(@DropTarget_Drop), @This)
						gtk_widget_add_controller(widget, DropTarget)
						g_object_set_data(G_OBJECT(widget), "mff-drop-target", DropTarget)
					ElseIf DropTarget Then
						gtk_widget_remove_controller(widget, DropTarget)
						g_object_set_data(G_OBJECT(widget), "mff-drop-target", NULL)
					End If
				End Sub
			#endif
		#elseif defined(__USE_WINAPI__)
			Private Function Control.DefWndProc(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
				Dim Message As Message
				Dim As Control Ptr Ctrl
				Ctrl = Cast(Any Ptr, GetWindowLongPtr(FWindow, GWLP_USERDATA))
				Message = Type(Ctrl, FWindow, Msg, wParam, lParam, 0, LoWord(wParam), HiWord(wParam), LoWord(lParam), HiWord(lParam), 0)
				If Ctrl Then
					If Ctrl->Handle = FWindow AndAlso Ctrl->ClassName <> "" Then
						Ctrl->ProcessMessage(Message)
						If Message.Handled Then
							Return Message.Result
						ElseIf Message.Result = -1 Then
							Return Message.Result
						ElseIf Message.Result = -2 Then
							Msg = Message.Msg
							wParam = Message.wParam
							lParam = Message.lParam
						ElseIf Message.Result = -3 Then
							Message.Result = DefMDIChildProc(FWindow, Msg, wParam, lParam)
							Return Message.Result
						ElseIf Message.Result = -4 Then
							Message.Result = DefFrameProc(FWindow, Message.hWnd, Msg, wParam, lParam)
							Return Message.Result
						ElseIf Message.Result <> 0 Then
							Return Message.Result
						End If
					End If
				End If
				Message.Result = DefWindowProc(FWindow, Msg, wParam, lParam)
				Return Message.Result
			End Function
			
			Private Function Control.CallWndProc(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
				Dim Message As Message
				Dim As Control Ptr Ctrl
				Dim As Any Ptr Proc = @DefWindowProc
				Ctrl = Cast(Any Ptr, GetWindowLongPtr(FWindow, GWLP_USERDATA))
				Message = Type(Ctrl, FWindow, Msg, wParam, lParam, 0, LoWord(wParam), HiWord(wParam), LoWord(lParam), HiWord(lParam), Message.Captured)
				If Ctrl <> 0 Then
					' 建议在 Control 类中添加 IsDisposed 属性以进行更严谨的判断
					If Ctrl->Handle = FWindow AndAlso Ctrl->ClassName <> "" Then
						Proc = Ctrl->PrevProc
						Ctrl->ProcessMessage(Message)
						If Message.Handled Then
							Return Message.Result
						ElseIf Message.Result = -1 Then
							Return Message.Result
						ElseIf Message.Result = -2 Then
							Msg = Message.Msg
							wParam = Message.wParam
							lParam = Message.lParam
						ElseIf Message.Result <> 0 Then
							Return Message.Result
						End If
						If Proc <> 0 Then
							Message.Result = CallWindowProc(Proc, FWindow, Msg, wParam, lParam)
						Else
							Message.Result = DefWindowProc(FWindow, Msg, wParam, lParam)
						End If
					End If
				End If
				Return Message.Result
			End Function
			
			Private Function Control.SuperWndProc(FWindow As HWND, Msg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
				Dim As Control Ptr Ctrl
				Dim Message As Message
				Ctrl = Cast(Any Ptr, GetWindowLongPtr(FWindow, GWLP_USERDATA))
				Message = Type(Ctrl, FWindow, Msg, wParam, lParam, 0, LoWord(wParam), HiWord(wParam), LoWord(lParam), HiWord(lParam), Message.Captured)
				If Ctrl <> 0 Then
					If Ctrl->Handle = FWindow AndAlso Ctrl->ClassName <> "" Then
						Ctrl->ProcessMessage(Message)
						If Message.Handled Then
							Return Message.Result
						ElseIf Message.Result = -1 Then
							Return Message.Result
						ElseIf Message.Result = -2 Then
							Msg = Message.Msg
							wParam = Message.wParam
							lParam = Message.lParam
						ElseIf Message.Result <> 0 Then
							Return Message.Result
						End If
					End If
				End If
				Dim As Any Ptr cp = GetClassProc(FWindow)
				If cp <> 0 Then
					Message.Result = CallWindowProc(cp, FWindow, Msg, wParam, lParam)
				Else
					Message.Result = DefWindowProc(FWindow, Msg, wParam, lParam)
				End If
				Return Message.Result
			End Function
			
			Private Function Control.Perform(Msg As UINT, wParam As WPARAM, lParam As LPARAM) As LRESULT
				If FHandle Then
					Return SendMessageW(FHandle, Msg, wParam, lParam)
				Else
					Return 0
				End If
			End Function
		#endif
		
		Private Function Control.SelectNextControl(Prev As Boolean = False) As Control Ptr
			#ifdef __USE_GTK__
				
			#else
				Dim As Control Ptr ParentCtrl = GetForm
				Dim As Control Ptr Ctrl
				If ParentCtrl Then
					With ParentCtrl->FTabIndexList
						Dim As Integer Idx = .IndexOfObject(ParentCtrl->FActiveControl)
						If Prev Then
							For i As Integer = Idx - 1 To 0 Step -1
								Ctrl = .Object(i)
								If Ctrl->FTabStop AndAlso Ctrl->Visible AndAlso Ctrl->Enabled Then Ctrl->SetFocus: Return Ctrl
							Next
							For i As Integer = .Count - 1 To Idx + 1 Step -1
								Ctrl = .Object(i)
								If Ctrl->FTabStop AndAlso Ctrl->Visible AndAlso Ctrl->Enabled Then Ctrl->SetFocus: Return Ctrl
							Next
						Else
							For i As Integer = Idx + 1 To .Count - 1
								Ctrl = .Object(i)
								If Ctrl->FTabStop AndAlso Ctrl->Visible AndAlso Ctrl->Enabled Then Ctrl->SetFocus: Return Ctrl
							Next
							For i As Integer = 0 To Idx - 1
								Ctrl = .Object(i)
								If Ctrl->FTabStop AndAlso Ctrl->Visible AndAlso Ctrl->Enabled Then Ctrl->SetFocus: Return Ctrl
							Next
						End If
					End With
				End If
			#endif
			Return 0
		End Function
		
		Private Sub Control.Move(cLeft As Integer, cTop As Integer, cWidth As Integer, cHeight As Integer)
			Base.Move IIf(FDesignMode AndAlso (Designer = @This), 0, IIf(Constraints.Left, Constraints.Left, cLeft)), IIf(FDesignMode AndAlso (Designer = @This), 0, IIf(Constraints.Top, Constraints.Top, cTop)), IIf(Constraints.Width, Constraints.Width, cWidth), IIf(Constraints.Height, Constraints.Height, cHeight)
			#ifdef __USE_WASM__
				'The size of the main form is the one of the browser window (ONRESIZE). A docked control gets the bounds of
				'RequestAlign too: with the CSS of CreateWnd only (100%) it would cover the docked controls before it
				If CBool(FHandle <> 0) AndAlso Not FMainForm Then
					ElementSetBounds(FHandle, ScaleX(IIf(Constraints.Left, Constraints.Left, cLeft)), ScaleY(IIf(Constraints.Top, Constraints.Top, cTop)), _
						ScaleX(IIf(Constraints.Width, Constraints.Width, cWidth)), ScaleY(IIf(Constraints.Height, Constraints.Height, cHeight)))
					'Like WM_SIZE of Windows (onLayoutChange on Android): the docked and anchored controls follow the new size
					If FWidth <> FElementWidth OrElse FHeight <> FElementHeight Then
						FElementWidth = FWidth
						FElementHeight = FHeight
						If ControlCount > 0 Then RequestAlign
						If OnResize Then OnResize(*Designer, This, FWidth, FHeight)
					End If
				End If
			#endif
			#ifdef __USE_APPLE__
				'Like WM_SIZE of Windows: the docked and anchored controls follow the new size
				If FHandle <> 0 AndAlso (FWidth <> FElementWidth OrElse FHeight <> FElementHeight) Then
					FElementWidth = FWidth
					FElementHeight = FHeight
					If ControlCount > 0 Then RequestAlign
					If OnResize Then OnResize(*Designer, This, FWidth, FHeight)
				End If
			#endif
			#ifdef __USE_GTK__
				' A control which swapped its widgets (e.g. TextBox.ChangeWidget) is moved afterwards: watch the new ones
				SetWeakWidgetPointers True
			#endif
		End Sub

		Private Function Control.IsReportBand() As Boolean
			Return False
		End Function

		#ifdef __USE_GTK__
			' A HorizontalBox or VerticalBox placed by its parent (in a GtkLayout or GtkFixed) is laid out with the size
			' which the parent gave it, not with a larger allocation. The minimum size of a GtkBox is the sum of the
			' size requests of its children, which the layout of the box sets from its own size: when the parent made
			' the box smaller, the allocation of the same GTK layout pass still had the old minimum size, and the box
			' gave its children the old sizes again, so it could never become smaller (#896).
			' The same for a box in a box (the VerticalBox of the theme list in the HorizontalBox of the colors of
			' Options): the parent box sets the size of the child box before GTK allocates it again, and a draw of the
			' child box with its old, larger allocation gave its children the old sizes again; their size requests
			' were then the minimum size of the child box, which kept it larger after a fast resize
			Private Sub BoxAllocatedSize(widget As GtkWidget Ptr, ByRef AllocatedWidth As Integer, ByRef AllocatedHeight As Integer)
				If GTK_IS_BOX(widget) = 0 Then Exit Sub
				Dim As GtkWidget Ptr ParentWidget = gtk_widget_get_parent(widget)
				If ParentWidget = 0 OrElse (GTK_IS_LAYOUT(ParentWidget) = 0 AndAlso GTK_IS_FIXED(ParentWidget) = 0 AndAlso GTK_IS_BOX(ParentWidget) = 0) Then Exit Sub
				Dim As gint iRequestWidth, iRequestHeight
				gtk_widget_get_size_request(widget, @iRequestWidth, @iRequestHeight)
				If iRequestWidth > 0 AndAlso AllocatedWidth > iRequestWidth Then AllocatedWidth = iRequestWidth
				If iRequestHeight > 0 AndAlso AllocatedHeight > iRequestHeight Then AllocatedHeight = iRequestHeight
			End Sub

			#ifndef __USE_GTK4__
				' The children of a ScrollControl get their new sizes in the size-allocate of the scrolled window. Their
				' resize, queued while GTK allocates the scrolled window and its parents, stops at these parents, which
				' are still marked to be allocated, and is lost when their allocation ends: the children kept their old
				' sizes until the window was resized again, and the right side of a page of Options was cut (#896).
				' The resize is queued again when the allocation has ended
				Private Function ScrolledWindowResizeIdle Cdecl(user_data As gpointer) As gboolean
					Dim As GtkWidget Ptr widget = user_data
					Dim As GtkWidget Ptr ChildWidget = gtk_bin_get_child(GTK_BIN(widget))
					gtk_widget_queue_resize(IIf(ChildWidget, ChildWidget, widget))
					g_object_unref(widget)
					Return False
				End Function
			#endif

			Private Sub Control.Control_SizeAllocate Cdecl(widget As GtkWidget Ptr, allocation As GdkRectangle Ptr, user_data As Any Ptr)
				Dim As Control Ptr Ctrl = Cast(Any Ptr, user_data)
				If GTK_IS_LAYOUT(widget) OrElse GTK_IS_SCROLLED_WINDOW(widget) OrElse GTK_IS_BOX(widget) OrElse GTK_IS_DRAWING_AREA(widget) Then
					Dim As Integer AllocatedWidth = allocation->width, AllocatedHeight = allocation->height
					BoxAllocatedSize widget, AllocatedWidth, AllocatedHeight
					'					#ifdef __USE_GTK3__
					'						Dim As Integer AllocatedWidth = gtk_widget_get_allocated_width(widget), AllocatedHeight = gtk_widget_get_allocated_height(widget)
					'					#else
					'						Dim As Integer AllocatedWidth = widget->allocation.width, AllocatedHeight = widget->allocation.height
					'					#endif
					''					If Ctrl->BackColor <> -1 Then
					''						Dim As Integer iColor = Ctrl->BackColor
					''						cairo_rectangle(cr, 0.0, 0.0, AllocatedWidth, AllocatedHeight)
					''						cairo_set_source_rgb(cr, Abs(GetRed(iColor) / 255.0), Abs(GetGreen(iColor) / 255.0), Abs(GetBlue(iColor) / 255.0))
					''						cairo_fill(cr)
					''					End If
					If AllocatedWidth <> Ctrl->AllocatedWidth Or AllocatedHeight <> Ctrl->AllocatedHeight Then
						Ctrl->AllocatedWidth = AllocatedWidth
						Ctrl->AllocatedHeight = AllocatedHeight
						Ctrl->RequestAlign Ctrl->UnScaleX(AllocatedWidth), Ctrl->UnScaleY(AllocatedHeight), True
						If Ctrl->OnResize Then Ctrl->OnResize(*Ctrl->Designer, *Ctrl, Ctrl->UnScaleX(AllocatedWidth), Ctrl->UnScaleY(AllocatedHeight))
						#ifndef __USE_GTK4__
							If GTK_IS_SCROLLED_WINDOW(widget) Then g_idle_add(Cast(GSourceFunc, @ScrolledWindowResizeIdle), g_object_ref(widget))
						#endif
					End If
				End If
			End Sub
			
			Private Function Control.Control_Draw Cdecl(widget As GtkWidget Ptr, cr As cairo_t Ptr, data1 As Any Ptr) As gboolean
				Dim As Control Ptr Ctrl = Cast(Any Ptr, data1)
				#ifdef __USE_GTK4__
					If Ctrl <> 0 AndAlso (GTK_IS_LAYOUT(widget) OrElse GTK_IS_DRAWING_AREA(widget)) Then
				#else
					If Ctrl <> 0 AndAlso (GTK_IS_LAYOUT(widget) OrElse GTK_IS_BOX(widget) OrElse GTK_IS_EVENT_BOX(widget)) Then
				#endif
					Ctrl->Canvas.HandleSetted = True
					Ctrl->Canvas.Handle = cr
					'					Dim allocation As GtkAllocation
					'					gtk_widget_get_allocation(widget, @allocation)
					#ifndef __USE_GTK2__
						Dim As Integer AllocatedWidth = gtk_widget_get_allocated_width(widget), AllocatedHeight = gtk_widget_get_allocated_height(widget)
					#else
						Dim As Integer AllocatedWidth = widget->allocation.width, AllocatedHeight = widget->allocation.height
					#endif
					'Dim As Integer AllocatedWidth = allocation.width, AllocatedHeight = allocation.height
					If Ctrl->BackColor <> -1 Then
						Dim As Integer iColor = Ctrl->BackColor
						cairo_rectangle(cr, 0.0, 0.0, AllocatedWidth, AllocatedHeight)
						cairo_set_source_rgb(cr, Ctrl->FBackColorRed, Ctrl->FBackColorGreen, Ctrl->FBackColorBlue)
						cairo_fill(cr)
					End If
					If Ctrl->OnPaint Then Ctrl->OnPaint(*Ctrl->Designer, *Ctrl, Ctrl->Canvas)
					'					#ifdef __USE_GTK3__
					'						Control_SizeAllocate(widget, @allocation, data1)
					'					#endif
					#ifndef __USE_GTK4__
						' GTK4: size changes are handled in Control_SizeAllocate (no layout changes while drawing)
						BoxAllocatedSize widget, AllocatedWidth, AllocatedHeight
						If AllocatedWidth <> Ctrl->AllocatedWidth Or AllocatedHeight <> Ctrl->AllocatedHeight Then
							Ctrl->AllocatedWidth = AllocatedWidth
							Ctrl->AllocatedHeight = AllocatedHeight
							Ctrl->RequestAlign Ctrl->UnScaleX(AllocatedWidth), Ctrl->UnScaleY(AllocatedHeight), True
							If Ctrl->OnResize Then Ctrl->OnResize(*Ctrl->Designer, *Ctrl, Ctrl->UnScaleX(AllocatedWidth), Ctrl->UnScaleY(AllocatedHeight))
						End If
					#endif
					Ctrl->Canvas.Handle = 0
					Ctrl->Canvas.HandleSetted = False
				End If
				Return False
			End Function
			
			Private Function Control.Control_ExposeEvent Cdecl(widget As GtkWidget Ptr, Event As GdkEventExpose Ptr, data1 As Any Ptr) As gboolean
				#ifdef __USE_GTK2__
					Dim As cairo_t Ptr cr = gdk_cairo_create(Event->window)
					Control_Draw(widget, cr, data1)
					cairo_destroy(cr)
				#endif
				Return False
			End Function
			
			Private Function Control.Control_Scroll Cdecl(self As GtkScrolledWindow Ptr, scroll As GtkScrollType Ptr, horizontal As Boolean, user_data As Any Ptr) As gboolean
				Dim As Control Ptr Ctrl = user_data
				If Ctrl->OnScroll Then Ctrl->OnScroll(*Ctrl->Designer, *Ctrl)
				Return False
			End Function
			
			#ifndef __USE_GTK2__
				Private Sub Control.Gesture(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, phase As GesturePhase, user_data As Any Ptr)
					Dim As Control Ptr Ctrl = user_data
					Dim As GestureEventArgs e
					e.phase = phase
					If GTK_IS_GESTURE_DRAG(self) Then
						e.gestureType = GestureType.gtPan
						Dim As gdouble dx, dy
						gtk_gesture_drag_get_offset(GTK_GESTURE_DRAG(self), @dx, @dy)
						e.dx = dx
						e.dy = dy
					ElseIf GTK_IS_GESTURE_LONG_PRESS(self) Then
						e.gestureType = GestureType.gtLongPress
					#ifdef __USE_GTK4__
					ElseIf GTK_IS_GESTURE_CLICK(self) Then
					#else
					ElseIf GTK_IS_GESTURE_MULTI_PRESS(self) Then
					#endif
						e.gestureType = GestureType.gtTwoFingerTap
					ElseIf GTK_IS_GESTURE_PAN(self) Then
						e.gestureType = GestureType.gtDirectionalPan
						Select Case gtk_gesture_pan_get_orientation(GTK_GESTURE_PAN(self))
						Case GTK_ORIENTATION_HORIZONTAL: e.orientation = Orientation.orHorizontal
						Case GTK_ORIENTATION_VERTICAL: e.orientation = Orientation.orHorizontal
						End Select
					ElseIf GTK_IS_GESTURE_ROTATE(self) Then
						e.gestureType = GestureType.gtRotate
						e.scale = gtk_gesture_rotate_get_angle_delta(GTK_GESTURE_ROTATE(self))
					ElseIf GTK_IS_GESTURE_SWIPE(self) Then
						e.gestureType = GestureType.gtSwipe
					ElseIf GTK_IS_GESTURE_ZOOM(self) Then
						e.gestureType = GestureType.gtZoom
						e.scale = gtk_gesture_zoom_get_scale_delta(GTK_GESTURE_ZOOM(self))
					End If
					Dim As gdouble x, y
					gtk_gesture_get_point(self, sequence, @x, @y)
					e.x = x
					e.y = y
					If Ctrl->OnGesture Then Ctrl->OnGesture(*Ctrl->Designer, *Ctrl, e)
					If e.handled Then
						gtk_gesture_set_state(self, GTK_EVENT_SEQUENCE_CLAIMED)
					End If
				End Sub
				
				Private Sub Control.GestureBegin Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
					Gesture(self, sequence, GesturePhase.gpBegin, user_data)
				End Sub
				
				Private Sub Control.GestureUpdate Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
					Gesture(self, sequence, GesturePhase.gpUpdate, user_data)
				End Sub
				
				Private Sub Control.GestureEnd Cdecl(self As GtkGesture Ptr, sequence As GdkEventSequence Ptr, user_data As Any Ptr)
					Gesture(self, sequence, GesturePhase.gpEnd, user_data)
				End Sub
			#endif
			
			Private Sub Control.DragDataReceived Cdecl(self As GtkWidget Ptr, context As GdkDragContext Ptr, x As gint, y As gint, selection_data As GtkSelectionData Ptr, info As guint, Time As guint, user_data As Any Ptr)
				#ifndef __USE_GTK4__
					Dim As Control Ptr Ctrl = user_data
					If info = 0 Then
						If Ctrl->OnDropFile Then
							Dim As WString Ptr res(Any), DataText
							WLet(DataText, *Cast(gchar Ptr, gtk_selection_data_get_data(selection_data))) '*g_locale_from_utf8(gtk_selection_data_get_text(selection_data), -1, 0, 0, 0)
							If DataText = 0 Then Return
							'If StartsWith(datatext, "file://") Then
							*DataText = Mid(*DataText, 8)
							Split(*DataText, Chr(13) & Chr(10), res())
							For i As Integer = 0 To UBound(res)
								If StartsWith(*res(i), "file://") Then *res(i) = Mid(*res(i), 8)
								If Trim(*res(i)) <> "" Then
									Ctrl->OnDropFile(*Ctrl->Designer, *Ctrl, *res(i))
								End If
								_Deallocate(res(i))
							Next
							Erase res
							_Deallocate(DataText)
							'End If
						End If
						gtk_drag_finish(context, True, False, Time)
					Else
						gtk_drag_finish(context, False, False, Time)
					End If
				#endif
			End Sub
			
			Private Function Control.ConfigureEventProc Cdecl(widget As GtkWidget Ptr, e As GdkEvent Ptr, user_data As Any Ptr) As gboolean
				#ifndef __USE_GTK4__
					Dim As Control Ptr Ctrl = user_data
					If Ctrl Then
						If Ctrl->Constraints.Left <> 0 OrElse Ctrl->Constraints.Top <> 0 OrElse Ctrl->Constraints.Width <> 0 OrElse Ctrl->Constraints.Height <> 0 Then
							If GTK_IS_WINDOW(widget) Then
								'g_signal_handlers_block_by_func(G_OBJECT(widget), G_CALLBACK(@ConfigureEventProc), user_data)
								If Ctrl->Constraints.Left <> 0 OrElse Ctrl->Constraints.Top <> 0 Then
									Dim As GdkRectangle rect
									gdk_window_get_frame_extents(gtk_widget_get_window(widget), @rect)
									If Ctrl->Constraints.Left <> 0 AndAlso Ctrl->Constraints.Left <> rect.x OrElse Ctrl->Constraints.Top <> 0 AndAlso Ctrl->Constraints.Top <> rect.y Then
										gtk_window_move(GTK_WINDOW(widget), _
										IIf(Ctrl->Constraints.Left, Ctrl->Constraints.Left, rect.x), _
										IIf(Ctrl->Constraints.Top, Ctrl->Constraints.Top, rect.y))
									End If
								End If
								'							If Ctrl->Constraints.Left <> 0 OrElse Ctrl->Constraints.Top <> 0 Then
								'								If Ctrl->Constraints.Left <> 0 AndAlso Ctrl->Constraints.Left <> e->configure.x OrElse Ctrl->Constraints.Top <> 0 AndAlso Ctrl->Constraints.Top <> e->configure.y - 37 Then
								'									gtk_window_move(gtk_window(widget), _
								'										IIf(Ctrl->Constraints.Left, Ctrl->Constraints.Left, e->configure.x), _
								'										IIf(Ctrl->Constraints.Top, Ctrl->Constraints.Top, e->configure.y - 37))
								'								End If
								'							End If
								'g_signal_handlers_unblock_by_func(G_OBJECT (widget), G_CALLBACK(@ConfigureEventProc), user_data)
								'g_signal_stop_emission_by_name(G_OBJECT(widget), "configure-event")
								Return True
							End If
						End If
					End If
				#endif
				Return False
			End Function
			
			Sub WatchWeakPointer(pField As Any Ptr Ptr)
				If *pField Then g_object_add_weak_pointer(G_OBJECT(*pField), Cast(gpointer Ptr, pField))
			End Sub

			Sub UnwatchWeakPointer(pField As Any Ptr Ptr)
				If *pField Then g_object_remove_weak_pointer(G_OBJECT(*pField), Cast(gpointer Ptr, pField))
			End Sub

			Private Sub Control.WeakWidget_Notify Cdecl(data_ As gpointer, where_the_object_was As GObject Ptr)
				Dim As WeakWidgetRef Ptr pRef = data_
				' The field may already hold another widget, reset it only if it is the destroyed one
				If *pRef->WidgetField = Cast(GtkWidget Ptr, where_the_object_was) Then *pRef->WidgetField = 0
				pRef->Obj = 0
			End Sub

			Private Sub Control.SetWeakWidgetPointers(bAdd As Boolean)
				Dim As GtkWidget Ptr Ptr Fields(7) = {@widget, @scrolledwidget, @layoutwidget, @eventboxwidget, @overlaywidget, @fixedwidget, @containerwidget, @box}
				For i As Integer = 0 To 7
					' Controls can put another widget into a field after RegisterClass (e.g. TextBox.ChangeWidget),
					' so on bAdd only fields whose widget changed are watched again
					If bAdd AndAlso FWeakWidgetRefs(i).Obj = Cast(GObject Ptr, *Fields(i)) Then Continue For
					' Obj <> 0 means the object is still alive (the notify resets it)
					If FWeakWidgetRefs(i).Obj <> 0 Then
						g_object_weak_unref(FWeakWidgetRefs(i).Obj, Cast(GWeakNotify, @WeakWidget_Notify), @FWeakWidgetRefs(i))
						FWeakWidgetRefs(i).Obj = 0
					End If
					If bAdd AndAlso *Fields(i) <> 0 Then
						FWeakWidgetRefs(i).Obj = G_OBJECT(*Fields(i))
						FWeakWidgetRefs(i).WidgetField = Fields(i)
						g_object_weak_ref(FWeakWidgetRefs(i).Obj, Cast(GWeakNotify, @WeakWidget_Notify), @FWeakWidgetRefs(i))
					End If
				Next
			End Sub

			Private Function Control.RegisterClass(ByRef wClassName As WString, Obj As Any Ptr, WndProcAddr As Any Ptr = 0) As Boolean
				Dim As Boolean Result
				Dim Proc As Function Cdecl(widget As GtkWidget Ptr, Event As GdkEvent Ptr, user_data As Any Ptr) As gboolean = WndProcAddr
				g_object_set_data(G_OBJECT(widget), "MFFControl", Cast(gpointer, @This))
				' Widgets of global controls can be destroyed by GTK (with their window) before the control destructor runs
				SetWeakWidgetPointers True
				If layoutwidget Then
					#ifdef __USE_GTK4__
						' Replaces the "draw" and "size-allocate" signals
						' Controls can set their own functions before
						If g_object_get_data(G_OBJECT(layoutwidget), "mff-draw-func") = 0 Then mff_widget_set_draw_func(layoutwidget, @Control_Draw, Obj)
						If g_object_get_data(G_OBJECT(layoutwidget), "mff-size-allocate-func") = 0 Then mff_widget_set_size_allocate_func(layoutwidget, @Control_SizeAllocate, Obj)
					#else
						gtk_widget_set_events(layoutwidget, _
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
						'Result = g_signal_connect(layoutwidget, "event", IIf(WndProcAddr = 0, G_CALLBACK(@EventProc), G_CALLBACK(Proc)), Obj)
						'Result = g_signal_connect(layoutwidget, "event-after", IIf(WndProcAddr = 0, G_CALLBACK(@EventAfterProc), G_CALLBACK(Proc)), Obj)
						#ifndef __USE_GTK2__
							g_signal_connect(layoutwidget, "draw", G_CALLBACK(@Control_Draw), Obj)
							'g_signal_connect(layoutwidget, "size-allocate", G_CALLBACK(@Control_SizeAllocate), Obj)
						#else
							g_signal_connect(layoutwidget, "expose-event", G_CALLBACK(@Control_ExposeEvent), Obj)
							g_signal_connect(layoutwidget, "size-allocate", G_CALLBACK(@Control_SizeAllocate), Obj)
						#endif
					#endif
				End If
				If widget Then
					Font.Parent = @This
					#ifdef __USE_GTK4__
						' All input events, like the "event" signal in GTK3
						Dim As GtkEventController Ptr LegacyController = gtk_event_controller_legacy_new()
						g_object_set_data(G_OBJECT(LegacyController), "mff-proc", WndProcAddr)
						Result = g_signal_connect(LegacyController, "event", G_CALLBACK(@LegacyEventProc), Obj)
						gtk_widget_add_controller(widget, LegacyController)
						Dim As GtkEventController Ptr MotionController = gtk_event_controller_motion_new()
						g_signal_connect(MotionController, "enter", G_CALLBACK(@Control_PointerEnter), Obj)
						g_signal_connect(MotionController, "leave", G_CALLBACK(@Control_PointerLeave), Obj)
						gtk_widget_add_controller(widget, MotionController)
						Dim As GtkEventController Ptr FocusController = gtk_event_controller_focus_new()
						g_signal_connect(FocusController, "enter", G_CALLBACK(@Control_FocusEnter), Obj)
						g_signal_connect(FocusController, "leave", G_CALLBACK(@Control_FocusLeave), Obj)
						gtk_widget_add_controller(widget, FocusController)
						g_signal_connect(widget, "map", G_CALLBACK(@Control_Map), Obj)
						g_signal_connect(widget, "unmap", G_CALLBACK(@Control_Unmap), Obj)
						g_signal_connect(widget, "destroy", G_CALLBACK(@Control_Destroy), Obj)
						If layoutwidget = 0 AndAlso GTK_IS_DRAWING_AREA(widget) AndAlso g_object_get_data(G_OBJECT(widget), "mff-draw-func") = 0 Then
							mff_widget_set_draw_func(widget, @Control_Draw, Obj)
							mff_widget_set_size_allocate_func(widget, @Control_SizeAllocate, Obj)
						End If
					#else
						gtk_widget_set_events(IIf(eventboxwidget, eventboxwidget, widget), _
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
						Result = g_signal_connect(widget, "event", IIf(WndProcAddr = 0, G_CALLBACK(@EventProc), G_CALLBACK(Proc)), Obj)
						Result = g_signal_connect(widget, "event-after", IIf(WndProcAddr = 0, G_CALLBACK(@EventAfterProc), G_CALLBACK(Proc)), Obj)
						Result = g_signal_connect(G_OBJECT(widget), "configure-event", G_CALLBACK(@ConfigureEventProc), @This)
						#ifndef __USE_GTK2__
							g_signal_connect(widget, "draw", G_CALLBACK(@Control_Draw), Obj)
						#else
							g_signal_connect(widget, "expose-event", G_CALLBACK(@Control_ExposeEvent), Obj)
						#endif
					#endif
					#ifndef __USE_GTK4__
						If GTK_IS_SCROLLED_WINDOW(widget) Then
							g_signal_connect(widget, "size-allocate", G_CALLBACK(@Control_SizeAllocate), Obj)
						End If
					#endif
					'g_signal_connect(widget, "destroy", G_CALLBACK(Control_Destroy), @widget)
				End If
				#ifndef __USE_GTK4__
					If eventboxwidget Then
						Font.Parent = @This
						gtk_widget_set_events(IIf(eventboxwidget, eventboxwidget, widget), _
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
						Result = g_signal_connect(eventboxwidget, "event", IIf(WndProcAddr = 0, G_CALLBACK(@EventProc), G_CALLBACK(Proc)), Obj)
						Result = g_signal_connect(eventboxwidget, "event-after", IIf(WndProcAddr = 0, G_CALLBACK(@EventAfterProc), G_CALLBACK(Proc)), Obj)
						#ifndef __USE_GTK2__
							g_signal_connect(eventboxwidget, "draw", G_CALLBACK(@Control_Draw), Obj)
						#else
							' GtkEventBox paints the theme background after Control_ExposeEvent: BackColor stays
							' only on the app paintable event box (else a theme colored edge stays around the child)
							gtk_widget_set_app_paintable(eventboxwidget, True)
							g_signal_connect(eventboxwidget, "expose-event", G_CALLBACK(@Control_ExposeEvent), Obj)
						#endif
					End If
				#endif
				If scrolledwidget Then
					Result = g_signal_connect(scrolledwidget, "scroll-child", G_CALLBACK(@Control_Scroll), @This)
				End If
				Return Result
			End Function
		#elseif defined(__USE_WINAPI__)
			'A class with this name and another procedure can be left by a copy of the library that is
			'unloaded now (the designer of the IDE frees mff64.dll when its last form is closed, and loads
			'it again at another address): the windows of the class would call a procedure that is not
			'in the memory anymore (VisualFBEditor #894). It is unregistered (this fails while it has windows)
			Private Sub UnregisterStaleClass(ByRef WindowClassName As WString, WndProcAddr As Any Ptr)
				Dim As WNDCLASSEX WcOld
				WcOld.cbSize = SizeOf(WNDCLASSEX)
				If GetClassInfoEx(Instance, WindowClassName, @WcOld) <> 0 AndAlso WcOld.lpfnWndProc <> WndProcAddr Then
					UnregisterClass(WindowClassName, Instance)
				End If
			End Sub

			Private Function Control.RegisterClass(ByRef wClassName As WString, ByRef wClassAncestor As WString = "", WndProcAddr As Any Ptr = 0) As Integer
				Dim As Integer Result
				Dim As WNDCLASSEX Wc
				Dim As Any Ptr ClassProc
				Dim PROC As Function(FWindow As HWND, MSG As UINT, WPARAM As WPARAM, LPARAM As LPARAM) As LRESULT = WndProcAddr
				'The name of the window class (with the prefix of the program, see MFFWindowClassName)
				Dim As WString * 256 WindowClassName = MFFWindowClassName(wClassName)
				Dim As WString * 256 WindowClassAncestor = MFFWindowClassName(wClassAncestor)
				ZeroMemory(@Wc, SizeOf(WNDCLASSEX))
				Wc.cbSize = SizeOf(WNDCLASSEX)
				If wClassAncestor <> "" Then
					If GetClassInfoEx(0, wClassAncestor, @Wc) <> 0 Then
						ClassProc = Wc.lpfnWndProc
						Wc.lpszClassName = @WindowClassName
						If wClassName <> "WebBrowser" Then
							Wc.lpfnWndProc   = IIf(WndProcAddr = 0, @SuperWndProc, PROC)
							Wc.cbWndExtra += 4
						End If
						Wc.hInstance     = Instance
						'If Cursor AndAlso Cursor->Handle Then Wc.hCursor = Cursor->Handle
						UnregisterStaleClass WindowClassName, Wc.lpfnWndProc
						Result = .RegisterClassEx(@Wc)
						If Result Then
							StoreClass WindowClassName, wClassAncestor, ClassProc
						End If
					ElseIf GetClassInfoEx(Instance, WindowClassAncestor, @Wc) <> 0 OrElse GetClassInfoEx(Instance, wClassAncestor, @Wc) <> 0 Then
						ClassProc = GetClassProc(WindowClassAncestor)
						If ClassProc = 0 Then ClassProc = GetClassProc(wClassAncestor)
						'If Cursor AndAlso Cursor->Handle Then Wc.hCursor = Cursor->Handle
						Wc.lpszClassName = @WindowClassName
						Wc.lpfnWndProc   = IIf(WndProcAddr = 0, @DefWndProc, PROC)
						UnregisterStaleClass WindowClassName, Wc.lpfnWndProc
						Result = .RegisterClassEx(@Wc)
						If Result Then
							StoreClass WindowClassName, wClassAncestor, ClassProc
						End If
					Else
						MessageBox NULL, "Unable to register class" & " '" & wClassName & "'", "Control", MB_ICONERROR
					End If
				Else
					UnregisterStaleClass WindowClassName, IIf(WndProcAddr = 0, @DefWndProc, PROC)
					If GetClassInfoEx(Instance, WindowClassName, @Wc) = 0 Then
						Wc.lpszClassName = @WindowClassName
						Wc.lpfnWndProc   = IIf(WndProcAddr = 0, @DefWndProc, PROC)
						Wc.style = CS_DBLCLKS Or CS_HREDRAW Or CS_VREDRAW
						Wc.hInstance     = Instance
						Wc.hCursor       = LoadCursor(NULL, IDC_ARROW)
						Wc.hbrBackground = Cast(HBRUSH, 0)
						Result = .RegisterClassEx(@Wc)
						'Unregistered when the library is unloaded (SysUtils.bas)
						If Result Then StoreClass WindowClassName, "", 0
					End If
				End If
				Return Result
			End Function
		#endif
		
		Private Sub Control.SetMargins(mLeft As Integer, mTop As Integer, mRight As Integer, mBottom As Integer)
			Margins.Left   = mLeft
			Margins.Top    = mTop
			Margins.Right  = mRight
			Margins.Bottom = mBottom
			RequestAlign
		End Sub
		
		#ifdef __USE_GTK__
			' Own minimum size of the control: GtkWidget's get_preferred_* would include the size request
			' set by SetBounds, so the class handler is called directly
			Sub Control.GetMinimumSize(ByRef MinWidth As Integer, ByRef MinHeight As Integer)
				MinWidth = FMinWidth
				MinHeight = FMinHeight
				Dim As GtkWidget Ptr CtrlWidget = IIf(containerwidget, containerwidget, IIf(scrolledwidget, scrolledwidget, IIf(overlaywidget, overlaywidget, IIf(layoutwidget AndAlso gtk_widget_get_parent(layoutwidget) <> widget, layoutwidget, IIf(eventboxwidget, eventboxwidget, widget)))))
				If CtrlWidget = 0 OrElse GTK_IS_WIDGET(CtrlWidget) = 0 Then Exit Sub
				Dim As GtkWidgetClass Ptr WidgetClass = Cast(GtkWidgetClass Ptr, Cast(GTypeInstance Ptr, CtrlWidget)->g_class)
				Dim As gint iMinWidth, iMinHeight
				#ifdef __USE_GTK4__
					' The own minimum size of the widget like in GTK3 (the size request is the minimum size in GTK4,
					' without it an AutoSize parent could not become smaller again)
					Dim As gint iNatural, iRequestWidth, iRequestHeight
					gtk_widget_get_size_request(CtrlWidget, @iRequestWidth, @iRequestHeight)
					If iRequestWidth <> -1 OrElse iRequestHeight <> -1 Then gtk_widget_set_size_request(CtrlWidget, -1, -1)
					gtk_widget_measure(CtrlWidget, GTK_ORIENTATION_HORIZONTAL, -1, @iMinWidth, @iNatural, NULL, NULL)
					gtk_widget_measure(CtrlWidget, GTK_ORIENTATION_VERTICAL, -1, @iMinHeight, @iNatural, NULL, NULL)
					If iRequestWidth <> -1 OrElse iRequestHeight <> -1 Then gtk_widget_set_size_request(CtrlWidget, iRequestWidth, iRequestHeight)
				#elseif defined(__USE_GTK2__)
					Dim As GtkRequisition Requisition
					If WidgetClass->size_request Then
						WidgetClass->size_request(CtrlWidget, @Requisition)
						iMinWidth = Requisition.width
						iMinHeight = Requisition.height
					End If
				#else
					Dim As gint iNatural
					If WidgetClass->get_preferred_width Then WidgetClass->get_preferred_width(CtrlWidget, @iMinWidth, @iNatural)
					If WidgetClass->get_preferred_height Then WidgetClass->get_preferred_height(CtrlWidget, @iMinHeight, @iNatural)
				#endif
				MinWidth = Max(MinWidth, UnScaleX(iMinWidth))
				MinHeight = Max(MinHeight, UnScaleY(iMinHeight))
			End Sub
		#endif

		#if defined(__USE_GTK__) AndAlso Not defined(__USE_GTK2__)
			' The Margins of a HorizontalBox or VerticalBox are the margins of the box, like on Windows: across the box
			' every child has them, along the box only the first child has the left (top) margin and only the last child
			' the right (bottom) margin. Every child had all of them: there were Margins.Top + Margins.Bottom more between
			' the rows of a VerticalBox than its Spacing
			Sub Control.UpdateBoxChildMargins()
				If widget = 0 OrElse GTK_IS_BOX(widget) = 0 Then Exit Sub
				Dim As Boolean Horizontal = gtk_orientable_get_orientation(GTK_ORIENTABLE(widget)) = GTK_ORIENTATION_HORIZONTAL
				Dim As GtkWidget Ptr FirstChild, LastChild, Child
				' The first and the last visible child in the order on the screen
				#ifdef __USE_GTK4__
					Child = gtk_widget_get_first_child(widget)
					Do While Child
						If gtk_widget_get_visible(Child) Then
							If FirstChild = 0 Then FirstChild = Child
							LastChild = Child
						End If
						Child = gtk_widget_get_next_sibling(Child)
					Loop
				#else
					' The children packed at the end are after the ones packed at the start, the first of them is the last one
					Dim As GList Ptr Children = gtk_container_get_children(GTK_CONTAINER(widget)), Item
					Dim As GtkWidget Ptr LastStart, FirstEnd, LastEnd
					Dim As gboolean bExpand, bFill
					Dim As guint iPadding
					Dim As GtkPackType PackType
					Item = Children
					Do While Item
						Child = Item->data
						If gtk_widget_get_visible(Child) Then
							gtk_box_query_child_packing(GTK_BOX(widget), Child, @bExpand, @bFill, @iPadding, @PackType)
							If PackType = GTK_PACK_END Then
								If FirstEnd = 0 Then FirstEnd = Child
								LastEnd = Child
							Else
								If FirstChild = 0 Then FirstChild = Child
								LastStart = Child
							End If
						End If
						Item = Item->next
					Loop
					g_list_free(Children)
					If FirstChild = 0 Then FirstChild = LastEnd
					LastChild = IIf(FirstEnd, FirstEnd, LastStart)
				#endif
				For i As Integer = 0 To ControlCount - 1
					Dim As Control Ptr Ctrl = Controls[i]
					Child = IIf(Ctrl->containerwidget, Ctrl->containerwidget, IIf(Ctrl->scrolledwidget, Ctrl->scrolledwidget, IIf(Ctrl->overlaywidget, Ctrl->overlaywidget, IIf(Ctrl->layoutwidget AndAlso gtk_widget_get_parent(Ctrl->layoutwidget) <> Ctrl->widget, Ctrl->layoutwidget, IIf(Ctrl->eventboxwidget, Ctrl->eventboxwidget, Ctrl->widget)))))
					Do While Child AndAlso gtk_widget_get_parent(Child) <> widget
						Child = gtk_widget_get_parent(Child)
					Loop
					If Child = 0 Then Continue For
					Dim As Integer iLeft = Ctrl->ExtraMargins.Left, iTop = Ctrl->ExtraMargins.Top, iRight = Ctrl->ExtraMargins.Right, iBottom = Ctrl->ExtraMargins.Bottom
					If Horizontal Then
						iTop += Margins.Top: iBottom += Margins.Bottom
						If Child = FirstChild Then iLeft += Margins.Left
						If Child = LastChild Then iRight += Margins.Right
					Else
						iLeft += Margins.Left: iRight += Margins.Right
						If Child = FirstChild Then iTop += Margins.Top
						If Child = LastChild Then iBottom += Margins.Bottom
					End If
					gtk_widget_set_margin_left(Child, ScaleX(iLeft))
					gtk_widget_set_margin_top(Child, ScaleY(iTop))
					gtk_widget_set_margin_right(Child, ScaleX(iRight))
					gtk_widget_set_margin_bottom(Child, ScaleY(iBottom))
				Next
			End Sub
		#endif

		Sub Control.GetMax(ByRef MaxWidth As Integer, ByRef MaxHeight As Integer, bAutoSize As Boolean)
			MaxWidth = 0
			MaxHeight = 0
			For i As Integer = 0 To ControlCount - 1
				With *Controls[i]
					If .FVisible Then
						#ifdef __USE_GTK__
							' Positions of aligned controls were just set by RequestAlign, the allocation (Left/Top)
							' is updated only by the next GTK layout pass. A stale position (e.g. from the designer)
							' would change the AutoSize height on every draw and the controls would flicker
							Dim As Boolean bAligned = .Align <> DockStyle.alNone OrElse ClassName = "VerticalBox" OrElse ClassName = "HorizontalBox"
							Dim As Integer iLeft = IIf(bAligned, .FLeft, .Left), iTop = IIf(bAligned, .FTop, .Top)
							Dim As Integer iWidth = .Width, iHeight = .Height
							' For AutoSize the height which this control gives to alClient, alLeft and alRight children
							' must not count: the allocation is one layout pass late, so the AutoSize height would switch
							' between two values forever. The own minimum height of the child counts
							If bAutoSize AndAlso bAligned AndAlso GTK_IS_WINDOW(widget) = 0 AndAlso Not (.FAutoSize AndAlso .ControlCount > 0) Then
								If .Align = DockStyle.alLeft OrElse .Align = DockStyle.alRight OrElse .Align = DockStyle.alClient OrElse (.Align = DockStyle.alNone AndAlso ClassName = "HorizontalBox") Then
									Dim As Integer iMinWidth, iMinHeight
									.GetMinimumSize iMinWidth, iMinHeight
									iHeight = Max(iMinHeight, .Constraints.Height)
								End If
							End If
							If MaxWidth < iLeft + iWidth + .ExtraMargins.Right Then MaxWidth = iLeft + iWidth + .ExtraMargins.Right
							If MaxHeight < iTop + iHeight + .ExtraMargins.Bottom Then MaxHeight = iTop + iHeight + .ExtraMargins.Bottom
						#else
							If MaxWidth < .Left + .Width + .ExtraMargins.Right Then MaxWidth = .Left + .Width + .ExtraMargins.Right
							If MaxHeight < .Top + .Height + .ExtraMargins.Bottom Then MaxHeight = .Top + .Height + .ExtraMargins.Bottom
						#endif
					End If
				End With
			Next
			MaxWidth += Margins.Right
			MaxHeight += Margins.Bottom
		End Sub
		
		#ifdef __USE_WINAPI__
			Private Sub DpiAlignFlush
				' Parents first: a layout of a parent resizes its children, which lay out their own
				'children by WM_SIZE, so most of the requests of the children are already done then
				Do While DpiPendingCount > 0
					Dim As Integer iBest, iBestDepth = &h7FFFFFFF
					For i As Integer = 0 To DpiPendingCount - 1
						Dim As Integer iDepth
						Dim As Control Ptr Ctrl = DpiPending[i]
						Do While Ctrl->Parent
							iDepth += 1
							Ctrl = Ctrl->Parent
						Loop
						If iDepth < iBestDepth Then iBestDepth = iDepth: iBest = i
					Next
					Dim As Control Ptr Ctrl = DpiPending[iBest]
					DpiPendingCount -= 1
					DpiPending[iBest] = DpiPending[DpiPendingCount]
					If Ctrl->Handle Then Ctrl->RequestAlign
				Loop
				_Deallocate(DpiPending)
				DpiPending = 0
			End Sub
		#endif

		Private Sub Control.RequestAlign(iClientWidth As Integer = -1, iClientHeight As Integer = -1, bInDraw As Boolean = False, bWithoutControl As Control Ptr = 0)
			#ifdef __USE_WINAPI__
				' A request of a rescale (no given client size, not a part of a running layout) is
				'only noted: the outermost rescale lays out every noted container once at its end
				If CBool(DpiPass > 0) AndAlso CBool(iClientWidth = -1) AndAlso CBool(iClientHeight = -1) AndAlso Not bInDraw Then
					For i As Integer = 0 To DpiPendingCount - 1
						If DpiPending[i] = @This Then Exit Sub
					Next
					DpiPendingCount += 1
					DpiPending = _Reallocate(DpiPending, DpiPendingCount * SizeOf(Any Ptr))
					DpiPending[DpiPendingCount - 1] = @This
					Exit Sub
				End If
				' One layout pass moves every docked and anchored control. Letting each move
				' repaint its control shows a half finished layout and is by far the most
				' expensive part of the pass, so the pass is batched and the container is
				' repainted once when the outermost pass ends
				Dim As Integer iSavedAlignLock = AlignLock
				' A pass collects the moves of the children of this control in one DeferWindowPos
				' batch. A batch takes only windows of one parent: a nested pass of another
				' container (a child container resized by this one) opens a batch of its own
				Dim As HDWP hSavedDefer = AlignDefer
				Dim As HWND hSavedDeferParent = AlignDeferParent
				Dim As Boolean bOwnDefer = (FHandle <> 0) AndAlso (AlignDefer = 0 OrElse AlignDeferParent <> FHandle)
				AlignLock = iSavedAlignLock + 1
				If iSavedAlignLock = 0 Then AlignClear
				If bOwnDefer Then
					AlignDefer = BeginDeferWindowPos(Max(8, ControlCount))
					AlignDeferParent = FHandle
				End If
				RequestAlignCore iClientWidth, iClientHeight, bInDraw, bWithoutControl
				If bOwnDefer Then
					' Cleared before the batch is applied: the WM_SIZE messages it sends run
					'nested passes which must start a batch of their own
					Dim As HDWP hDefer = AlignDefer
					AlignDefer = 0
					AlignDeferParent = 0
					If hDefer Then EndDeferWindowPos(hDefer)
					AlignDefer = hSavedDefer
					AlignDeferParent = hSavedDeferParent
				End If
				AlignLock = iSavedAlignLock
				If iSavedAlignLock = 0 Then AlignRedraw FHandle
			#else
				RequestAlignCore iClientWidth, iClientHeight, bInDraw, bWithoutControl
			#endif
		End Sub
		
		Private Sub Control.RequestAlignCore(iClientWidth As Integer = -1, iClientHeight As Integer = -1, bInDraw As Boolean = False, bWithoutControl As Control Ptr = 0)
			#ifdef __USE_GTK__
				If GTK_IS_NOTEBOOK(widget) Then
					For i As Integer = 0 To ControlCount - 1
						'Controls[i]->Width = FWidth 'gtk_widget_get_allocated_width(widget) - 30
						'Controls[i]->Height = FHeight 'gtk_widget_get_allocated_height(widget) - 25
						Controls[i]->RequestAlign
					Next i
					Exit Sub
				End If
				If bInDraw = False Then
					AllocatedWidth = 0
					AllocatedHeight = 0
					#ifdef __USE_GTK4__
						' GTK4 aligns in Control_SizeAllocate, which runs only if the size changed
						If layoutwidget Then gtk4compat_queue_size_callback(layoutwidget)
					#endif
					Exit Sub
				End If
				#ifndef __USE_GTK2__
					' A child was shown or hidden: the first and the last child can be others
					If GTK_IS_BOX(widget) Then UpdateBoxChildMargins
				#endif
			#endif
			Dim As Control Ptr Ptr ListLeft, ListRight, ListTop, ListBottom, ListClient
			Dim As Integer i,LeftCount = 0, RightCount = 0, TopCount = 0, BottomCount = 0, ClientCount = 0
			Dim As Integer tTop, bTop, lLeft, rLeft
			Dim As Integer aLeft, aTop, aWidth, aHeight
			If iClientWidth = -1 Then iClientWidth = ClientWidth
			If iClientHeight = -1 Then iClientHeight = ClientHeight
			#ifdef __USE_GTK__
				' The children of a GroupBox (GtkFrame) are moved 20 up (Component.Move), because their positions count from
				' the top of the frame, its caption included, like on Windows. The client height is the one of the area under
				' the caption: without the caption the controls aligned to the bottom were 20 too high and an AutoSize
				' GroupBox was 20 too high, with an empty space under its controls
				If widget AndAlso GTK_IS_FRAME(widget) AndAlso iClientHeight > 0 Then iClientHeight += 20
			#endif
			'If ClassName = "ScrollControl" Then iClientWidth = Width: iClientHeight = Height
			If iClientWidth <= 0 OrElse iClientHeight <= 0 Then Exit Sub
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				Scope
					Dim As Message msg
					msg.Msg = CM_SIZE
					msg.wParam = iClientWidth
					msg.lParam = iClientHeight
					ProcessMessage(msg)
				End Scope
			#endif
			lLeft = Margins.Left
			rLeft = iClientWidth - Margins.Right
			tTop  = Margins.Top
			bTop  = iClientHeight - Margins.Bottom
			'Every control goes into at most one of the lists: allocate the worst case once
			'instead of reallocating on every control of the pass
			If ControlCount > 0 Then
				Dim As Integer iCapacity = ControlCount * SizeOf(Control Ptr)
				ListLeft   = _Allocate(iCapacity)
				ListRight  = _Allocate(iCapacity)
				ListTop    = _Allocate(iCapacity)
				ListBottom = _Allocate(iCapacity)
				ListClient = _Allocate(iCapacity)
			End If
			If ControlCount <> 0 Then
				#ifdef __USE_GTK__
					If rLeft <= 1 And bTop <= 1 Then
						Exit Sub
					End If
					If layoutwidget Then
						'gtk_layout_set_size(gtk_layout(layoutwidget), rLeft, bTop)
						'gtk_widget_set_size_request(layoutwidget, Max(0, rLeft), Max(0, tTop))
					ElseIf fixedwidget Then
						'gtk_widget_set_size_request(fixedwidget, Max(0, rLeft), Max(0, tTop))
					End If
					'If FMenu AndAlso FMenu->widget Then
					'	tTop = gtk_widget_get_allocated_height(FMenu->widget)
					'	gtk_widget_set_size_request(FMenu->widget, Max(0, rLeft), Max(0, tTop))
					'End If
					'If fixedwidget Then
					'	gtk_widget_set_size_request(fixedwidget, Max(0, rLeft), Max(0, bTop))
					'End If
				#endif
				'This.UpdateLock
				'#ifdef __USE_GTK__
				'	Dim bNotPainted As Boolean
				'	For i = 0 To ControlCount - 1
				'		If Controls[i]->FAutoSize Then
				'			If Controls[i]->AllocatedWidth = 0 AndAlso Controls[i]->AllocatedHeight = 0 Then
				'				Controls[i]->Repaint
				'				bNotPainted = True
				'			End If
				'		End If
				'	Next
				'	If bNotPainted Then
				'		AllocatedWidth = 0
				'		AllocatedHeight = 0
				'		Repaint
				'		'If FAutoSize AndAlso This.Parent Then
				'			This.Parent->AllocatedWidth = 0
				'			This.Parent->AllocatedHeight = 0
				'		'	This.Parent->Repaint
				'		'End If
				'		Exit Sub
				'	End If
				'#endif
				' The anchored children are scaled against the current size of this control:
				' read it once, the getters go through GetWindowRect for every control
				Dim As Boolean bAnchored
				For i = 0 To ControlCount - 1
					With *Controls[i]
						If Cast(Integer, .Anchor.Left) + Cast(Integer, .Anchor.Right) + Cast(Integer, .Anchor.Top) + Cast(Integer, .Anchor.Bottom) <> 0 Then
							bAnchored = True
							Exit For
						End If
					End With
				Next i
				If bAnchored Then
					This.FWidth = This.Width
					This.FHeight = This.Height
					#ifdef __USE_JNI__
						'The controls are in the layout of the form (without the title bar)
						If layoutview Then This.FWidth = iClientWidth: This.FHeight = iClientHeight
					#endif
				End If
				For i = 0 To ControlCount - 1
					'If Controls[i]->Handle = 0 Then Continue For
					Select Case Controls[i]->Align
					Case 1'alLeft
						LeftCount += 1
						ListLeft[LeftCount - 1] = Controls[i]
					Case 2'alRight
						RightCount += 1
						ListRight[RightCount - 1] = Controls[i]
					Case 3'alTop
						TopCount += 1
						ListTop[TopCount - 1] = Controls[i]
					Case 4'alBottom
						BottomCount += 1
						ListBottom[BottomCount - 1] = Controls[i]
					Case 5'alClient
						ClientCount += 1
						ListClient[ClientCount - 1] = Controls[i]
					Case Else
						If ClassName = "VerticalBox" Then
							TopCount += 1
							ListTop[TopCount - 1] = Controls[i]
						ElseIf ClassName = "HorizontalBox" Then
							LeftCount += 1
							ListLeft[LeftCount - 1] = Controls[i]
						ElseIf ClassName = "PagePanel" AndAlso Controls[i]->Name <> "PagePanel_NumericUpDownControl" Then
							ClientCount += 1
							ListClient[ClientCount - 1] = Controls[i]
						End If
					End Select
					With *Controls[i]
						If Cast(Integer, .Anchor.Left) + Cast(Integer, .Anchor.Right) + Cast(Integer, .Anchor.Top) + Cast(Integer, .Anchor.Bottom) <> 0 Then
							#ifdef __USE_GTK__
								If CInt(.FVisible) Then
							#else
								If CInt(.FVisible) AndAlso CInt(.Handle) Then
							#endif
								aLeft = .FLeft: aTop = .FTop: aWidth = .FWidth: aHeight = .FHeight
								If .Anchor.Left <> asNone Then
									If .Anchor.Left = asAnchorProportional Then aLeft = This.FWidth / .FAnchoredParentWidth * .FAnchoredLeft
									If .Anchor.Right <> asNone Then aWidth = This.FWidth - aLeft - IIf(.Anchor.Right = asAnchor, .FAnchoredRight, This.FWidth / .FAnchoredParentWidth * .FAnchoredRight)
								ElseIf .Anchor.Right <> asNone Then
									aLeft = This.FWidth - .FWidth - IIf(.Anchor.Right = asAnchor, .FAnchoredRight, This.FWidth / .FAnchoredParentWidth * .FAnchoredRight)
								End If
								If .Anchor.Top <> asNone Then
									If .Anchor.Top = asAnchorProportional Then aTop = This.FHeight / .FAnchoredParentHeight * .FAnchoredTop
									If .Anchor.Bottom <> asNone Then aHeight = This.FHeight - aTop - IIf(.Anchor.Bottom = asAnchor, .FAnchoredBottom, This.FHeight / .FAnchoredParentHeight * .FAnchoredBottom)
								ElseIf .Anchor.Bottom <> asNone Then
									aTop = This.FHeight - .FHeight - IIf(.Anchor.Bottom = asAnchor, .FAnchoredBottom, This.FHeight / .FAnchoredParentHeight * .FAnchoredBottom)
								End If
								If bWithoutControl <> Controls[i] Then .SetBounds(aLeft, aTop, aWidth, aHeight)
							End If
						End If
					End With
					'Select Case Controls[i]->Align
					'Case 0 'None
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_BASELINE)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_BASELINE)
					'Case 1 'Left
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_START)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_FILL)
					'Case 2 'Right
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_END)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_FILL)
					'Case 3 'Top
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_FILL)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_START)
					'Case 4 'Bottom
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_FILL)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_END)
					'Case 5 'Client
					'	gtk_widget_set_halign(Controls[i]->widget, GTK_ALIGN_FILL)
					'	gtk_widget_set_valign(Controls[i]->widget, GTK_ALIGN_FILL)
					'End Select
				Next i
				'#IfDef __USE_GTK__
				'#Else
				'?ClassName, rLeft, bTop
				For i = 0 To TopCount -1
					With *ListTop[i]
						If .FVisible Then
							#ifdef __USE_GTK__
								' Not IIf(..., .FHeight, .Height): with -gen gas64 this IIf inside the sum gave a garbage tTop,
								' then the alLeft/alRight/alClient controls got a negative height and were not moved
								Dim As Integer iTopHeight
								If bWithoutControl = ListTop[i] Then iTopHeight = .FHeight Else iTopHeight = .Height
								tTop += .ExtraMargins.Top + iTopHeight + .ExtraMargins.Bottom + IIf(i = 0, 0, FVerticalSpacing)
							#else
								tTop += .ExtraMargins.Top + .Height + .ExtraMargins.Bottom + IIf(i = 0, 0, FVerticalSpacing)
							#endif
							#ifdef __USE_GTK__
								If GTK_IS_BOX(.widget) Then
									.RequestAlign rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, .Height, True, bWithoutControl
								End If
							#endif
							If bWithoutControl <> ListTop[i] Then .SetBounds(lLeft + .ExtraMargins.Left, tTop - .Height - .ExtraMargins.Bottom, rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, .Height)
						End If
					End With
				Next i
				'bTop = ClientHeight
				For i = 0 To BottomCount -1
					With *ListBottom[i]
						If .FVisible Then
							bTop -= .ExtraMargins.Top + .Height + .ExtraMargins.Bottom - IIf(i = 0, 0, FVerticalSpacing)
							#ifdef __USE_GTK__
								If GTK_IS_BOX(.widget) Then
									.RequestAlign rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, .Height, True, bWithoutControl
								End If
							#endif
							If bWithoutControl <> ListBottom[i] Then .SetBounds(lLeft + .ExtraMargins.Left, bTop + .ExtraMargins.Top, rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, .Height)
						End If
					End With
				Next i
				'lLeft = 0
				For i = 0 To LeftCount -1
					With *ListLeft[i]
						If .FVisible Then
							lLeft += .ExtraMargins.Left + .Width + .ExtraMargins.Right + IIf(i = 0, 0, FHorizontalSpacing)
							#ifdef __USE_GTK__
								If GTK_IS_BOX(.widget) Then
									.RequestAlign .Width, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom, True, bWithoutControl
								End If
							#endif
							If bWithoutControl <> ListLeft[i] Then .SetBounds(lLeft - .Width - .ExtraMargins.Right, tTop + .ExtraMargins.Top, .Width, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom)
						End If
					End With
				Next i
				'rLeft = ClientWidth
				For i = 0 To RightCount -1
					With *ListRight[i]
						If .FVisible Then
							rLeft -= .ExtraMargins.Left + .Width + .ExtraMargins.Right - IIf(i = 0, 0, FHorizontalSpacing)
							#ifdef __USE_GTK__
								If GTK_IS_BOX(.widget) Then
									.RequestAlign .Width, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom, True, bWithoutControl
								End If
							#endif
							If bWithoutControl <> ListRight[i] Then .SetBounds(rLeft + .ExtraMargins.Left, tTop + .ExtraMargins.Top, .Width, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom)
						End If
					End With
				Next i
				For i = 0 To ClientCount - 1
					With *ListClient[i]
						#ifdef __USE_GTK__
							If GTK_IS_BOX(.widget) Then
								.RequestAlign rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom, True, bWithoutControl
							End If
						#endif
						'If .FVisible Then
						If bWithoutControl <> ListClient[i] Then .SetBounds(lLeft + .ExtraMargins.Left, tTop + .ExtraMargins.Top, rLeft - lLeft - .ExtraMargins.Left - .ExtraMargins.Right, bTop - tTop - .ExtraMargins.Top - .ExtraMargins.Bottom)
						'End If
					End With
				Next i
			End If
			If FAutoSize AndAlso ControlCount <> 0 Then
				Dim As Integer MaxWidth, MaxHeight

				GetMax MaxWidth, MaxHeight, True

				#ifdef __USE_GTK__
					If GTK_IS_BOX(widget) Then
						' The height of an alClient, alLeft or alRight box is given by its parent: making it smaller
						' here aligned the parent again, which gave the box its height back, on every draw
						If FAlign = DockStyle.alClient OrElse FAlign = DockStyle.alLeft OrElse FAlign = DockStyle.alRight Then
						ElseIf Height > MaxHeight + Height - iClientHeight Then
							If MaxHeight + Height - iClientHeight <> 0 Then
								Height = MaxHeight + Height - iClientHeight
								#ifndef __USE_GTK2__
									If Parent Then Parent->RequestAlign
								#endif
							End If
						End If
					ElseIf GTK_IS_WINDOW(widget) Then
						If Height <> MaxHeight + Height - iClientHeight OrElse Width <> MaxWidth + Width - iClientWidth  Then
							If MaxHeight + Height - iClientHeight <> 0 AndAlso MaxWidth + Width - iClientWidth <> 0 Then
								Move FLeft, FTop, MaxWidth + Width - iClientWidth, MaxHeight + Height - iClientHeight
								#ifndef __USE_GTK2__
									If Parent Then Parent->RequestAlign
								#endif
							End If
						End If
					Else
						If Height <> MaxHeight + Height - iClientHeight Then
							If MaxHeight + Height - iClientHeight <> 0 Then
								Height = MaxHeight + Height - iClientHeight
								#ifndef __USE_GTK2__
									If Parent Then Parent->RequestAlign
								#endif
							End If
						End If
					End If
				#else
					If Height <> MaxHeight + Height - iClientHeight OrElse Width <> MaxWidth + Width - iClientWidth  Then
						If MaxHeight + Height - iClientHeight <> 0 AndAlso MaxWidth + Width - iClientWidth <> 0 Then
							Move FLeft, FTop, MaxWidth + Width - iClientWidth, MaxHeight + Height - iClientHeight
						End If
					End If
				#endif
			End If
			#ifdef __USE_GTK2__
				If GTK_IS_SCROLLED_WINDOW(widget) = 1 AndAlso layoutwidget <> 0 Then
					Dim As Integer MaxWidth, MaxHeight
					GetMax MaxWidth, MaxHeight
					gtk_widget_set_size_request(layoutwidget, MaxWidth, MaxHeight)
				End If
			#endif
			#ifdef __USE_GTK__
				If FClient Then
					gtk_layout_move(GTK_LAYOUT(layoutwidget), FClient, lLeft, tTop)
					gtk_widget_set_size_request(FClient, Max(0, rLeft - lLeft), Max(0, bTop - tTop))
				End If
			#elseif defined(__USE_WINAPI__)
				If FClient Then
					FClientX = lLeft: FClientY = tTop: FClientW = Max(0, rLeft - lLeft): FClientH = Max(0, bTop - tTop)
					MoveWindow FClient, ScaleX(FClientX), ScaleY(FClientY), ScaleX(FClientW), ScaleY(FClientH), True
				End If
			#elseif defined(__USE_WASM__)
				'If FClient Then
				'	FClientX = lLeft: FClientY = tTop: FClientW = Max(0, rLeft - lLeft): FClientH = Max(0, bTop - tTop)
				'	MoveWindow FClient, ScaleX(FClientX), ScaleY(FClientY), ScaleX(FClientW), ScaleY(FClientH), True
				'End If
			#endif
			'#EndIf
			If ListLeft   Then _Deallocate( ListLeft)
			If ListRight  Then _Deallocate( ListRight)
			If ListTop    Then _Deallocate( ListTop)
			If ListBottom Then _Deallocate( ListBottom)
			If ListClient Then _Deallocate( ListClient)
			'This.UpdateUnLock
		End Sub
		
		Private Sub Control.ClientToScreen(ByRef P As My.Sys.Drawing.Point)
			#ifdef __USE_WINAPI__
				If FHandle Then .ClientToScreen FHandle, Cast(..Point Ptr, @P)
			#elseif defined(__USE_GTK__) AndAlso Not defined(__USE_GTK4__)
				'GTK: the origin of the widget's GdkWindow on the screen plus the
				'client point (the widgets carry their own window in GTK3).
				If widget Then
					Dim As gint OriginX = 0, OriginY = 0
					Dim As GdkWindow Ptr WidgetWin = gtk_widget_get_window(widget)
					If WidgetWin <> 0 Then gdk_window_get_origin(WidgetWin, @OriginX, @OriginY)
					P.X += OriginX
					P.Y += OriginY
				End If
			#endif
			'The Web and Android: the popups place themselves relative to the host.
		End Sub
		
		Private Sub Control.ScreenToClient(ByRef P As My.Sys.Drawing.Point)
			#ifdef __USE_WINAPI__
				If FHandle Then .ScreenToClient FHandle, Cast(..Point Ptr, @P)
			#elseif defined(__USE_GTK__) AndAlso Not defined(__USE_GTK4__)
				'GTK: mirror of ClientToScreen (see there).
				If widget Then
					Dim As gint OriginX = 0, OriginY = 0
					Dim As GdkWindow Ptr WidgetWin = gtk_widget_get_window(widget)
					If WidgetWin <> 0 Then gdk_window_get_origin(WidgetWin, @OriginX, @OriginY)
					P.X -= OriginX
					P.Y -= OriginY
				End If
			#endif
		End Sub
		
		Private Sub Control.Invalidate(ByVal iRect As Any Ptr = 0, ByVal bErase As Boolean = True)
			#ifdef __USE_WINAPI__
				If FHandle Then
					If iRect = 0 Then
						InvalidateRect(FHandle, 0, bErase)
					Else
						InvalidateRect(FHandle, Cast(Rect Ptr, iRect), bErase)
					End If
				End If
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				Repaint
			#endif
		End Sub
		
		Private Sub Control.Repaint
			#ifdef __USE_GTK__
				If GTK_IS_WIDGET(widget) Then gtk_widget_queue_draw(widget)
			#elseif defined(__USE_WINAPI__)
				If FHandle Then
					ApplyCornerRadiiRegion
					RedrawWindow FHandle, 0, 0, RDW_INVALIDATE Or RDW_ALLCHILDREN
					Update
				End If
			#elseif defined(__USE_WASM__)
				PaintCanvas
			#elseif defined(__USE_JNI__)
				If layoutview Then
					CanvasRepaint(layoutview)
				ElseIf FHandle Then
					CanvasRepaint(FHandle)
				End If
			#elseif defined(__USE_APPLE__)
				If FHandle Then mffViewRepaint(FHandle)
			#endif
		End Sub
		
		'Self + every descendant repaints. The one call a host needs after a
		'GLOBAL theme flip (App.DarkMode = ...): every control resolves its
		'colours at paint time, so a full-tree repaint re-themes everything -
		'owner-drawn chrome and native WM_CTLCOLOR surfaces alike. Repaint
		'covers the children on Windows (RDW_ALLCHILDREN) but not on GTK, and
		'a host should not have to know that.
		Private Sub Control.RefreshAll
			#ifdef __USE_GTK__
				Repaint
				For i As Integer = 0 To ControlCount - 1
					Controls[i]->RefreshAll()
				Next i
			#else
				Repaint
			#endif
		End Sub


		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Private Sub Control.PaintCanvas()
				If FHandle = 0 OrElse FPainting Then Exit Sub
				FPainting = True
				'Android: a Form is drawn in its layout (its handle is the Activity)
				#ifdef __USE_JNI__
					Dim As Any Ptr PaintView = IIf(layoutview, Cast(Any Ptr, layoutview), Cast(Any Ptr, FHandle))
				#else
					Dim As Any Ptr PaintView = FHandle
				#endif
				CanvasBegin(PaintView)
				Canvas.SetHandle PaintView
				Dim As Message msg
				msg.Sender = @This
				msg.Msg = CM_PAINT
				DispatchControlMessage(@This, msg)
				If (Not msg.Handled) AndAlso OnPaint <> 0 Then OnPaint(*Designer, This, Canvas)
				Canvas.UnSetHandle
				CanvasEnd(PaintView)
				FPainting = False
			End Sub
		#endif
		
		Private Sub Control.Update
			#ifdef __USE_GTK__
				If GTK_IS_WIDGET(widget) Then gtk_widget_queue_draw(widget)
			#elseif defined(__USE_WINAPI__)
				If FHandle Then UpdateWindow FHandle
			#endif
		End Sub
		
		Private Sub Control.UpdateLock
			#ifdef __USE_WINAPI__
				If FHandle Then LockWindowUpdate FHandle
			#endif
		End Sub
		
		Private Sub Control.UpdateUnLock
			#ifdef __USE_WINAPI__
				If FHandle Then LockWindowUpdate 0
			#endif
		End Sub
		
		Private Sub Control.SetFocus
			#ifdef __USE_GTK__
				If widget Then gtk_widget_grab_focus(widget)
			#elseif defined(__USE_WINAPI__)
				If FHandle Then .SetFocus FHandle
			#elseif defined(__USE_WASM__)
				If FHandle Then ElementSetFocus(FHandle)
			#elseif defined(__USE_JNI__)
				If env <> 0 AndAlso FHandle <> 0 Then (*env)->CallBooleanMethod(env, IIf(layoutview, layoutview, FHandle), GetMethodID("android/view/View", "requestFocus", "()Z"))
			#elseif defined(__USE_APPLE__)
				If FHandle Then mffViewSetFocus(FHandle)
			#endif
		End Sub
		
		Private Sub Control.BringToFront
			#ifdef __USE_GTK__
				If This.Parent AndAlso This.Parent->layoutwidget Then
					Dim As Integer iLeft = This.Left, iTop = This.Top
					Dim As GtkWidget Ptr CtrlWidget = widget
					Select Case gtk_widget_get_parent(CtrlWidget)
					Case containerwidget, scrolledwidget, overlaywidget, layoutwidget, eventboxwidget
						CtrlWidget = gtk_widget_get_parent(CtrlWidget)
					End Select
					g_object_ref(CtrlWidget)
					gtk_container_remove(GTK_CONTAINER(This.Parent->layoutwidget), CtrlWidget)
					gtk_layout_put(GTK_LAYOUT(This.Parent->layoutwidget), CtrlWidget, iLeft, iTop)
				End If
			#elseif defined(__USE_WINAPI__)
				If FHandle Then SetWindowPos FHandle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE Or SWP_NOSIZE 'BringWindowToTop Handle
			#elseif defined(__USE_WASM__)
				If FHandle Then ElementZOrder(FHandle, 1)
			#elseif defined(__USE_JNI__)
				'The last child of the layout is drawn over the others (the dots of the designer over the form)
				If FHandle Then ViewZOrder(FHandle, 1)
			#elseif defined(__USE_APPLE__)
				If FHandle AndAlso *FClassName <> "Form" Then mffViewZOrder(FHandle, 1)
			#endif
		End Sub
		
		Private Sub Control.SendToBack
			#ifdef __USE_GTK__
				If This.Parent AndAlso This.Parent->layoutwidget Then
					Dim As Integer iLeft, iTop
					Dim As GtkWidget Ptr CtrlWidget
					For i As Integer = 0 To This.Parent->ControlCount - 1
						If widget <> This.Parent->Controls[i]->widget Then
							CtrlWidget = This.Parent->Controls[i]->widget
							Select Case gtk_widget_get_parent(CtrlWidget)
							Case This.Parent->Controls[i]->containerwidget, This.Parent->Controls[i]->scrolledwidget, This.Parent->Controls[i]->overlaywidget, This.Parent->Controls[i]->layoutwidget AndAlso gtk_widget_get_parent(This.Parent->Controls[i]->layoutwidget) <> This.Parent->Controls[i]->widget, This.Parent->Controls[i]->eventboxwidget
								CtrlWidget = gtk_widget_get_parent(CtrlWidget)
							End Select
							iLeft = This.Parent->Controls[i]->Left
							iTop = This.Parent->Controls[i]->Top
							g_object_ref(CtrlWidget)
							gtk_container_remove(GTK_CONTAINER(This.Parent->layoutwidget), CtrlWidget)
							gtk_layout_put(GTK_LAYOUT(This.Parent->layoutwidget), CtrlWidget, iLeft, iTop)
						End If
					Next
				End If
			#elseif defined(__USE_WINAPI__)
				If FHandle Then SetWindowPos FHandle, HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE Or SWP_NOSIZE
			#elseif defined(__USE_WASM__)
				If FHandle Then ElementZOrder(FHandle, 0)
			#elseif defined(__USE_JNI__)
				If FHandle Then ViewZOrder(FHandle, 0)
			#elseif defined(__USE_APPLE__)
				If FHandle AndAlso *FClassName <> "Form" Then mffViewZOrder(FHandle, 0)
			#endif
		End Sub
		
		#ifdef __USE_WINAPI__
			Private Sub Control.AllocateHint
				If FHandle Then
					If ToolTipHandle Then DestroyWindow ToolTipHandle
					ToolTipHandle = CreateWindowEx(0, TOOLTIPS_CLASS, "", TTS_ALWAYSTIP Or WS_POPUP, 0, 0, 0, 0, FHandle, NULL, GetModuleHandle(NULL), NULL)
					FToolInfo.cbSize=SizeOf(TOOLINFO)
					FToolInfo.uFlags   = TTF_IDISHWND Or TTF_SUBCLASS
					SendMessage(ToolTipHandle, TTM_SETDELAYTIME, TTDT_INITIAL, 100)
					If FParent Then FToolInfo.hwnd = FParent->Handle
					FToolInfo.hinst    = GetModuleHandle(NULL)
					FToolInfo.uId      = Cast(Integer, FHandle)
					FToolInfo.lpszText = FHint
					SendMessage(ToolTipHandle, TTM_ADDTOOL, 0, CInt(@FToolInfo))
				End If
			End Sub
		#endif
		
		Private Sub Control.Add(Ctrl As Control Ptr, Index As Integer = -1)
			'On Error Goto ErrorHandler
			If Ctrl Then
				Dim As Control Ptr FSaveParent = Ctrl->Parent
				Ctrl->FParent = @This
				Ctrl->xdpi = This.xdpi
				Ctrl->ydpi = This.ydpi
				FControlCount += 1
				Controls = _Reallocate(Controls, SizeOf(Control Ptr)*FControlCount)
				If Index = -1 Then
					Controls[FControlCount - 1] = Ctrl
				Else
					For i As Integer = Index To FControlCount - 2
						Controls[i + 1] = Controls[i]
					Next
					Controls[Index] = Ctrl
				End If
				#ifdef __USE_GTK__
					' Not every control calls RegisterClass on GTK (e.g. ProgressBar), but every placed control
					' comes here: its widgets will be destroyed together with the parent
					Ctrl->SetWeakWidgetPointers True
					Dim As Integer FrameTop
					Dim As Boolean bAdded
					'If Not FDesignMode Then
					If widget AndAlso GTK_IS_FRAME(widget) Then FrameTop = 20
					'End If
					Dim As GtkWidget Ptr Ctrlwidget = IIf(Ctrl->containerwidget, Ctrl->containerwidget, IIf(Ctrl->scrolledwidget, Ctrl->scrolledwidget, IIf(Ctrl->overlaywidget, Ctrl->overlaywidget, IIf(Ctrl->layoutwidget AndAlso gtk_widget_get_parent(Ctrl->layoutwidget) <> Ctrl->widget, Ctrl->layoutwidget, IIf(Ctrl->eventboxwidget, Ctrl->eventboxwidget, Ctrl->widget)))))
					If GTK_IS_WIDGET(Ctrlwidget) = 0 AndAlso Ctrl->widget = 0 AndAlso widget <> 0 Then
						'A child added after the parent's widgets exist (a late embed,
						'like the NumericUpDownEx editor created in HandleIsAllocated):
						'make its widgets NOW, then place them - the WinAPI branch
						'below does the same with Ctrl->CreateWnd.
						Ctrl->CreateWnd
						Ctrlwidget = IIf(Ctrl->containerwidget, Ctrl->containerwidget, IIf(Ctrl->scrolledwidget, Ctrl->scrolledwidget, IIf(Ctrl->overlaywidget, Ctrl->overlaywidget, IIf(Ctrl->layoutwidget AndAlso gtk_widget_get_parent(Ctrl->layoutwidget) <> Ctrl->widget, Ctrl->layoutwidget, IIf(Ctrl->eventboxwidget, Ctrl->eventboxwidget, Ctrl->widget)))))
					End If
					If GTK_IS_WIDGET(Ctrlwidget) AndAlso Not GTK_IS_WINDOW(Ctrlwidget) Then
						If layoutwidget Then
							If gtk_widget_get_parent(Ctrlwidget) <> 0 Then gtk_widget_unparent(Ctrlwidget)
							gtk_layout_put(GTK_LAYOUT(layoutwidget), Ctrlwidget, ScaleX(Ctrl->FLeft), ScaleY(Ctrl->FTop - FrameTop))
							bAdded = True
						ElseIf fixedwidget Then
							If gtk_widget_get_parent(Ctrlwidget) <> 0 Then gtk_widget_unparent(Ctrlwidget)
							gtk_fixed_put(GTK_FIXED(fixedwidget), Ctrlwidget, ScaleX(Ctrl->FLeft), ScaleY(Ctrl->FTop - FrameTop))
							bAdded = True
							#ifndef __USE_GTK2__
							ElseIf GTK_IS_STACK(widget) Then
								If gtk_widget_get_parent(Ctrlwidget) <> 0 Then gtk_widget_unparent(Ctrlwidget)
								#ifndef __USE_GTK2__
									gtk_widget_set_margin_left(Ctrlwidget, ScaleX(Margins.Left + Ctrl->ExtraMargins.Left))
									gtk_widget_set_margin_top(Ctrlwidget, ScaleY(Margins.Top + Ctrl->ExtraMargins.Top))
									gtk_widget_set_margin_right(Ctrlwidget, ScaleX(Margins.Right + Ctrl->ExtraMargins.Right))
									gtk_widget_set_margin_bottom(Ctrlwidget, ScaleY(Margins.Bottom + Ctrl->ExtraMargins.Bottom))
								#endif
								gtk_container_add(GTK_CONTAINER(widget), Ctrlwidget)
							#endif
						ElseIf GTK_IS_TEXT_VIEW(widget) Then
							If gtk_widget_get_parent(Ctrlwidget) <> 0 Then gtk_widget_unparent(Ctrlwidget)
							gtk_text_view_add_child_in_window(GTK_TEXT_VIEW(widget), Ctrlwidget, GTK_TEXT_WINDOW_WIDGET, ScaleX(Ctrl->FLeft), ScaleY(Ctrl->FTop - FrameTop))
							bAdded = True
						ElseIf GTK_IS_BOX(widget) Then
							If gtk_widget_get_parent(Ctrlwidget) <> 0 Then gtk_widget_unparent(Ctrlwidget)
							#ifndef __USE_GTK2__
								gtk_widget_set_margin_left(Ctrlwidget, ScaleX(Margins.Left + Ctrl->ExtraMargins.Left))
								gtk_widget_set_margin_top(Ctrlwidget, ScaleY(Margins.Top + Ctrl->ExtraMargins.Top))
								gtk_widget_set_margin_right(Ctrlwidget, ScaleX(Margins.Right + Ctrl->ExtraMargins.Right))
								gtk_widget_set_margin_bottom(Ctrlwidget, ScaleY(Margins.Bottom + Ctrl->ExtraMargins.Bottom))
							#endif
							If Ctrl->Align = DockStyle.alRight OrElse Ctrl->Align = DockStyle.alBottom Then
								#ifdef __USE_GTK4__
									gtk_box_pack_end(GTK_BOX(widget), Ctrlwidget)
								#else
									gtk_box_pack_end(GTK_BOX(widget), Ctrlwidget, False, False, 0)
								#endif
							ElseIf Ctrl->Align = DockStyle.alClient Then
								#ifdef __USE_GTK4__
									gtk_box_pack_start(GTK_BOX(widget), Ctrlwidget)
								#else
									gtk_box_pack_start(GTK_BOX(widget), Ctrlwidget, True, True, 0)
								#endif
							Else
								#ifdef __USE_GTK4__
									gtk_box_pack_start(GTK_BOX(widget), Ctrlwidget)
								#else
									gtk_box_pack_start(GTK_BOX(widget), Ctrlwidget, False, False, 0)
								#endif
							End If
							#ifndef __USE_GTK2__
								UpdateBoxChildMargins
							#endif
							bAdded = True
						End If
					End If
					If Ctrl->eventboxwidget Then g_object_set_data(G_OBJECT(Ctrl->eventboxwidget), "@@@Control2", Ctrl)
					If Ctrl->scrolledwidget Then g_object_set_data(G_OBJECT(Ctrl->scrolledwidget), "@@@Control2", Ctrl)
					If Ctrl->overlaywidget Then g_object_set_data(G_OBJECT(Ctrl->overlaywidget), "@@@Control2", Ctrl)
					If Ctrl->widget Then g_object_set_data(G_OBJECT(Ctrl->widget), "@@@Control2", Ctrl)
					If Ctrl->layoutwidget Then g_object_set_data(G_OBJECT(Ctrl->layoutwidget), "@@@Control2", Ctrl)
					If Ctrl->containerwidget Then g_object_set_data(G_OBJECT(Ctrl->containerwidget), "@@@Control2", Ctrl)
					If CInt(bAdded) AndAlso CInt(CInt(Ctrl->FVisible) OrElse CInt(GTK_IS_NOTEBOOK(gtk_widget_get_parent(Ctrl->widget)))) Then
						If Ctrl->eventboxwidget Then gtk_widget_show(Ctrl->eventboxwidget)
						If Ctrl->scrolledwidget Then gtk_widget_show(Ctrl->scrolledwidget)
						If Ctrl->overlaywidget Then gtk_widget_show(Ctrl->overlaywidget)
						If Ctrl->widget Then gtk_widget_show(Ctrl->widget)
						If Ctrl->layoutwidget Then gtk_widget_show(Ctrl->layoutwidget)
						If Ctrl->containerwidget Then gtk_widget_show(Ctrl->containerwidget)
					End If
					Ctrl->FAnchoredParentWidth = This.FWidth
					Ctrl->FAnchoredParentHeight = This.FHeight
					Ctrl->FAnchoredLeft = Ctrl->FLeft
					Ctrl->FAnchoredTop = Ctrl->FTop
					Ctrl->FAnchoredRight = Ctrl->FAnchoredParentWidth - Ctrl->FWidth - Ctrl->FLeft
					Ctrl->FAnchoredBottom = Ctrl->FAnchoredParentHeight - Ctrl->FHeight - Ctrl->FTop
				#elseif defined(__USE_WINAPI__)
					If Ctrl->Handle Then
						If FHandle Then
							SetParent Ctrl->Handle, FHandle
							Ctrl->FAnchoredParentWidth = This.Width
							Ctrl->FAnchoredParentHeight = This.Height
							Ctrl->FAnchoredLeft = Ctrl->FLeft
							Ctrl->FAnchoredTop = Ctrl->FTop
							Ctrl->FAnchoredRight = Ctrl->FAnchoredParentWidth - Ctrl->FWidth - Ctrl->FLeft
							Ctrl->FAnchoredBottom = Ctrl->FAnchoredParentHeight - Ctrl->FHeight - Ctrl->FTop
						End If
					ElseIf FHandle Then
						'#IFDEF __AUTOMATE_CREATE_CHILDS__
						Ctrl->CreateWnd
						'#ENDIF
					End If
				#elseif defined(__USE_APPLE__)
					'A control added to a parent which has its view gets its own view, a view made without a parent (a
					'designed form) goes into the view of this control
					If FHandle Then
						If Ctrl->Handle Then mffViewAddChild(FHandle, Ctrl->Handle) Else Ctrl->CreateWnd
					End If
				#elseif defined(__USE_JNI__)
					'A control added to a parent which has its view already (a new page of a TabControl, ...) gets its own view now
					If FHandle AndAlso Ctrl->Handle = 0 Then Ctrl->CreateWnd
				#elseif defined(__USE_WASM__)
					If FHandle Then
						If Ctrl->Handle = 0 Then
							'The parent has its element already (the controls of a designed form, a new page): the control
							'gets its own one now
							Ctrl->CreateWnd
						Else
							'A control with an element gets a new parent (SetParent of Win32Compat.bi: the designed form is
							'put into the panel of the designer): its element is moved into the one of the parent
							SetParentElement(Ctrl->Handle, FHandle)
							Ctrl->RequestAlign
						End If
					End If
				#endif
				If Ctrl->FTabIndex = -1 Then Ctrl->ChangeTabIndex - 1
				RequestAlign
				If FSaveParent Then
					If FSaveParent <> @This Then
						FSaveParent->Remove Ctrl
						FSaveParent->RequestAlign
					End If
				End If
			End If
			'Exit Sub
			'ErrorHandler:
			'Print ErrDescription(Err) & " (" & Err & ") " & _
			'"in line " & Erl() & " (Handler line: " & __LINE__ & ") " & _
			'"in function " & ZGet(Erfn()) & " (Handler function: " & __FUNCTION__ & ") " & _
			'"in module " & ZGet(Ermn()) & " (Handler file: " & __FILE__ & ") "
		End Sub
		
		Private Sub Control.AddRange cdecl(CountArgs As Integer, ...)
			'Dim value As Any Ptr
			Dim args As Cva_List
			'value = va_first()
			Cva_Start(args, CountArgs)
			For i As Integer = 1 To CountArgs
				'Add(va_arg(value, Control Ptr))
				Add(Cva_Arg(args, Control Ptr))
				'value = va_next(value, Long)
			Next
			Cva_End(args)
		End Sub
		
		Private Sub Control.Remove(Ctrl As Control Ptr)
			Dim As Any Ptr P
			Dim As Integer i,x,Index
			If Ctrl->FTabIndex <> -2 Then Ctrl->ChangeTabIndex -1
			' The form must not point to a control that is not on it any more (it may be deleted next)
			Dim As Control Ptr ParentCtrl = @This
			While ParentCtrl
				If ParentCtrl->FActiveControl = Ctrl Then ParentCtrl->FActiveControl = 0
				ParentCtrl = Cast(Control Ptr, ParentCtrl->FParent)
			Wend
			Index = IndexOf(Ctrl)
			If Index >= 0 And Index <= FControlCount -1 Then
				For i = Index + 1 To FControlCount -1
					P = Controls[i]
					Controls[i -1] = P
				Next i
				FControlCount -= 1
				If FControlCount = 0 Then
					_Deallocate(Controls)
					Controls = 0
				Else
					Controls = _Reallocate(Controls,FControlCount*SizeOf(Control Ptr))
				End If
				'DeAllocate P
			End If
		End Sub
		
		Private Function Control.IndexOf(Ctrl As Control Ptr) As Integer
			Dim As Integer i
			For i = 0 To ControlCount -1
				If Controls[i] = Ctrl Then Return i
			Next i
			Return -1
		End Function
		
		#ifndef Control_IndexOf_String_Off
			Private Function Control.IndexOf(CtrlName As String) As Integer
				Dim As Integer i
				For i = 0 To ControlCount -1
					If Controls[i]->Name = CtrlName Then Return i
				Next i
				Return -1
			End Function
		#endif
		
		Private Function Control.ControlByName(CtrlName As String) As Control Ptr
			Dim i As Integer = IndexOf(CtrlName)
			If i <> -1 Then
				Return Controls[i]
			Else
				Return 0
			End If
		End Function
		
		Private Operator Control.Cast As Any Ptr
			Return @This
		End Operator
		
		Private Operator Control.Let(ByRef Value As Control Ptr)
			If Value Then
				This = *Cast(Control Ptr,Value)
			End If
		End Operator
		
		Private Function Control.DoDragDrop(ByRef DataObject As DataObject, AllowedEffects As DragDropEffects) As DragDropEffects
			#ifdef __USE_WINAPI__
				Dim dropEff As DWORD
				.DoDragDrop DataObject.pDataObject, Cast(LPDROPSOURCE, @FDropSource), AllowedEffects, @dropEff
				Return dropEff
			#endif
			Return 0
		End Function
		
		Private Constructor Control
			WLet(FClassName, "Control")
			WLet(FClassAncestor, "")
			WLet(FWindowClassName, "")
			'All four corners start on the -1 sentinel: with nothing customised the
			'control keeps its single radius, so the four corners are identical.
			FCornerRadii.TopLeft = -1
			FCornerRadii.TopRight = -1
			FCornerRadii.BottomRight = -1
			FCornerRadii.BottomLeft = -1
			Text = ""
			FLeft = 0
			FTop = 0
			FWidth = 0
			FHeight = 0
			FBackColor = -1
			FDefaultBackColor = FBackColor
			FDefaultForeColor = FForeColor
			FTabIndex = -2
			FShowHint = True
			FShowCaption = True
			FVisible = True
			FEnabled = True
			Cursor.Ctrl = @This
			#ifdef __USE_WINAPI__
				FDropTarget.Ctrl = @This
				FDropSource.Ctrl = @This
			#endif
		End Constructor
		
		Private Destructor Control
			#ifdef __USE_GTK__
				' Fields of already destroyed widgets are 0 here, remove the rest so GLib does not write into freed memory
				SetWeakWidgetPointers False
				If layoutwidget <> 0 AndAlso GTK_IS_WIDGET(layoutwidget) Then
					#ifndef __USE_GTK2__
						g_signal_handlers_disconnect_by_func(layoutwidget, G_CALLBACK(@Control_Draw), @This)
					#else
						g_signal_handlers_disconnect_by_func(layoutwidget, G_CALLBACK(@Control_ExposeEvent), @This)
						g_signal_handlers_disconnect_by_func(layoutwidget, G_CALLBACK(@Control_SizeAllocate), @This)
					#endif
				End If
				If widget <> 0 AndAlso GTK_IS_WIDGET(widget) Then
					g_signal_handlers_disconnect_by_func(IIf(eventboxwidget, eventboxwidget, widget), G_CALLBACK(@EventProc), @This)
					g_signal_handlers_disconnect_by_func(IIf(eventboxwidget, eventboxwidget, widget), G_CALLBACK(@EventAfterProc), @This)
					g_signal_handlers_disconnect_by_func(G_OBJECT(widget), G_CALLBACK(@ConfigureEventProc), @This)
				End If
				If scrolledwidget <> 0 AndAlso GTK_IS_WIDGET(scrolledwidget) Then
					g_signal_handlers_disconnect_by_func(scrolledwidget, G_CALLBACK(@Control_Scroll), @This)
				End If
				#ifdef __USE_GTK4__
					' The window keeps pointers to its default and focus widgets without a reference. They are reset
					' only if the widget is removed while it is in the window (DefaultButton is set before the button
					' is added to the form): reset them here, before the widget is freed
					If widget <> 0 AndAlso GTK_IS_WIDGET(widget) AndAlso GTK_IS_WINDOW(widget) = 0 Then
						' The nearest window: ShowModal(OwnerForm) makes the owner the parent of a form
						Dim As Component Ptr TopCpnt = @This
						While TopCpnt->FParent AndAlso (TopCpnt = @This OrElse TopCpnt->widget = 0 OrElse GTK_IS_WINDOW(TopCpnt->widget) = 0)
							TopCpnt = TopCpnt->FParent
						Wend
						If TopCpnt <> @This AndAlso TopCpnt->widget <> 0 AndAlso GTK_IS_WINDOW(TopCpnt->widget) Then
							Dim As GtkWindow Ptr TopWindow = GTK_WINDOW(TopCpnt->widget)
							Dim As GtkWidget Ptr DefaultWidget = gtk_window_get_default_widget(TopWindow)
							If DefaultWidget <> 0 AndAlso (DefaultWidget = widget OrElse gtk_widget_is_ancestor(DefaultWidget, widget)) Then gtk_window_set_default_widget(TopWindow, NULL)
							Dim As GtkWidget Ptr FocusWidget = gtk_root_get_focus(GTK_ROOT(TopWindow))
							If FocusWidget <> 0 AndAlso (FocusWidget = widget OrElse gtk_widget_is_ancestor(FocusWidget, widget)) Then gtk_root_set_focus(GTK_ROOT(TopWindow), NULL)
						End If
					End If
				#endif
			#elseif defined(__USE_WINAPI__)
				FDropTarget.AllowDrop False
			#endif
			FreeWnd
			If FText Then _Deallocate(FText)
			If FProgID Then _Deallocate(FProgID)
			If FWindowClassName Then _Deallocate(FWindowClassName)
			If FHint Then _Deallocate(FHint)
			'			Dim As Integer i
			'			For i = 0 To ControlCount -1
			'			    If Controls[i] Then Controls[i]->Free
			'			Next i
			If Controls Then _Deallocate( Controls)
			FControlCount = 0
			FPopupMenuItems.Clear
		End Destructor
	#endif
End Namespace

#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
	Sub DispatchControlMessage(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByRef msg As Message)
		If Ctrl = 0 Then Exit Sub
		If msg.hWnd = 0 Then msg.hWnd = Ctrl->Handle
		If ControlMessageHook <> 0 AndAlso ControlMessageHook(Ctrl, msg) Then
			msg.Handled = True
			Exit Sub
		End If
		Ctrl->ProcessMessage(msg)
	End Sub

	'A key, a character, the focus or the mouse wheel of the Web/Android side: the CM_* message goes to the control
	'and then its event. MsgId: CM_KEYDOWN, CM_KEYUP, CM_CHAR, CM_SETFOCUS, CM_KILLFOCUS or CM_MOUSEWHEEL.
	'Returns True if the control handled it (the Web side then does not do the default action of the browser)
	Function SendControlInputMessage(Ctrl As My.Sys.Forms.Control Ptr, ByVal MsgId As Integer, ByVal wParam As Integer, ByVal lParam As Integer, ByVal x As Integer = 0, ByVal y As Integer = 0, ByVal Shift As Integer = 0) As Boolean
		If Ctrl = 0 Then Return False
		Dim As Message msg
		msg.Sender = Ctrl
		msg.Msg = MsgId
		msg.wParam = wParam
		msg.lParam = lParam
		DispatchControlMessage(Ctrl, msg)
		Dim As Boolean bHandled = msg.Result <> 0 OrElse msg.Handled
		Select Case MsgId
		Case CM_KEYDOWN: If Ctrl->OnKeyDown Then Ctrl->OnKeyDown(*Ctrl->Designer, *Ctrl, wParam, lParam)
		Case CM_KEYUP: If Ctrl->OnKeyUp Then Ctrl->OnKeyUp(*Ctrl->Designer, *Ctrl, wParam, lParam)
		Case CM_CHAR: If Ctrl->OnKeyPress Then Ctrl->OnKeyPress(*Ctrl->Designer, *Ctrl, wParam)
		Case CM_SETFOCUS: If Ctrl->OnGotFocus Then Ctrl->OnGotFocus(*Ctrl->Designer, *Ctrl)
		Case CM_KILLFOCUS: If Ctrl->OnLostFocus Then Ctrl->OnLostFocus(*Ctrl->Designer, *Ctrl)
		Case CM_MOUSEWHEEL: If Ctrl->OnMouseWheel Then Ctrl->OnMouseWheel(*Ctrl->Designer, *Ctrl, wParam, x, y, Shift)
		End Select
		Return bHandled
	End Function
#endif

#ifdef __USE_APPLE__
	'The events of the views of the host (Apple/mffApple.h): Ctrl is the Control Ptr given to mffViewCreate.
	'The coordinates are the points of the view from its top left corner; Shift: 1 - Shift, 2 - Ctrl (Command on macOS), 4 - Alt
	Sub mffOnClick Cdecl Alias "mffOnClick"(ByVal Ctrl As My.Sys.Forms.Control Ptr) Export
		If Ctrl = 0 Then Exit Sub
		Dim As Message msg
		msg.Sender = Ctrl
		msg.Msg = CM_CLICK
		DispatchControlMessage(Ctrl, msg)
		If (Not msg.Handled) AndAlso Ctrl->OnClick <> 0 Then Ctrl->OnClick(*Ctrl->Designer, *Ctrl)
	End Sub
	
	'The text, the check state, the chosen item or the position of the view changed (wParam: the new index or position)
	Sub mffOnChange Cdecl Alias "mffOnChange"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal wParam As Long) Export
		If Ctrl = 0 Then Exit Sub
		Dim As Message msg
		msg.Sender = Ctrl
		msg.Msg = CM_CHANGE
		msg.wParam = wParam
		DispatchControlMessage(Ctrl, msg)
	End Sub
	
	'TreeView of macOS (NSOutlineView): the user expands (Action 1) or collapses (Action 0) the node Index, Action 2: the
	'nodes are given again (CM_EXPAND). Returns 0 - not, 1 - yes, 2 - not now
	Function mffOnExpand Cdecl Alias "mffOnExpand"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal Index As Long, ByVal Action As Long) As Long Export
		If Ctrl = 0 Then Return 1
		Dim As Message msg
		msg.Sender = Ctrl
		msg.Msg = CM_EXPAND
		msg.wParam = Index
		msg.lParam = Action
		msg.Result = 1
		DispatchControlMessage(Ctrl, msg)
		Return msg.Result
	End Function
	
	Sub mffOnDblClick Cdecl Alias "mffOnDblClick"(ByVal Ctrl As My.Sys.Forms.Control Ptr) Export
		If Ctrl AndAlso Ctrl->OnDblClick Then Ctrl->OnDblClick(*Ctrl->Designer, *Ctrl)
	End Sub
	
	'Action: 0 - a button went down, 1 - up, 2 - the mouse moved (Button -1: no button is pressed), 3 - it left the view,
	'4 - the wheel turned (Button: 1 - up, -1 - down), 5 - the horizontal wheel, 6 - the mouse stays (OnMouseHover, macOS),
	'7 - a press anywhere in the view (mffViewSetActivateEvent: CM_MOUSEACTIVATE).
	'Button: 0 - left, 1 - right, 2 - middle
	Sub mffOnMouse Cdecl Alias "mffOnMouse"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal Action As Long, ByVal Button As Long, ByVal x As Long, ByVal y As Long, ByVal Shift As Long) Export
		If Ctrl = 0 Then Exit Sub
		Dim As Message msg
		msg.Sender = Ctrl
		msg.lParam = MffPoint(x, y)
		msg.wParam = Button
		Select Case Action
		Case 0
			msg.Msg = CM_MOUSEDOWN
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseDown Then Ctrl->OnMouseDown(*Ctrl->Designer, *Ctrl, Button, x, y, Shift)
		Case 1
			msg.Msg = CM_MOUSEUP
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseUp Then Ctrl->OnMouseUp(*Ctrl->Designer, *Ctrl, Button, x, y, Shift)
			'The context menu of the control opens on the release of the right button like on Windows
			If Button = 1 AndAlso (Not msg.Handled) AndAlso Ctrl->ContextMenu <> 0 Then Ctrl->ContextMenu->Popup(x, y)
		Case 2
			msg.Msg = CM_MOUSEMOVE
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseMove Then Ctrl->OnMouseMove(*Ctrl->Designer, *Ctrl, Button, x, y, Shift)
		Case 3
			msg.Msg = CM_MOUSELEAVE
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseLeave Then Ctrl->OnMouseLeave(*Ctrl->Designer, *Ctrl)
		Case 4
			SendControlInputMessage(Ctrl, CM_MOUSEWHEEL, Button, msg.lParam, x, y, Shift)
		Case 5
			SendControlInputMessage(Ctrl, CM_MOUSEHWHEEL, Button, msg.lParam, x, y, Shift)
		Case 6
			If Ctrl->OnMouseHover Then Ctrl->OnMouseHover(*Ctrl->Designer, *Ctrl, Button, x, y, Shift)
		Case 7
			msg.Msg = CM_MOUSEACTIVATE
			DispatchControlMessage(Ctrl, msg)
		End Select
	End Sub
	
	'Action: 0 - a key went down, 1 - up (Key: the key code of Windows, VK_*), 2 - a character (Key: the Unicode
	'character), 3 - the view got the focus, 4 - it lost the focus. Returns 1 if the control handled the key (the view
	'does not do its own action then)
	Function mffOnKey Cdecl Alias "mffOnKey"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal Action As Long, ByVal Key As Long, ByVal Shift As Long) As Long Export
		If Ctrl = 0 Then Return 0
		Select Case Action
		Case 0: Return IIf(SendControlInputMessage(Ctrl, CM_KEYDOWN, Key, Shift), 1, 0)
		Case 1: Return IIf(SendControlInputMessage(Ctrl, CM_KEYUP, Key, Shift), 1, 0)
		Case 2: Return IIf(SendControlInputMessage(Ctrl, CM_CHAR, Key, Shift), 1, 0)
		Case 3
			SendControlInputMessage(Ctrl, CM_SETFOCUS, 0, 0)
			'The menus of the program (Copy, Paste of the IDE) follow the active control of the form
			Ctrl->SetActiveInForm
		Case 4: SendControlInputMessage(Ctrl, CM_KILLFOCUS, 0, 0)
		End Select
		Return 0
	End Function
	
	'The user resized the window (the outer frame of a Form) or the layout of the host gave the view a new size
	Sub mffOnResize Cdecl Alias "mffOnResize"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal NewWidth As Long, ByVal NewHeight As Long) Export
		If Ctrl = 0 Then Exit Sub
		If Ctrl->Width <> NewWidth OrElse Ctrl->Height <> NewHeight Then
			Ctrl->Width = NewWidth
			Ctrl->Height = NewHeight
		End If
		Ctrl->RequestAlign
		If Ctrl->OnResize Then Ctrl->OnResize(*Ctrl->Designer, *Ctrl, Ctrl->Width, Ctrl->Height)
	End Sub
	
	'The user moved the window of a Form (the top left corner of its outer frame on the screen)
	Sub mffOnMove Cdecl Alias "mffOnMove"(ByVal Ctrl As My.Sys.Forms.Control Ptr, ByVal x As Long, ByVal y As Long) Export
		If Ctrl = 0 Then Exit Sub
		If Ctrl->Left <> x Then Ctrl->Left = x
		If Ctrl->Top <> y Then Ctrl->Top = y
	End Sub
	
	'The close button of the window of a Form: the form decides (OnClose, Form.CloseForm), the host does not close it
	Sub mffOnClose Cdecl Alias "mffOnClose"(ByVal Ctrl As My.Sys.Forms.Control Ptr) Export
		If Ctrl AndAlso FormCloseProc Then FormCloseProc(Ctrl)
	End Sub
	
	'The program became the active one (1) or another program did (0)
	Sub mffOnActivateApp Cdecl Alias "mffOnActivateApp"(ByVal Active As Long) Export
		If FormActivateAppProc Then FormActivateAppProc(Active)
	End Sub
	
	Sub mffOnTimer Cdecl Alias "mffOnTimer"(ByVal Id As Any Ptr) Export
		If Id AndAlso TimerComponentProc Then TimerComponentProc(CInt(Id))
	End Sub
	
	'The host draws the view (drawRect): the Canvas of the control draws on the current context of the host
	Sub mffOnPaint Cdecl Alias "mffOnPaint"(ByVal Ctrl As My.Sys.Forms.Control Ptr) Export
		If Ctrl Then Ctrl->PaintCanvas
	End Sub
#endif

#ifdef __USE_JNI__
	'The control of a view for the events of Java; 0 - it has none. Android can lay out and paint the window before
	'mffActivity_onCreate (it waits in the message queue): env and Activity are not set yet, there are no controls
	Private Function ControlOfView(v As jobject) As My.Sys.Forms.Control Ptr
		If Activity = 0 OrElse v = 0 Then Return 0
		Return Handles.Item(CallIntMethod(v, "android/view/View", "getId", "()I"))
	End Function

	'A key of the view (mffActivity.setKeyEvent). action: 0 - down, 1 - up, 2 - a character (the soft keyboard or a key),
	'3 - the view got the focus, 4 - lost it; key - the key code of Windows (VK_*) or the Unicode character, state: 1 - Shift, 2 - Ctrl, 4 - Alt
	Sub mffActivity_onViewKey Alias AddToPackage(Package, mffActivity_onViewKey) (ByVal env1 As JNIEnv Ptr, This_ As jobject, v As jobject, action As jint, key As jint, state As jint) Export
		'jint of Java has 32 bits, the one of jni.bi 64 bits on a 64-bit phone: -1 came as 4294967295
		action = CLng(action): key = CLng(key): state = CLng(state)
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl = 0 Then Exit Sub
		Select Case action
		Case 0: SendControlInputMessage(Ctrl, CM_KEYDOWN, key, state)
		Case 1: SendControlInputMessage(Ctrl, CM_KEYUP, key, state)
		Case 2: SendControlInputMessage(Ctrl, CM_CHAR, key, state)
		Case 3
			SendControlInputMessage(Ctrl, CM_SETFOCUS, 0, 0)
			Ctrl->SetActiveInForm
		Case 4: SendControlInputMessage(Ctrl, CM_KILLFOCUS, 0, 0)
		End Select
	End Sub

	Sub onClick Alias AddToPackage(Package, mffActivity_onClick) (ByVal env As JNIEnv Ptr, This_ As jobject, v As jobject) Export
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl Then
			Dim As Message msg
			msg.Sender = Ctrl
			msg.Msg = CM_CLICK
			DispatchControlMessage(Ctrl, msg)
			If (Not msg.Handled) AndAlso Ctrl->OnClick <> 0 Then Ctrl->OnClick(*Ctrl->Designer, *Ctrl)
		End If
	End Sub
	
	'The user changed the selection of a ComboBoxEdit (Spinner) or ListControl (ListView)
	Sub onListChange Alias AddToPackage(Package, mffActivity_onListChange) (ByVal env As JNIEnv Ptr, This_ As jobject, v As jobject, position As jint) Export
		position = CLng(position)
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl Then
			Dim As Message msg
			msg.Sender = Ctrl
			msg.Msg = CM_CHANGE
			msg.wParam = position
			DispatchControlMessage(Ctrl, msg)
		End If
	End Sub
	
	Sub onLayoutChange Alias AddToPackage(Package, mffActivity_onLayoutChange) (ByVal env As JNIEnv Ptr, This_ As jobject, v As jobject, lLeft As jint, tTop As jint, rRight As jint, bBottom As jint, oldLeft As jint, oldTop As jint, oldRight As jint, oldBottom As jint) Export
		lLeft = CLng(lLeft): tTop = CLng(tTop): rRight = CLng(rRight): bBottom = CLng(bBottom): oldLeft = CLng(oldLeft): oldTop = CLng(oldTop): oldRight = CLng(oldRight): oldBottom = CLng(oldBottom)
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl Then
			If Ctrl->Controls Then
				Ctrl->RequestAlign
			End If
			If Ctrl->OnResize Then Ctrl->OnResize(*Ctrl->Designer, *Ctrl, Ctrl->UnScaleX(rRight - lLeft), Ctrl->UnScaleY(bBottom - tTop))
		End If
	End Sub

	'The MffLayout of a control got a new size or was asked to repaint (mffActivity.canvasRepaint)
	Sub mffActivity_onPaint Alias AddToPackage(Package, mffActivity_onPaint) (ByVal env1 As JNIEnv Ptr, This_ As jobject, v As jobject) Export
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl Then Ctrl->PaintCanvas
	End Sub

	'A touch of the view (mffActivity.setTouchEvent) is the left mouse button; a touch which goes down or moves
	'points like the mouse (CM_MOUSEMOVE with no button: Chart shows its hot item). action: 0 - down, 1 - up, 2 - move, 3 - cancel,
	'14 - a press anywhere in the layout (SetActivateEvent: CM_MOUSEACTIVATE)
	Sub mffActivity_onViewTouch Alias AddToPackage(Package, mffActivity_onViewTouch) (ByVal env1 As JNIEnv Ptr, This_ As jobject, v As jobject, action As jint, x As jint, y As jint) Export
		action = CLng(action): x = CLng(x): y = CLng(y)
		Dim As My.Sys.Forms.Control Ptr Ctrl = ControlOfView(v)
		If Ctrl = 0 Then Exit Sub
		Dim As Message msg
		msg.Sender = Ctrl
		'CM_MOUSE* have the pixels of the view (the canvas), the OnMouse* events the units of the form like Windows
		msg.lParam = MffPoint(x, y)
		Dim As Integer ux = Ctrl->UnScaleX(x), uy = Ctrl->UnScaleY(y)
		Select Case action
		Case 0, 2, 4
			msg.Msg = CM_MOUSEMOVE
			msg.wParam = -1
			DispatchControlMessage(Ctrl, msg)
			If action = 0 Then
				msg.Handled = False
				msg.Msg = CM_MOUSEDOWN
				msg.wParam = 0
				DispatchControlMessage(Ctrl, msg)
				If Ctrl->OnMouseDown Then Ctrl->OnMouseDown(*Ctrl->Designer, *Ctrl, 0, ux, uy, 0)
			ElseIf Ctrl->OnMouseMove Then
				'4: a mouse over the view without a pressed button (-1 like Windows)
				Ctrl->OnMouseMove(*Ctrl->Designer, *Ctrl, IIf(action = 4, -1, 0), ux, uy, 0)
			End If
		Case 1
			msg.Msg = CM_MOUSEUP
			msg.wParam = 0
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseUp Then Ctrl->OnMouseUp(*Ctrl->Designer, *Ctrl, 0, ux, uy, 0)
		Case 3, 5
			msg.Msg = CM_MOUSELEAVE
			DispatchControlMessage(Ctrl, msg)
			If Ctrl->OnMouseLeave Then Ctrl->OnMouseLeave(*Ctrl->Designer, *Ctrl)
		Case 6, 7
			'The right button (1 like Windows): the right button of a mouse or a long press (mffActivity.setTouchEvent),
			'the context menu of the designer of the IDE opens on its release
			msg.Msg = IIf(action = 6, CM_MOUSEDOWN, CM_MOUSEUP)
			msg.wParam = 1
			DispatchControlMessage(Ctrl, msg)
			If action = 6 Then
				If Ctrl->OnMouseDown Then Ctrl->OnMouseDown(*Ctrl->Designer, *Ctrl, 1, ux, uy, 0)
			Else
				If Ctrl->OnMouseUp Then Ctrl->OnMouseUp(*Ctrl->Designer, *Ctrl, 1, ux, uy, 0)
			End If
			'The context menu of the control opens on the release of the right button like on Windows
			If CBool(action = 7) AndAlso (Not msg.Handled) AndAlso CBool(Ctrl->ContextMenu <> 0) AndAlso (Not Ctrl->DesignMode) Then Ctrl->ContextMenu->Popup(x, y)
		Case 8, 9
			'A notch of the mouse wheel (8 - up, 9 - down) like WM_MOUSEWHEEL of Windows: 1 - up, -1 - down
			SendControlInputMessage(Ctrl, CM_MOUSEWHEEL, IIf(action = 8, 1, -1), msg.lParam, ux, uy)
		Case 10, 11
			'A notch of the horizontal mouse wheel (10 - left, 11 - right)
			SendControlInputMessage(Ctrl, CM_MOUSEHWHEEL, IIf(action = 10, 1, -1), msg.lParam, ux, uy)
		Case 14
			msg.Msg = CM_MOUSEACTIVATE
			DispatchControlMessage(Ctrl, msg)
		Case 12, 13
			'A drag of a finger in a view which takes the text (12 - it begins, 13 - it moves; mffActivity.setTouchEvent):
			'notches of the wheel like the ones of the code editor (3 lines, 3 characters of the font of the control), so the
			'text follows the finger
			Static As Integer DragX, DragY
			Static As Double RestX, RestY
			If action = 12 Then
				DragX = x: DragY = y
				RestX = 0: RestY = 0
			Else
				RestX += x - DragX: RestY += y - DragY
				DragX = x: DragY = y
				Dim As Double StepY = Max(1, Ctrl->ScaleY(Ctrl->Canvas.TextHeight("Wg")) * 3)
				Dim As Double StepX = Max(1, Ctrl->ScaleX(Ctrl->Canvas.TextWidth("x")) * 3)
				Do While RestY >= StepY
					RestY -= StepY
					SendControlInputMessage(Ctrl, CM_MOUSEWHEEL, 1, msg.lParam, ux, uy)
				Loop
				Do While RestY <= -StepY
					RestY += StepY
					SendControlInputMessage(Ctrl, CM_MOUSEWHEEL, -1, msg.lParam, ux, uy)
				Loop
				Do While RestX >= StepX
					RestX -= StepX
					SendControlInputMessage(Ctrl, CM_MOUSEHWHEEL, 1, msg.lParam, ux, uy)
				Loop
				Do While RestX <= -StepX
					RestX += StepX
					SendControlInputMessage(Ctrl, CM_MOUSEHWHEEL, -1, msg.lParam, ux, uy)
				Loop
			End If
		End Select
	End Sub
#endif

#ifdef __EXPORT_PROCS__
	Function Q_Control Alias "QControl" (Ctrl As Any Ptr) As My.Sys.Forms.Control Ptr __EXPORT__
		Return Cast(My.Sys.Forms.Control Ptr, Ctrl)
	End Function
	
	Sub RemoveControl Alias "RemoveControl"(Parent As My.Sys.Forms.Control Ptr, Ctrl As My.Sys.Forms.Control Ptr) Export
		Parent->Remove Ctrl
	End Sub
	
	Function ControlByIndex Alias "ControlByIndex"(Parent As My.Sys.Forms.Control Ptr, Index As Integer) As My.Sys.Forms.Control Ptr Export
		Return Parent->Controls[Index]
	End Function
	
	Function ControlByName Alias "ControlByName"(Parent As My.Sys.Forms.Control Ptr, CtrlName As String) As My.Sys.Forms.Control Ptr Export
		Return Parent->ControlByName(CtrlName)
	End Function
	
	Function IsControl Alias "IsControl"(Cpnt As My.Sys.ComponentModel.Component Ptr) As Boolean Export
		Return *Cpnt Is My.Sys.Forms.Control
	End Function
	
	Sub ControlSetFocus Alias "ControlSetFocus"(Ctrl As My.Sys.Forms.Control Ptr) Export
		Ctrl->SetFocus()
	End Sub
	
	Sub ControlFreeWnd Alias "ControlFreeWnd"(Ctrl As My.Sys.Forms.Control Ptr) Export
		Ctrl->FreeWnd()
	End Sub
	
	Sub ControlRepaint Alias "ControlRepaint" (Ctrl As My.Sys.Forms.Control Ptr) Export
		Ctrl->Repaint()
	End Sub
#endif
