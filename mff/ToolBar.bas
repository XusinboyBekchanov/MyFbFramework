'###############################################################################
'#  ToolBar.bi                                                                 #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov                                 #
'#  Based on:                                                                  #
'#   TToolBar.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.0.0                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov (2018-2019)                                          #
'###############################################################################

#include once "ToolBar.bi"

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function ToolButton.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "buttonindex": FButtonIndex = ButtonIndex: Return @FButtonIndex
			Case "caption": Return FCaption
			Case "checked": Return @FChecked
			Case "commandid": Return @FCommandID
			Case "dropdownmenu": Return @DropDownMenu
			Case "enabled": Return @FEnabled
			Case "hint": Return FHint
			Case "imageindex": Return @FImageIndex
			Case "imagekey": Return FImageKey
			Case "left": FButtonLeft = This.Left: Return @FButtonLeft
			Case "top": FButtonTop = This.Top: Return @FButtonTop
			Case "name": Return FName
			Case "showhint": Return @FShowHint
			Case "state": Return @FState
			Case "style": Return @FStyle
			Case "tag": Return This.Tag
			Case "visible": Return @FVisible
			Case "width": FButtonWidth = This.Width: Return @FButtonWidth
			Case "height": FButtonHeight = This.Height: Return @FButtonHeight
			Case "parent": Return Ctrl
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function ToolButton.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case "parent": This.Parent = Value
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "buttonindex": This.ButtonIndex = QInteger(Value)
				Case "caption": This.Caption = QWString(Value)
				Case "checked": This.Checked = QBoolean(Value)
				Case "commandid": This.CommandID = QInteger(Value)
				Case "enabled": This.Enabled = QBoolean(Value)
				Case "hint": This.Hint = QWString(Value)
				Case "imageindex": This.ImageIndex = QInteger(Value)
				Case "imagekey": This.ImageKey = QWString(Value)
				Case "left": This.Left = QInteger(Value)
				Case "top": This.Top = QInteger(Value)
				Case "name": This.Name = QWString(Value)
				Case "showhint": This.ShowHint = QBoolean(Value)
				Case "state": This.State = *Cast(ToolButtonState Ptr, Value)
				Case "style": This.Style = *Cast(ToolButtonStyle Ptr, Value)
				Case "tag": This.Tag = Value
				Case "parent": This.Parent = Value
				Case "visible": This.Visible = QBoolean(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	#ifndef ReadProperty_Off
		Private Function ToolBar.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "autosize": Return @FAutosize
			Case "caption": Return FText
			Case "flat": Return @FFlat
			Case "list": Return @FList
			Case "wrapable": Return @FWrapable
			Case "transparency": Return @FTransparent
			Case "disabledimageslist": Return DisabledImagesList
			Case "hotimageslist": Return HotImagesList
			Case "imageslist": Return ImagesList
			Case "divider": Return @FDivider
			Case "bitmapwidth": FBitmapWidth = This.BitmapWidth: Return @FBitmapWidth
			Case "bitmapheight": FBitmapHeight = This.BitmapHeight: Return @FBitmapHeight
			Case "buttonwidth": FButtonWidth = This.ButtonWidth: Return @FButtonWidth
			Case "buttonheight": FButtonHeight = This.ButtonHeight: Return @FButtonHeight
			Case "buttonscount": FButtonsCount = Buttons.Count: Return @FButtonsCount
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function ToolBar.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "autosize": This.AutoSize = QBoolean(Value)
				Case "bitmapwidth": This.BitmapWidth = QInteger(Value)
				Case "bitmapheight": This.BitmapHeight = QInteger(Value)
				Case "buttonwidth": This.ButtonWidth = QInteger(Value)
				Case "buttonheight": This.ButtonHeight = QInteger(Value)
				Case "caption": This.Caption = QWString(Value)
				Case "flat": This.Flat = QBoolean(Value)
				Case "list": This.List = QBoolean(Value)
				Case "disabledimageslist": This.DisabledImagesList = Value
				Case "hotimageslist": This.HotImagesList = Value
				Case "imageslist": This.ImagesList = Value
				Case "divider": This.Divider = QBoolean(Value)
				Case "transparency": This.Transparency = QBoolean(Value)
				Case "wrapable": This.Wrapable = QBoolean(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Sub ToolBar.GetDropDownMenuItems
		FPopupMenuItems.Clear
		For j As Integer = 0 To Buttons.Count - 1
			For i As Integer = 0 To Buttons.Item(j)->DropDownMenu.Count -1
				EnumPopupMenuItems *Buttons.Item(j)->DropDownMenu.Item(i)
			Next i
		Next j
	End Sub
	
	Private Property ToolButton.ButtonIndex As Integer
		If Ctrl Then
			Return Cast(ToolBar Ptr, Ctrl)->Buttons.IndexOf(@This)
		Else
			Return -1
		End If
	End Property
	
	Private Sub ToolButtons.ChangeIndex(Btn As ToolButton Ptr, Index As Integer)
		FButtons.ChangeIndex Btn, Index
	End Sub
	
	Private Property ToolButton.ButtonIndex(Value As Integer)
		If Ctrl Then
			Cast(ToolBar Ptr, Ctrl)->Buttons.ChangeIndex @This, Value
		End If
	End Property
		
	Private Function ToolButton.ToString ByRef As WString
		Return This.Name
	End Function
	
	Private Property ToolButton.Caption ByRef As WString
		Return *FCaption
	End Property
	
	Private Property ToolButton.Caption(ByRef Value As WString)
		Dim As Integer i
		If  FCaption = 0 OrElse Value <> *FCaption Then
			WLet(FCaption, Value)
			#ifdef __USE_GTK__
				gtk_tool_button_set_label(GTK_TOOL_BUTTON(Widget), ToUtf8(Value))
			#elseif defined(__USE_WINAPI__)
				Dim As TBBUTTON TB
				If Ctrl Then
					With QControl(Ctrl)
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_GETBUTTON, i, CInt(@TB))
						If *FCaption <> "" Then
							TB.iString = CInt(FCaption)
						Else
							TB.iString = 0
						End If
						SendMessage(.Handle, TB_INSERTBUTTON, i, CInt(@TB))
						SendMessage(.Handle, TB_DELETEBUTTON, i + 1, 0)
					End With
				End If
			#endif
		End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Ctrl Then
				Dim As Message msg
				msg.Msg = CM_ITEMSCHANGED
				Ctrl->ProcessMessage(msg)
			End If
		#endif
	End Property
	
	Private Property ToolButton.Child As Control Ptr
		Return FChild
	End Property
	
	Private Property ToolButton.Child(Value As Control Ptr)
		FChild = Value
		#ifdef __USE_WINAPI__
			If Ctrl Then
				If Value->Parent <> Ctrl Then Value->Parent = Ctrl
				If Ctrl->Handle AndAlso Value->Handle Then
					Dim As Rect R
					Var i = SendMessage(Ctrl->Handle, TB_COMMANDTOINDEX, FCommandID, 0)
					SendMessage(Ctrl->Handle, TB_GETITEMRECT, i, CInt(@R))
					MoveWindow Value->Handle, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, True
					'Value->SetBounds UnScaleX(R.Left), UnScaleY(R.Top), UnScaleX(R.Right - R.Left), UnScaleY(R.Bottom - R.Top)
				End If 
			End If
		#elseif defined(__USE_GTK__)
			If GTK_IS_EVENT_BOX(gtk_widget_get_parent(Value->Handle)) Then
				gtk_container_add(GTK_CONTAINER(Widget), gtk_widget_get_parent(Value->Handle))
			Else
				gtk_container_add(GTK_CONTAINER(Widget), Value->Handle)
			End If
			#ifdef __USE_GTK4__
				' The child added after Expand expands too
				If FExpand Then gtk_tool_item_set_expand(GTK_TOOL_ITEM(Widget), True)
			#endif
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The buttons are views of Android / elements of the page: the child is a control of the toolbar over the
			'gap of this button (CM_SIZE)
			If Ctrl AndAlso Value AndAlso Value->Parent <> Ctrl Then Value->Parent = Ctrl
		#endif
	End Property
	
	Private Property ToolButton.Name ByRef As WString
		Return WGet(FName)
	End Property
	
	Private Property ToolButton.Name(ByRef Value As WString)
		WLet(FName, Value)
		DropDownMenu.Name = *FName & ".DropDownMenu"
	End Property

	Private Property ToolButton.Parent As Control Ptr
		Return Ctrl
	End Property
	
	Private Property ToolButton.Parent(Value As Control Ptr)
		If Ctrl <> 0 AndAlso Ctrl <> Value Then
			Dim As Integer Index = Cast(ToolBar Ptr, Ctrl)->Buttons.IndexOf(@This)
			If Index > -1 Then Cast(ToolBar Ptr, Ctrl)->Buttons.Remove Index
		End If
		Ctrl = Value
		Cast(ToolBar Ptr, Ctrl)->Buttons.Add @This
	End Property

	Private Property ToolButton.Hint ByRef As WString
		Return *FHint
	End Property
	
	Private Property ToolButton.Hint(ByRef Value As WString)
		FHint = _Reallocate(FHint, (Len(Value) + 1) * SizeOf(WString))
		*FHint = Value
	End Property
	
	Private Property ToolButton.ShowHint As Boolean
		Return FShowHint
	End Property
	
	Private Property ToolButton.ShowHint(Value As Boolean)
		FShowHint = Value
	End Property
	
	Private Property ToolButton.ImageIndex As Integer
		Return FImageIndex
	End Property
	
	Private Property ToolButton.ImageIndex(Value As Integer)
		If Value <> FImageIndex Then
			FImageIndex = Value
			If Ctrl Then
				With QControl(Ctrl)
					#ifdef __USE_WINAPI__
						SendMessage(.Handle, TB_CHANGEBITMAP, FCommandID, MAKELONG(FImageIndex, 0))
					#endif
				End With
			End If
		End If
	End Property
	
	Private Property ToolButton.ImageKey ByRef As WString
		If FImageKey Then Return *FImageKey Else Return ""
	End Property
	
	Private Property ToolButton.ImageKey(ByRef Value As WString)
		WLet(FImageKey, Value)
		#ifdef __USE_GTK__
			If GTK_IS_TOOL_BUTTON(Widget) Then
				Dim As GtkWidget Ptr Icon
				If Value = "" Then
					Icon = gtk_image_new_from_pixbuf(EmptyPixbuf)
				Else
					#ifdef __USE_GTK4__
						Icon = gtk_image_new_from_icon_name(ToUtf8(Value))
					#else
						Icon = gtk_image_new_from_icon_name(ToUtf8(Value), GTK_ICON_SIZE_MENU)
					#endif
				End If
				Dim As Integer BitmapSize = 16
				If Ctrl AndAlso Ctrl->ClassName = "ToolBar" Then BitmapSize = QToolBar(Ctrl).BitmapWidth
				gtk_image_set_pixel_size(GTK_IMAGE(Icon), ScaleX(BitmapSize))
				gtk_tool_button_set_icon_widget(GTK_TOOL_BUTTON(Widget), Icon)
			End If
		#elseif defined(__USE_WINAPI__)
			If Ctrl AndAlso QToolBar(Ctrl).ImagesList Then
				ImageIndex = Cast(ToolBar Ptr, Ctrl)->ImagesList->IndexOf(Value)
			End If
		#endif
	End Property
	
	Private Property ToolButton.Style As ToolButtonStyle
		Return FStyle
	End Property
	
	Private Property ToolButton.Style(Value As ToolButtonStyle)
		If Value <> FStyle Then
			FStyle = Value
			#ifdef __USE_WINAPI__
				If Ctrl AndAlso Ctrl->Handle Then
					Dim As TBBUTTONINFO info
					info.cbSize = SizeOf(info)
					info.dwMask = TBIF_STYLE
					info.idCommand = FCommandID
					info.fsStyle = Value
					SendMessage(Ctrl->Handle, TB_SETBUTTONINFO, FCommandID, Cast(LPARAM, @info))
				End If
			#endif
			'If Ctrl AndAlso Ctrl->Handle Then QControl(Ctrl).RecreateWnd
		End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Ctrl Then
				Dim As Message msg
				msg.Msg = CM_ITEMSCHANGED
				Ctrl->ProcessMessage(msg)
			End If
		#endif
	End Property
	
	Private Property ToolButton.State As ToolButtonState
		#ifdef __USE_WINAPI__
			If Ctrl AndAlso Ctrl->Handle Then
				Dim As TBBUTTONINFO info
				info.cbSize = SizeOf(info)
				info.dwMask = TBIF_STATE
				info.idCommand = FCommandID
				SendMessage(Ctrl->Handle, TB_GETBUTTONINFO, FCommandID, Cast(LPARAM, @info))
				FState = info.fsState
			End If
		#endif
		Return FState
	End Property
	
	Private Property ToolButton.State(Value As ToolButtonState)
		If Value <> FState Then
			FState = Value
			#ifdef __USE_WINAPI__
				If Ctrl AndAlso Ctrl->Handle Then
					Dim As TBBUTTONINFO info
					info.cbSize = SizeOf(info)
					info.dwMask = TBIF_STATE
					info.idCommand = FCommandID
					info.fsState = Value
					SendMessage(Ctrl->Handle, TB_SETBUTTONINFO, FCommandID, Cast(LPARAM, @info))
				End If
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				'tstChecked is the Checked of the button (the first checked button of a group: Buttons.Add)
				If CBool(Value And tstChecked) <> FChecked Then Checked = CBool(Value And tstChecked)
			#endif
			'If Ctrl Then QControl(Ctrl).RecreateWnd
		End If
	End Property
	
	Private Property ToolButton.CommandID As Integer
		Return FCommandID
	End Property
	
	Private Property ToolButton.CommandID(Value As Integer)
		Dim As Integer i
		If Value <> FCommandID Then
			FCommandID = Value
			If Ctrl Then
				With QControl(Ctrl)
					#ifdef __USE_WINAPI__
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_SETCMDID, i, FCommandID)
					#endif
				End With
			End If
		End If
	End Property
	
	Private Property ToolButton.Left As Integer
		#ifdef __USE_WINAPI__
			Dim As ..Rect R
			Dim As Integer i
			If Ctrl Then
				With QControl(Ctrl)
					If .Handle Then
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_GETITEMRECT, i, CInt(@R))
						FButtonLeft = R.Left
					End If
				End With
			End If
		#endif
		Return FButtonLeft
	End Property
	
	Private Property ToolButton.Left(Value As Integer)
	End Property
	
	Private Property ToolButton.Top As Integer
		Dim As Integer i
		If Ctrl Then
			With QControl(Ctrl)
				#ifdef __USE_WINAPI__
					Dim As ..Rect R
					If .Handle Then
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_GETITEMRECT, i, CInt(@R))
						FButtonTop = R.Top
					End If
				#endif
			End With
		End If
		Return FButtonTop
	End Property
	
	Private Property ToolButton.Top(Value As Integer)
	End Property
	
	Private Property ToolButton.Width As Integer
		#ifdef __USE_GTK__
			#ifndef __USE_GTK2__
				FButtonWidth = UnScaleX(gtk_widget_get_allocated_width(Widget))
			#else
				FButtonWidth = UnScaleX(Widget->allocation.width)
			#endif
		#elseif defined(__USE_WINAPI__)
			Dim As Integer i
			If Ctrl Then
				With QControl(Ctrl)
					Dim As ..Rect R
					If .Handle Then
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_GETITEMRECT, i, CInt(@R))
						'The item rectangle is laid out by the toolbar: divide it by the
						'scale of the toolbar, not by the one of this button (they can
						'differ for a moment around a DPI change)
						FButtonWidth = .UnScaleX(R.Right - R.Left)
					End If
				End With
			End If
		#endif
		Return FButtonWidth
	End Property
	
	Private Property ToolButton.Width(Value As Integer)
		FButtonWidth = Value
		#ifdef __USE_WINAPI__
			If Ctrl AndAlso Ctrl->Handle Then
				Var i = SendMessage(Ctrl->Handle, TB_COMMANDTOINDEX, FCommandID, 0)
				Dim As TBBUTTONINFO tbbi
				tbbi.cbSize = SizeOf(tbbi)
				tbbi.dwMask = TBIF_SIZE Or TBIF_BYINDEX
				tbbi.cx = QControl(Ctrl).ScaleX(Value)
				SendMessage(Ctrl->Handle, TB_SETBUTTONINFO, i, Cast(LPARAM, @tbbi))
				If FChild Then
					FChild->Width = Value
					Dim As Rect R
					SendMessage(Ctrl->Handle, TB_GETITEMRECT, i, CInt(@R))
					'The rectangle of the item is realized with the scale of the toolbar
					'(the child follows it): the getters of the child must divide by it
					FChild->SetPhysicalDpi
					If AlignLock > 0 Then
						' A layout pass (a splitter moves the toolbar): the old and the new place are repainted
						'at its end. A repaint here and the copy of the old picture left the old picture of the
						'control beside it for a moment
						AlignAddWindow FChild->Handle
						SetWindowPos FChild->Handle, 0, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, SWP_NOZORDER Or SWP_NOACTIVATE Or SWP_NOREDRAW Or SWP_NOCOPYBITS
						AlignAddWindow FChild->Handle
					Else
						MoveWindow FChild->Handle, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, True
					End If
				End If
			End If
		#endif
	End Property
	
	Private Sub ToolButton.Update()
		#ifdef __USE_WINAPI__
			If Ctrl AndAlso Ctrl->Handle Then
				Var i = SendMessage(Ctrl->Handle, TB_COMMANDTOINDEX, FCommandID, 0)
				If *FCaption <> "" Then
					Dim As TBBUTTON TB
					SendMessage(Ctrl->Handle, TB_GETBUTTON, i, CInt(@TB))
					TB.iString = CInt(FCaption)
					SendMessage(Ctrl->Handle, TB_INSERTBUTTON, i, CInt(@TB))
					SendMessage(Ctrl->Handle, TB_DELETEBUTTON, i + 1, 0)
				End If
				Dim As TBBUTTONINFO tbbi
				tbbi.cbSize = SizeOf(tbbi)
				tbbi.dwMask = TBIF_SIZE Or TBIF_BYINDEX
				'The cx of the button info is a position in the toolbar: with its scale
				tbbi.cx = QControl(Ctrl).ScaleX(FButtonWidth)
				SendMessage(Ctrl->Handle, TB_SETBUTTONINFO, i, Cast(LPARAM, @tbbi))
				If FChild Then
					FChild->Width = FButtonWidth
					Dim As Rect R
					SendMessage(Ctrl->Handle, TB_GETITEMRECT, i, CInt(@R))
					'The rectangle of the item is realized with the scale of the toolbar
					'(the child follows it): the getters of the child must divide by it
					FChild->SetPhysicalDpi
					MoveWindow FChild->Handle, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top, True
				End If
			End If
		#endif
	End Sub
	
	Private Property ToolButton.Height As Integer
		#ifdef __USE_GTK__
			#ifndef __USE_GTK2__
				FButtonHeight = UnScaleY(gtk_widget_get_allocated_height(Widget))
			#else
				FButtonHeight = UnScaleY(Widget->allocation.height)
			#endif
		#elseif defined(__USE_WINAPI__)
			Dim As ..Rect R
			Dim As Integer i
			If Ctrl Then
				With QControl(Ctrl)
					If .Handle Then
						i = SendMessage(.Handle, TB_COMMANDTOINDEX, FCommandID, 0)
						SendMessage(.Handle, TB_GETITEMRECT,i,CInt(@R))
						FButtonHeight = UnScaleY(R.Bottom - R.Top)
					End If
				End With
			End If
		#endif
		Return FButtonHeight
	End Property
	
	Private Property ToolButton.Height(Value As Integer)
	End Property
	
	Private Property ToolButton.Visible As Boolean
		Return FVisible
	End Property
	
	Private Property ToolButton.Visible(Value As Boolean)
		#ifdef __USE_GTK__
			' gtk_widget_show_all of the parent shows the hidden button again while FVisible stays False,
			' so the state is applied always and show_all must skip the hidden button
			FVisible = Value
			If Widget Then
				gtk_widget_set_no_show_all(Widget, Not Value)
				' The icon set while the button was hidden was skipped by show_all: it is shown with the button
				If Value Then gtk_widget_show_all(Widget) Else gtk_widget_set_visible(Widget, False)
			End If
			Exit Property
		#endif
		If Value <> FVisible Then
			FVisible = Value
			If Ctrl Then
				With QControl(Ctrl)
					#ifdef __USE_GTK__
						gtk_widget_set_visible(Widget, FVisible)
