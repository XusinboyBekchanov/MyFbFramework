'###############################################################################
'#  ComWord.bi - VB6 style Word automation wrappers for MyFBFramework (Windows)#
'#  This file is part of MyFBFramework                                         #
'#  Authors: Xusinboy Bekchanov, Liu XiaLin                                    #
'#  Built on mff/ComLate.bi (IDispatch late binding, no Word type library import).#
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
	ComLateDecl(WordFont)
	Declare Property Bold() As ComVal
	Declare Property Bold(ByVal v As ComVal)
End Type
ComLateImpl(WordFont)
Private Property WordFont.Bold() As ComVal
	Return ComLateGet(disp, "Bold")
End Property
Private Property WordFont.Bold(ByVal v As ComVal)
	ComLatePut(disp, "Bold", Cast(ComArg, v))
End Property

' ==================== Word.Shading ====================
Type WordShading
	ComLateDecl(WordShading)
	Declare Property BackgroundPatternColor() As ComVal
	Declare Property BackgroundPatternColor(ByVal v As ComVal)
End Type
ComLateImpl(WordShading)
Private Property WordShading.BackgroundPatternColor() As ComVal
	Return ComLateGet(disp, "BackgroundPatternColor")
End Property
Private Property WordShading.BackgroundPatternColor(ByVal v As ComVal)
	ComLatePut(disp, "BackgroundPatternColor", Cast(ComArg, v))
End Property

' ==================== Word.Borders ====================
Type WordBorders
	ComLateDecl(WordBorders)
	Declare Property Enable() As ComVal
	Declare Property Enable(ByVal v As ComVal)
End Type
ComLateImpl(WordBorders)
Private Property WordBorders.Enable() As ComVal
	Return ComLateGet(disp, "Enable")
End Property
Private Property WordBorders.Enable(ByVal v As ComVal)
	ComLatePut(disp, "Enable", Cast(ComArg, v))
End Property

' ==================== Word.Find ====================
Type WordFind
	ComLateDecl(WordFind)
	Declare Sub ClearFormatting()
	Declare Function ReplaceAll(ByRef findText As String, ByRef replaceText As String) As Boolean
End Type
ComLateImpl(WordFind)
Private Sub WordFind.ClearFormatting()
	Dim unused As ComVal = ComLateCall0(disp, "ClearFormatting")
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
	Dim unused As ComVal = ComLateCallArgs(disp, "Execute", callArgs())
	Return (ComLastHResult() = 0)
End Function

' ==================== Word.Range ====================
Type WordRange
	ComLateDecl(WordRange)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
	Declare Property Font() As WordFont
	Declare Property Shading() As WordShading
	Declare Property Find() As WordFind
	Declare Sub InsertAfter(ByVal textVal As ComArg)
	Declare Sub InsertParagraphAfter()
	Declare Sub Collapse(ByVal direction As ComArg)
End Type
ComLateImpl(WordRange)
Private Property WordRange.Text() As ComVal
	Return ComLateGet(disp, "Text")
End Property
Private Property WordRange.Text(ByVal v As ComVal)
	ComLatePut(disp, "Text", Cast(ComArg, v))
End Property
Private Property WordRange.Font() As WordFont
	Return WordFont(ComLateChild(disp, "Font"))
End Property
Private Property WordRange.Shading() As WordShading
	Return WordShading(ComLateChild(disp, "Shading"))
End Property
Private Property WordRange.Find() As WordFind
	Return WordFind(ComLateChild(disp, "Find"))
End Property
Private Sub WordRange.InsertAfter(ByVal textVal As ComArg)
	ComLateCall(disp, "InsertAfter", textVal)
End Sub
Private Sub WordRange.InsertParagraphAfter()
	Dim unused As ComVal = ComLateCall0(disp, "InsertParagraphAfter")
End Sub
Private Sub WordRange.Collapse(ByVal direction As ComArg)
	ComLateCall(disp, "Collapse", direction)
End Sub

' ==================== Word.Paragraph / Paragraphs ====================
Type WordParagraph
	ComLateDecl(WordParagraph)
	Declare Property Style() As ComVal
	Declare Property Style(ByVal v As ComVal)
	Declare Property Range() As WordRange
End Type
ComLateImpl(WordParagraph)
Private Property WordParagraph.Style() As ComVal
	Return ComLateGet(disp, "Style")
End Property
Private Property WordParagraph.Style(ByVal v As ComVal)
	ComLatePut(disp, "Style", Cast(ComArg, v))
End Property
Private Property WordParagraph.Range() As WordRange
	Return WordRange(ComLateChild(disp, "Range"))
End Property

