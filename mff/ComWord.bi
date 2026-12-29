'###############################################################################
'#  ComWord.bi - VB6 style Word automation wrappers for MyFBFramework (Windows)#
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Built on mff/ComVB6.bi (IDispatch late binding, no Word type library import).#
'#  ChartData.Workbook is a real Excel workbook, so mff/ComExcel.bi is reused  #
'#  for the chart data grid (ListObjects / Range / Cells / Application).        #
'#                                                                              #
'#  VBA                                 FreeBASIC with this header               #
'#  ---------------------------------------------------------------------------  #
'#  Set wd = CreateObject("Word.Application")  Dim wd As WordApplication = _     #
'#                                                CreateWordApplication()        #
'#  wd.Visible = False                 wd.Visible = False                        #
'#  Set doc = wd.Documents.Add        Dim doc As WordDocument = wd.Documents.Add #
'#  doc.Paragraphs.Add.Range.Text     doc.Paragraphs.Add().Range.InsertAfter s   #
'#  doc.Tables.Add rng, 4, 3          doc.Tables.Add rng, 4, 3                   #
'#  tbl.Cell(1,1).Range.Text = "x"    tbl.Cell(1,1).Range.Text = "x"             #
'#  doc.Content.Find.Execute ...      doc.Content.Find.ReplaceAll(a, b)          #
'#  For Each p In doc.Paragraphs      doc.Paragraphs.GetIterator() (MoveNext / Value)
'#  doc.SaveAs path : doc.Close False doc.SaveAs path : doc.Close False           #
'#  wd.Quit                            wd.Quit                                   #
'###############################################################################
#ifndef __MFF_COMWORD_BI__
#define __MFF_COMWORD_BI__

#include once "mff/ComExcel.bi"

' VBA Word constants (built-in style IDs are language independent)
Const wdStyleNormal As Long = -1
Const wdStyleHeading1 As Long = -2
Const wdStyleHeading2 As Long = -3
Const wdCollapseEnd As Long = 0
Const wdFindContinue As Long = 1
Const wdReplaceAll As Long = 2
Const xlColumnClustered As Long = 51

' ==================== Word.Font ====================
Type WordFont
	ComVB6Decl(WordFont)
	Declare Property Bold() As ComVal
	Declare Property Bold(ByVal v As ComVal)
End Type
ComVB6Impl(WordFont)
Private Property WordFont.Bold() As ComVal
	Return ComVB6Get(disp, "Bold")
End Property
Private Property WordFont.Bold(ByVal v As ComVal)
	ComVB6Put(disp, "Bold", Cast(ComArg, v))
End Property

' ==================== Word.Shading ====================
Type WordShading
	ComVB6Decl(WordShading)
	Declare Property BackgroundPatternColor() As ComVal
	Declare Property BackgroundPatternColor(ByVal v As ComVal)
End Type
ComVB6Impl(WordShading)
Private Property WordShading.BackgroundPatternColor() As ComVal
	Return ComVB6Get(disp, "BackgroundPatternColor")
End Property
Private Property WordShading.BackgroundPatternColor(ByVal v As ComVal)
	ComVB6Put(disp, "BackgroundPatternColor", Cast(ComArg, v))
End Property

' ==================== Word.Borders ====================
Type WordBorders
	ComVB6Decl(WordBorders)
	Declare Property Enable() As ComVal
	Declare Property Enable(ByVal v As ComVal)
End Type
ComVB6Impl(WordBorders)
Private Property WordBorders.Enable() As ComVal
	Return ComVB6Get(disp, "Enable")
End Property
Private Property WordBorders.Enable(ByVal v As ComVal)
	ComVB6Put(disp, "Enable", Cast(ComArg, v))
End Property

' ==================== Word.Find ====================
Type WordFind
	ComVB6Decl(WordFind)
	Declare Sub ClearFormatting()
	Declare Function ReplaceAll(ByRef findText As String, ByRef replaceText As String) As Boolean
End Type
ComVB6Impl(WordFind)
Private Sub WordFind.ClearFormatting()
	Dim unused As ComVal = ComVB6Call0(disp, "ClearFormatting")