'						If FVisible Then
'							gtk_widget_show(Widget)
'						Else
'							gtk_widget_hide(Widget)
'						End If
					#elseif defined(__USE_WINAPI__)
'						Dim As TBBUTTONINFO info
'						info.cbSize = SizeOf(info)
'						info.dwMask = TBIF_STATE
'						info.idCommand = FCommandID
'						SendMessage(Ctrl->Handle, TB_GETBUTTONINFO, FCommandID, Cast(LParam, @info))
'						info.cbSize = SizeOf(info)
'						info.dwMask = TBIF_STATE
'						info.idCommand = FCommandID
'						If Not Value Then
'							If ((info.fsState And tstHidden) <> tstHidden) Then info.fsState = info.fsState Or tstHidden
'						ElseIf ((info.fsState And tstHidden) = tstHidden) Then
'							info.fsState = info.fsState And Not tstHidden
'						End If
'						SendMessage(Ctrl->Handle, TB_SETBUTTONINFO, FCommandID, Cast(LParam, @info))
						SendMessage(.Handle, TB_HIDEBUTTON, FCommandID, MAKELONG(Not FVisible, 0))
					#endif
				End With
			End If
		End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Ctrl Then
				Dim As Message msg
				msg.Msg = CM_ITEMSCHANGED
				Ctrl->ProcessMessage(msg)
			End If
		#endif
	End Property
	
	Private Property ToolButton.Enabled As Boolean
		Return FEnabled
	End Property
	
	Private Property ToolButton.Enabled(Value As Boolean)
		'If Value <> FEnabled Then
			FEnabled = Value
			If Ctrl Then
				With QControl(Ctrl)
					#ifdef __USE_GTK__
						gtk_widget_set_sensitive(Widget, FEnabled)
					#elseif defined(__USE_WINAPI__)
						SendMessage(.Handle, TB_ENABLEBUTTON, FCommandID, MAKELONG(FEnabled, 0))
						SendMessage(.Handle, TB_CHANGEBITMAP, FCommandID, MAKELONG(FImageIndex,0))
					#endif
				End With
			End If
		'End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Ctrl Then
				Dim As Message msg
				msg.Msg = CM_ITEMSCHANGED
				Ctrl->ProcessMessage(msg)
			End If
		#endif
	End Property
	
	Private Property ToolButton.Expand As Boolean
		Return FExpand
	End Property
	
	Private Property ToolButton.Expand(Value As Boolean)
		FExpand = Value
		#ifdef __USE_GTK__
			gtk_tool_item_set_expand(GTK_TOOL_ITEM(Widget), FExpand)
		#endif
	End Property
	
	Private Property ToolButton.Checked As Boolean
		If Ctrl Then
			With QControl(Ctrl)
				#ifdef __USE_GTK__
					If GTK_IS_TOGGLE_TOOL_BUTTON(Widget) Then
						FChecked = gtk_toggle_tool_button_get_active(GTK_TOGGLE_TOOL_BUTTON(Widget))
					Else
						FChecked = False
					End If
				#elseif defined(__USE_WINAPI__)
					FChecked = SendMessage(.Handle, TB_ISBUTTONCHECKED, FCommandID, 0)
				#endif
			End With
		End If
		Return FChecked
	End Property
	
	Private Property ToolButton.Checked(Value As Boolean)
		'If Value <> Checked Then
		FChecked = Value
		If Ctrl Then
			With QControl(Ctrl)
				#ifdef __USE_GTK__
					If GTK_IS_TOGGLE_TOOL_BUTTON(Widget) Then
						'gtk_toggle_tool_button_set_active emits "clicked" (GTK2, GTK3): OnClick is raised once, below,
						'like TB_CHECKBUTTON on Windows, and OnButtonClick of the toolbar is not raised
						'(ToolButtonClicked is the handler of the button with this data)
						g_signal_handlers_block_matched(G_OBJECT(Widget), G_SIGNAL_MATCH_DATA, 0, 0, NULL, NULL, @This)
						gtk_toggle_tool_button_set_active(GTK_TOGGLE_TOOL_BUTTON(Widget), Value)
						g_signal_handlers_unblock_matched(G_OBJECT(Widget), G_SIGNAL_MATCH_DATA, 0, 0, NULL, NULL, @This)
						If OnClick Then OnClick(*Designer, This)
					End If
				#elseif defined(__USE_WINAPI__)
					If .Handle Then
						SendMessage(.Handle, TB_CHECKBUTTON, FCommandID, MAKELONG(FChecked, 0))
						If OnClick Then OnClick(*Designer, This)
					End If
				#endif
			End With
		End If
		If CInt(Value) AndAlso CInt((FState And tstChecked) <> tstChecked) Then
			FState = FState Or tstChecked
		End If
		'End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Not Value Then FState = FState And Not tstChecked
			If Ctrl Then
				Dim As Message msg
				msg.Msg = CM_ITEMSCHANGED
				'A checked button of a group: the toolbar (palette) unchecks the other buttons of its group like
				'TB_CHECKBUTTON of Windows (wParam 1, lParam - the button)
				If Value AndAlso CBool(FStyle And tbsGroup) Then msg.wParam = 1: msg.lParam = Cast(Integer, @This)
				Ctrl->ProcessMessage(msg)
			End If
		#endif
	End Property
	
	Private Operator ToolButton.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Constructor ToolButton
		WLet(FName, "")
		WLet(FImageKey, "")
		WLet(FClassName, "ToolButton")
		#ifdef __USE_GTK__
			Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8("")))
		#endif
		FStyle      = tbsButton
		FEnabled    = 1
		FVisible    = 1
		FState      = tstEnabled
		WLet(FCaption, "")
		WLet(FHint, "")
		FShowHint   = False
		FImageIndex = -1
	End Constructor
	
	Private Destructor ToolButton
		#ifdef __USE_GTK__
			' Dynamic buttons watch Widget with a weak pointer (ToolButtons.Add, ToolGroupButtons.Add),
			' it must be removed with every GTK version, otherwise GLib writes into this freed button later
			If FDynamic AndAlso Widget <> 0 Then g_object_remove_weak_pointer(G_OBJECT(Widget), Cast(gpointer Ptr, @Widget))
			#ifndef __USE_GTK2__
				#ifndef __FB_WIN32__
					If Widget <> 0 AndAlso GTK_IS_WIDGET(Widget) Then
						#ifdef __USE_GTK4__
							gtk_widget_destroy(Widget)
						#else
							gtk_widget_destroy(Widget)
						#endif
					End If
				#endif
			#endif
		#elseif defined(__USE_WINAPI__)
			If DropDownMenu.Handle Then DestroyMenu DropDownMenu.Handle
		#endif
		If FHint Then _Deallocate(FHint)
		If FCaption Then _Deallocate(FCaption)
		If FImageKey Then _Deallocate(FImageKey)
		If FName Then _Deallocate(FName)
	End Destructor
	
	Private Property ToolButtons.Count As Integer
		Return FButtons.Count
	End Property
	
	Private Property ToolButtons.Count(Value As Integer)
	End Property
	
	Private Property ToolButtons.Item(Index As Integer) As ToolButton Ptr
		Return Cast(ToolButton Ptr, FButtons.Items[Index])
	End Property
	
	Private Property ToolButtons.Item(ByRef Key As WString) As ToolButton Ptr
		If IndexOf(Key) <> -1 Then Return Cast(ToolButton Ptr, FButtons.Items[IndexOf(Key)])
		Return 0
	End Property
	
	Private Property ToolButtons.Item(Index As Integer, Value As ToolButton Ptr)
		'QToolButton(FButtons.Items[Index]) = Value
	End Property
	
	#ifdef __USE_GTK__
		Private Sub ToolButtons.ToolButtonClicked Cdecl(gtoolbutton As GtkToolButton Ptr, user_data As Any Ptr)
			Dim As ToolButton Ptr tbut = user_data
			If tbut Then
				' The whole button (tbsWholeDropdown) only shows its menu (on_popup_menu), like on Windows:
				' its own click is not raised, otherwise the command runs while the menu is open
				If (tbut->Style And tbsWholeDropdown) = tbsWholeDropdown AndAlso tbut->DropDownMenu.Count > 0 Then Exit Sub
				' The button of a group which becomes unchecked when another one is checked is clicked by GTK too (GTK2, GTK3);
				' on Windows only the checked button raises the click
				If GTK_IS_RADIO_TOOL_BUTTON(gtoolbutton) AndAlso gtk_toggle_tool_button_get_active(GTK_TOGGLE_TOOL_BUTTON(gtoolbutton)) = 0 Then Exit Sub
				If tbut->OnClick Then tbut->OnClick(*tbut->Designer, *tbut)
				If tbut->Ctrl AndAlso *tbut->Ctrl Is ToolBar Then
					Dim As ToolBar Ptr tb = Cast(ToolBar Ptr, tbut->Ctrl)
					If tb->OnButtonClick Then tb->OnButtonClick(*tb->Designer, *tb, *tbut)
				End If
			End If
		End Sub
		
		Private Sub on_menu_position Cdecl(ByVal menu_ As GtkMenu Ptr, ByVal x As gint Ptr, ByVal y As gint Ptr, ByVal push_in As gboolean Ptr, ByVal user_data As gpointer)
			#ifndef __USE_GTK4__
				Dim As GtkWidget Ptr btnWidget = GTK_WIDGET(user_data)
				Dim As GdkWindow Ptr Window1 = gtk_widget_get_window(gtk_widget_get_parent(btnWidget))
				Dim As GtkAllocation allocation
				Dim As gint bx, by
				gtk_widget_get_allocation(btnWidget, @allocation)
				gdk_window_get_origin(Window1, @bx, @by)
				*x = bx + allocation.x
				*y = by + allocation.y + allocation.height
				*push_in = False
			#endif
		End Sub

		Private Sub on_popup_menu Cdecl(btnWidget As GtkWidget Ptr, Menu_ As GtkMenu Ptr)
			#ifdef __USE_GTK4__
				gtk4compat_menu_popup_at Menu_, btnWidget, 0, gtk_widget_get_height(btnWidget)
			#else
				gtk_menu_popup(Menu_, NULL, NULL, Cast(GtkMenuPositionFunc, @on_menu_position), btnWidget, 1, gtk_get_current_event_time())
			#endif
		End Sub
	#endif
	
	Private Function ToolButtons.Add(FStyle As ToolButtonStyle = tbsAutosize, FImageIndex As Integer = -1, Index As Integer = -1, FClick As NotifyEvent = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As ToolButtonState = tstEnabled) As ToolButton Ptr
		Dim As ToolButton Ptr PButton
		PButton = _New( ToolButton)
		PButton->FDynamic = True
		FButtons.Add PButton
		With *PButton
			.Style          = FStyle
			#ifdef __USE_GTK__
				If GTK_IS_WIDGET(.Widget) Then 
					#ifdef __USE_GTK4__
						gtk_widget_destroy(widget)
					#else
						gtk_widget_destroy(.Widget)
					#endif
				End If
				Select Case FStyle
				Case tbsSeparator
					.Widget = GTK_WIDGET(gtk_separator_tool_item_new())
				Case tbsCustom
					.Widget = GTK_WIDGET(gtk_tool_item_new())
				Case Else
					Select Case FStyle
					Case tbsButton, tbsButton Or tbsAutosize
						.Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8(FCaption)))
					Case tbsAutosize
						.Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8(FCaption)))
					Case tbsCheck, tbsCheck Or tbsAutosize
						.Widget = GTK_WIDGET(gtk_toggle_tool_button_new())
					Case tbsCheckGroup, tbsCheckGroup Or tbsAutosize
						If FButtons.Count > 1 AndAlso GTK_IS_RADIO_TOOL_BUTTON(QToolButton(FButtons.Item(FButtons.Count - 2)).Widget) Then
							.Widget = GTK_WIDGET(gtk_radio_tool_button_new_from_widget(GTK_RADIO_TOOL_BUTTON(QToolButton(FButtons.Item(FButtons.Count - 2)).Widget)))
						Else
							.Widget = GTK_WIDGET(gtk_radio_tool_button_new(NULL))
						End If
					Case tbsGroup, tbsGroup Or tbsAutosize
						If FButtons.Count > 1 AndAlso GTK_IS_RADIO_TOOL_BUTTON(QToolButton(FButtons.Item(FButtons.Count - 2)).Widget) Then
							.Widget = GTK_WIDGET(gtk_radio_tool_button_new_from_widget(GTK_RADIO_TOOL_BUTTON(QToolButton(FButtons.Item(FButtons.Count - 2)).Widget)))
						Else
							.Widget = GTK_WIDGET(gtk_radio_tool_button_new(NULL))
						End If
					Case tbsDropDown, tbsDropDown Or tbsAutosize
						.Widget = GTK_WIDGET(gtk_menu_tool_button_new(NULL, ToUtf8(FCaption)))
						gtk_menu_tool_button_set_menu(GTK_MENU_TOOL_BUTTON(.Widget), .DropDownMenu.Handle)
						gtk_tool_item_set_is_important(GTK_TOOL_ITEM(.Widget), True)
					Case tbsNoPrefix
						.Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8(FCaption)))
					Case tbsShowText, tbsShowText Or tbsAutosize
						.Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8(FCaption)))
					Case tbsWholeDropdown, tbsWholeDropdown Or tbsAutosize
						.Widget = GTK_WIDGET(gtk_menu_tool_button_new(NULL, ToUtf8(FCaption)))
						gtk_menu_tool_button_set_menu(GTK_MENU_TOOL_BUTTON(.Widget), .DropDownMenu.Handle)
						g_signal_connect(.Widget, "clicked", G_CALLBACK(@on_popup_menu), .DropDownMenu.Handle)
						gtk_tool_item_set_is_important(GTK_TOOL_ITEM(.Widget), True)
					Case Else
						.Widget = GTK_WIDGET(gtk_tool_button_new(NULL, ToUtf8(FCaption)))
					End Select
					If GTK_IS_TOOL_BUTTON(.Widget) Then gtk_tool_button_set_label(GTK_TOOL_BUTTON(.Widget), ToUtf8(FCaption))
					gtk_tool_item_set_tooltip_text(GTK_TOOL_ITEM(.Widget), ToUtf8(FHint))
					'The button is not on the toolbar yet: State below does not check the widget. Before the handler: OnClick is not raised
					If CBool(FState And tstChecked) AndAlso CBool(GTK_IS_TOGGLE_TOOL_BUTTON(.Widget)) Then gtk_toggle_tool_button_set_active(GTK_TOGGLE_TOOL_BUTTON(.Widget), True)
					g_signal_connect(.Widget, "clicked", G_CALLBACK(@ToolButtonClicked), PButton)
				End Select
				
				gtk_widget_show_all(.Widget)
				' Widget becomes 0 when GTK destroys it (e.g. with the main window), so the destructor does not touch freed memory
				g_object_add_weak_pointer(G_OBJECT(.Widget), Cast(gpointer Ptr, @.Widget))
			#endif
			.State        = FState
			.ImageIndex     = FImageIndex
			.Hint           = FHint
			.ShowHint       = FShowHint
			.Name         = FKey
			.Caption        = FCaption
			.CommandID      = 10 + FButtons.Count
			.OnClick        = FClick
		End With
		PButton->Ctrl = Parent
		#ifdef __USE_GTK__
			If Parent Then
				gtk_toolbar_insert(GTK_TOOLBAR(Parent->Handle), GTK_TOOL_ITEM(PButton->Widget), Index)
			End If
		#elseif defined(__USE_WINAPI__)
			Dim As TBBUTTON TB
			TB.fsState   = FState
			TB.fsStyle   = FStyle
			TB.iBitmap   = PButton->ImageIndex
			TB.idCommand = PButton->CommandID
			If FCaption <> "" Then
				TB.iString = CInt(@FCaption)
			Else
				TB.iString = 0
			End If
			TB.dwData = Cast(DWORD_PTR,@PButton->DropDownMenu)
			If Parent Then
				If Index <> -1 Then
					SendMessage(Parent->Handle, TB_INSERTBUTTON, Index, CInt(@TB))
				Else
					SendMessage(Parent->Handle, TB_ADDBUTTONS, 1, CInt(@TB))
				End If
			End If
		#endif
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(ToolBar Ptr, Parent)->UpdateButtons
		#endif
		Return PButton
	End Function
	
	Private Function ToolButtons.Add(FStyle As ToolButtonStyle = tbsAutosize, ByRef ImageKey As WString, Index As Integer = -1, FClick As NotifyEvent = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As ToolButtonState = tstEnabled) As ToolButton Ptr
		Dim As ToolButton Ptr PButton
		If Parent AndAlso Cast(ToolBar Ptr, Parent)->ImagesList Then
			With *Cast(ToolBar Ptr, Parent)->ImagesList
				PButton = Add(FStyle, .IndexOf(ImageKey), Index, FClick, FKey, FCaption, FHint, FShowHint, FState)
			End With
		Else
			PButton = Add(FStyle, -1, Index, FClick, FKey, FCaption, FHint, FShowHint, FState)
		End If
		If PButton Then PButton->ImageKey         = ImageKey
		Return PButton
	End Function

	Private Function ToolButtons.Add(PButton As ToolButton Ptr, Index As Integer = -1) As ToolButton Ptr
		FButtons.Add PButton
		With *PButton
			.CommandID      = 10 + FButtons.Count
		End With
		PButton->Ctrl = Parent
		#ifdef __USE_GTK__
			If Parent Then
				gtk_toolbar_insert(GTK_TOOLBAR(Parent->Handle), GTK_TOOL_ITEM(PButton->Widget), Index)
			End If
		#elseif defined(__USE_WINAPI__)
			Dim As TBBUTTON TB
			TB.fsState   = PButton->State
			TB.fsStyle   = PButton->Style
			TB.iBitmap   = PButton->ImageIndex
			TB.idCommand = PButton->CommandID
			If PButton->Caption <> "" Then
				TB.iString = CInt(@PButton->Caption)
			Else
				TB.iString = 0
			End If
			TB.dwData = Cast(DWORD_PTR, @PButton->DropDownMenu)
			If Parent Then
				If Index <> -1 Then
					SendMessage(Parent->Handle, TB_INSERTBUTTON, Index, CInt(@TB))
				Else
					SendMessage(Parent->Handle, TB_ADDBUTTONS, 1, CInt(@TB))
				End If
			End If
		#endif
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(ToolBar Ptr, Parent)->UpdateButtons
		#endif
		Return PButton
	End Function
	
	Private Sub ToolButtons.Remove(Index As Integer)
		FButtons.Remove Index
		If Parent Then
			#ifdef __USE_WINAPI__
				SendMessage(Parent->Handle, TB_DELETEBUTTON,Index,0)
			#endif
		End If
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(ToolBar Ptr, Parent)->UpdateButtons
		#endif
	End Sub
	
	Private Function ToolButtons.IndexOf(ByRef FButton As ToolButton Ptr) As Integer
		Return FButtons.IndexOf(FButton)
	End Function
	
	Private Function ToolButtons.IndexOf(ByRef Key As WString) As Integer
		For i As Integer = 0 To Count - 1
			If QToolButton(FButtons.Items[i]).Name = Key Then Return i
		Next i
		Return -1
	End Function
	
	Private Sub ToolButtons.Clear
		For i As Integer = Count - 1 To 0 Step -1
			If QToolButton(FButtons.Items[i]).FDynamic Then _Delete( @QToolButton(FButtons.Items[i]))
		Next i
		FButtons.Clear
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(ToolBar Ptr, Parent)->UpdateButtons
		#endif
	End Sub
	
	Private Operator ToolButtons.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Constructor ToolButtons
		This.Clear
	End Constructor
	
	Private Destructor ToolButtons
		This.Clear
	End Destructor
	
	Private Property ToolBar.AutoSize As Boolean
		#ifdef __USE_WINAPI__
			FAutosize = StyleExists(TBSTYLE_AUTOSIZE)
		#endif
		Return FAutosize
	End Property
	
	Private Property ToolBar.AutoSize(Value As Boolean)
		FAutosize = Value
		#ifdef __USE_WINAPI__
			ChangeStyle TBSTYLE_AUTOSIZE, Value
			If FHandle Then If FAutosize Then Perform(TB_AUTOSIZE, 0, 0)
		#endif
	End Property
	
	Private Property ToolBar.Flat As Boolean
		#ifdef __USE_WINAPI__
			FFlat = StyleExists(TBSTYLE_FLAT)
		#endif
		Return FFlat
	End Property
	
	Private Property ToolBar.Flat(Value As Boolean)
		FFlat = Value
		#ifdef __USE_WINAPI__
			ChangeStyle TBSTYLE_FLAT, Value
		#endif
	End Property
	
	Private Property ToolBar.List As Boolean
		#ifdef __USE_WINAPI__
			FList = StyleExists(TBSTYLE_LIST)
		#endif
		Return FList
	End Property
	
	Private Property ToolBar.List(Value As Boolean)
		FList = Value
		#ifdef __USE_GTK__
			gtk_toolbar_set_style(GTK_TOOLBAR(widget), IIf(Value, GTK_TOOLBAR_BOTH_HORIZ, GTK_TOOLBAR_BOTH))
		#elseif defined(__USE_WINAPI__)
			ChangeStyle TBSTYLE_LIST, Value
		#endif
	End Property
	
	
	Private Property ToolBar.Divider As Boolean
		#ifdef __USE_WINAPI__
			FDivider = Not StyleExists(CCS_NODIVIDER)
		#endif
		Return FDivider
	End Property
	
	Private Property ToolBar.Divider(Value As Boolean)
		FDivider = Value
		#ifdef __USE_WINAPI__
			ChangeStyle CCS_NODIVIDER, Not Value
		#endif
	End Property
	
	Private Property ToolBar.Transparency As Boolean
		#ifdef __USE_WINAPI__
			FTransparent = StyleExists(TBSTYLE_TRANSPARENT)
		#endif
		Return FTransparent
	End Property
	
	Private Property ToolBar.Transparency(Value As Boolean)
		FTransparent = Value
		#ifdef __USE_WINAPI__
			ChangeStyle TBSTYLE_TRANSPARENT, Value
		#endif
	End Property
	
	Private Property ToolBar.BitmapWidth As Integer
		Return FBitmapWidth
	End Property
	
	Private Property ToolBar.BitmapWidth(Value As Integer)
		FBitmapWidth = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(TB_SETBITMAPSIZE, 0, MAKELONG(FBitmapWidth, FBitmapHeight))
		#endif
	End Property
	
	Private Property ToolBar.BitmapHeight As Integer
		Return FBitmapHeight
	End Property
	
	Private Property ToolBar.BitmapHeight(Value As Integer)
		FBitmapHeight = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(TB_SETBITMAPSIZE, 0, MAKELONG(FBitmapWidth, FBitmapHeight))
		#endif
	End Property
	
	Private Property ToolBar.ButtonWidth As Integer
		#ifdef __USE_WINAPI__
			If Handle Then
				Var Size = Perform(TB_GETBUTTONSIZE, 0, 0)
				FButtonWidth = UnScaleX(LoWord(Size))
			End If
		#endif
		Return FButtonWidth
	End Property
	
	Private Property ToolBar.ButtonWidth(Value As Integer)
		FButtonWidth = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(TB_SETBUTTONSIZE,0,MAKELONG(FButtonWidth,FButtonHeight))
		#endif
	End Property
	
	Private Property ToolBar.ButtonHeight As Integer
		#ifdef __USE_WINAPI__
			If Handle Then
				Var Size = Perform(TB_GETBUTTONSIZE, 0, 0)
				FButtonHeight = UnScaleY(HiWord(Size))
			End If
		#endif
		Return FButtonHeight
	End Property
	
	Private Property ToolBar.ButtonHeight(Value As Integer)
		FButtonHeight = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(TB_SETBUTTONSIZE,0,MAKELONG(FButtonWidth,FButtonHeight))
		#endif
	End Property
	
	Private Property ToolBar.Wrapable As Boolean
		#ifdef __USE_WINAPI__
			FWrapable = StyleExists(TBSTYLE_WRAPABLE)
		#endif
		Return FWrapable
	End Property
	
	Private Property ToolBar.Wrapable(Value As Boolean)
		FWrapable = Value
		#ifdef __USE_WINAPI__
			ChangeStyle TBSTYLE_WRAPABLE, Value
		#endif
	End Property
	
	Private Property ToolBar.Caption ByRef As WString
		Return Text
	End Property
	
	Private Property ToolBar.Caption(ByRef Value As WString)
		Text = Value
	End Property
	
	Private Sub ToolBar.WndProc(ByRef Message As Message)
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub ToolBar.SetDark(Value As Boolean)
			Base.SetDark Value
			If Value Then
				SetWindowTheme(FHandle, "DarkMode_InfoPaneToolbar", nullptr) ' "DarkMode", "DarkMode_InfoPaneToolbar", "DarkMode_BBComposited", "DarkMode_InactiveBBComposited", "DarkMode_MaxBBComposited", "DarkMode_MaxInactiveBBComposited"
				Brush.Handle = hbrBkgnd
				Dim As HWND hwndTT = Cast(HWND, SendMessage(FHandle, TB_GETTOOLTIPS, 0, 0))
				SetWindowTheme(hwndTT, "DarkMode_Explorer", nullptr)
				'SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
			Else
				Dim As HWND hwndTT = Cast(HWND, SendMessage(FHandle, TB_GETTOOLTIPS, 0, 0))
				SetWindowTheme(hwndTT, NULL, NULL)
			End If
			'SendMessage FHandle, WM_THEMECHANGED, 0, 0
		End Sub
		
		Private Sub ToolBar.SetButtonSizes()
			Dim As ..Rect R
			GetWindowRect Handle, @R
			If AutoSize Then
				'The physical height back to design units: the raw pixel height would
				'grow the bar with every align pass on a monitor with DPI over 100%
				FHeight = UnScaleY(R.Bottom - R.Top)
			End If
			Dim As Integer ExpandCount, ButtonsWidth, SpaceWidth, ShareWidth
			For i As Integer = 0 To Buttons.Count - 1
				If Buttons.Item(i)->Expand Then
					ExpandCount += 1
				Else
					ButtonsWidth += Buttons.Item(i)->Width
				End If
			Next
			If ExpandCount > 0 Then
				SpaceWidth = UnScaleX(R.Right - R.Left) - ButtonsWidth
				'A bar narrower than its fixed buttons leaves no room for the expanding ones. A
				'negative width must not reach TB_SETBUTTONINFO: its cx is a word, so -1 became
				'65535 pixels, the drop-downs covered the whole bar and the buttons at its right
				'end were pushed out of it (the Form/Code toggles of the tab's toolbar). They
				'shrink to the minimum instead; once the bar is wide again a WM_SIZE sizes them
				'from its new width.
				If SpaceWidth < ExpandCount Then SpaceWidth = ExpandCount
				ShareWidth = SpaceWidth \ ExpandCount
				For i As Integer = 0 To Buttons.Count - 1
					If Buttons.Item(i)->Expand Then
						Buttons.Item(i)->Width = ShareWidth
					End If
				Next
			End If
		End Sub
	#endif
	
	#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		Private Sub ToolBar.UpdateButtons()
			If FHandle = 0 Then Exit Sub
			Dim As UString Items
			For i As Integer = 0 To Buttons.Count - 1
				With *Buttons.Item(i)
					Dim As String Flag
					'A custom button with a control: a gap of the width of the control (6 and the width in pixels)
					If .Style = tbsCustom AndAlso .Child <> 0 Then
						If i > 0 Then Items &= Chr(10)
						#ifdef __USE_JNI__
							'7 - the gap takes the free width of the bar (Expand), the width of the control is its least one
							Items &= IIf(.Expand, "7", "6") & ScaleX(.Child->Width)
						#else
							'Web: the width of the button (like on Windows), 7 - the gap takes the free width of the bar (Expand)
							#ifdef __USE_APPLE__
								'Expand: the least width, the host gives it the free width of the bar (the Child has the last one)
								Items &= IIf(.Expand, "760", "6" & ScaleX(IIf(.Width > 0, .Width, .Child->Width)))
							#else
								Items &= IIf(.Expand, "7", "6") & ScaleX(IIf(.Width > 0 AndAlso Not .Expand, .Width, .Child->Width))
							#endif
						#endif
						Continue For
					End If
					If .Style And tbsSeparator Then
						Flag = "3"
					ElseIf Not .Visible Then
						Flag = "4"
					ElseIf Not .Enabled Then
						Flag = "1"
					ElseIf .Checked Then
						Flag = "2"
					Else
						Flag = "0"
					End If
					If i > 0 Then Items &= Chr(10)
					Items &= Flag & IIf(.Caption <> "", .Caption, IIf(.Hint <> "", .Hint, .Name))
					'"Text\tImage\tOptions" (Web: and "\tHint"). The picture is the one of the resource name like
					'Bitmap.LoadFromResourceName. Options: S - the caption is shown by the picture (like a toolbar with
					'labels of Windows), D - an arrow of the drop-down menu, W - the whole button opens the menu
					Dim As String Options
					If .Caption <> "" Then Options &= "S"
					If .Style And tbsWholeDropdown Then
						Options &= "W"
					ElseIf .Style And tbsDropDown Then
						Options &= "D"
					End If
					Items &= Chr(9) & FindResourceFile(.ImageKey) & Chr(9) & Options
					#ifndef __USE_JNI__
						Items &= Chr(9) & IIf(.Hint <> "", .Hint, .Caption)
					#endif
				End With
			Next
			SetButtons(FHandle, ToUtf8(Items))
			#ifdef __USE_WASM__
				'The gaps are laid out now: the controls of the custom buttons are put over them (CM_SIZE)
				Dim As Message msg
				msg.Msg = CM_SIZE
				ProcessMessage(msg)
				'A band of a ReBar gets the width of the new buttons
				If FParent AndAlso Cast(Control Ptr, FParent)->ClassName = "ReBar" Then Cast(Control Ptr, FParent)->RequestAlign
			#endif
		End Sub
	#endif

	Private Sub ToolBar.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Message.Msg = CM_ITEMSCHANGED Then
				'A button of a group was checked (ToolButton.Checked): the other ones of its group (the buttons with
				'tbsGroup next to it) are unchecked
				If Message.wParam = 1 AndAlso Message.lParam <> 0 Then
					Dim As ToolButton Ptr PButton = Cast(ToolButton Ptr, Message.lParam), PItem
					Dim As Integer ButtonIndex = Buttons.IndexOf(PButton), j
					If ButtonIndex > -1 Then
						For j = ButtonIndex - 1 To 0 Step -1
							PItem = Buttons.Item(j)
							If (PItem->Style And tbsGroup) = 0 Then Exit For
							If PItem->Checked Then PItem->Checked = False
						Next
						For j = ButtonIndex + 1 To Buttons.Count - 1
							PItem = Buttons.Item(j)
							If (PItem->Style And tbsGroup) = 0 Then Exit For
							If PItem->Checked Then PItem->Checked = False
						Next
					End If
				End If
				UpdateButtons
				Message.Handled = True
			End If
			'The controls of the custom buttons are put over the gaps of their buttons (Web: CM_PAINT - the row of the
			'buttons was shown or got another size, SETBUTTONS of mff_lib.js)
			If Message.Msg = CM_SIZE OrElse Message.Msg = CM_PAINT Then
				For i As Integer = 0 To Buttons.Count - 1
					With *Buttons.Item(i)
						If .Style = tbsCustom AndAlso .Child <> 0 Then
							Dim As Integer x = ButtonsItemLeft(FHandle, i)
							#ifdef __USE_JNI__
								'the height of the bar: the Height of Windows is too low for the text of Android (it was cut), a
								'Spinner and an EditText have their text in the middle like the buttons (mffActivity.buttonsSet)
								'the width of the gap (Expand: the free width of the bar)
								If x <> -1 Then
									Dim As Integer w = ButtonsItemWidth(FHandle, i)
									.Child->SetBounds UnScaleX(x), 0, IIf(w > 0, UnScaleX(w), .Child->Width), This.Height
								End If
							#else
								'Web: the width of the gap (Expand), one line high in the middle of the bar (the Height of a
								'ComboBox of Windows is the one with its list)
								If x <> -1 Then
									'(at least 20 pixels: a too low Height of a SearchBox or a TextBox is not usable)
									Dim As Integer w = UnScaleX(ButtonsItemWidth(FHandle, i)), h = .Child->Height
									If h < 20 Then h = 20
									If h > 24 Then h = 24
									If h > This.Height Then h = This.Height
									.Child->SetBounds UnScaleX(x), Max(0, (This.Height - h) \ 2), IIf(w > 0, w, .Child->Width), h
								End If
							#endif
						End If
					End With
				Next
			End If
			If Message.Msg = CM_CHANGE Then
				Dim As Integer Index
				#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					'&h10000: the arrow of a drop-down button was pressed (mffActivity.buttonsSet)
					Index = Message.wParam And &hFFFF
				#else
					Index = GetPosition(FHandle)
				#endif
				If Index >= 0 AndAlso Index < Buttons.Count Then
					With *Buttons.Item(Index)
						#ifdef __USE_WASM__
							'The arrow of a drop-down button (or the whole button, tbsWholeDropdown) was pressed (SETBUTTONS of
							'mff_lib.js): its menu is shown under it, data-x and data-y are the pixels of the page
							Dim As ZString Ptr pValue = GetAttribute(FHandle, "data-dropdown")
							Dim As Boolean bDropDown = *pValue = "1"
							FreePtr(pValue)
							If bDropDown AndAlso .DropDownMenu.Count > 0 Then
								Dim As Integer x, y
								pValue = GetAttribute(FHandle, "data-x"): x = ValInt(*pValue): FreePtr(pValue)
								pValue = GetAttribute(FHandle, "data-y"): y = ValInt(*pValue): FreePtr(pValue)
								.DropDownMenu.Popup(x, y)
								Message.Handled = True
								Exit Sub
							End If
						#elseif defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
							'The whole button (tbsWholeDropdown) or the arrow of a drop-down button shows its menu
							If CBool((.Style And tbsWholeDropdown) = tbsWholeDropdown OrElse (Message.wParam And &h10000) <> 0) AndAlso .DropDownMenu.Count > 0 Then
								.DropDownMenu.Popup(0, 0)
								Message.Handled = True
								Exit Sub
							End If
						#endif
						'A button of a check group stays checked when it is pressed again (like on Windows)
						If (.Style And tbsCheckGroup) = tbsCheckGroup Then
							If Not .Checked Then .Checked = True
						ElseIf .Style And tbsCheck Then
							.Checked = Not .Checked
						End If
						If .OnClick Then .OnClick(*.Designer, *Buttons.Item(Index))
					End With
					If OnButtonClick Then OnButtonClick(*Designer, This, *Buttons.Item(Index))
				End If
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case WM_PAINT
				If g_darkModeSupported AndAlso g_darkModeEnabled Then
					If Not FDarkMode Then
						SetDark True
