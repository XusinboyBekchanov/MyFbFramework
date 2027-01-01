'################################################################################
'#  TreeView.bi                                                                 #
'#  This file is part of MyFBFramework                                          #
'#  Authors: Xusinboy Bekchanov(2018-2019)  Liu XiaLin                          #
'################################################################################

#include once "TreeView.bi"
#ifdef __USE_WINAPI__
	#include once "win\commctrl.bi"
	#include once "win\tmschema.bi"
#endif

Namespace My.Sys.Forms
	Private Sub TreeNode.SelectItem
		#ifdef __USE_GTK__
			If Parent AndAlso Parent->Handle Then gtk_tree_selection_select_iter(gtk_tree_view_get_selection(GTK_TREE_VIEW(Parent->Handle)), @TreeIter)
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then TreeView_Select(Parent->Handle, Handle, TVGN_CARET)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(TreeView Ptr, Parent)->SelectedNode = @This
		#endif
	End Sub
	
	Private Sub TreeNode.Collapse
		#ifdef __USE_GTK__
			If Parent AndAlso Parent->Handle AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
				Dim As GtkTreePath Ptr TreePath = gtk_tree_path_new_from_string(gtk_tree_model_get_string_from_iter(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)), @TreeIter))
				gtk_tree_view_collapse_row(GTK_TREE_VIEW(Parent->Handle), TreePath)
				gtk_tree_path_free(TreePath)
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then TreeView_Expand(Parent->Handle, Handle, TVE_COLLAPSE)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			FExpanded = False
			If Parent Then Cast(TreeView Ptr, Parent)->UpdateRows
		#endif
	End Sub
	
	Private Sub TreeNode.Expand
		#ifdef __USE_GTK__
			If Parent AndAlso Parent->Handle AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
				Dim As GtkTreePath Ptr TreePath = gtk_tree_path_new_from_string(gtk_tree_model_get_string_from_iter(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)), @TreeIter))
				gtk_tree_view_expand_row(GTK_TREE_VIEW(Parent->Handle), TreePath, False)
				gtk_tree_path_free(TreePath)
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then TreeView_Expand(Parent->Handle, Handle, TVE_EXPAND)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			FExpanded = True
			If Parent Then Cast(TreeView Ptr, Parent)->UpdateRows
		#endif
	End Sub
	
	Private Function TreeNode.IsExpanded As Boolean
		#ifdef __USE_GTK__
			If Parent AndAlso Parent->Handle AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
				Dim As GtkTreePath Ptr TreePath = gtk_tree_path_new_from_string(gtk_tree_model_get_string_from_iter(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)), @TreeIter))
				Var bResult = gtk_tree_view_row_expanded(GTK_TREE_VIEW(Parent->Handle), TreePath)
				gtk_tree_path_free(TreePath)
				Return bResult
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then Return TreeView_GetItemState(Parent->Handle, Handle, TVIS_EXPANDED)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Return FExpanded
		#endif
		Return False
	End Function
	
	Private Property TreeNode.Bold As Boolean
		#ifdef __USE_GTK__
			Return FBold
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then
				FBold = TreeView_GetItemState(Parent->Handle, Handle, TVIS_BOLD)
				Return FBold
			End If
		#endif
		Return FBold
	End Property
	
	Private Property TreeNode.Bold(Value As Boolean)
		FBold = Value
		#ifdef __USE_GTK__
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then
				TreeView_SetItemState(Parent->Handle, Handle, IIf(Value, TVIS_BOLD, 0), TVIS_BOLD)
			End If
		#endif
	End Property
	
	Private Function TreeNode.Index As Integer
		If FParentNode <> 0 Then
			Return FParentNode->Nodes.IndexOf(@This)
		ElseIf Parent <> 0 Then
			Return Cast(TreeView Ptr, Parent)->Nodes.IndexOf(@This)
		Else
			Return -1
		End If
	End Function
	
	Private Function TreeNode.ToString ByRef As WString
		Return This.Name
	End Function
	
	Private Property TreeNode.Text ByRef As WString
		If FText > 0 Then Return *FText Else Return ""
	End Property
	
	Private Property TreeNode.Text(ByRef Value As WString)
		WLet(FText, Value)
		#ifdef __USE_GTK__
			If Parent AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
				gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @TreeIter, 1, ToUtf8(Value), -1)
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then
				Dim tvi As TVITEM
				'tvi.mask = TVIF_HANDLE
				'TreeView_GetItem(Parent->Handle, @tvi)
				tvi.mask = TVIF_TEXT
				tvi.hItem = Handle
				tvi.pszText = FText
				tvi.cchTextMax = Len(*FText) + 1
				TreeView_SetItem(Parent->Handle, @tvi)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(TreeView Ptr, Parent)->UpdateRows
		#endif
	End Property
	
	Private Property TreeNode.IsUpdated As Boolean
		Return FIsUpdated
	End Property
	
	Private Property TreeNode.IsUpdated(Value As Boolean)
		FIsUpdated = Value
	End Property
	
	Private Property TreeNode.Checked As Boolean
		Return FChecked
	End Property
	
	Private Property TreeNode.Checked(Value As Boolean)
		FChecked = Value
	End Property
	
	Private Property TreeNode.Hint ByRef As WString
		If FHint > 0 Then Return *FHint Else Return ""
	End Property
	
	Private Property TreeNode.Hint(ByRef Value As WString)
		WLet(FHint, Value)
	End Property
	
	Private Property TreeNode.Name ByRef As WString
		If FName > 0 Then Return *FName Else Return ""
	End Property
	
	Private Property TreeNode.Name(ByRef Value As WString)
		WLet(FName, Value)
	End Property
	
	Private Property TreeNode.ImageIndex As Integer
		Return FImageIndex
	End Property
	
	Private Property TreeNode.ImageIndex(Value As Integer)
		FImageIndex = Value
		#ifdef __USE_GTK__
			If Parent AndAlso Cast(TreeView Ptr, Parent)->Images AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
				gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @TreeIter, 0, ToUtf8(Cast(TreeView Ptr, Parent)->Images->Items.Get(FImageIndex)), -1)
			End If
		#elseif defined(__USE_WINAPI__)
			If Value <> FImageIndex Then
				If Parent AndAlso Parent->Handle Then
					Dim tvi As TVITEM
					tvi.mask = TVIF_IMAGE
					tvi.hItem = Handle
					tvi.iImage             = FImageIndex
					TreeView_SetItem(Parent->Handle, @tvi)
				End If
			End If
		#endif
	End Property
	
	Private Property TreeNode.ImageKey ByRef As WString
		If FImageKey > 0 Then Return *FImageKey Else Return ""
	End Property
	
	Private Property TreeNode.ImageKey(ByRef Value As WString)
		If FImageKey = 0 OrElse Value <> *FImageKey Then
			WLet(FImageKey, Value)
			If Parent AndAlso Parent->Handle AndAlso Cast(TreeView Ptr, Parent)->Images Then
				FImageIndex = Cast(TreeView Ptr, Parent)->Images->IndexOf(*FImageKey)
				#ifdef __USE_GTK__
					If gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
						gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @TreeIter, 0, ToUtf8(Cast(TreeView Ptr, Parent)->Images->Items.Get(FImageIndex)), -1)
					End If
				#elseif defined(__USE_WINAPI__)
					Dim tvi As TVITEM
					tvi.mask = TVIF_IMAGE
					tvi.hItem = Handle
					tvi.iImage             = FImageIndex
					TreeView_SetItem(Parent->Handle, @tvi)
				#endif
			End If
		End If
	End Property
	
	Private Property TreeNode.SelectedImageIndex As Integer
		Return FSelectedImageIndex
	End Property
	
	Private Property TreeNode.SelectedImageIndex(Value As Integer)
		FSelectedImageIndex = Value
		If Parent AndAlso Parent->Handle Then
			#ifdef __USE_GTK__
				If CInt(Cast(TreeView Ptr, Parent)->SelectedImages) AndAlso CInt(Cast(TreeView Ptr, Parent)->SelectedNode = @This) AndAlso CInt(gtk_tree_view_get_model(gtk_tree_view(Parent->Handle))) Then
					gtk_tree_store_set(gtk_tree_store(gtk_tree_view_get_model(gtk_tree_view(Parent->Handle))), @TreeIter, 0, ToUtf8(Cast(TreeView Ptr, Parent)->SelectedImages->Items.Get(FSelectedImageIndex)), -1)
				End If
			#elseif defined(__USE_WINAPI__)
				Dim tvi As TVITEM
				tvi.mask = TVIF_SELECTEDIMAGE
				tvi.hItem = Handle
				tvi.iSelectedImage   = FSelectedImageIndex
				TreeView_SetItem(Parent->Handle, @tvi)
			#endif
		End If
	End Property
	
	Private Property TreeNode.ParentNode As TreeNode Ptr
		Return FParentNode
	End Property
	
	Private Property TreeNode.ParentNode(Value As TreeNode Ptr)
		FParentNode = Value
	End Property
	
	Private Property TreeNode.SelectedImageKey ByRef As WString
		If FSelectedImageKey > 0 Then Return *FSelectedImageKey Else Return ""
	End Property
	
	Private Property TreeNode.SelectedImageKey(ByRef Value As WString)
		WLet(FSelectedImageKey, Value)
		If Parent AndAlso Parent->Handle AndAlso Cast(TreeView Ptr, Parent)->SelectedImages Then
			FSelectedImageIndex = Cast(TreeView Ptr, Parent)->SelectedImages->IndexOf(*FSelectedImageKey)
			#ifdef __USE_GTK__
				If CInt(Cast(TreeView Ptr, Parent)->SelectedNode = @This) AndAlso CInt(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))) Then
					gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @TreeIter, 0, ToUtf8(Cast(TreeView Ptr, Parent)->SelectedImages->Items.Get(FSelectedImageIndex)), -1)
				End If
			#elseif defined(__USE_WINAPI__)
				Dim tvi As TVITEM
				tvi.mask = TVIF_SELECTEDIMAGE
				tvi.hItem = Handle
				tvi.iSelectedImage = FSelectedImageIndex
				TreeView_SetItem(Parent->Handle, @tvi)
			#endif
		End If
	End Property
	
	Private Property TreeNode.Visible As Boolean
		Return FVisible
	End Property
	
	Private Sub TreeNode.AddItems(Node As TreeNode Ptr)
		Dim As Integer iIndex
		Dim As TreeNodeCollection Ptr pNodes
		If Node->ParentNode <> 0 Then
			pNodes = @(Node->ParentNode->Nodes)
		Else
			pNodes = @(QTreeView(Node->Parent).Nodes)
		End If
		#ifdef __USE_GTK__
			For i As Integer = 0 To Node->Index - 1
				If pNodes->Item(i)->Visible Then
					iIndex = iIndex + 1
				End If
			Next
			If Node->Parent AndAlso Node->Parent->Handle AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Node->Parent->Handle)) Then
				If Node->ParentNode Then
					gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Node->Parent->Handle))), @Node->TreeIter, @Node->ParentNode->TreeIter, iIndex)
				Else
					gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Node->Parent->Handle))), @Node->TreeIter, NULL, iIndex)
				End If
				gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Node->Parent->Handle))), @Node->TreeIter, 1, ToUtf8(WGet(Node->FText)), -1)
				Node->ImageIndex = Node->ImageIndex
				For j As Integer = 0 To Node->Nodes.Count - 1
					If Node->Nodes.Item(j)->Visible Then AddItems Node->Nodes.Item(j)
				Next
			End If
		#elseif defined(__USE_WINAPI__)
			For i As Integer = 0 To Node->Index - 1
				If pNodes->Item(i)->Visible Then
					iIndex = i + 1
				End If
			Next
			Dim As TVINSERTSTRUCT tvis
			If Node->Parent AndAlso Node->Parent->Handle AndAlso (Node->ParentNode = 0 OrElse Node->ParentNode->Handle <> 0) Then
				tvis.item.mask = TVIF_TEXT Or TVIF_IMAGE Or TVIF_SELECTEDIMAGE
				tvis.item.pszText              = Node->FText
				tvis.item.cchTextMax           = Len(WGet(Node->FText)) + 1
				tvis.item.iImage             = Node->FImageIndex
				tvis.item.iSelectedImage     = Node->FSelectedImageIndex
				tvis.hInsertAfter            = IIf(iIndex = 0, TVI_FIRST, IIf(iIndex < 0, TVI_LAST, pNodes->Item(iIndex - 1)->Handle))
				If Node->ParentNode Then tvis.hParent               = Node->ParentNode->Handle
				Node->Handle        = TreeView_InsertItem(Node->Parent->Handle, @tvis)
				For j As Integer = 0 To Node->Nodes.Count - 1
					If Node->Nodes.Item(j)->Visible Then AddItems Node->Nodes.Item(j)
				Next
			End If
		#endif
	End Sub
	
	Private Property TreeNode.Visible(Value As Boolean)
		If Value <> FVisible Then
			FVisible = Value
			If Parent Then
				With This
					If Value Then
						AddItems @This
					Else
						#ifdef __USE_GTK__
							If Parent AndAlso Parent->Handle Then
								If GTK_IS_TREE_VIEW(Parent->Handle) Then
									gtk_tree_store_remove(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @This.TreeIter)
									This.TreeIter.user_data = 0
								End If
							End If
						#elseif defined(__USE_WINAPI__)
							If Parent AndAlso Parent->Handle Then
								TreeView_DeleteItem(Parent->Handle, This.Handle)
								This.Handle = 0
							End If
						#endif
					End If
				End With
			End If
		End If
	End Property
	
	Private Operator TreeNode.Cast As Any Ptr
		Return @This
	End Operator
	
	Private Constructor TreeNode
		Nodes.Clear
		Nodes.Parent = Parent
		Nodes.ParentNode = @This
		Text = ""
		FVisible    = 1
		FImageIndex = -1
		FSelectedImageIndex = -1
	End Constructor
	
	Private Function TreeNode.IsDisposed As Boolean
		Return FIsDisposed
	End Function
	
	Private Destructor TreeNode
		'Disposed before its nodes are cleared: the rows of the tree are not made again while the node is still in its
		'collection (TreeNodeCollection.Clear), also by the destructor of Nodes after its text is deallocated
		FIsDisposed = True
		Nodes.Clear
		#ifdef __USE_GTK__
			If Parent AndAlso Parent->Handle Then
				If GTK_IS_TREE_VIEW(Parent->Handle) Then
					gtk_tree_store_remove(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @This.TreeIter)
					This.TreeIter.user_data = 0
				End If
			End If
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle Then
				TreeView_DeleteItem(Parent->Handle, This.Handle)
				This.Handle = 0
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(TreeView Ptr, Parent)->ForgetNode @This
		#endif
		If FHint Then _Deallocate(FHint)
		If FName Then _Deallocate(FName)
		If FText Then _Deallocate(FText)
		If FSelectedImageKey Then _Deallocate(FSelectedImageKey)
		If FImageKey Then _Deallocate(FImageKey)
	End Destructor
	
	Private Constructor TreeNodeCollection
		This.Clear
	End Constructor
	
	Private Destructor TreeNodeCollection
		This.Clear
	End Destructor
	
	#ifdef __USE_GTK__
		Private Function TreeNodeCollection.FindByIterUser_Data(User_Data As Any Ptr) As TreeNode Ptr
			If ParentNode AndAlso ParentNode->TreeIter.user_data = User_Data Then Return ParentNode
			For i As Integer = 0 To Count - 1
				PNode = Item(i)->Nodes.FindByIterUser_Data(User_Data)
				If PNode <> 0 Then Return PNode
			Next i
			Return 0
		End Function
	#elseif defined(__USE_WINAPI__)
		Private Function TreeNodeCollection.FindByHandle(hti As HTREEITEM) As TreeNode Ptr
			If ParentNode AndAlso ParentNode->Handle = hti Then Return ParentNode
			For i As Integer = 0 To Count - 1
				PNode = Item(i)->Nodes.FindByHandle(hti)
				If PNode <> 0 Then Return PNode
			Next i
			Return 0
		End Function
	#endif
	
	Private Property TreeNodeCollection.Count As Integer
		Return FNodes.Count
	End Property
	
	Private Property TreeNodeCollection.Count(Value As Integer)
	End Property
	
	Private Property TreeNodeCollection.Item(Index As Integer) As TreeNode Ptr
		If Index >= 0 AndAlso Index < FNodes.Count Then
			Return FNodes.Items[Index]
		End If
	End Property
	
	Private Property TreeNodeCollection.Item(Index As Integer, Value As TreeNode Ptr)
		If Index >= 0 AndAlso Index < FNodes.Count Then
			FNodes.Items[Index] = Value 'David Change
		End If
	End Property
	
	Private Function TreeNodeCollection.Add(ByRef iText As WString = "", ByRef iKey As WString = "", ByRef iHint As WString = "", iImageIndex As Integer = -1, iSelectedImageIndex As Integer = -1, bSorted As Boolean = False) As PTreeNode
		Dim PNode As PTreeNode
		PNode = _New( TreeNode)
		PNode->FDynamic = True
		Dim iIndex As Integer = -1
		If Cast(TreeView Ptr, Parent)->Sorted Or bSorted Then
			For i As Integer = 0 To FNodes.Count - 1
				If LCase(Item(i)->Text) > LCase(iText) Then
					iIndex = i
					Exit For
				End If
			Next
		End If
		If iIndex = -1 Then FNodes.Add PNode Else FNodes.Insert iIndex, PNode
		With *PNode
			.Text         = iText
			.Name         = iKey
			.ImageIndex     = iImageIndex
			.SelectedImageIndex     = iSelectedImageIndex
			.Hint           = iHint
			.Parent         = Parent
			.Nodes.Parent         = Parent
			.ParentNode        = Cast(TreeNode Ptr, ParentNode)
			#ifdef __USE_GTK__
				If Parent AndAlso Parent->Handle AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) AndAlso (FParentNode = 0 OrElse FParentNode->TreeIter.user_data <> 0) Then
					If .ParentNode Then
						gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, @.ParentNode->TreeIter, iIndex)
					Else
						gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, NULL, iIndex)
					End If
					gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, 1, ToUtf8(iText), -1)
					.ImageIndex = .ImageIndex
				End If
			#elseif defined(__USE_WINAPI__)
				Dim As TVINSERTSTRUCT tvis
				If Parent AndAlso Parent->Handle AndAlso (FParentNode = 0 OrElse FParentNode->Handle <> 0) Then
					tvis.item.mask = TVIF_TEXT Or TVIF_IMAGE Or TVIF_SELECTEDIMAGE
					tvis.item.pszText              = @iText
					tvis.item.cchTextMax           = Len(iText)+1
					tvis.item.iImage             = iImageIndex
					tvis.item.iSelectedImage     = iSelectedImageIndex
					tvis.hInsertAfter            = IIf(Cast(TreeView Ptr, Parent)->Sorted Or bSorted, TVI_SORT, 0)
					'tvis.hInsertAfter            = 0
					If .ParentNode Then tvis.hParent               = .ParentNode->Handle
					.Handle        = TreeView_InsertItem(Parent->Handle, @tvis)
				End If
			#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
				If Parent Then Cast(TreeView Ptr, Parent)->UpdateRows
			#endif
		End With
		Return PNode
	End Function
	
	Private Function TreeNodeCollection.Add(ByRef iText As WString = "", ByRef iKey As WString = "", ByRef iHint As WString = "", ByRef iImageKey As WString, ByRef iSelectedImageKey As WString, bSorted As Boolean = False) As PTreeNode
		Dim As TreeNode Ptr PNode
		If Parent AndAlso Cast(TreeView Ptr, Parent)->Images AndAlso Cast(TreeView Ptr, Parent)->SelectedImages Then
			PNode = This.Add(iText, iKey, iHint, Cast(TreeView Ptr, Parent)->Images->IndexOf(iImageKey), Cast(TreeView Ptr, Parent)->SelectedImages->IndexOf(iSelectedImageKey), bSorted)
		Else
			PNode = This.Add(iText, iKey, iHint, -1, -1, bSorted)
		End If
		If PNode Then PNode->ImageKey = iImageKey: PNode->SelectedImageKey = iSelectedImageKey
		Return PNode
	End Function
	
	Private Function TreeNodeCollection.Insert(Index As Integer, ByRef iText As WString = "", ByRef iKey As WString = "", ByRef iHint As WString = "", iImageIndex As Integer = -1, iSelectedImageIndex As Integer = -1) As PTreeNode
		Dim PNode As PTreeNode
		PNode = _New( TreeNode)
		PNode->FDynamic = True
		FNodes.Insert Index, PNode
		With *PNode
			.Text         = iText
			.Name         = iKey
			.ImageIndex     = iImageIndex
			.SelectedImageIndex     = iSelectedImageIndex
			.Hint           = iHint
			.Parent         = Parent
			.Nodes.Parent         = Parent
			.ParentNode        = ParentNode
			#ifdef __USE_GTK__
				If Parent AndAlso gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle)) Then
					If .ParentNode Then
						gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, @.ParentNode->TreeIter, Index)
					Else
						gtk_tree_store_insert(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, NULL, Index)
					End If
					gtk_tree_store_set(GTK_TREE_STORE(gtk_tree_view_get_model(GTK_TREE_VIEW(Parent->Handle))), @.TreeIter, 1, ToUtf8(iText), -1)
				End If
			#elseif defined(__USE_WINAPI__)
				Dim As TVINSERTSTRUCT tvis
				If Parent->Handle Then
					tvis.item.mask = TVIF_TEXT Or TVIF_IMAGE Or TVIF_SELECTEDIMAGE
					tvis.item.pszText              = @iText
					tvis.item.cchTextMax           = Len(iText) + 1
					tvis.item.iImage             = iImageIndex
					tvis.item.iSelectedImage     = iSelectedImageIndex
					tvis.hInsertAfter            = IIf(Index = 0, TVI_FIRST, IIf(Index < 0, TVI_LAST, Item(Index - 1)->Handle))
					If ParentNode Then
						tvis.hParent               = ParentNode->Handle
					Else
						tvis.hParent            = TVI_ROOT
					End If
					.Handle        = TreeView_InsertItem(Parent->Handle, @tvis)
				End If
			#endif
		End With
		Return PNode
	End Function
	
	Private Function TreeNodeCollection.Insert(Index As Integer, ByRef iText As WString = "", ByRef iKey As WString = "", ByRef iHint As WString = "", ByRef iImageKey As WString, ByRef iSelectedImageKey As WString) As PTreeNode
		Dim PNode As PTreeNode
		If Parent AndAlso Cast(TreeView Ptr, Parent)->Images AndAlso Cast(TreeView Ptr, Parent)->SelectedImages Then
			PNode = This.Insert(Index, iText, iKey, iHint, Cast(TreeView Ptr, Parent)->Images->IndexOf(iImageKey), Cast(TreeView Ptr, Parent)->SelectedImages->IndexOf(iSelectedImageKey))
		Else
			PNode = This.Insert(Index, iText, iKey, iHint, -1, -1)
		End If
		If PNode Then PNode->ImageKey         = iImageKey: PNode->SelectedImageKey         = iSelectedImageKey
		Return PNode
	End Function
	
	Private Sub TreeNodeCollection.Remove(Index As Integer)
		'		#ifdef __USE_GTK__
		'			If Parent AndAlso Parent->widget Then
		'				gtk_tree_store_remove(Cast(TreeView Ptr, Parent)->TreeStore, @This.Item(Index)->TreeIter)
		'			End If
		'		#else
		'			If Parent AndAlso Parent->Handle Then
		'				TreeView_DeleteItem(Parent->Handle, Item(Index)->Handle)
		'			End If
		'		#endif
		_Delete(Item(Index))
		FNodes.Remove Index
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Parent Then Cast(TreeView Ptr, Parent)->UpdateRows
		#endif
	End Sub
	Private Sub TreeNode.EditLabel
		#ifdef __USE_GTK__
		#elseif defined(__USE_WINAPI__)
			If Parent AndAlso Parent->Handle AndAlso Handle Then
				TreeView_EditLabel(Parent->Handle, Handle)
			End If
		#endif
	End Sub
	
	Private Function TreeNodeCollection.IndexOf(ByRef FNode As TreeNode Ptr) As Integer
		Return FNodes.IndexOf(FNode)
	End Function
	
	Private Function TreeNodeCollection.IndexOf(ByRef Text As WString) As Integer
		For i As Integer = 0 To Count - 1
			If Item(i)->Text = Text Then Return i
		Next i
		Return -1
	End Function
	
	Private Function TreeNodeCollection.IndexOfKey(ByRef Key As WString) As Integer
		For i As Integer = 0 To Count - 1
			If Item(i)->Name = Key Then Return i
		Next i
		Return -1
	End Function
	
	Private Function TreeNodeCollection.Contains(ByRef FNode As TreeNode Ptr) As Boolean
		Return IndexOf(FNode) <> -1
	End Function
	
	Private Function TreeNodeCollection.Contains(ByRef Text As WString) As Boolean
		Return IndexOf(Text) <> -1
	End Function
	
	Private Function TreeNodeCollection.ContainsKey(ByRef Key As WString) As Boolean
		Return IndexOfKey(Key) <> -1
	End Function
	
	Private Property TreeNodeCollection.ParentNode As PTreeNode
		Return FParentNode
	End Property
	
	Private Property TreeNodeCollection.ParentNode(Value As PTreeNode)
		FParentNode = Value
	End Property
	
	Private Sub TreeNodeCollection.Clear
		'		If ParentNode = 0 Then
		'			#ifdef __USE_GTK__
		'				If Parent AndAlso Cast(TreeView Ptr, Parent)->TreeStore Then gtk_tree_store_clear(Cast(TreeView Ptr, Parent)->TreeStore)
		'			#else
		'				If Parent AndAlso Parent->Handle Then SendMessage(Parent->Handle, TVM_DELETEITEM, 0, Cast(LPARAM, TVI_ROOT))
		'			#endif
		'The nodes of the deleted nodes are cleared in their destructors: the rows are updated once after all of them
		'(the tree is not complete while they are deleted)
		Static As Integer ClearDepth
		ClearDepth += 1
		For i As Integer = FNodes.Count - 1 To 0 Step -1
			If Cast(TreeNode Ptr, FNodes.Items[i])->FDynamic Then _Delete( Cast(TreeNode Ptr, FNodes.Items[i]))
		Next i
		ClearDepth -= 1
		'		Else
		'			For i As Integer = Count - 1 To 0 Step -1
		'				Remove i
		'			Next i
		'		End If
		FNodes.Clear
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			'The nodes of a deleted node: the rows are updated by Remove or Clear of its collection after it is removed
			If Parent AndAlso ClearDepth = 0 AndAlso (FParentNode = 0 OrElse Not FParentNode->IsDisposed) Then Cast(TreeView Ptr, Parent)->UpdateRows
		#endif
	End Sub
	
	#ifndef ReadProperty_Off
		Private Function TreeView.ReadProperty(ByRef PropertyName As String) As Any Ptr
			Select Case LCase(PropertyName)
			Case "editlabels": Return @FEditLabels
			Case "hideselection": Return @FHideSelection
			Case "images": Return Images
			Case "sorted": Return @FSorted
			Case "showhint": Return @FShowHint
			Case "selectedimages": Return SelectedImages
			Case "selectednode": Return SelectedNode
			Case "tabindex": Return @FTabIndex
			Case Else: Return Base.ReadProperty(PropertyName)
			End Select
			Return 0
		End Function
	#endif
	
	#ifndef WriteProperty_Off
		Private Function TreeView.WriteProperty(ByRef PropertyName As String, Value As Any Ptr) As Boolean
			If Value = 0 Then
				Select Case LCase(PropertyName)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			Else
				Select Case LCase(PropertyName)
				Case "editlabels": EditLabels = QBoolean(Value)
				Case "hideselection": HideSelection = QBoolean(Value)
				Case "images": Images = Value
				Case "sorted": Sorted = QBoolean(Value)
				Case "showhint": ShowHint = QBoolean(Value)
				Case "selectedimages": SelectedImages = Value
				Case "selectednode": SelectedNode = Value
				Case "tabindex": TabIndex = QInteger(Value)
				Case Else: Return Base.WriteProperty(PropertyName, Value)
				End Select
			End If
			Return True
		End Function
	#endif
	
	Private Property TreeView.TabIndex As Integer
		Return FTabIndex
	End Property
	
	Private Property TreeView.TabIndex(Value As Integer)
		ChangeTabIndex Value
	End Property
	
	Private Property TreeView.TabStop As Boolean
		Return FTabStop
	End Property
	
	Private Property TreeView.TabStop(Value As Boolean)
		ChangeTabStop Value
	End Property
	
	#ifdef __USE_WINAPI__
		Private Sub TreeView.SendToAllChildItems(ByVal hNode As HTREEITEM, tvMessage As Long)
			Dim hChildNode As HTREEITEM
			Do While hNode
				TreeView_Expand(FHandle, hNode, tvMessage)
				hChildNode = TreeView_GetChild(FHandle, hNode)
				If hChildNode Then SendToAllChildItems(hChildNode, tvMessage)
				hNode = TreeView_GetNextSibling(FHandle, hNode)
			Loop
		End Sub
	#endif
	
	Private Sub TreeView.CollapseAll
		#ifdef __USE_GTK__
			gtk_tree_view_collapse_all(GTK_TREE_VIEW(widget))
		#elseif defined(__USE_WINAPI__)
			SendToAllChildItems(TreeView_GetRoot(Handle), TVE_COLLAPSE)
		#endif
	End Sub
	
	Private Sub TreeView.ExpandAll
		#ifdef __USE_GTK__
			gtk_tree_view_expand_all(GTK_TREE_VIEW(widget))
		#elseif defined(__USE_WINAPI__)
			SendToAllChildItems(TreeView_GetRoot(Handle), TVM_EXPAND)
		#endif
	End Sub
	
	Private Property TreeView.HideSelection As Boolean
		Return FHideSelection
	End Property
	
	Private Property TreeView.HideSelection(Value As Boolean)
		FHideSelection = Value
		#ifdef __USE_WINAPI__
			ChangeStyle TVS_SHOWSELALWAYS, Not Value
		#endif
	End Property
	
	Private Property TreeView.EditLabels As Boolean
		Return FEditLabels
	End Property
	
	Private Property TreeView.EditLabels(Value As Boolean)
		FEditLabels = Value
		#ifdef __USE_GTK__
			Dim As GValue bValue '= G_VALUE_INIT
			#ifdef __USE_GTK4__
				g_value_init(@bValue, G_TYPE_BOOLEAN)
			#else
				g_value_init_(@bValue, G_TYPE_BOOLEAN)
			#endif
			g_value_set_boolean(@bValue, Value)
			g_object_set_property(G_OBJECT(rendertext), "editable", @bValue)
			g_object_set_property(G_OBJECT(rendertext), "editable-set", @bValue)
			g_value_unset(@bValue)
		#elseif defined(__USE_WINAPI__)
			ChangeStyle TVS_EDITLABELS, Value
		#elseif defined(__USE_APPLE__)
			If FHandle Then mffTableSetEditable(FHandle, Value)
		#endif
	End Property
	
	Private Property TreeView.SelectedNode As TreeNode Ptr
		#ifdef __USE_GTK__
			Dim As GtkTreeIter iter
			If gtk_tree_selection_get_selected(TreeSelection, NULL, @iter) Then
				Return Nodes.FindByIterUser_Data(iter.user_data)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Dim As HTREEITEM hti = TreeView_GetNextItem(Handle, NULL, TVGN_CARET)
				Return Nodes.FindByHandle(hti)
			End If
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			Return FSelectedNode
		#endif
		Return 0
	End Property
	
	Private Property TreeView.SelectedNode(Value As TreeNode Ptr)
		#ifdef __USE_GTK__
			If TreeSelection Then gtk_tree_selection_select_iter(TreeSelection, @Value->TreeIter)
		#elseif defined(__USE_WINAPI__)
			If Handle Then TreeView_Select(Handle, Value->Handle, TVGN_CARET)
		#elseif defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			FSelectedNode = Value
			'The parents of the node are expanded to show it
			Dim As TreeNode Ptr PNode = IIf(Value, Value->ParentNode, 0)
			While PNode
				If Not PNode->IsExpanded Then PNode->Expand
				PNode = PNode->ParentNode
			Wend
			UpdateRows
		#endif
	End Property
	
	Private Function TreeView.DraggedNode As TreeNode Ptr
		#ifdef __USE_GTK__
			Dim As GtkTreePath Ptr path
			Dim As GtkTreeViewDropPosition Pos1
			Dim As GtkTreeIter iter
			gtk_tree_view_get_drag_dest_row(gtk_tree_view(widget), @path, @Pos1)
			If path <> 0 AndAlso gtk_tree_model_get_iter(gtk_tree_model(TreeStore), @iter, path) Then
				Return Nodes.FindByIterUser_Data(iter.User_Data)
			End If
		#elseif defined(__USE_WINAPI__)
			If Handle Then
				Dim As HTREEITEM hti = TreeView_GetNextItem(Handle, NULL, TVGN_DROPHILITE)
				Return Nodes.FindByHandle(hti)
			End If
		#endif
		Return 0
	End Function
	
	Private Property TreeView.ShowHint As Boolean
		Return FShowHint
	End Property
	
	Private Property TreeView.ShowHint(Value As Boolean)
		FShowHint = Value
	End Property
	
	Private Property TreeView.Sorted As Boolean
		Return FSorted
	End Property
	
	Private Property TreeView.Sorted(Value As Boolean)
		FSorted = Value
		#ifdef __USE_GTK__
			If Value Then
				gtk_tree_sortable_set_sort_column_id(GTK_TREE_SORTABLE(TreeStore), GTK_TREE_SORTABLE_DEFAULT_SORT_COLUMN_ID, GTK_SORT_ASCENDING)
			Else
				gtk_tree_sortable_set_sort_column_id(GTK_TREE_SORTABLE(TreeStore), GTK_TREE_SORTABLE_UNSORTED_SORT_COLUMN_ID, GTK_SORT_ASCENDING)
			End If
		#endif
	End Property
	
	#ifdef __USE_WINAPI__
		Private Sub TreeView.WndProc(ByRef Message As Message)
		End Sub
	#endif
	
	#ifdef __USE_WASM__
		Private Function TreeView.CreateNodes(PNode As TreeNode Ptr) As UString
			If PNode->Nodes.Count = 0 Then Return ""
			Dim As UString FContent
			FContent = "<ul style=""display: none;"">"
			For i As Integer = 0 To PNode->Nodes.Count - 1
				FContent &= "<li style=""list-style-type: none;"">" & !"\r\n"
				FContent &= "<span style=""cursor: pointer; display: inline-block; width: 16px"" onclick=""toggleNode(event)"">" & IIf(PNode->Nodes.Item(i)->Nodes.Count = 0, " ", "►") & "</span>" & !"\r\n"
				FContent &= PNode->Nodes.Item(i)->Text & !"\r\n" & CreateNodes(PNode->Nodes.Item(i))
				FContent &= "</li>"
			Next
			FContent &= "</ul>"
			Return FContent
		End Function
		
		Private Function TreeView.GetContent() As UString
			'The rows of the table are added by UpdateRows (HandleIsAllocated), TABLEINIT keeps the content of the element
			Return ""
		End Function
	#endif
	
	#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
		Private Sub TreeView.AddRows(PNodes As TreeNodeCollection Ptr, Level As Integer, ByRef Lines As String = "")
			Dim As Boolean bFirst = True
			For i As Integer = 0 To PNodes->Count - 1
				Dim As TreeNode Ptr PNode = PNodes->Item(i)
				If PNode = 0 OrElse Not PNode->Visible Then Continue For
				'The last visible node of its parent: the line of its level ends at it
				Dim As Boolean bLast = True
				For j As Integer = i + 1 To PNodes->Count - 1
					If PNodes->Item(j) <> 0 AndAlso PNodes->Item(j)->Visible Then bLast = False: Exit For
				Next
				Dim As WString * 3 Sign = IIf(PNode->Nodes.Count = 0, "  ", IIf(PNode->IsExpanded, WChr(&H25BC) & " ", WChr(&H25BA) & " "))
				Dim As String Cells = Space(Level * 4) & ToUtf8(Sign & PNode->Text)
				#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					'The picture of the node: Chr(1) & path & Chr(1) after the indent and the sign (a picture in the text of the
					'row of mffActivity)
					If Images <> 0 AndAlso PNode->ImageKey <> "" Then Cells = Space(Level * 4) & ToUtf8(Sign) & Chr(1) & FindResourceFile(PNode->ImageKey) & Chr(1) & ToUtf8(PNode->Text)
				#endif
				#ifdef __USE_WASM__
					'The picture of the node: Chr(1) & URLs & Chr(1) before the text (tableFill of mff_lib.js)
					If Images <> 0 AndAlso PNode->ImageKey <> "" Then Cells = Chr(1) & FindResourceFile(PNode->ImageKey) & Chr(1) & Cells
					'The dotted lines of the tree like TVS_HASLINES of Windows: Chr(2) & the lines of the levels before & the
					'line of the node & Chr(2) - "T" a node with nodes after it, "L" the last one, "F" the first root, "N" the
					'only root (tableFill)
					Dim As String NodeLine = IIf(Level = 0 AndAlso bFirst, IIf(bLast, "N", "F"), IIf(bLast, "L", "T"))
					Cells = Chr(2) & Lines & NodeLine & Chr(2) & Cells
				#endif
				TableInsertRow(FHandle, -1, Cells)
				ReDim Preserve FRowNodes(UBound(FRowNodes) + 1)
				FRowNodes(UBound(FRowNodes)) = PNode
				If PNode->IsExpanded Then AddRows(@PNode->Nodes, Level + 1, Lines & IIf(bLast, "0", "1"))
				bFirst = False
			Next
		End Sub
		
		#ifdef __USE_COCOA__
			'macOS: every node (also in a closed node, NSOutlineView opens it itself), after its parent
			Private Sub TreeView.AddTreeNodes(PNodes As TreeNodeCollection Ptr, Level As Integer, ByRef sNodes As String)
				For i As Integer = 0 To PNodes->Count - 1
					Dim As TreeNode Ptr PNode = PNodes->Item(i)
					If PNode = 0 OrElse Not PNode->Visible Then Continue For
					Dim As String sPicture, sText = ToUtf8(PNode->Text)
					If Images <> 0 AndAlso PNode->ImageKey <> "" Then sPicture = FindResourceFile(PNode->ImageKey)
					'(Tab and the line ends separate the nodes)
					For k As Integer = 0 To Len(sText) - 1
						If sText[k] = 9 OrElse sText[k] = 10 OrElse sText[k] = 13 Then sText[k] = 32
					Next
					sNodes &= Level & Chr(9) & (IIf(PNode->IsExpanded, 1, 0) Or IIf(PNode = FSelectedNode, 2, 0)) & Chr(9) & sPicture & Chr(9) & sText & Chr(10)
					ReDim Preserve FRowNodes(UBound(FRowNodes) + 1)
					FRowNodes(UBound(FRowNodes)) = PNode
					AddTreeNodes(@PNode->Nodes, Level + 1, sNodes)
				Next
			End Sub
			
			'The node is in the tree (an event can remove it)
			Private Function TreeView.HasNode(PNodes As TreeNodeCollection Ptr, PNode As TreeNode Ptr) As Boolean
				For i As Integer = 0 To PNodes->Count - 1
					If PNodes->Item(i) = PNode OrElse HasNode(@PNodes->Item(i)->Nodes, PNode) Then Return True
				Next
				Return False
			End Function
		#endif
		
		Private Sub TreeView.ForgetNode(ByVal PNode As TreeNode Ptr)
			If FSelectedNode = PNode Then FSelectedNode = 0
			For i As Integer = 0 To UBound(FRowNodes)
				If FRowNodes(i) = PNode Then FRowNodes(i) = 0
			Next
		End Sub

		Private Sub TreeView.UpdateRows()
			If FHandle = 0 Then Exit Sub
			#ifdef __USE_COCOA__
				If FTreeDefer Then FTreeDirty = True: Exit Sub
				Erase FRowNodes
				Dim As String sNodes
				AddTreeNodes(@Nodes, 0, sNodes)
				mffTreeSet(FHandle, sNodes)
				Exit Sub
			#endif
			TableClear(FHandle)
			Erase FRowNodes
			AddRows(@Nodes, 0)
			For i As Integer = 0 To UBound(FRowNodes)
				If FRowNodes(i) = FSelectedNode Then TableSetIndex(FHandle, i): Exit For
			Next
		End Sub
		
		Private Sub TreeView.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QTreeView(Sender.Child)
					TableInit(.FHandle)
					#ifdef __USE_APPLE__
						If .FEditLabels Then mffTableSetEditable(.FHandle, 1)
					#endif
					.UpdateRows
				End With
			End If
		End Sub
	#endif
	
	Private Sub TreeView.ProcessMessage(ByRef Message As Message)
		#if defined(__USE_WASM__) OrElse defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
			If Message.Msg = CM_CHANGE Then
				Dim As Integer RowIndex
				#if defined(__USE_JNI__) OrElse defined(__USE_APPLE__)
					RowIndex = Message.wParam
				#else
					RowIndex = TableGetIndex(FHandle)
				#endif
				#ifdef __USE_APPLE__
					'The editing of the text of a node (EditLabels): OnBeforeLabelEdit when it begins, OnAfterLabelEdit
					'when it ended (Cancel keeps the text)
					Dim As Long EditState = mffTableEditState()
					If EditState <> 0 Then
						If RowIndex < 0 OrElse RowIndex > UBound(FRowNodes) OrElse FRowNodes(RowIndex) = 0 Then
							If EditState = 1 Then mffTableEditCancel()
						Else
							Dim As TreeNode Ptr ENode = FRowNodes(RowIndex)
							Dim As Boolean bCancel
							If EditState = 1 Then
								If OnBeforeLabelEdit Then OnBeforeLabelEdit(*Designer, This, *ENode, ENode->Text, bCancel)
								If bCancel Then mffTableEditCancel() Else mffTableEditSetText(ToUtf8(ENode->Text))
							Else
								Dim As ZString Ptr pUtf8 = mffTableEditText()
								Dim As WString Ptr pText = IIf(pUtf8, FromUtf8(pUtf8), 0)
								If pUtf8 Then Deallocate(pUtf8)
								Dim As UString sText = IIf(pText, *pText, "")
								If pText Then WDeAllocate(pText)
								If OnAfterLabelEdit Then OnAfterLabelEdit(*Designer, This, *ENode, sText, bCancel)
								'(the node can be removed by OnAfterLabelEdit)
								If Not bCancel AndAlso RowIndex <= UBound(FRowNodes) AndAlso FRowNodes(RowIndex) = ENode Then ENode->Text = sText
							End If
						End If
						RowIndex = -1 'not a click
					End If
				#endif
				#ifdef __USE_COCOA__
					'macOS (NSOutlineView): the selection changed (also with the keyboard), a click, a double click
					Dim As Long ClickKind = mffTableDblClick()
					If EditState <> 0 Then
					ElseIf RowIndex >= 0 AndAlso RowIndex <= UBound(FRowNodes) Then
						Dim As TreeNode Ptr PNode = FRowNodes(RowIndex)
						Select Case ClickKind
						Case 0
							Dim As Boolean bChanged = (PNode <> FSelectedNode)
							FSelectedNode = PNode
							If bChanged AndAlso OnSelChanged <> 0 Then OnSelChanged(*Designer, This, *PNode)
						Case 2
							FSelectedNode = PNode
							If OnNodeClick Then OnNodeClick(*Designer, This, *PNode)
						Case 1
							'like Windows: a node with nodes is opened or closed, the other ones are activated
							If OnNodeDblClick Then OnNodeDblClick(*Designer, This, *PNode)
							If PNode->Nodes.Count > 0 Then
								If PNode->IsExpanded Then
									Dim As Boolean bCancel
									If OnNodeCollapsing Then OnNodeCollapsing(*Designer, This, *PNode, bCancel)
									If Not bCancel Then PNode->Collapse
								Else
									Dim As Boolean bCancel
									If OnNodeExpanding Then OnNodeExpanding(*Designer, This, *PNode, bCancel)
									If Not bCancel Then PNode->Expand
								End If
							ElseIf OnNodeActivate Then
								OnNodeActivate(*Designer, This, *PNode)
							End If
						End Select
					ElseIf ClickKind = 0 Then
						FSelectedNode = 0
					End If
				#else
				If RowIndex >= 0 AndAlso RowIndex <= UBound(FRowNodes) Then
					Dim As TreeNode Ptr PNode = FRowNodes(RowIndex)
					Dim As Boolean bChanged = (PNode <> FSelectedNode)
					FSelectedNode = PNode
					If OnNodeClick Then OnNodeClick(*Designer, This, *PNode)
					If bChanged AndAlso OnSelChanged <> 0 Then OnSelChanged(*Designer, This, *PNode)
					'Web: a double click or a click on the sign of the node, Android: a tap opens or closes the node
					#ifdef __USE_WASM__
						Dim As ZString Ptr pEvent = GetAttribute(FHandle, "data-event")
						Dim As Boolean bToggle = pEvent <> 0 AndAlso *pEvent = "toggle"
						If pEvent Then FreePtr(pEvent)
						If TableDblClick(FHandle) OrElse bToggle Then
					#endif
						If PNode->Nodes.Count > 0 Then
							If PNode->IsExpanded Then
								PNode->Collapse
							Else
								'OnNodeExpanding like the expanding by the user on Windows and GTK: the program fills the node
								'before it is opened (the children made when it is expanded), Cancel keeps it closed
								Dim As Boolean bCancel
								If OnNodeExpanding Then OnNodeExpanding(*Designer, This, *PNode, bCancel)
								If Not bCancel Then PNode->Expand
							End If
						#ifdef __USE_WASM__
						ElseIf bToggle Then
						#endif
						ElseIf OnNodeActivate Then
							OnNodeActivate(*Designer, This, *PNode)
						End If
					#ifdef __USE_WASM__
						End If
					#endif
				End If
				#endif
				Message.Handled = True
			End If
			#ifdef __USE_COCOA__
				If Message.Msg = CM_EXPAND Then
					Message.Handled = True
					Message.Result = 1
					If Message.lParam = 2 Then
						UpdateRows
					ElseIf Message.wParam >= 0 AndAlso Message.wParam <= UBound(FRowNodes) AndAlso FRowNodes(Message.wParam) <> 0 Then
						Dim As TreeNode Ptr PNode = FRowNodes(Message.wParam)
						Dim As Boolean bExpand = CBool(Message.lParam = 1), bCancel, bDirty
						'OnNodeExpanding can fill the node (the nodes are given again after it, the node is opened then)
						FTreeDefer = True: FTreeDirty = False
						If bExpand Then
							If OnNodeExpanding Then OnNodeExpanding(*Designer, This, *PNode, bCancel)
						Else
							If OnNodeCollapsing Then OnNodeCollapsing(*Designer, This, *PNode, bCancel)
						End If
						bDirty = FTreeDirty
						If bDirty AndAlso Not HasNode(@Nodes, PNode) Then
							bCancel = True
						ElseIf Not bCancel Then
							If bExpand Then PNode->Expand Else PNode->Collapse
						End If
						FTreeDefer = False: FTreeDirty = False
						If bDirty Then
							Message.Result = 2
						ElseIf bCancel Then
							Message.Result = 0
						End If
						If Not bCancel Then
							If bExpand Then
								If OnNodeExpanded Then OnNodeExpanded(*Designer, This, *PNode)
							Else
								If OnNodeCollapsed Then OnNodeCollapsed(*Designer, This, *PNode)
							End If
						End If
					End If
				End If
			#endif
		#endif
		#ifdef __USE_GTK__
			Dim As GdkEvent Ptr e = Message.Event
			#ifdef __USE_GTK4__
				Select Case gtk4compat_event_type(Message.Event)
			#else
				Select Case Message.Event->type
			#endif
			Case GDK_BUTTON_PRESS
				FDragPressed = False
				If OnNodeBeginDrag Then
					#ifdef __USE_GTK4__
						If gtk4compat_event_button(e) = 1 Then
							gtk_tree_view_convert_widget_to_bin_window_coords(GTK_TREE_VIEW(widget), CInt(gtk4compat_event_x(e)), CInt(gtk4compat_event_y(e)), @FDragX, @FDragY)
							FDragPressed = True
						End If
					#else
						If e->button.button = 1 AndAlso e->button.window = gtk_tree_view_get_bin_window(GTK_TREE_VIEW(widget)) Then
							FDragX = CInt(e->button.x): FDragY = CInt(e->button.y)
							FDragPressed = True
						End If
					#endif
				End If
			Case GDK_MOTION_NOTIFY
				If FDragPressed Then BeginNodeDrag(e)
			Case GDK_BUTTON_RELEASE
				FDragPressed = False
				#ifdef __USE_GTK4__
					Dim As Boolean RightButton = gtk4compat_event_button(e) = 3
				#else
					Dim As Boolean RightButton = e->button.button = 3
				#endif
				If RightButton AndAlso ContextMenu <> 0 Then
					'The node under the mouse is selected first, as on Windows: the menu is for it (the items of
					'the menu are enabled for the selected node)
					Dim As gint BinX, BinY
					#ifdef __USE_GTK4__
						gtk_tree_view_convert_widget_to_bin_window_coords(GTK_TREE_VIEW(widget), CInt(gtk4compat_event_x(e)), CInt(gtk4compat_event_y(e)), @BinX, @BinY)
					#else
						If e->button.window = gtk_tree_view_get_bin_window(GTK_TREE_VIEW(widget)) Then
							BinX = CInt(e->button.x): BinY = CInt(e->button.y)
						Else
							gtk_tree_view_convert_widget_to_bin_window_coords(GTK_TREE_VIEW(widget), CInt(e->button.x), CInt(e->button.y), @BinX, @BinY)
						End If
					#endif
					Dim As GtkTreePath Ptr ClickedPath
					If gtk_tree_view_get_path_at_pos(GTK_TREE_VIEW(widget), BinX, BinY, @ClickedPath, NULL, NULL, NULL) Then
						If gtk_tree_selection_path_is_selected(TreeSelection, ClickedPath) = 0 Then gtk_tree_view_set_cursor(GTK_TREE_VIEW(widget), ClickedPath, NULL, False)
						gtk_tree_path_free(ClickedPath)
					End If
				End If
				If SelectedNode <> 0 Then
					If OnNodeClick Then OnNodeClick(*Designer, This, *SelectedNode)
				End If
				#ifndef __USE_GTK2__
				Case GDK_2BUTTON_PRESS, GDK_DOUBLE_BUTTON_PRESS
				#else
				Case GDK_2BUTTON_PRESS
				#endif
				If SelectedNode <> 0 Then
					If OnNodeDblClick Then OnNodeDblClick(*Designer, This, *SelectedNode)
				End If
			End Select
		#elseif defined(__USE_WINAPI__)
			Select Case Message.Msg
			Case WM_PAINT
				Message.Result = 0
			Case WM_DPICHANGED
				Base.ProcessMessage(Message)
				If Images Then Images->SetImageSize Images->ImageWidth, Images->ImageHeight, xdpi, ydpi
				If SelectedImages Then SelectedImages->SetImageSize SelectedImages->ImageWidth, SelectedImages->ImageHeight, xdpi, ydpi
				If Images AndAlso Images->Handle Then TreeView_SetImageList(FHandle, CInt(Images->Handle), TVSIL_NORMAL)
				If SelectedImages AndAlso SelectedImages->Handle Then TreeView_SetImageList(FHandle, CInt(SelectedImages->Handle), TVSIL_STATE)
				SendMessage(FHandle, TVM_SETINDENT, 0, 0)
				RedrawWindow(Message.hWnd, nullptr, nullptr, RDW_FRAME Or RDW_INVALIDATE)
				Return
			Case WM_DESTROY
				If Images Then TreeView_SetImageList(FHandle, 0, TVSIL_NORMAL)
				If SelectedImages Then TreeView_SetImageList(FHandle, 0, TVSIL_STATE)
			Case WM_SIZE
			Case WM_NOTIFY
				If (Cast(LPNMHDR, Message.lParam)->code = NM_CUSTOMDRAW) Then
					Dim As LPNMCUSTOMDRAW nmcd = Cast(LPNMCUSTOMDRAW, Message.lParam)
					Select Case nmcd->dwDrawStage
					Case CDDS_PREPAINT
						Message.Result = CDRF_NOTIFYITEMDRAW
						Return
					Case CDDS_ITEMPREPAINT
						'Var info = Cast(SubclassInfo Ptr, dwRefData)
						'SetTextColor(nmcd->hdc, headerTextColor)
						Message.Result = CDRF_DODEFAULT
						Return
					End Select
				End If
			Case WM_THEMECHANGED
				If (g_darkModeSupported) Then
					
					AllowDarkModeForWindow(Message.hWnd, g_darkModeEnabled)
					Dim As HWND TipHandle = TreeView_GetToolTips(Message.hWnd)
					If TipHandle Then
						If g_darkModeEnabled Then SetWindowTheme(TipHandle, "DarkMode_Explorer", nullptr) Else SetWindowTheme(TipHandle, NULL, NULL)
					End If
					
					'Dim As HTHEME hTheme = OpenThemeData(nullptr, "ItemsView")
					'If (hTheme) Then
					'Dim As COLORREF Color1
					'If (SUCCEEDED(GetThemeColor(hTheme, 0, 0, TMT_TEXTCOLOR, @Color1))) Then
					If g_darkModeEnabled Then
						TreeView_SetTextColor(Message.hWnd, darkTextColor) 'Color1)
					Else
						TreeView_SetTextColor(Message.hWnd, Font.Color) 'Color1)
					End If
					'End If
					'If (SUCCEEDED(GetThemeColor(hTheme, 0, 0, TMT_FILLCOLOR, @Color1))) Then
					'TreeView_SetTextBkColor(Message.hWnd, Color1)
					If g_darkModeEnabled Then
						TreeView_SetBkColor(Message.hWnd, darkBkColor) 'Color1)
					Else
						TreeView_SetBkColor(Message.hWnd, FBackColor) 'Color1)
					End If
					'End If
					'	CloseThemeData(hTheme)
					'End If
					
					RedrawWindow(Message.hWnd, nullptr, nullptr, RDW_FRAME Or RDW_INVALIDATE)
				End If
			Case CM_NOTIFY
				Dim tvp As NMTREEVIEW Ptr = Cast(NMTREEVIEW Ptr, Message.lParam)
				'If tvp->itemNew.hItem <> 0 Then
					Dim sn As TreeNode Ptr
					Select Case tvp->hdr.code
					Case NM_CLICK
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						If OnNodeClick AndAlso sn Then OnNodeClick(*Designer, This, *sn)
					Case NM_DBLCLK:
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						If OnNodeDblClick AndAlso sn Then OnNodeDblClick(*Designer, This, *sn)
						If OnNodeActivate AndAlso sn Then OnNodeActivate(*Designer, This, *sn)
					Case NM_KILLFOCUS
					Case NM_RCLICK
						If OnMouseUp Then OnMouseUp(*Designer, This, 1, Message.lParamLo, Message.lParamHi, Message.wParam And &HFFFF)
						If ContextMenu Then
							If ContextMenu->Handle Then
								Dim As ..Point P
								GetCursorPos(@P)
								ContextMenu->ParentWindow = @This
								ContextMenu->Popup(P.X, P.Y)
							End If
						End If
					Case NM_RDBLCLK
					Case NM_RETURN
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						If OnNodeActivate AndAlso sn Then OnNodeActivate(*Designer, This, *sn)
					Case NM_SETCURSOR
					Case NM_SETFOCUS
					Case TVN_KEYDOWN
					Case TVN_GETINFOTIP
						Dim As NMTVGETINFOTIP Ptr InfoTip = Cast(NMTVGETINFOTIP Ptr, Message.lParam)
						sn = Nodes.FindByHandle(InfoTip->hItem)
						If FShowHint AndAlso sn <> 0 AndAlso InfoTip->pszText <> 0 AndAlso InfoTip->cchTextMax > 0 Then
							If sn->Hint <> "" Then lstrcpyn(InfoTip->pszText, @(sn->Hint), InfoTip->cchTextMax)
						End If
					Case TVN_SINGLEEXPAND
					Case TVN_SELCHANGING
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						Dim bCancel As Boolean
						If OnSelChanging AndAlso sn <> 0 Then OnSelChanging(*Designer, This, *sn, bCancel)
						If bCancel Then Message.Result = -1: Exit Sub
					Case TVN_SELCHANGED
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						If OnSelChanged AndAlso sn <> 0 Then OnSelChanged(*Designer, This, *sn)
					Case TVN_GETDISPINFO
					Case TVN_SETDISPINFO
					Case TVN_ITEMCHANGED
					Case TVN_ITEMCHANGING
					Case TVN_ITEMEXPANDING
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						Dim bCancel As Boolean
						Select Case tvp->action
						Case TVE_COLLAPSE: If OnNodeCollapsing AndAlso sn <> 0 Then OnNodeCollapsing(*Designer, This, *sn, bCancel)
						Case TVE_EXPAND: If OnNodeExpanding AndAlso sn <> 0 Then OnNodeExpanding(*Designer, This, *sn, bCancel)
						End Select
						If bCancel Then Message.Result = -1: Exit Sub
					Case TVN_ITEMEXPANDED
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						Select Case tvp->action
						Case TVE_COLLAPSE: If OnNodeCollapsed AndAlso sn <> 0 Then OnNodeCollapsed(*Designer, This, *sn)
						Case TVE_EXPAND: If OnNodeExpanded AndAlso sn <> 0 Then OnNodeExpanded(*Designer, This, *sn)
						End Select
					Case TVN_BEGINDRAG
						sn = Nodes.FindByHandle(tvp->itemNew.hItem)
						If OnNodeBeginDrag AndAlso sn <> 0 Then
							Dim As UString DragText
							OnNodeBeginDrag(*Designer, This, *sn, DragText)
							If Len(DragText) > 0 Then
								Dim As DataObject oData
								oData.SetData(dfUnicodeText, DragText.vptr)
								DoDragDrop(oData, deCopy)
								If OnNodeEndDrag Then OnNodeEndDrag(*Designer, This)
							End If
						End If
					Case TVN_BEGINRDRAG
					Case TVN_DELETEITEM
					Case TVN_BEGINLABELEDIT
						Dim tvpA As NMTVDISPINFOA Ptr = Cast(NMTVDISPINFOA Ptr, Message.lParam)
						Dim As WString Ptr tmpStr = Cast(WString Ptr, tvpA->item.pszText)
						If tmpStr = 0 Then Return
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						Dim bCancel As Boolean
						If OnBeforeLabelEdit Then OnBeforeLabelEdit(*Designer, This, *sn, *tmpStr, bCancel)
						If bCancel Then Message.Result = -1: Exit Sub
					Case TVN_ENDLABELEDIT
						Dim tvpA As NMTVDISPINFOA Ptr = Cast(NMTVDISPINFOA Ptr, Message.lParam)
						Dim As WString Ptr tmpStr = Cast(WString Ptr, tvpA->item.pszText)
						If tmpStr = 0 Then Return
						sn = Nodes.FindByHandle(tvp->itemNew.hItem): If sn = 0 Then sn = SelectedNode
						Dim bCancel As Boolean
						If OnAfterLabelEdit Then OnAfterLabelEdit(*Designer, This, *sn, *tmpStr, bCancel)
						If Not bCancel Then Message.Result = -1: Exit Sub
					Case TVN_ASYNCDRAW
						'Case NM_KEYDOWN: If OnItemDblClick Then OnItemDblClick(This, *ListItems.Item(lvp->iItem))
					End Select
				'End If
				
			Case CM_COMMAND
				
			Case CM_NEEDTEXT
				'            Dim As LPTOOLTIPTEXT TTX
				'            TTX = Cast(LPTOOLTIPTEXT,Message.lParam)
				'            TTX->hInst = GetModuleHandle(NULL)
				'            If TTX->hdr.idFrom Then
				'                Dim As TBButton TB
				'                Dim As Integer Index
				'                Index = Perform(TB_COMMANDTOINDEX,TTX->hdr.idFrom,0)
				'                If Perform(TB_GETBUTTON,Index,CInt(@TB)) Then
				'                   If Buttons.Button(Index)->ShowHint Then
				'                      If Buttons.Button(Index)->Hint <> "" Then
				'                          'Dim As UString s
				'                          's = Buttons.Button(Index).Hint
				'                          TTX->lpszText = @(Buttons.Button(Index)->Hint)
				'                      End If
				'                   End If
				'                End If
				'            End If
			End Select
		#endif
		Base.ProcessMessage(Message)
	End Sub
	
	#ifdef __USE_WINAPI__
		Private Sub TreeView.HandleIsDestroyed(ByRef Sender As Control)
		End Sub
		
		Private Sub TreeView.CreateNodes(PNode As TreeNode Ptr)
			With PNode->Nodes
				For i As Integer = 0 To .Count - 1
					Dim tvis As TVINSERTSTRUCT
					tvis.item.mask = TVIF_TEXT Or TVIF_IMAGE Or TVIF_SELECTEDIMAGE
					tvis.item.pszText              = @.Item(i)->Text
					tvis.item.cchTextMax           = Len(.Item(i)->Text)
					tvis.item.iImage             = .Item(i)->ImageIndex
					tvis.item.iSelectedImage     = .Item(i)->SelectedImageIndex
					tvis.hInsertAfter            = 0
					If .Item(i)->ParentNode Then
						tvis.hParent               = .Item(i)->ParentNode->Handle
					Else
						tvis.hParent            = TVI_ROOT
					End If
					.Item(i)->Handle        = TreeView_InsertItem(FHandle, @tvis )
					CreateNodes .Item(i)
				Next i
			End With
		End Sub
		
		Private Sub TreeView.HandleIsAllocated(ByRef Sender As Control)
			If Sender.Child Then
				With QTreeView(Sender.Child)
					If .Images Then .Images->ParentWindow = @Sender
					If .SelectedImages Then .SelectedImages->ParentWindow = @Sender
					'.Perform(TB_BUTTONSTRUCTSIZE,SizeOF(TBBUTTON),0)
					'.Perform(TB_SETEXTENDEDSTYLE, 0, .Perform(TB_GETEXTENDEDSTYLE, 0, 0) OR TBSTYLE_EX_DRAWDDARROWS)
					'.Perform(TB_SETBUTTONSIZE,0,MakeLong(.ButtonWidth,.ButtonHeight))
					'.Perform(TB_SETBITMAPSIZE,0,MakeLong(.ButtonWidth,.ButtonHeight))
					Dim lvStyle As Integer = TreeView_GetExtendedStyle(.FHandle) 'David Change
					lvStyle = lvStyle Or TVS_EX_DOUBLEBUFFER' Or TVS_EX_FADEINOUTEXPANDOS 'the ICO not showing at the beginning
					TreeView_SetExtendedStyle(.FHandle, lvStyle, 0)
					
					If .Images AndAlso .Images->Handle Then TreeView_SetImageList(.FHandle, CInt(.Images->Handle), TVSIL_NORMAL)
					If .SelectedImages AndAlso .SelectedImages->Handle Then TreeView_SetImageList(.FHandle, CInt(.SelectedImages->Handle), TVSIL_STATE)
					For i As Integer = 0 To .Nodes.Count -1
						Dim tvis As TVINSERTSTRUCT
						tvis.item.mask = TVIF_TEXT Or TVIF_IMAGE Or TVIF_SELECTEDIMAGE
						tvis.item.pszText              = @.Nodes.Item(i)->Text
						tvis.item.cchTextMax           = Len(.Nodes.Item(i)->Text)
						tvis.item.iImage             = .Nodes.Item(i)->ImageIndex
						tvis.item.iSelectedImage     = .Nodes.Item(i)->SelectedImageIndex
						tvis.hInsertAfter            = 0
						tvis.hParent            = TVI_ROOT
						.Nodes.Item(i)->Handle        = TreeView_InsertItem(.FHandle, @tvis)
						.CreateNodes .Nodes.Item(i)
					Next i
				End With
			End If
		End Sub
	#endif
	
	Private Operator TreeView.Cast As Control Ptr
		Return @This
	End Operator
	
	#ifdef __USE_GTK__
		Private Sub TreeView.TreeView_RowActivated Cdecl(tree_view As GtkTreeView Ptr, path As GtkTreePath Ptr, column As GtkTreeViewColumn Ptr, user_data As Any Ptr)
			Dim As TreeView Ptr tv = Cast(Any Ptr, user_data)
			If tv Then
				Dim As GtkTreeModel Ptr model
				Dim As GtkTreeIter iter
				model = gtk_tree_view_get_model(tree_view)
				If gtk_tree_model_get_iter(model, @iter, path) Then
					Dim As TreeNode Ptr ActNode = tv->Nodes.FindByIterUser_Data(iter.user_data)
					If tv->OnNodeActivate AndAlso ActNode Then tv->OnNodeActivate(*tv->Designer, *tv, *ActNode)
				End If
			End If
		End Sub
		
		Private Sub TreeView.TreeView_SelectionChanged Cdecl(selection As GtkTreeSelection Ptr, user_data As Any Ptr)
			Dim As TreeView Ptr tv = Cast(Any Ptr, user_data)
			If tv Then
				Dim As GtkTreeIter iter
				Dim As GtkTreeModel Ptr model
				If GTK_IS_TREE_STORE(tv->TreeStore) Then
					If gtk_tree_selection_get_selected(selection, @model, @iter) Then
						Dim As TreeNode Ptr SelNode = tv->Nodes.FindByIterUser_Data(iter.user_data)
						If tv->PrevNode <> 0 AndAlso tv->PrevNode->IsDisposed = False AndAlso tv->PrevNode <> SelNode Then
							Dim bCancel As Boolean
							If tv->OnSelChanging Then tv->OnSelChanging(*tv->Designer, *tv, *tv->PrevNode, bCancel)
							If bCancel Then
								tv->SelectedNode = tv->PrevNode
								Exit Sub
							End If
							'							If tv->Images <> 0 AndAlso tv->SelectedImages <> 0 AndAlso tv->TreeStore <> 0 Then
							'								If tv->PrevNode->ImageKey <> "" Then
							'									gtk_tree_store_set(tv->TreeStore, @tv->PrevNode->TreeIter, 0, ToUTF8(tv->Images->Items.Get(tv->PrevNode->ImageKey)), -1)
							'								ElseIf tv->PrevNode->ImageIndex > -1 Then
							'									gtk_tree_store_set(tv->TreeStore, @tv->PrevNode->TreeIter, 0, ToUTF8(tv->Images->Items.Get(tv->PrevNode->ImageIndex)), -1)
							'								End If
							'							End If
						End If
						'						If SelNode <> 0 AndAlso SelNode->IsDisposed = False AndAlso tv->SelectedImages <> 0 AndAlso tv->TreeStore <> 0 Then
						'							If SelNode->SelectedImageKey <> "" Then
						'								gtk_tree_store_set(tv->TreeStore, @SelNode->TreeIter, 0, ToUTF8(tv->SelectedImages->Items.Get(SelNode->SelectedImageKey)), -1)
						'							ElseIf SelNode->SelectedImageIndex > -1 Then
						'								gtk_tree_store_set(tv->TreeStore, @SelNode->TreeIter, 0, ToUTF8(tv->SelectedImages->Items.Get(SelNode->SelectedImageIndex)), -1)
						'							End If
						'						End If
						If tv->OnSelChanged Then tv->OnSelChanged(*tv->Designer, *tv, *SelNode)
						tv->PrevNode = SelNode
					End If
				End If
			End If
		End Sub
		
		'Starts the drag of the pressed node when the mouse is moved far enough
		Private Sub TreeView.BeginNodeDrag(e As GdkEvent Ptr)
			Dim As gint BinX, BinY
			#ifdef __USE_GTK4__
				gtk_tree_view_convert_widget_to_bin_window_coords(GTK_TREE_VIEW(widget), CInt(gtk4compat_event_x(e)), CInt(gtk4compat_event_y(e)), @BinX, @BinY)
			#else
				If e->motion.window <> gtk_tree_view_get_bin_window(GTK_TREE_VIEW(widget)) Then Return
				BinX = CInt(e->motion.x): BinY = CInt(e->motion.y)
			#endif
			If gtk_drag_check_threshold(widget, FDragX, FDragY, BinX, BinY) = 0 Then Return
			FDragPressed = False
			Dim As GtkTreePath Ptr PressedPath
			Dim As GtkTreeIter iter
			Dim As TreeNode Ptr PNode
			If gtk_tree_view_get_path_at_pos(GTK_TREE_VIEW(widget), FDragX, FDragY, @PressedPath, NULL, NULL, NULL) = 0 Then Return
			If gtk_tree_model_get_iter(gtk_tree_view_get_model(GTK_TREE_VIEW(widget)), @iter, PressedPath) Then PNode = Nodes.FindByIterUser_Data(iter.user_data)
			gtk_tree_path_free(PressedPath)
			If PNode = 0 Then Return
			FDragText = ""
			OnNodeBeginDrag(*Designer, This, *PNode, FDragText)
			If Len(FDragText) = 0 Then Return
			FDragActive = True
			#ifdef __USE_GTK4__
				Dim As String TextUtf8 = ToUtf8(FDragText)
				Dim As GValue TextValue
				g_value_init(@TextValue, G_TYPE_STRING)
				g_value_set_string(@TextValue, StrPtr(TextUtf8))
				Dim As GdkContentProvider Ptr content = gdk_content_provider_new_for_value(@TextValue)
				g_value_unset(@TextValue)
				Dim As GdkDrag Ptr drag = gdk_drag_begin(gtk_native_get_surface(gtk_widget_get_native(widget)), gdk_event_get_device(e), content, GDK_ACTION_COPY, 0, 0)
				g_object_unref(content)
				If drag Then
					g_signal_connect(drag, "dnd-finished", G_CALLBACK(@TreeView_DragFinished), @This)
					g_signal_connect(drag, "cancel", G_CALLBACK(@TreeView_DragCancel), @This)
					g_object_unref(drag)
				Else
					EndNodeDrag()
				End If
			#else
				'The name stays: GTK keeps the pointer
				Static As ZString * 12 UTF8Target = "UTF8_STRING"
				Dim As GtkTargetEntry DragTarget
				DragTarget.target = Cast(gchar Ptr, @UTF8Target)
				Dim As GtkTargetList Ptr tlist = gtk_target_list_new(@DragTarget, 1)
				#ifndef __USE_GTK2__
					gtk_drag_begin_with_coordinates(widget, tlist, GDK_ACTION_COPY, 1, e, -1, -1)
				#else
					gtk_drag_begin(widget, tlist, GDK_ACTION_COPY, 1, e)
				#endif
				gtk_target_list_unref(tlist)
			#endif
		End Sub

		Private Sub TreeView.EndNodeDrag()
			If Not FDragActive Then Return
			FDragActive = False
			If OnNodeEndDrag Then OnNodeEndDrag(*Designer, This)
		End Sub

		#ifdef __USE_GTK4__
			Private Sub TreeView.TreeView_DragFinished Cdecl(drag As GdkDrag Ptr, user_data As Any Ptr)
				Cast(TreeView Ptr, user_data)->EndNodeDrag()
			End Sub

			Private Sub TreeView.TreeView_DragCancel Cdecl(drag As GdkDrag Ptr, reason As Long, user_data As Any Ptr)
				Cast(TreeView Ptr, user_data)->EndNodeDrag()
			End Sub
		#else
			Private Sub TreeView.TreeView_DragDataGet Cdecl(widget As GtkWidget Ptr, context As GdkDragContext Ptr, seldata As GtkSelectionData Ptr, info As guint, time_ As guint, user_data As Any Ptr)
				Dim As String TextUtf8 = ToUtf8(Cast(TreeView Ptr, user_data)->FDragText)
				gtk_selection_data_set_text(seldata, StrPtr(TextUtf8), Len(TextUtf8))
			End Sub

			Private Sub TreeView.TreeView_DragEnd Cdecl(widget As GtkWidget Ptr, context As GdkDragContext Ptr, user_data As Any Ptr)
				Cast(TreeView Ptr, user_data)->EndNodeDrag()
			End Sub
		#endif

		Private Function TreeView.TreeView_ButtonRelease Cdecl(widget As GtkWidget Ptr, e As GdkEvent Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			Dim Message As Message
			#ifdef __USE_GTK4__
				If gtk4compat_event_button(e) = 3 AndAlso tv->ContextMenu Then
			#else
				If e->button.button = 3 AndAlso tv->ContextMenu Then
			#endif
				If tv->ContextMenu->Handle Then
					Message = Type(tv, widget, e, False)
					#ifdef __USE_GTK4__
						tv->ContextMenu->Popup(gtk4compat_event_x(e), gtk4compat_event_y(e), @Message)
					#else
						tv->ContextMenu->Popup(e->button.x, e->button.y, @Message)
					#endif
				End If
			End If
			Return False
		End Function
		
		Private Function TreeView.TreeView_QueryTooltip Cdecl(widget As GtkWidget Ptr, x As gint, y As gint, keyboard_mode As Boolean, tooltip As GtkTooltip Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			Dim As GtkTreeIter iter
			Dim As GtkTreePath Ptr path
			Dim As GtkTreeModel Ptr model
			#ifdef __USE_GTK4__
				If Not gtk_tree_view_get_tooltip_context(GTK_TREE_VIEW(widget), x, y, keyboard_mode, @model, @path, @iter) Then
			#else
				If Not gtk_tree_view_get_tooltip_context(GTK_TREE_VIEW(widget), @x, @y, keyboard_mode, @model, @path, @iter) Then
			#endif
				Return False
			End If
			Dim As TreeNode Ptr tn = tv->Nodes.FindByIterUser_Data(iter.user_data)
			gtk_tooltip_set_text(tooltip, ToUtf8(tn->Hint))
			gtk_tree_view_set_tooltip_row(GTK_TREE_VIEW(widget), tooltip, path)
			Return True
		End Function
		
		Private Sub TreeView.Cell_Editing Cdecl(cell As GtkCellRenderer Ptr, editable As GtkCellEditable Ptr, path As Const gchar Ptr, user_data As Any Ptr)
			Dim As TreeView Ptr tv = user_data
			Dim As GtkTreeIter iter
			Dim As GtkTreeModel Ptr model = gtk_tree_view_get_model(GTK_TREE_VIEW(tv->Handle))
			If gtk_tree_model_get_iter(model, @iter, gtk_tree_path_new_from_string(path)) Then
				Dim As TreeNode Ptr tn = tv->Nodes.FindByIterUser_Data(iter.user_data)
				Dim As Boolean bCancel
				If tv->OnBeforeLabelEdit Then tv->OnBeforeLabelEdit(*tv->Designer, *tv, *tn, tn->Text, bCancel)
				If bCancel Then
					gtk_cell_renderer_stop_editing(cell, True)
				End If
			End If
		End Sub
		
		Private Sub TreeView.Cell_Edited Cdecl(renderer As GtkCellRendererText Ptr, path As gchar Ptr, new_text As gchar Ptr, user_data As Any Ptr)
			Dim As TreeView Ptr tv = user_data
			Dim As GtkTreeIter iter
			Dim As GtkTreeModel Ptr model = gtk_tree_view_get_model(GTK_TREE_VIEW(tv->Handle))
			If gtk_tree_model_get_iter(model, @iter, gtk_tree_path_new_from_string(path)) Then
				Dim As TreeNode Ptr tn = tv->Nodes.FindByIterUser_Data(iter.user_data)
				Dim As Boolean bCancel
				If tv->OnAfterLabelEdit Then tv->OnAfterLabelEdit(*tv->Designer, *tv, *tn, *new_text, bCancel)
				If Not bCancel Then
					gtk_tree_store_set(GTK_TREE_STORE(model), @iter, 1, ToUtf8(*new_text), -1)
				End If
			End If
		End Sub
		
		Private Function TreeView.TestCollapseRow Cdecl(tree_view As GtkTreeView Ptr, iter As GtkTreeIter Ptr, path As GtkTreePath Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			If tv Then
				Dim bCancel As Boolean
				If tv->OnNodeCollapsing Then tv->OnNodeCollapsing(*tv->Designer, *tv, *tv->Nodes.FindByIterUser_Data(iter->user_data), bCancel)
				If bCancel Then Return True
			End If
			Return False
		End Function
		
		Private Function TreeView.TestExpandRow Cdecl(tree_view As GtkTreeView Ptr, iter As GtkTreeIter Ptr, path As GtkTreePath Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			If tv Then
				Dim bCancel As Boolean
				If tv->OnNodeExpanding Then tv->OnNodeExpanding(*tv->Designer, *tv, *tv->Nodes.FindByIterUser_Data(iter->user_data), bCancel)
				If bCancel Then Return True
			End If
			Return False
		End Function
		
		Private Function TreeView.RowCollapsed Cdecl(tree_view As GtkTreeView Ptr, iter As GtkTreeIter Ptr, path As GtkTreePath Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			If tv Then
				If tv->OnNodeCollapsed Then tv->OnNodeCollapsed(*tv->Designer, *tv, *tv->Nodes.FindByIterUser_Data(iter->user_data))
			End If
			Return False
		End Function
		
		Private Function TreeView.RowExpanded Cdecl(tree_view As GtkTreeView Ptr, iter As GtkTreeIter Ptr, path As GtkTreePath Ptr, user_data As Any Ptr) As gboolean
			Dim As TreeView Ptr tv = user_data
			If tv Then
				If tv->OnNodeExpanded Then tv->OnNodeExpanded(*tv->Designer, *tv, *tv->Nodes.FindByIterUser_Data(iter->user_data))
			End If
			Return False
		End Function
	#endif
	
	Private Constructor TreeView
		Nodes.Clear
		Nodes.Parent = @This
		FEnabled = True
		FVisible = True
		With This
			.Child             = @This
			#ifdef __USE_GTK__
				Dim As GtkTreeViewColumn Ptr col = gtk_tree_view_column_new()
				Dim As GtkCellRenderer Ptr renderpixbuf = gtk_cell_renderer_pixbuf_new()
				rendertext = gtk_cell_renderer_text_new()
				#ifdef __USE_GTK4__
					scrolledwidget = gtk_scrolled_window_new()
				#else
					scrolledwidget = gtk_scrolled_window_new(NULL, NULL)
				#endif
				gtk_scrolled_window_set_policy(GTK_SCROLLED_WINDOW(scrolledwidget), GTK_POLICY_AUTOMATIC, GTK_POLICY_AUTOMATIC)
				TreeStore = gtk_tree_store_new(2, G_TYPE_STRING, G_TYPE_STRING)
				widget = gtk_tree_view_new_with_model(GTK_TREE_MODEL(TreeStore))
				gtk_container_add(GTK_CONTAINER(scrolledwidget), widget)
				TreeSelection = gtk_tree_view_get_selection(GTK_TREE_VIEW(widget))
				
				gtk_tree_view_column_pack_start(col, renderpixbuf, False)
				gtk_tree_view_column_add_attribute(col, renderpixbuf, ToUtf8("icon_name"), 0)
				'gtk_tree_view_append_column(GTK_TREE_VIEW(widget), colpixbuf)
				
				gtk_tree_view_column_pack_start(col, rendertext, True)
				gtk_tree_view_column_add_attribute(col, rendertext, ToUtf8("text"), 1)
				gtk_tree_view_append_column(GTK_TREE_VIEW(widget), col)
				
				gtk_tree_view_set_headers_visible(GTK_TREE_VIEW(widget), False)
				gtk_tree_view_set_enable_tree_lines(GTK_TREE_VIEW(widget), True)
				#ifndef __USE_GTK2__
					gtk_widget_set_has_tooltip(widget, True)
				#endif
				
				g_signal_connect(G_OBJECT(rendertext), "edited", G_CALLBACK(@Cell_Edited), @This)
				g_signal_connect(G_OBJECT(rendertext), "editing-started", G_CALLBACK(@Cell_Editing), @This)
				#ifdef __USE_GTK4__
					gtk4compat_signal_connect(GTK_TREE_VIEW(widget), "button-release-event", G_CALLBACK(@TreeView_ButtonRelease), @This)
				#else
					g_signal_connect(GTK_TREE_VIEW(widget), "button-release-event", G_CALLBACK(@TreeView_ButtonRelease), @This)
				#endif
				#ifndef __USE_GTK4__
					g_signal_connect(widget, "drag-data-get", G_CALLBACK(@TreeView_DragDataGet), @This)
					g_signal_connect(widget, "drag-end", G_CALLBACK(@TreeView_DragEnd), @This)
				#endif
				g_signal_connect(widget, "row-activated", G_CALLBACK(@TreeView_RowActivated), @This)
				g_signal_connect(widget, "query-tooltip", G_CALLBACK(@TreeView_QueryTooltip), @This)
				g_signal_connect(G_OBJECT(TreeSelection), "changed", G_CALLBACK (@TreeView_SelectionChanged), @This)
				g_signal_connect(GTK_TREE_VIEW(widget), "test-collapse-row", G_CALLBACK(@TestCollapseRow), @This)
				g_signal_connect(GTK_TREE_VIEW(widget), "test-expand-row", G_CALLBACK(@TestExpandRow), @This)
				g_signal_connect(GTK_TREE_VIEW(widget), "row-collapsed", G_CALLBACK(@RowCollapsed), @This)
				g_signal_connect(GTK_TREE_VIEW(widget), "row-expanded", G_CALLBACK(@RowExpanded), @This)
				This.RegisterClass "TreeView", @This
			#elseif defined(__USE_WINAPI__)
				.OnHandleIsAllocated = @HandleIsAllocated
				.OnHandleIsDestroyed = @HandleIsDestroyed
				.RegisterClass "TreeView", WC_TREEVIEW
				.ChildProc         = @WndProc
				WLet(FClassAncestor, WC_TREEVIEW)
				.ExStyle           = WS_EX_CLIENTEDGE
				.Style             = WS_CHILD Or WS_VISIBLE Or TVS_HASLINES Or TVS_LINESATROOT Or TVS_HASBUTTONS Or TVS_INFOTIP
				.BackColor       = GetSysColor(COLOR_WINDOW) 'David Change
				FDefaultBackColor = .BackColor
				.DoubleBuffered = True
			#elseif defined(__USE_APPLE__)
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_WASM__)
				'A tree without the lines of a table (table.mfftree of mff.html)
				FElementStyle = "overflow: auto; border: 1px solid var(--mff-border, #aaa); background: var(--mff-window, white);"
				FClass = "mfftree"
				WLet(FClassAncestor, "table")
				.OnHandleIsAllocated = @HandleIsAllocated
			#elseif defined(__USE_JNI__)
				WLet(FClassAncestor, "android/widget/ListView")
				.OnHandleIsAllocated = @HandleIsAllocated
			#endif
			BorderStyle = BorderStyles.bsClient
			WLet(FClassName, "TreeView")
			FTabIndex          = -1
			FTabStop = True
			.Width             = 121
			.Height            = 121
		End With
	End Constructor
	
	Private Destructor TreeView
		Nodes.Clear
		#ifdef __USE_GTK__
			
		#elseif defined(__USE_WINAPI__)
			'UnregisterClass "TreeView", GetModuleHandle(NULL)
		#endif
	End Destructor
End Namespace