End Sub
' VBA: Find.Execute FindText:=..., ReplaceWith:=..., Replace:=wdReplaceAll
' Word's IDispatch does not resolve those parameter names through
' GetIDsOfNames, so the arguments are sent positionally in Execute's order.
' All 11 slots carry real values (VT_ERROR / Missing placeholders make Word
' shift the arguments and can wipe the document instead of replacing text).
Private Function WordFind.ReplaceAll(ByRef findText As String, ByRef replaceText As String) As Boolean
	Dim callArgs(1 To 11) As ComArg
	callArgs(1) = ComArg(findText)          ' FindText
	callArgs(2) = ComArg(False)             ' MatchCase
	callArgs(3) = ComArg(False)             ' MatchWholeWord
	callArgs(4) = ComArg(False)             ' MatchWildcards
	callArgs(5) = ComArg(False)             ' MatchSoundsLike
	callArgs(6) = ComArg(False)             ' MatchAllWordForms
	callArgs(7) = ComArg(True)              ' Forward
	callArgs(8) = ComArg(wdFindContinue)    ' Wrap
	callArgs(9) = ComArg(False)             ' Format
	callArgs(10) = ComArg(replaceText)      ' ReplaceWith
	callArgs(11) = ComArg(wdReplaceAll)     ' Replace
	Dim unused As ComVal = ComVB6CallArgs(disp, "Execute", callArgs())
	Return (ComLastHResult() = 0)
End Function

' ==================== Word.Range ====================
Type WordRange
	ComVB6Decl(WordRange)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
	Declare Property Font() As WordFont
	Declare Property Shading() As WordShading
	Declare Property Find() As WordFind
	Declare Sub InsertAfter(ByVal textVal As ComArg)
	Declare Sub InsertParagraphAfter()
	Declare Sub Collapse(ByVal direction As ComArg)
End Type
ComVB6Impl(WordRange)
Private Property WordRange.Text() As ComVal
	Return ComVB6Get(disp, "Text")
End Property
Private Property WordRange.Text(ByVal v As ComVal)
	ComVB6Put(disp, "Text", Cast(ComArg, v))
End Property
Private Property WordRange.Font() As WordFont
	Return WordFont(ComVB6Child(disp, "Font"))
End Property
Private Property WordRange.Shading() As WordShading
	Return WordShading(ComVB6Child(disp, "Shading"))
End Property
Private Property WordRange.Find() As WordFind
	Return WordFind(ComVB6Child(disp, "Find"))
End Property
Private Sub WordRange.InsertAfter(ByVal textVal As ComArg)
	ComVB6Call(disp, "InsertAfter", textVal)
End Sub
Private Sub WordRange.InsertParagraphAfter()
	Dim unused As ComVal = ComVB6Call0(disp, "InsertParagraphAfter")
End Sub
Private Sub WordRange.Collapse(ByVal direction As ComArg)
	ComVB6Call(disp, "Collapse", direction)
End Sub

' ==================== Word.Paragraph / Paragraphs ====================
Type WordParagraph
	ComVB6Decl(WordParagraph)
	Declare Property Style() As ComVal
	Declare Property Style(ByVal v As ComVal)
	Declare Property Range() As WordRange
End Type
ComVB6Impl(WordParagraph)
Private Property WordParagraph.Style() As ComVal
	Return ComVB6Get(disp, "Style")
End Property
Private Property WordParagraph.Style(ByVal v As ComVal)
	ComVB6Put(disp, "Style", Cast(ComArg, v))
End Property
Private Property WordParagraph.Range() As WordRange
	Return WordRange(ComVB6Child(disp, "Range"))
End Property

Type WordParagraphs
	ComVB6Decl(WordParagraphs)
	ComVB6CollectionDecl(WordParagraph)
	Declare Function Add() As WordParagraph
End Type
ComVB6Impl(WordParagraphs)
ComVB6CollectionImpl(WordParagraphs, WordParagraph)
Private Function WordParagraphs.Add() As WordParagraph
	' Word can answer DISP_E_MEMBERNOTFOUND on the very first Paragraphs.Add
	' of a fresh instance; the failed call has no side effect, so retry once.
	Dim newDisp As IDispatch Ptr = ComVB6CallObj0(disp, "Add")
	If newDisp = NULL Then newDisp = ComVB6CallObj0(disp, "Add")
	Return WordParagraph(newDisp)
End Function