'						FDarkMode = True
'						SetWindowTheme(FHandle, "DarkMode_InfoPaneToolbar", nullptr) ' "DarkMode", "DarkMode_InfoPaneToolbar", "DarkMode_BBComposited", "DarkMode_InactiveBBComposited", "DarkMode_MaxBBComposited", "DarkMode_MaxInactiveBBComposited"
'						Brush.Handle = hbrBkgnd
'						SendMessageW(FHandle, WM_THEMECHANGED, 0, 0)
					End If
				End If
				Message.Result = 0
			Case WM_SIZE
				SetButtonSizes()
			Case WM_DPICHANGED
				Base.ProcessMessage(Message)
				Perform(TB_SETBITMAPSIZE, 0, MAKELONG(ScaleX(FBitmapWidth), ScaleY(FBitmapHeight)))
				If ImagesList Then ImagesList->SetImageSize FBitmapWidth, FBitmapHeight, xdpi, ydpi
				If HotImagesList Then HotImagesList->SetImageSize FBitmapWidth, FBitmapHeight, xdpi, ydpi
				If DisabledImagesList Then DisabledImagesList->SetImageSize FBitmapWidth, FBitmapHeight, xdpi, ydpi
				If ImagesList AndAlso ImagesList->Handle Then Perform(TB_SETIMAGELIST, 0, CInt(ImagesList->Handle))
				If HotImagesList AndAlso HotImagesList->Handle Then Perform(TB_SETHOTIMAGELIST, 0, CInt(HotImagesList->Handle))
				If DisabledImagesList AndAlso DisabledImagesList->Handle Then Perform(TB_SETDISABLEDIMAGELIST, 0, CInt(DisabledImagesList->Handle))
				If ImagesList AndAlso ImagesList->Handle Then SendMessage(FHandle, TB_SETIMAGELIST, 0, CInt(ImagesList->Handle))
				For i As Integer = 0 To Buttons.Count - 1
					Buttons.Item(i)->xdpi = xdpi
					Buttons.Item(i)->ydpi = ydpi
					Buttons.Item(i)->Update
				Next
				Dim As ..Size sz
				SendMessage FHandle, TB_GETIDEALSIZE, False, Cast(LPARAM, @sz)
				sz.cx = 10000
				sz.cy = ScaleY(FHeight)
				SendMessage FHandle, TB_GETIDEALSIZE, 1, Cast(LPARAM, @sz)
				SetBounds FLeft, FTop, FWidth, UnScaleY(sz.cy)
				If Parent Then Parent->RequestAlign
				Return
			Case WM_COMMAND
				GetDropDownMenuItems
				For i As Integer = 0 To FPopupMenuItems.Count -1
					If QMenuItem(FPopupMenuItems.Items[i]).Command = Message.wParamLo Then
						If QMenuItem(FPopupMenuItems.Items[i]).OnClick Then QMenuItem(FPopupMenuItems.Items[i]).OnClick(*QMenuItem(FPopupMenuItems.Items[i]).Designer, QMenuItem(FPopupMenuItems.Items[i]))
						Exit For
					End If
				Next i
			Case WM_DESTROY
				If ImagesList Then Perform(TB_SETIMAGELIST, 0, 0)
				If HotImagesList Then Perform(TB_SETHOTIMAGELIST, 0, 0)
				If DisabledImagesList Then Perform(TB_SETDISABLEDIMAGELIST, 0, 0)
			Case CM_COMMAND
				Dim As Integer Index
				Dim As TBBUTTON TB
				If Message.wParam <> 0 Then
					Index = Perform(TB_COMMANDTOINDEX, Message.wParam, 0)
					If Perform(TB_GETBUTTON, Index, CInt(@TB)) Then
						If Buttons.Item(Index)->OnClick Then (Buttons.Item(Index))->OnClick(*Buttons.Item(Index)->Designer, *Buttons.Item(Index))
						If OnButtonClick Then OnButtonClick(*Designer, This, *Buttons.Item(Index))
					End If
				End If
			Case CM_NOTIFY
				Dim As TBNOTIFY Ptr Tbn
				Dim As TBBUTTON TB
				Dim As ..Rect R
				Dim As Integer i
				Tbn = Cast(TBNOTIFY Ptr,Message.lParam)
				Select Case Tbn->hdr.code
				Case TBN_DROPDOWN
					If Tbn->iItem <> -1 Then
						SendMessage(Tbn->hdr.hwndFrom, TB_GETRECT, Tbn->iItem, CInt(@R))
						MapWindowPoints(Tbn->hdr.hwndFrom, 0, Cast(..Point Ptr, @R), 2)
						i = SendMessage(Tbn->hdr.hwndFrom, TB_COMMANDTOINDEX, Tbn->iItem, 0)
						If SendMessage(Tbn->hdr.hwndFrom, TB_GETBUTTON, i, CInt(@TB)) Then
							bDropdownIndex = i
							TrackPopupMenu(Buttons.Item(i)->DropDownMenu.Handle, 0, R.Left, R.Bottom, 0, Tbn->hdr.hwndFrom, NULL)
							bDropdownIndex = -1
						End If
					End If
				Case NM_CUSTOMDRAW
					If g_darkModeSupported AndAlso g_darkModeEnabled AndAlso FDefaultBackColor = FBackColor Then
						Dim As LPNMCUSTOMDRAW nmcd = Cast(LPNMCUSTOMDRAW, Message.lParam)
						Select Case nmcd->dwDrawStage
						Case CDDS_PREPAINT
							FillRect nmcd->hdc, @nmcd->rc, hbrBkgnd
							Message.Result = CDRF_NOTIFYPOSTPAINT
							Return
						Case CDDS_POSTPAINT
							Dim As HPEN SeparatorPen = CreatePen(PS_SOLID, 1, darkHlBkColor) 'BGR(48, 48, 48))
							Dim As HPEN DropDownPen = CreatePen(PS_SOLID, 1, BGR(215, 215, 215))
							Dim As HPEN HotItemPen = CreatePen(PS_SOLID, 1, IIf(bDropdownIndex = -1, BGR(33, 33, 33), BGR(13, 13, 13)))
							Dim As HPEN PrevPen = SelectObject(nmcd->hdc, SeparatorPen)
							Dim As HBRUSH HotItemBrush = CreateSolidBrush(IIf(bDropdownIndex = -1, BGR(67, 67, 67), BGR(33, 33, 33)))
							Dim As HBRUSH PrevBrush = SelectObject(nmcd->hdc, HotItemBrush)
							Dim As Integer iHotItem, iLeft, iTop, iWidth, iDropDownWidth, iDropDownHeight
							Dim As ..Rect rc, rcOffset
							iHotItem = SendMessage(FHandle, TB_GETHOTITEM, 0, 0)
							For i As Integer = 0 To Buttons.Count - 1
								If Buttons.Item(i)->Style = ToolButtonStyle.tbsSeparator Then
									Dim As TBBUTTON tbb
									SendMessage(FHandle, TB_GETITEMRECT, i, Cast(LPARAM, @rc))
									If SendMessage(FHandle, TB_GETBUTTON, i, Cast(LPARAM, @tbb)) AndAlso (tbb.fsState And TBSTATE_WRAP) Then
										'A wrapped separator (a vertical Wrapable toolbar like the Pin of the bottom panel) is a horizontal line
										'in the gap under its row: its item rect is the row by the previous button and this gap (as high as the
										'width of the separator) under it. Filling the whole rect would cut that button
										'The theme draws it by the last button of its row too (where it was before the wrap): it is filled
										For k As Integer = i - 1 To 0 Step -1
											Dim As ..Rect rcPrev
											If SendMessage(FHandle, TB_GETITEMRECT, k, Cast(LPARAM, @rcPrev)) AndAlso rcPrev.Right > rcPrev.Left Then
												rcPrev.Left = rcPrev.Right
												rcPrev.Right = rcPrev.Left + (rc.Right - rc.Left)
												FillRect nmcd->hdc, @rcPrev, hbrBkgnd
												Exit For
											End If
										Next k
										Dim As ..Rect rcGap
										GetClientRect FHandle, @rcGap
										rcGap.Top = rc.Bottom - (rc.Right - rc.Left)
										rcGap.Bottom = rc.Bottom
										FillRect nmcd->hdc, @rcGap, hbrBkgnd
										SelectObject(nmcd->hdc, SeparatorPen)
										Dim As Integer iLineY = (rcGap.Top + rcGap.Bottom) \ 2 - 1 'the upper one of the two lines of the theme
										MoveToEx nmcd->hdc, rcGap.Left + ScaleX(2), iLineY, 0
										LineTo nmcd->hdc, rcGap.Right - ScaleX(2), iLineY
										Continue For
									End If
									FillRect nmcd->hdc, @rc, hbrBkgnd
									If rc.Left <> 0 Then
										SelectObject(nmcd->hdc, SeparatorPen)
										MoveToEx nmcd->hdc, rc.Left + ScaleX(3), ScaleY(2), 0
										LineTo nmcd->hdc, rc.Left + ScaleX(3), rc.Bottom - rc.Top - ScaleY(3)
									End If
								ElseIf Buttons.Item(i)->Style = ToolButtonStyle.tbsDropDown Then
									SendMessage(FHandle, TB_GETITEMRECT, i, Cast(LPARAM, @rc))
									rcOffset.Right = rc.Right
									rcOffset.Top = rc.Top
									rcOffset.Left = rc.Right - ScaleX(16)
									rcOffset.Bottom = rc.Bottom
									FillRect nmcd->hdc, @rcOffset, hbrBkgnd
									If i = iHotItem OrElse i = bDropdownIndex Then
										rcOffset.Left = rc.Right - ScaleX(16)
										rcOffset.Bottom = rc.Bottom - ScaleY(1)
										SelectObject(nmcd->hdc, HotItemPen)
										Rectangle nmcd->hdc, rcOffset.Left, rcOffset.Top, rcOffset.Right, rcOffset.Bottom
									End If
									SelectObject(nmcd->hdc, DropDownPen)
									iWidth = ScaleX(15)
									iDropDownWidth = ScaleX(7)
									If iDropDownWidth Mod 2 = 0 Then iDropDownWidth += 1
									iDropDownHeight = Fix(iDropDownWidth / 2) + 1
									iLeft = rc.Right - iWidth + Fix((iWidth - iDropDownWidth) / 2)
									iTop = rc.Top + Fix((rc.Bottom - rc.Top - iDropDownHeight) / 2)
									For j As Integer = 0 To iDropDownHeight - 1
										MoveToEx nmcd->hdc, iLeft + j, iTop + j, 0
										LineTo nmcd->hdc, iLeft + iDropDownWidth - j, iTop + j
									Next j
								End If
							Next i
							SelectObject(nmcd->hdc, PrevPen)
							SelectObject(nmcd->hdc, PrevBrush)
							DeleteObject SeparatorPen
							DeleteObject DropDownPen
							DeleteObject HotItemPen
							DeleteObject HotItemBrush
							Message.Result = CDRF_DODEFAULT
							Return
						End Select
					End If
				End Select
			Case CM_NEEDTEXT
				Dim As LPTOOLTIPTEXT TTX
				TTX = Cast(LPTOOLTIPTEXT, Message.lParam)
				TTX->hinst = GetModuleHandle(NULL)
				If TTX->hdr.idFrom Then
					Dim As TBBUTTON TB
					Dim As Integer Index
					Index = Perform(TB_COMMANDTOINDEX,TTX->hdr.idFrom,0)
					If Perform(TB_GETBUTTON,Index,CInt(@TB)) Then
						If Buttons.Item(Index)->ShowHint Then
							If Buttons.Item(Index)->Hint <> "" Then
								'Dim As UString s
								's = Buttons.Button(Index).Hint
								TTX->lpszText = @(Buttons.Item(Index)->Hint)
							End If
						End If
					End If
				End If
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Sub ToolBar.HandleIsDestroyed(ByRef Sender As Control)
	End Sub
	
	Private Sub ToolBar.HandleIsAllocated(ByRef Sender As Control)
		If Sender.Child Then
			With QToolBar(Sender.Child)
				#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					.UpdateButtons
				#endif
				#ifdef __USE_JNI__
					'The buttons are views of Android (32 dp with a picture): a lower wide toolbar would hide them
					If .Height < 32 AndAlso .Width >= 64 Then
						.Height = 32
						If .Parent Then .Parent->RequestAlign
					End If
				#elseif defined(__USE_APPLE__)
					'A toolbar without a height (Align at the top in a page or a panel) has the height of its buttons
					If .Height < 26 AndAlso .Width >= .Height Then
						.Height = 26
						If .Parent Then .Parent->RequestAlign
					End If
				#endif
				#ifdef __USE_WINAPI__
					If .ImagesList Then .ImagesList->ParentWindow = @Sender: If .ImagesList->Handle Then .Perform(TB_SETIMAGELIST,0,CInt(.ImagesList->Handle))
					If .HotImagesList Then .HotImagesList->ParentWindow = @Sender: If .HotImagesList->Handle Then .Perform(TB_SETHOTIMAGELIST, 0, CInt(.HotImagesList->Handle))
					If .DisabledImagesList Then .DisabledImagesList->ParentWindow = @Sender: If .DisabledImagesList->Handle Then .Perform(TB_SETDISABLEDIMAGELIST,0,CInt(.DisabledImagesList->Handle))
					.Perform(TB_BUTTONSTRUCTSIZE, SizeOf(TBBUTTON), 0)
					.Perform(TB_SETEXTENDEDSTYLE, 0, .Perform(TB_GETEXTENDEDSTYLE, 0, 0) Or TBSTYLE_EX_DRAWDDARROWS)
					.Perform(TB_SETBUTTONSIZE, 0, MAKELONG(.ScaleX(.FButtonWidth), .ScaleY(.FButtonHeight)))
					If .ScaleX(.FBitmapWidth) <> 16 AndAlso .ScaleY(.FBitmapHeight) <> 16 Then .Perform(TB_SETBITMAPSIZE, 0, MAKELONG(.ScaleX(.FBitmapWidth), .ScaleY(.FBitmapHeight)))
					Var FHandle = .FHandle
					For i As Integer = 0 To .Buttons.Count - 1
						.FHandle = 0
						.Buttons.Item(i)->xdpi = .xdpi
						.Buttons.Item(i)->ydpi = .ydpi
						Dim As TBBUTTON TB
						'Dim As WString Ptr s = .Buttons.Button(i)->Caption
						TB.fsState   = .Buttons.Item(i)->State
						TB.fsStyle   = .Buttons.Item(i)->Style
						If .Buttons.Item(i)->ImageIndex = -1 AndAlso .ImagesList <> 0 AndAlso .Buttons.Item(i)->ImageKey <> "" Then
							.Buttons.Item(i)->ImageIndex = .ImagesList->IndexOf(.Buttons.Item(i)->ImageKey)
						End If
						TB.iBitmap   = .Buttons.Item(i)->ImageIndex
						TB.idCommand = .Buttons.Item(i)->CommandID
						If .Buttons.Item(i)->Caption <> "" Then
							TB.iString   = CInt(@.Buttons.Item(i)->Caption)
						Else
							TB.iString   = 0
						End If
						TB.dwData    = Cast(DWORD_PTR, @.Buttons.Item(i)->DropDownMenu)
						SendMessage(FHandle, TB_ADDBUTTONS, 1, CInt(@TB))
						Var iWidth = .Buttons.Item(i)->Width
						.FHandle = FHandle
						If iWidth > 0 Then
							.Buttons.Item(i)->Width = iWidth
						End If
						If Not .Buttons.Item(i)->Visible Then .Perform(TB_HIDEBUTTON, .Buttons.Item(i)->CommandID, MAKELONG(True, 0))
						If .Buttons.Item(i)->Visible AndAlso .Buttons.Item(i)->Child <> 0 Then .Buttons.Item(i)->Child = .Buttons.Item(i)->Child
					Next i
					If .AutoSize Then .Perform(TB_AUTOSIZE, 0, 0)
					.SetButtonSizes()
				#endif