Type WordParagraphs
	ComLateDecl(WordParagraphs)
	ComLateCollectionDecl(WordParagraph)
	Declare Function Add() As WordParagraph
End Type
ComLateImpl(WordParagraphs)
ComLateCollectionImpl(WordParagraphs, WordParagraph)
Private Function WordParagraphs.Add() As WordParagraph
	' Word can answer DISP_E_MEMBERNOTFOUND on the very first Paragraphs.Add
	' of a fresh instance; the failed call has no side effect, so retry once.
	Dim newDisp As IDispatch Ptr = ComLateCallObj0(disp, "Add")
	If newDisp = NULL Then newDisp = ComLateCallObj0(disp, "Add")
	Return WordParagraph(newDisp)
End Function

' ==================== Word.Cell / Table / Tables ====================
Type WordCell
	ComLateDecl(WordCell)
	Declare Property Range() As WordRange
End Type
ComLateImpl(WordCell)
Private Property WordCell.Range() As WordRange
	Return WordRange(ComLateChild(disp, "Range"))
End Property

Type WordTable
	ComLateDecl(WordTable)
	Declare Property Borders() As WordBorders
	Declare Function Cell(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As WordCell
End Type
ComLateImpl(WordTable)
Private Property WordTable.Borders() As WordBorders
	Return WordBorders(ComLateChild(disp, "Borders"))
End Property
Private Function WordTable.Cell(ByVal rowIdx As ComArg, ByVal colIdx As ComArg) As WordCell
	Return WordCell(ComLateChild(disp, "Cell", rowIdx, colIdx))
End Function

Type WordTables
	ComLateDecl(WordTables)
	ComLateCollectionDecl(WordTable)
	Declare Function Add(ByRef rng As WordRange, ByVal rowCount As ComArg, ByVal colCount As ComArg) As WordTable
End Type
ComLateImpl(WordTables)
ComLateCollectionImpl(WordTables, WordTable)
Private Function WordTables.Add(ByRef rng As WordRange, ByVal rowCount As ComArg, ByVal colCount As ComArg) As WordTable
	Dim objArg As ComArg = ComArg(rng.Handle)   ' Word needs object args as VT_BYREF|VT_VARIANT
	Return WordTable(ComLateCallObj(disp, "Add", objArg, rowCount, colCount))
End Function

' ==================== Word.ChartTitle / ChartData / Chart ====================
Type WordChartTitle
	ComLateDecl(WordChartTitle)
	Declare Property Text() As ComVal
	Declare Property Text(ByVal v As ComVal)
End Type
ComLateImpl(WordChartTitle)
Private Property WordChartTitle.Text() As ComVal
	Return ComLateGet(disp, "Text")
End Property
Private Property WordChartTitle.Text(ByVal v As ComVal)
	ComLatePut(disp, "Text", Cast(ComArg, v))
End Property

Type WordChartData
	ComLateDecl(WordChartData)
	Declare Sub Activate()
	Declare Property Workbook() As ExcelWorkbook
	Declare Property GridApplication() As ExcelApplication
End Type
ComLateImpl(WordChartData)
Private Sub WordChartData.Activate()
	Dim unused As ComVal = ComLateCall0(disp, "Activate")
End Sub
Private Property WordChartData.Workbook() As ExcelWorkbook
	Return ExcelWorkbook(ComLateChild(disp, "Workbook"))
End Property
Private Property WordChartData.GridApplication() As ExcelApplication
	Dim gridBook As ExcelWorkbook = Workbook
	Return ExcelApplication(ComLateChild(gridBook.Handle, "Application"))
End Property

Type WordChart
	ComLateDecl(WordChart)
	Declare Property ChartData() As WordChartData
	Declare Property HasTitle() As ComVal
	Declare Property HasTitle(ByVal v As ComVal)
	Declare Property ChartTitle() As WordChartTitle
End Type
ComLateImpl(WordChart)
Private Property WordChart.ChartData() As WordChartData
	Return WordChartData(ComLateChild(disp, "ChartData"))
End Property
Private Property WordChart.HasTitle() As ComVal
	Return ComLateGet(disp, "HasTitle")
End Property
Private Property WordChart.HasTitle(ByVal v As ComVal)
	ComLatePut(disp, "HasTitle", Cast(ComArg, v))
End Property
Private Property WordChart.ChartTitle() As WordChartTitle
	' Word may not publish ChartTitle until HasTitle has been applied; one retry.
	Dim titleDisp As IDispatch Ptr = ComLateChild(disp, "ChartTitle")
	If titleDisp = NULL Then titleDisp = ComLateChild(disp, "ChartTitle")
	Return WordChartTitle(titleDisp)
End Property

' ==================== Word.InlineShape / InlineShapes ====================
Type WordInlineShape
	ComLateDecl(WordInlineShape)
	Declare Property Chart() As WordChart
End Type
ComLateImpl(WordInlineShape)
Private Property WordInlineShape.Chart() As WordChart
	Return WordChart(ComLateChild(disp, "Chart"))
End Property

Type WordInlineShapes
	ComLateDecl(WordInlineShapes)
	ComLateCollectionDecl(WordInlineShape)
	Declare Function AddChart2(ByVal chartStyle As ComArg, ByVal chartType As ComArg) As WordInlineShape
End Type
ComLateImpl(WordInlineShapes)
ComLateCollectionImpl(WordInlineShapes, WordInlineShape)
Private Function WordInlineShapes.AddChart2(ByVal chartStyle As ComArg, ByVal chartType As ComArg) As WordInlineShape
	Return WordInlineShape(ComLateCallObj(disp, "AddChart2", chartStyle, chartType))
End Function

' ==================== Word.Document ====================
Type WordDocument
	ComLateDecl(WordDocument)
	Declare Property Paragraphs() As WordParagraphs
	Declare Property Tables() As WordTables
	Declare Property InlineShapes() As WordInlineShapes
	Declare Property Content() As WordRange
	Declare Sub SaveAs(ByVal fileName As ComArg)
	Declare Sub Save()
	Declare Sub Close(ByVal saveChanges As ComArg)
End Type
ComLateImpl(WordDocument)
Private Property WordDocument.Paragraphs() As WordParagraphs
	Return WordParagraphs(ComLateChild(disp, "Paragraphs"))
End Property
Private Property WordDocument.Tables() As WordTables
	Return WordTables(ComLateChild(disp, "Tables"))
End Property
Private Property WordDocument.InlineShapes() As WordInlineShapes
	Return WordInlineShapes(ComLateChild(disp, "InlineShapes"))
End Property
Private Property WordDocument.Content() As WordRange
	Return WordRange(ComLateChild(disp, "Content"))
End Property
Private Sub WordDocument.SaveAs(ByVal fileName As ComArg)
	ComLateCall(disp, "SaveAs", fileName)
End Sub
Private Sub WordDocument.Save()
	Dim unused As ComVal = ComLateCall0(disp, "Save")
End Sub
Private Sub WordDocument.Close(ByVal saveChanges As ComArg)
	ComLateCall(disp, "Close", saveChanges)
End Sub

' ==================== Word.Documents ====================
Type WordDocuments
	ComLateDecl(WordDocuments)
	ComLateCollectionDecl(WordDocument)
	Declare Function Add() As WordDocument
	Declare Function Open(ByVal fileName As ComArg) As WordDocument
End Type
ComLateImpl(WordDocuments)
ComLateCollectionImpl(WordDocuments, WordDocument)
Private Function WordDocuments.Add() As WordDocument
	Return WordDocument(ComLateCallObj0(disp, "Add"))
End Function
Private Function WordDocuments.Open(ByVal fileName As ComArg) As WordDocument
	Return WordDocument(ComLateCallObj(disp, "Open", fileName))
End Function

' ==================== Word.Application ====================
Type WordApplication
	ComLateDecl(WordApplication)
	Declare Property Visible() As ComVal
	Declare Property Visible(ByVal v As ComVal)
	Declare Property DisplayAlerts() As ComVal
	Declare Property DisplayAlerts(ByVal v As ComVal)
	Declare Property Documents() As WordDocuments
	Declare Sub Quit()
End Type
ComLateImpl(WordApplication)
Private Property WordApplication.Visible() As ComVal
	Return ComLateGet(disp, "Visible")
End Property
Private Property WordApplication.Visible(ByVal v As ComVal)
	ComLatePut(disp, "Visible", Cast(ComArg, v))
End Property
Private Property WordApplication.DisplayAlerts() As ComVal
	Return ComLateGet(disp, "DisplayAlerts")
End Property
Private Property WordApplication.DisplayAlerts(ByVal v As ComVal)
	ComLatePut(disp, "DisplayAlerts", Cast(ComArg, v))
End Property
Private Property WordApplication.Documents() As WordDocuments
	Return WordDocuments(ComLateChild(disp, "Documents"))
End Property
Private Sub WordApplication.Quit()
	Dim unused As ComVal = ComLateCall0(disp, "Quit")
End Sub

' VB6 CreateObject("Word.Application") equivalent.
Private Function CreateWordApplication(ByRef progid As String = "Word.Application") As WordApplication
	Return WordApplication(ComLateCreate(progid))
End Function

#endif
