'###############################################################################
'#  ListControl.bi                                                             #
'#  This file is part of MyFBFramework                                         #
'#  Authors: Nastase Eodor, Xusinboy Bekchanov, Liu XiaLin                     #
'#  Based on:                                                                  #
'#   TListBox.bi                                                               #
'#   FreeBasic Windows GUI ToolKit                                             #
'#   Copyright (c) 2007-2008 Nastase Eodor                                     #
'#   Version 1.2.0                                                             #
'#  Updated and added cross-platform                                           #
'#  by Xusinboy Bekchanov(2018-2019)  Liu XiaLin                               #
'###############################################################################

#include once "ListControl.bi"

Namespace My.Sys.Forms
	#ifndef ReadProperty_Off
		Private Function ListControl.ReadProperty(PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "borderstyle": Return @FBorderStyle
			Case "multicolumn": Return @FMultiColumn
			Case "ctl3d": Return @FCtl3D
			Case "integralheight": Return @FIntegralHeight
				'Case "itemcount": Return @FItemCount
			Case "itemheight": Return @FItemHeight
			Case "itemindex": Return @FItemIndex
			Case "horizontalscrollbar": Return @FHorizontalScrollBar
			Case "verticalscrollbar": Return @FVerticalScrollBar
			Case "newindex": Return @FNewIndex
			Case "selectionmode": Return @FSelectionMode
			Case "selcount": Return @FSelCount
			Case "sort": Return @FSort
			Case "style": Return @FStyle
			Case "tabindex": Return @FTabIndex
			Case "topindex": Return @FTopIndex
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function ListControl.WriteProperty(PropertyName As String, Value As Any Ptr) As Boolean
			Select Case LCase(PropertyName)
			Case "borderstyle": BorderStyle = *Cast(BorderStyles Ptr, Value)
			Case "multicolumn": MultiColumn = QBoolean(Value)
			Case "ctl3d": Ctl3D = QBoolean(Value)
			Case "integralheight": IntegralHeight = QBoolean(Value)
			Case "itemheight": ItemHeight = QInteger(Value)
			Case "horizontalscrollbar": HorizontalScrollBar = QBoolean(Value)
			Case "verticalscrollbar": VerticalScrollBar = QBoolean(Value)
			Case "selectionmode": SelectionMode = *Cast(SelectionModes Ptr, Value)
			Case "sort": Sort = QBoolean(Value)
			Case "style": Style = *Cast(ListControlStyle Ptr, Value)
			Case "tabindex": TabIndex = QInteger(Value)
			Case "topindex": TopIndex = QInteger(Value)
			Case Else: Return Base.WriteProperty(PropertyName, Value)
			End Select
			Return True
		End Function
	#endif
	
	Private Function ListControl.NewIndex As Integer
		Return FNewIndex
	End Function
	
	Private Property ListControl.HorizontalScrollBar As Boolean
		Return FHorizontalScrollBar
	End Property
	
	Private Property ListControl.HorizontalScrollBar(Value As Boolean)
		FHorizontalScrollBar = Value
		#ifdef __USE_WINAPI__
			ChangeStyle WS_HSCROLL, Value
		#endif
	End Property
	
	Private Property ListControl.VerticalScrollBar As Boolean
		Return FVerticalScrollBar
	End Property
	
	Private Property ListControl.VerticalScrollBar(Value As Boolean)
		FVerticalScrollBar = Value
		#ifdef __USE_WINAPI__
			ChangeStyle WS_VSCROLL, Value
		#endif
	End Property
	
	Private Property ListControl.Selected(Index As Integer) As Boolean
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			gtk_tree_model_get_iter_from_string(GTK_TREE_MODEL(ListStore), @iter, Trim(Str(Index)))
			TreeSelection = gtk_tree_view_get_selection(GTK_TREE_VIEW(widget))
			Return gtk_tree_selection_iter_is_selected(TreeSelection, @iter)
		#elseif defined(__USE_WINAPI__)
			If Handle Then Return Perform(LB_GETSEL, Index, 0)
		#else
			Return False
		#endif
	End Property
	
	Private Property ListControl.Selected(Index As Integer, Value As Boolean)
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			gtk_tree_model_get_iter_from_string(GTK_TREE_MODEL(ListStore), @iter, Trim(Str(Index)))
			If Value Then
				gtk_tree_selection_select_iter(TreeSelection, @iter)
			Else
				gtk_tree_selection_unselect_iter(TreeSelection, @iter)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then Perform(LB_SETSEL, abs_(Value), Index)
		#endif
	End Property
	
	Private Sub ListControl.SelectAll
		#ifdef __USE_GTK__
			If widget Then
				gtk_tree_selection_select_all(TreeSelection)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then Perform(LB_SETSEL, abs_(True), -1)
		#endif
	End Sub
	
	Private Sub ListControl.UnSelectAll
		#ifdef __USE_GTK__
			gtk_tree_selection_unselect_all(TreeSelection)
		#elseif defined(__USE_WINAPI__)
			If Handle Then Perform(LB_SETSEL, abs_(False), -1)
		#endif
	End Sub
	
	Private Property ListControl.SelectionMode As SelectionModes
		Return FSelectionMode
	End Property
	
	Private Property ListControl.SelectionMode(Value As SelectionModes)
		FSelectionMode = Value
		#ifdef __USE_GTK__
			Select Case FSelectionMode
			Case 0: gtk_tree_selection_set_mode(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), GTK_SELECTION_NONE)
			Case 1: gtk_tree_selection_set_mode(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), GTK_SELECTION_SINGLE)
			Case 2: gtk_tree_selection_set_mode(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), GTK_SELECTION_MULTIPLE)
				#ifndef __USE_GTK2__
				Case 3: gtk_tree_selection_set_mode(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), GTK_SELECTION_MULTIPLE)
				#else
				Case 3: gtk_tree_selection_set_mode(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), GTK_SELECTION_EXTENDED)
				#endif
			End Select
		#elseif defined(__USE_WINAPI__)
			ChangeStyle LBS_NOSEL, False
			ChangeStyle LBS_MULTIPLESEL, False
			ChangeStyle LBS_EXTENDEDSEL, False
			Select Case FSelectionMode
			Case 0: ChangeStyle LBS_NOSEL, True
			Case 1:
			Case 2: ChangeStyle LBS_MULTIPLESEL, True
			Case 3: ChangeStyle LBS_EXTENDEDSEL, True
			End Select
		#endif
	End Property
	
	Private Property ListControl.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property ListControl.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property ListControl.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property ListControl.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	Private Property ListControl.MultiColumn As Boolean
		Return FMultiColumn
	End Property
	
	Private Property ListControl.MultiColumn(Value As Boolean)
		If Value <> FMultiColumn Then
			FMultiColumn = Value
			#ifdef __USE_WINAPI__
				ChangeStyle LBS_MULTICOLUMN, Value
			#endif
		End If
	End Property
	
	Private Property ListControl.IntegralHeight As Boolean
		Return FIntegralHeight
	End Property
	
	Private Property ListControl.IntegralHeight(Value As Boolean)
		If Value <> FIntegralHeight Then
			FIntegralHeight = Value
			#ifdef __USE_WINAPI__
				ChangeStyle LBS_NOINTEGRALHEIGHT, Not Value
			#endif
		End If
	End Property
	
	Private Property ListControl.Style As ListControlStyle
		Return FStyle
	End Property
	
	Private Property ListControl.Style(Value As ListControlStyle)
		If Value <> FStyle Then
			FStyle = Value
			#ifdef __USE_WINAPI__
				ChangeStyle LBS_OWNERDRAWFIXED, False
				ChangeStyle LBS_OWNERDRAWVARIABLE, False
				Select Case Value
				Case 0
				Case 1: ChangeStyle LBS_OWNERDRAWFIXED, True
				Case 2: ChangeStyle LBS_OWNERDRAWVARIABLE, True
				End Select
			#endif
		End If
	End Property
	
	Private Property ListControl.Ctl3D As Boolean
		Return FCtl3D
	End Property
	
	Private Property ListControl.Ctl3D(Value As Boolean)
		If Value <> FCtl3D Then
			FCtl3D = Value
			#ifdef __USE_WINAPI__
				ChangeExStyle WS_EX_CLIENTEDGE, Value
			#endif
		End If
	End Property
	
	Private Property ListControl.ItemCount As Integer
		'		#ifndef __USE_GTK__
		'			If Handle Then
		'				Return Perform(LB_GETCOUNT,0,0)
		'			End If
		'		#endif
		Return Items.Count
	End Property
	
	Private Property ListControl.ItemCount(Value As Integer)
	End Property
	
	Private Property ListControl.ItemHeight As Integer
		#ifdef __USE_WINAPI__
			If Handle Then
				FItemHeight = UnScaleY(Perform(LB_GETITEMHEIGHT, 0, 0))
			End If
		#endif
		Return FItemHeight
	End Property
	
	Private Property ListControl.ItemHeight(Value As Integer)
		FItemHeight = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(LB_SETITEMHEIGHT, 0, MAKELPARAM(ScaleY(FItemHeight), 0))
		#endif
	End Property
	
	Private Property ListControl.TopIndex As Integer
		Return FTopIndex
	End Property
	
	Private Property ListControl.TopIndex(Value As Integer)
		FTopIndex = Value
		#ifdef __USE_WINAPI__
			If Handle Then Perform(LB_SETTOPINDEX, FTopIndex, 0)
		#endif
	End Property
	
	Private Property ListControl.ItemIndex As Integer
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			If SelectionMode = SelectionModes.smMultiSimple Or SelectionMode = SelectionModes.smMultiExtended Then
				FSelCount = gtk_tree_selection_count_selected_rows(TreeSelection)
				If FSelCount > 0 Then
					Dim As GtkTreeModel Ptr model = GTK_TREE_MODEL(ListStore)
					Dim As GList Ptr list = gtk_tree_selection_get_selected_rows(TreeSelection, @model)
					Dim As GtkTreePath Ptr path
					If list Then
						path = list->data
						FItemIndex = gtk_tree_path_get_indices(path)[0]
					End If
					g_list_foreach(list, Cast(GFunc, @gtk_tree_path_free), NULL)
					g_list_free(list)
				Else
					FItemIndex = -1
				End If
			Else
				If gtk_tree_selection_get_selected(TreeSelection, NULL, @iter) Then
					Dim As Integer i
					Dim As GtkTreePath Ptr path
					path = gtk_tree_model_get_path(GTK_TREE_MODEL(ListStore), @iter)
					FItemIndex = gtk_tree_path_get_indices(path)[0]
					gtk_tree_path_free(path)
				End If
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				If SelectionMode = SelectionModes.smMultiSimple Or SelectionMode = SelectionModes.smMultiExtended Then
					FItemIndex = Perform(LB_GETCARETINDEX, 0, 0)
				Else
					FItemIndex = Perform(LB_GETCURSEL, 0, 0)
				End If
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then
				FItemIndex = GetSelectedIndex(FHandle)
			End If
		#endif
		Return FItemIndex
	End Property
	
	Private Property ListControl.ItemIndex(Value As Integer)
		FItemIndex = Value
		#ifdef __USE_GTK__
			If ListStore Then
				If Value = -1 Then
					gtk_tree_selection_unselect_all(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)))
				ElseIf Value > -1 AndAlso Value < Items.Count Then
					Dim As GtkTreeIter iter
					gtk_tree_model_get_iter_from_string(GTK_TREE_MODEL(ListStore), @iter, Trim(Str(Value)))
					gtk_tree_selection_select_iter(gtk_tree_view_get_selection(GTK_TREE_VIEW(widget)), @iter)
					gtk_tree_view_scroll_to_cell(GTK_TREE_VIEW(widget), gtk_tree_model_get_path(GTK_TREE_MODEL(ListStore), @iter), NULL, False, 0, 0)
				End If
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				If SelectionMode = SelectionModes.smMultiSimple Or SelectionMode = SelectionModes.smMultiExtended Then
					Perform(LB_SETCARETINDEX, FItemIndex, 0)
				Else
					Perform(LB_SETCURSEL,FItemIndex,0)
				End If
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then
				SetSelectedIndex(FHandle, Value)
			End If
		#endif
	End Property
	
	Private Property ListControl.SelCount As Integer
		#ifdef __USE_GTK__
			FSelCount = gtk_tree_selection_count_selected_rows(TreeSelection)
		#elseif defined(__USE_WINAPI__)
			FSelCount = Perform(LB_GETSELCOUNT, 0, 0)
		#endif
		Return FSelCount
	End Property
	
	Private Property ListControl.SelCount(Value As Integer)
		FSelCount = Value
	End Property
	
	Private Property ListControl.SelItems As Integer Ptr
		#ifdef __USE_GTK__
			FSelCount = gtk_tree_selection_count_selected_rows(TreeSelection)
			ReDim AItems(FSelCount)
			Dim As GtkTreeModel Ptr model = GTK_TREE_MODEL(ListStore)
			Dim As GList Ptr list = gtk_tree_selection_get_selected_rows(TreeSelection, @model)
			Dim As GtkTreePath Ptr path
			Dim i As Integer
			While (list)
				path = list->data
				AItems(i) = gtk_tree_path_get_indices(path)[0]
				list = list->next
				i += 1
			Wend
			g_list_foreach(list, Cast(GFunc, @gtk_tree_path_free), NULL)
			g_list_free(list)
			Return @AItems(0)
		#elseif defined(__USE_WINAPI__)
			FSelCount = Perform(LB_GETSELCOUNT, 0, 0)
			ReDim AItems(FSelCount)
			Perform(LB_GETSELITEMS, FSelCount, CInt(@AItems(0)))
			SelItems = @AItems(0)
		#endif
		Return FSelItems
	End Property
	
	Private Property ListControl.SelItems(Value As Integer Ptr)
		FSelItems = Value
	End Property
	
	Private Property ListControl.Text ByRef As WString
		If Handle Then
			WLet(FText, Items.Item(ItemIndex))
		End If
		If FText = 0 Then Return "" Else Return *FText
	End Property
	
	Private Property ListControl.Text(ByRef Value As WString)
		WLet(FText, Value)
		#ifdef __USE_WINAPI__
			If FHandle AndAlso FText <> 0 Then Perform(LB_SELECTSTRING, -1, Cast(LPARAM, FText))
		#else
			ItemIndex = Items.IndexOf(Value)
		#endif
	End Property
	
	Private Property ListControl.Sort As Boolean
		Return FSort
	End Property
	
	Private Property ListControl.Sort(Value As Boolean)
		If Value <> FSort Then
			FSort = Value
			#ifdef __USE_WINAPI__
				ChangeStyle LBS_SORT, Value
			#endif
		End If
	End Property
	
	Private Property ListControl.ItemData(FIndex As Integer) As Any Ptr
		Return Items.Object(FIndex)
	End Property
	
	Private Property ListControl.ItemData(FIndex As Integer, Obj As Any Ptr)
		Items.Object(FIndex) = Obj
	End Property
	
	Private Property ListControl.Item(FIndex As Integer) ByRef As WString
		#ifdef __USE_WINAPI__
			If FHandle Then
				Dim As Integer L
				L = Perform(LB_GETTEXTLEN, FIndex, 0)
				FText = _Reallocate(FText, (L + 2) * SizeOf(WString))
				If FText = 0 Then
					 Return "" 
				Else
					Perform(LB_GETTEXT, FIndex, Cast(LPARAM, FText)) 
					Return *FText
				End If
			Else
				FText = _Reallocate(FText, (Len(Items.Item(FIndex)) + 1) * SizeOf(WString))
				If FText = 0 Then 
					Return "" 
				Else 
					*FText = Items.Item(FIndex)
					Return *FText
				End If
			End If
		#else
			WLet(FText, Items.Item(FIndex))
			If FText = 0 Then Return "" Else Return *FText
		#endif
	End Property
	
	Private Property ListControl.Item(FIndex As Integer, ByRef FItem As WString)
		Items.Item(FIndex) = FItem
	End Property
	
	Private Sub ListControl.AddItem(ByRef FItem As WString, Obj As Any Ptr = 0)
		Dim i As Integer
		If FSort Then
			For i = 0 To Items.Count - 1
				If Items.Item(i) > FItem Then Exit For
			Next
			Items.Insert i, FItem, Obj
			FNewIndex = i
		Else
			Items.Add(FItem, Obj)
			FNewIndex = Items.Count - 1
		End If
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			gtk_list_store_append (ListStore, @iter)
			gtk_list_store_set(ListStore, @iter, 0, ToUtf8(FItem), -1)
		#elseif defined(__USE_WINAPI__)
			'LB_INSERTSTRING does not re-sort a list with LBS_SORT, so the native
			'row order always matches Items (and ItemData indices).
			If Handle Then
				If FSort Then
					FNewIndex = Perform(LB_INSERTSTRING, FNewIndex, CInt(@FItem))
				Else
					FNewIndex = Perform(LB_ADDSTRING, 0, CInt(@FItem))
				End If
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then InsertSelectItem(FHandle, FNewIndex, ToUtf8(FItem))
		#endif
	End Sub

	Private Sub ListControl.RemoveItem(FIndex As Integer)
		Items.Remove(FIndex)
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			gtk_tree_model_get_iter_from_string(GTK_TREE_MODEL(ListStore), @iter, Trim(Str(FIndex)))
			gtk_list_store_remove(ListStore, @iter)
		#elseif defined(__USE_WINAPI__)
			If Handle Then Perform(LB_DELETESTRING, FIndex, 0)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then RemoveSelectItem(FHandle, FIndex)
		#endif
	End Sub
	
	Private Sub ListControl.InsertItem(FIndex As Integer, ByRef FItem As WString, Obj As Any Ptr = 0)
		If FSort Then
			AddItem FItem, Obj
			Exit Sub
		End If
		Items.Insert(FIndex, FItem, Obj)
		FNewIndex = FIndex
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			gtk_list_store_insert(ListStore, @iter, FIndex)
			gtk_list_store_set (ListStore, @iter, 0, ToUtf8(FItem), -1)
		#elseif defined(__USE_WINAPI__)
			If Handle Then FNewIndex = Perform(LB_INSERTSTRING, FIndex, CInt(@FItem))
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then InsertSelectItem(FHandle, FIndex, ToUtf8(FItem))
		#endif
	End Sub
	
	Private Sub ListControl.Clear
		Items.Clear
		#ifdef __USE_GTK__
			gtk_list_store_clear(ListStore)
		#elseif defined(__USE_WINAPI__)
			Perform(LB_RESETCONTENT,0,0)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If FHandle Then ClearSelectItems(FHandle)
		#endif
	End Sub
	Private Function ListControl.IndexOf(ByRef FItem As WString) As Integer
		#ifdef __USE_WINAPI__
			Return Perform(LB_FINDSTRING, -1, CInt(FItem))
		#else
			Return Items.IndexOf(FItem)
		#endif
	End Function
	
	Private Function ListControl.IndexOfData(Obj As Any Ptr) As Integer
		Return Items.IndexOfObject(Obj)
	End Function
	
	#if defined(__USE_WINAPI__) OrElse defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		Private Sub ListControl.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QListControl(Sender.Child)
					#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
						ListInit(.FHandle)
						For i As Integer = 0 To .Items.Count - 1
							AddSelectItem(.FHandle, ToUtf8(.Items.Item(i)))
						Next
						If .FItemIndex <> -1 Then SetSelectedIndex(.FHandle, .FItemIndex)
					#endif
					#ifdef __USE_WINAPI__
						For i As Integer = 0 To .Items.Count -1
							'						Dim As WString Ptr s = CAllocate_((Len(.Items.Item(i)) + 1) * SizeOf(WString))
							'						*s = .Items.Item(i)
							.Perform(LB_INSERTSTRING, i, CInt(@.Items.Item(i)))
						Next i
						'.Perform(LB_SETITEMHEIGHT, 0, MAKELPARAM(.ItemHeight, 0))
						.MultiColumn = .MultiColumn
						.ItemIndex = .ItemIndex
						If .SelectionMode = SelectionModes.smMultiSimple Or .SelectionMode = SelectionModes.smMultiExtended Then
							For i As Integer = 0 To .SelCount -1
								.Perform(LB_SETSEL, 1, .SelItems[i])
							Next i
						End If
						.TopIndex = .FTopIndex
					#elseif defined(__USE_WASM__)
						If .SelectionMode = SelectionModes.smMultiSimple Or .SelectionMode = SelectionModes.smMultiExtended Then SetMultiple(.FHandle, True)
						'Show the select as a list box instead of a drop-down
						SetSize(.FHandle, Max(2, .Items.Count))
					#endif
				End With
			End If
		End Sub
		
		#ifdef __USE_WINAPI__
			Private Sub ListControl.WndProc(ByRef Message As Message)
			End Sub
		#endif
	#elseif defined(__USE_GTK__)
		Private Sub ListControl.SelectionChanged Cdecl(selection As GtkTreeSelection Ptr, user_data As Any Ptr)
			Dim As ListControl Ptr lst = Cast(Any Ptr, user_data)
			If lst Then
				If lst->OnChange Then lst->OnChange(*lst->Designer, *lst)
			End If
		End Sub
	#endif
	
	#ifdef __USE_WASM__
		Private Function ListControl.GetContent() As UString
			Dim As UString FContent
			For i As Integer = 0 To Items.Count - 1
				FContent &= "<option value=""" & Str(i) & """>" & HtmlEscape(@Items.Item(i)) & "</option>"
			Next
			Return FContent
		End Function
	#endif
	
	Private Sub ListControl.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Message.Msg = CM_CHANGE Then
				#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					FItemIndex = Message.wParam
				#else
					FItemIndex = GetSelectedIndex(FHandle)
				#endif
				If OnChange Then OnChange(*Designer, This)
				Message.Handled = True
			End If
		#endif
		#ifdef __USE_WINAPI__
			Select Case Message.Msg
			Case WM_PAINT
				Message.Result = 0
			Case CM_CTLCOLOR
				Static As HDC Dc
				Dc = Cast(HDC,Message.wParam)
				SetBkMode Dc, TRANSPARENT
				SetTextColor Dc, Font.Color
				SetBkColor Dc, This.BackColor
				SetBkMode Dc, OPAQUE
			Case CM_COMMAND
				Select Case Message.wParamHi
				Case LBN_SELCHANGE
					If SelectionMode = SelectionModes.smMultiSimple Or SelectionMode = SelectionModes.smMultiExtended Then
						FSelCount = Perform(LB_GETSELCOUNT,0,0)
						If FSelCount Then
							ReDim AItems(FSelCount)
							Perform(LB_GETSELITEMS, FSelCount, CInt(@AItems(0)))
							SelItems = @AItems(0)
						End If
					End If
					If OnChange Then OnChange(*Designer, This)
				Case LBN_DBLCLK
					If OnDblClick Then OnDblClick(*Designer, This)
				End Select
			Case CM_MEASUREITEM
				Dim As MEASUREITEMSTRUCT Ptr miStruct
				Dim As Integer ItemID
				miStruct = Cast(MEASUREITEMSTRUCT Ptr,Message.lParam)
				ItemID = Cast(Integer,miStruct->itemID)
				If OnMeasureItem Then
					OnMeasureItem(*Designer, This, ItemID, miStruct->itemHeight)
				Else
					miStruct->itemHeight = ScaleY(SendMessage(FHandle, LB_GETITEMHEIGHT, 0, 0)) 'ScaleY(ItemHeight)
				End If
			Case CM_DRAWITEM
				Dim As DRAWITEMSTRUCT Ptr diStruct
				Dim As Integer ItemID,State
				Dim As ..Rect R
				Dim As HDC Dc
				diStruct = Cast(DRAWITEMSTRUCT Ptr,Message.lParam)
				ItemID = Cast(Integer,diStruct->itemID)
				State = Cast(Integer,diStruct->itemState)
				R = Cast(..Rect, diStruct->rcItem)
				Dc = diStruct->hDC
				If OnDrawItem Then
					OnDrawItem(*Designer, This, ItemID, State, *Cast(My.Sys.Drawing.Rect Ptr, @R), Dc)
				Else
					If (State And ODS_SELECTED) = ODS_SELECTED Then
						Static As HBRUSH B
						If B Then DeleteObject B
						B = CreateSolidBrush(&H800000)
						FillRect Dc,@R,B
						R.Left += 2
						SetTextColor Dc,clHighlightText
						SetBkColor Dc,&H800000
						DrawText(Dc,Item(ItemID),Len(Item(ItemID)),@R,DT_SINGLELINE Or DT_VCENTER Or DT_NOPREFIX)
					Else
						FillRect Dc, @R, Brush.Handle
						R.Left += 2
						SetTextColor Dc, Font.Color
						SetBkColor Dc, This.BackColor
						DrawText(Dc,Item(ItemID),Len(Item(ItemID)),@R,DT_SINGLELINE Or DT_VCENTER Or DT_NOPREFIX)
					End If
				End If
			Case WM_CHAR
				If OnKeyPress Then OnKeyPress(*Designer, This, LoByte(Message.wParam))
			Case WM_KEYDOWN
				If OnKeyDown Then OnKeyDown(*Designer, This, Message.wParam, Message.wParam And &HFFFF)
			Case WM_KEYUP
				If OnKeyUp Then OnKeyUp(*Designer, This, Message.wParam, Message.wParam And &HFFFF)
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	Private Sub ListControl.SaveToFile(ByRef File As WString)
		Dim As Integer F, i
		Dim As WString Ptr s
		F = FreeFile_
		Open File For Output Encoding "utf-8" As #F
		For i = 0 To ItemCount - 1
			#ifdef __USE_GTK__
				Print #F, Items.Item(i)
			#elseif defined(__USE_WINAPI__)
				Dim TextLen As Integer = Perform(LB_GETTEXTLEN, i, 0)
				s = _CAllocate((TextLen + 1) * SizeOf(WString))
				*s = Space(TextLen)
				Perform(LB_GETTEXT, i, CInt(s))
				Print #F, *s
				_Deallocate(s)
			#endif
		Next i
		CloseFile_(F)
	End Sub
	
	Private Sub ListControl.LoadFromFile(ByRef FileName As WString)
		Dim As Integer F, i
		Dim As WString * 1024 s
		F = FreeFile_
		Clear
		Open FileName For Input Encoding "utf-8" As #F
		While Not EOF(F)
			Line Input #F, s
			#ifdef __USE_GTK__
				AddItem s
			#elseif defined(__USE_WINAPI__)
				Perform(LB_ADDSTRING, 0, CInt(@s))
			#endif
		Wend
		CloseFile_(F)
	End Sub
	
	Private Operator ListControl.Cast As Control Ptr
		Return Cast(Control Ptr, @This)
	End Operator
	
	Private Constructor ListControl
		With This
			#ifdef __USE_GTK__
				Dim As GtkTreeViewColumn Ptr col = gtk_tree_view_column_new()
				Dim As GtkCellRenderer Ptr rendertext = gtk_cell_renderer_text_new()
				#ifdef __USE_GTK4__
					scrolledwidget = gtk_scrolled_window_new()
				#else
					scrolledwidget = gtk_scrolled_window_new(NULL, NULL)
				#endif
				gtk_scrolled_window_set_policy(GTK_SCROLLED_WINDOW(scrolledwidget), GTK_POLICY_AUTOMATIC, GTK_POLICY_AUTOMATIC)
				gtk_scrolled_window_set_shadow_type(GTK_SCROLLED_WINDOW(scrolledwidget), GTK_SHADOW_OUT)
				ListStore = gtk_list_store_new(1, G_TYPE_STRING)
				widget = gtk_tree_view_new_with_model(GTK_TREE_MODEL(ListStore))
				gtk_container_add(GTK_CONTAINER(scrolledwidget), widget)
				TreeSelection = gtk_tree_view_get_selection(GTK_TREE_VIEW(widget))
				g_signal_connect(G_OBJECT(TreeSelection), "changed", G_CALLBACK (@SelectionChanged), @This)
				
				gtk_tree_view_column_pack_start(col, rendertext, True)
				gtk_tree_view_column_add_attribute(col, rendertext, ToUtf8("text"), 0)
				gtk_tree_view_append_column(GTK_TREE_VIEW(widget), col)
				
				gtk_tree_view_set_headers_visible(GTK_TREE_VIEW(widget), False)
				
				.RegisterClass "ListControl", @This
			#endif
			FCtl3D             = False
			FTabIndex          = -1
			FTabStop           = True
			FBorderStyle       = 1
			FHorizontalScrollBar = True
			FVerticalScrollBar  = True
			'Items.Parent       = @This
			
			WLet(FClassName, "ListControl")
			.Child       = @This
			#ifdef __USE_WINAPI__
				.RegisterClass "ListControl", "ListBox"
				WLet(FClassAncestor, "ListBox")
				.ChildProc   = @WndProc
				.ExStyle     = WS_EX_CLIENTEDGE
				Base.Style       = WS_CHILD Or WS_HSCROLL Or WS_VSCROLL Or LBS_HASSTRINGS Or LBS_NOTIFY
				.BackColor       = GetSysColor(COLOR_WINDOW)
				FDefaultBackColor = .BackColor
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_WASM__)
				WLet(FClassAncestor, "select")
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "android/widget/ListView")
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_APPLE__)
				WLet(FClassAncestor, "")
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			.Width       = 121
			.Height      = ScaleY(Font.Size / 72 * 96 + 6)
		End With
	End Constructor
	
	Private Destructor ListControl
		If Items Then Items.Clear
	End Destructor
End Namespace