'				If .DesignMode Then
'					.Buttons.Add
'				End If
			End With
		End If
	End Sub
	
	Private Operator ToolBar.Cast As Control Ptr
		Return @This
	End Operator
	
	Private Constructor ToolBar
		With This
			#ifdef __USE_GTK__
				widget = gtk_toolbar_new()
				gtk_toolbar_set_style(GTK_TOOLBAR(widget), GTK_TOOLBAR_BOTH_HORIZ)
				'gtk_toolbar_set_icon_size(GTK_TOOLBAR(widget), GTK_ICON_SIZE_LARGE_TOOLBAR)
				.RegisterClass "ToolBar", @This
			#elseif defined(__USE_WINAPI__)
				AFlat(0)        = 0
				AFlat(1)        = TBSTYLE_FLAT
				ADivider(0)     = CCS_NODIVIDER
				ADivider(1)     = 0
				AAutosize(0)    = 0
				AAutosize(1)    = TBSTYLE_AUTOSIZE
				AList(0)        = 0
				AList(1)        = TBSTYLE_LIST
				AState(0)       = TBSTATE_INDETERMINATE
				AState(1)       = TBSTATE_ENABLED
				AState(2)       = TBSTATE_HIDDEN
				AState(3)       = TBSTATE_CHECKED
				AState(4)       = TBSTATE_PRESSED
				AState(5)       = TBSTATE_WRAP
				AWrap(0)        = 0
				AWrap(1)        = TBSTYLE_WRAPABLE
				ATransparent(0) = 0
				ATransparent(1) = TBSTYLE_TRANSPARENT
			#endif
			FTransparent    = 1
			FAutosize       = 1
			FButtonWidth    = 16
			FButtonHeight   = 16
			FBitmapWidth    = 16
			FBitmapHeight   = 16
			Buttons.Parent  = This
			FEnabled = True
			#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			#ifdef __USE_JNI__
				'The height of a button of Android with a picture (Windows sizes the toolbar itself): the height is known
				'before the toolbar is shown, other controls are sized by it
				.Height = 32
			#endif
			#ifdef __USE_WINAPI__
				.OnHandleIsAllocated = @HandleIsAllocated
				.OnHandleIsDestroyed = @HandleIsDestroyed
				.ChildProc         = @WndProc
				.ExStyle           = 0
				.Style             = WS_CHILD Or TBSTYLE_TOOLTIPS Or CCS_NOPARENTALIGN Or CCS_NOMOVEY Or AList(FList) Or AAutosize(_Abs(FAutosize)) Or AFlat(_Abs(FFlat)) Or ADivider(_Abs(FDivider)) Or AWrap(_Abs(FWrapable)) Or ATransparent(_Abs(FTransparent))
				.RegisterClass "ToolBar", "ToolBarWindow32"
			#endif
			.Child             = @This
			WLet(FClassName, "ToolBar")
			WLet(FClassAncestor, "ToolBarWindow32")
			#ifndef __USE_GTK2__
				.Width             = 121
				#ifdef __USE_GTK__
					.Height            = 30
				#elseif defined(__USE_WINAPI__) OrElse defined(__USE_WASM__)
					'Web: the buttons (16 pixels pictures) are laid out by the browser, the toolbar does not size itself
					.Height            = 26
				#endif
			#endif
			'.Font              = @Font
			'.Cursor            = @Cursor
		End With
		'Dim As GtkSettings Ptr settings = gtk_settings_get_default()
		'g_object_set(settings, "gtk-icon-sizes", "gtk-toolbar=24,24", NULL)
	End Constructor
	
	Private Destructor ToolBar
		Buttons.Clear
		#ifdef __USE_WINAPI__
			'UnregisterClass "ToolBar", GetmoduleHandle(NULL)
		#endif
	End Destructor