' ==================== Word.Cell / Table / Tables ====================
Type WordCell
	ComVB6Decl(WordCell)
	Declare Property Range() As WordRange
End Type
ComVB6Impl(WordCell)
Private Property WordCell.Range() As WordRange
	Return WordRange(ComVB6Child(disp, "Range"))
End Property

Type WordTable
	ComVB6Decl(WordTable)
	Declare Property Borders() As WordBorders
	Declare Function Cell(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As WordCell
End Type
ComVB6Impl(WordTable)
Private Property WordTable.Borders() As WordBorders
	Return WordBorders(ComVB6Child(disp, "Borders"))
End Property
Private Function WordTable.Cell(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As WordCell
	Return WordCell(ComVB6Child(disp, "Cell", rowIdx, colIdx))
End Function

Type WordTables
	ComVB6Decl(WordTables)
	ComVB6CollectionDecl(WordTable)
	Declare Function Add(ByRef rng As WordRange, ByVal rowCount As ComArg, ByVal colCount As ComArg) As WordTable
End Type
ComVB6Impl(WordTables)
ComVB6CollectionImpl(WordTables, WordTable)
Private Function WordTables.Add(ByRef rng As WordRange, ByVal rowCount As ComArg, ByVal colCount As ComArg) As WordTable
	Dim objArg As ComArg = ComArg(rng.Handle)   ' Word needs object args as VT_BYREF|VT_VARIANT
	Return WordTable(ComVB6CallObj(disp, "Add", objArg, rowCount, colCount))
End Function

' ==================== Word.ChartTitle / ChartData / Chart ====================
Type WordChartTitle
	ComVB6Decl(WordChartTitle)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
End Type
ComVB6Impl(WordChartTitle)
Private Property WordChartTitle.Text() As ComVal
	Return ComVB6Get(disp, "Text")
End Property
Private Property WordChartTitle.Text(ByVal v As ComVal)
	ComVB6Put(disp, "Text", Cast(ComArg, v))
End Property

Type WordChartData
	ComVB6Decl(WordChartData)
	Declare Sub Activate()
	Declare Property Workbook() As ExcelWorkbook
	Declare Property GridApplication() As ExcelApplication
End Type
ComVB6Impl(WordChartData)
Private Sub WordChartData.Activate()
	Dim unused As ComVal = ComVB6Call0(disp, "Activate")
End Sub
Private Property WordChartData.Workbook() As ExcelWorkbook
	Return ExcelWorkbook(ComVB6Child(disp, "Workbook"))
End Property
Private Property WordChartData.GridApplication() As ExcelApplication
	Dim gridBook As ExcelWorkbook = Workbook
	Return ExcelApplication(ComVB6Child(gridBook.Handle, "Application"))
End Property

Type WordChart
	ComVB6Decl(WordChart)
	Declare Property ChartData() As WordChartData
	Declare Property HasTitle() As ComVal
	Declare Property HasTitle(ByVal v As ComVal)
	Declare Property ChartTitle() As WordChartTitle
End Type
ComVB6Impl(WordChart)
Private Property WordChart.ChartData() As WordChartData
	Return WordChartData(ComVB6Child(disp, "ChartData"))
End Property
Private Property WordChart.HasTitle() As ComVal
	Return ComVB6Get(disp, "HasTitle")
End Property
Private Property WordChart.HasTitle(ByVal v As ComVal)
	ComVB6Put(disp, "HasTitle", Cast(ComArg, v))
End Property
Private Property WordChart.ChartTitle() As WordChartTitle
	' Word may not publish ChartTitle until HasTitle has been applied; one retry.
	Dim titleDisp As IDispatch Ptr = ComVB6Child(disp, "ChartTitle")
	If titleDisp = NULL Then titleDisp = ComVB6Child(disp, "ChartTitle")
	Return WordChartTitle(titleDisp)
End Property

' ==================== Word.InlineShape / InlineShapes ====================
Type WordInlineShape
	ComVB6Decl(WordInlineShape)
	Declare Property Chart() As WordChart
End Type
ComVB6Impl(WordInlineShape)
Private Property WordInlineShape.Chart() As WordChart
	Return WordChart(ComVB6Child(disp, "Chart"))
End Property

Type WordInlineShapes
	ComVB6Decl(WordInlineShapes)
	ComVB6CollectionDecl(WordInlineShape)
	Declare Function AddChart2(ByVal chartStyle As ComArg, ByVal chartType As ComArg) As WordInlineShape
End Type
ComVB6Impl(WordInlineShapes)
ComVB6CollectionImpl(WordInlineShapes, WordInlineShape)
Private Function WordInlineShapes.AddChart2(ByVal chartStyle As ComArg, ByVal chartType As ComArg) As WordInlineShape
	Return WordInlineShape(ComVB6CallObj(disp, "AddChart2", chartStyle, chartType))
End Function

' ==================== Word.Document ====================
Type WordDocument
	ComVB6Decl(WordDocument)
	Declare Property Paragraphs() As WordParagraphs
	Declare Property Tables() As WordTables
	Declare Property InlineShapes() As WordInlineShapes
	Declare Property Content() As WordRange
	Declare Sub SaveAs(ByVal fileName As ComArg)
	Declare Sub Save()
	Declare Sub Close(ByVal saveChanges As ComArg)
End Type
ComVB6Impl(WordDocument)
Private Property WordDocument.Paragraphs() As WordParagraphs
	Return WordParagraphs(ComVB6Child(disp, "Paragraphs"))
End Property
Private Property WordDocument.Tables() As WordTables
	Return WordTables(ComVB6Child(disp, "Tables"))
End Property
Private Property WordDocument.InlineShapes() As WordInlineShapes
	Return WordInlineShapes(ComVB6Child(disp, "InlineShapes"))
End Property
Private Property WordDocument.Content() As WordRange
	Return WordRange(ComVB6Child(disp, "Content"))
End Property
Private Sub WordDocument.SaveAs(ByVal fileName As ComArg)
	ComVB6Call(disp, "SaveAs", fileName)
End Sub
Private Sub WordDocument.Save()
	Dim unused As ComVal = ComVB6Call0(disp, "Save")
End Sub
Private Sub WordDocument.Close(ByVal saveChanges As ComArg)
	ComVB6Call(disp, "Close", saveChanges)
End Sub

' ==================== Word.Documents ====================
Type WordDocuments
	ComVB6Decl(WordDocuments)
	ComVB6CollectionDecl(WordDocument)
	Declare Function Add() As WordDocument
	Declare Function Open(ByVal fileName As ComArg) As WordDocument
End Type
ComVB6Impl(WordDocuments)
ComVB6CollectionImpl(WordDocuments, WordDocument)
Private Function WordDocuments.Add() As WordDocument
	Return WordDocument(ComVB6CallObj0(disp, "Add"))
End Function
Private Function WordDocuments.Open(ByVal fileName As ComArg) As WordDocument
	Return WordDocument(ComVB6CallObj(disp, "Open", fileName))
End Function

' ==================== Word.Application ====================
Type WordApplication
	ComVB6Decl(WordApplication)
	Declare Property Visible() As ComVal
	Declare Property Visible(ByVal v As ComVal)
	Declare Property DisplayAlerts() As ComVal
	Declare Property DisplayAlerts(ByVal v As ComVal)
	Declare Property Documents() As WordDocuments
	Declare Sub Quit()
End Type
ComVB6Impl(WordApplication)
Private Property WordApplication.Visible() As ComVal
	Return ComVB6Get(disp, "Visible")
End Property
Private Property WordApplication.Visible(ByVal v As ComVal)
	ComVB6Put(disp, "Visible", Cast(ComArg, v))
End Property
Private Property WordApplication.DisplayAlerts() As ComVal
	Return ComVB6Get(disp, "DisplayAlerts")
End Property
Private Property WordApplication.DisplayAlerts(ByVal v As ComVal)
	ComVB6Put(disp, "DisplayAlerts", Cast(ComArg, v))
End Property
Private Property WordApplication.Documents() As WordDocuments
	Return WordDocuments(ComVB6Child(disp, "Documents"))
End Property
Private Sub WordApplication.Quit()
	Dim unused As ComVal = ComVB6Call0(disp, "Quit")
End Sub

' VB6 CreateObject("Word.Application") equivalent.
Private Function CreateWordApplication(ByRef progid As String = "Word.Application") As WordApplication
	Return WordApplication(ComVB6Create(progid))
End Function

#endif