End Namespace

#ifdef __EXPORT_PROCS__
	Function ToolBarAddButtonWithImageIndex Alias "ToolBarAddButtonWithImageIndex" (tb As My.Sys.Forms.ToolBar Ptr, FStyle As My.Sys.Forms.ToolButtonStyle = My.Sys.Forms.tbsAutosize, FImageIndex As Integer = -1, Index As Integer = -1, FClick As Any Ptr = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As My.Sys.Forms.ToolButtonState = My.Sys.Forms.tstEnabled) As My.Sys.Forms.ToolButton Ptr Export
		Return tb->Buttons.Add(FStyle, FImageIndex, Index, FClick, FKey, FCaption, FHint, FShowHint, FState)
	End Function
	
	Function ToolBarAddButtonWithImageKey Alias "ToolBarAddButtonWithImageKey"(tb As My.Sys.Forms.ToolBar Ptr, FStyle As My.Sys.Forms.ToolButtonStyle = My.Sys.Forms.tbsAutosize, ByRef ImageKey As WString, Index As Integer = -1, FClick As Any Ptr = NULL, ByRef FKey As WString = "", ByRef FCaption As WString = "", ByRef FHint As WString = "", FShowHint As Boolean = False, FState As My.Sys.Forms.ToolButtonState = My.Sys.Forms.tstEnabled) As My.Sys.Forms.ToolButton Ptr Export
		Return tb->Buttons.Add(FStyle, ImageKey, Index, FClick, FKey, FCaption, FHint, FShowHint, FState)
	End Function
	
	Sub ToolBarRemoveButton Alias "ToolBarRemoveButton" (tb As My.Sys.Forms.ToolBar Ptr, Index As Integer) Export
		tb->Buttons.Remove Index
	End Sub

	Function ToolBarButtonByIndex Alias "ToolBarButtonByIndex" (tb As My.Sys.Forms.ToolBar Ptr, Index As Integer) As My.Sys.Forms.ToolButton Ptr Export
		Return tb->Buttons.Item(Index)
	End Function

	Function ToolBarIndexOfButton Alias "ToolBarIndexOfButton"(tb As My.Sys.Forms.ToolBar Ptr, Btn As My.Sys.Forms.ToolButton Ptr) As Integer Export
		Return tb->Buttons.IndexOf(Btn)
	End Function
#endif