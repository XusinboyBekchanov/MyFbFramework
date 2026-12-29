'##################################################################################
'#  ComVB6 Example.bas - 用 ComVB6.bi 为任意 COM 组件写 VB6 风格包装              #
'#                                                                                #
'#  演示对象：Scripting.FileSystemObject / Scripting.Dictionary（系统自带，       #
'#  无需 Office）。包装类型就在本文件里用 ComVB6Decl/Impl 宏定义，说明这套通用    #
'#  层不是 Office 专用：任何 IDispatch 组件都能照此写几行包装后按 VB6 语法调用。  #
'#                                                                                #
'#  VBA                                 FreeBASIC                                 #
'#  ---------------------------------------------------------------------------   #
'#  Set fso = CreateObject("Scripting.FileSystemObject")  Dim fso = CreateFso()   #
'#  fso.FileExists(p)                  fso.FileExists(p)                          #
'#  Set ts = fso.CreateTextFile(p, True)  Dim ts = fso.CreateTextFile(p, True)    #
'#  ts.WriteLine "x" : ts.Close        ts.WriteLine "x" : ts.Close                #
'#  For Each f In fso.GetFolder(p).Files  folder.Files.GetIterator()              #
'#  dict.Add "k", v / dict("k")        dict.Add "k", v / dict.Item("k")           #
'#  Set f = Nothing                    fso.SetNothing()                           #
'#                                                                                #
'#  For Each 走的是 VBA 的 _NewEnum / IEnumVARIANT（由 ComVB6Iterator       #
'#  实现），因此也能遍历没有数字 Item(i) 的 COM 集合。                            #
'##################################################################################

#include once "mff/ComVB6.bi"

' ==================== Scripting.File 包装 ====================
Type FsoFile
	ComVB6Decl(FsoFile)
	Declare Property Name() As ComVal
	Declare Property Size() As ComVal
End Type
ComVB6Impl(FsoFile)
Property FsoFile.Name() As ComVal
	Return ComVB6Get(disp, "Name")
End Property
Property FsoFile.Size() As ComVal
	Return ComVB6Get(disp, "Size")
End Property

' ==================== Scripting.Files 集合 ====================
Type FsoFiles
	ComVB6Decl(FsoFiles)
	ComVB6CollectionDecl(FsoFile)
End Type
ComVB6Impl(FsoFiles)
ComVB6CollectionImpl(FsoFiles, FsoFile)

' ==================== Scripting.Folder ====================
Type FsoFolder
	ComVB6Decl(FsoFolder)
	Declare Property Files() As FsoFiles
End Type
ComVB6Impl(FsoFolder)
Property FsoFolder.Files() As FsoFiles
	Return FsoFiles(ComVB6Child(disp, "Files"))
End Property

' ==================== Scripting.TextStream ====================
Type FsoTextStream
	ComVB6Decl(FsoTextStream)
	Declare Sub WriteLine(ByVal textVal As ComArg)
	Declare Function ReadAll() As String
	Declare Sub Close()
End Type
ComVB6Impl(FsoTextStream)
Sub FsoTextStream.WriteLine(ByVal textVal As ComArg)
	ComVB6Call(disp, "WriteLine", textVal)
End Sub
Function FsoTextStream.ReadAll() As String
	Return Cast(String, ComVB6Call0(disp, "ReadAll"))
End Function
Sub FsoTextStream.Close()
	Dim unused As ComVal = ComVB6Call0(disp, "Close")
End Sub

' ==================== Scripting.FileSystemObject ====================
Type FileSystemObject
	ComVB6Decl(FileSystemObject)
	Declare Function FileExists(ByVal pathName As ComArg) As Boolean
	Declare Function CreateTextFile(ByVal pathName As ComArg, ByVal overwrite As ComArg) As FsoTextStream
	Declare Function OpenTextFile(ByVal pathName As ComArg) As FsoTextStream
	Declare Function GetFolder(ByVal pathName As ComArg) As FsoFolder
	Declare Sub DeleteFile(ByVal pathName As ComArg)
End Type
ComVB6Impl(FileSystemObject)
Function FileSystemObject.FileExists(ByVal pathName As ComArg) As Boolean
	Return Cast(Boolean, ComVB6Call(disp, "FileExists", pathName))
End Function
Function FileSystemObject.CreateTextFile(ByVal pathName As ComArg, ByVal overwrite As ComArg) As FsoTextStream
	Return FsoTextStream(ComVB6CallObj(disp, "CreateTextFile", pathName, overwrite))
End Function
Function FileSystemObject.OpenTextFile(ByVal pathName As ComArg) As FsoTextStream
	Return FsoTextStream(ComVB6CallObj(disp, "OpenTextFile", pathName))
End Function
Function FileSystemObject.GetFolder(ByVal pathName As ComArg) As FsoFolder
	Return FsoFolder(ComVB6CallObj(disp, "GetFolder", pathName))
End Function
Sub FileSystemObject.DeleteFile(ByVal pathName As ComArg)
	ComVB6Call(disp, "DeleteFile", pathName)
End Sub

' ==================== Scripting.Dictionary ====================
Type ScriptingDictionary
	ComVB6Decl(ScriptingDictionary)
	Declare Sub Add(ByVal keyVal As ComArg, ByVal itemVal As ComArg)
	Declare Function Exists(ByVal keyVal As ComArg) As Boolean
	Declare Property Count() As Long
	Declare Function Item(ByVal keyVal As ComArg) As ComVal
	Declare Sub SetItem(ByVal keyVal As ComArg, ByVal itemVal As ComVal)
	Declare Sub RemoveAll()
End Type
ComVB6Impl(ScriptingDictionary)
Sub ScriptingDictionary.Add(ByVal keyVal As ComArg, ByVal itemVal As ComArg)
	ComVB6Call(disp, "Add", keyVal, itemVal)
End Sub
Function ScriptingDictionary.Exists(ByVal keyVal As ComArg) As Boolean
	Return Cast(Boolean, ComVB6Call(disp, "Exists", keyVal))
End Function
Property ScriptingDictionary.Count() As Long
	Return Cast(Long, ComVB6Get(disp, "Count"))
End Property
Function ScriptingDictionary.Item(ByVal keyVal As ComArg) As ComVal
	Return ComVB6Get(disp, "Item", keyVal)
End Function
Sub ScriptingDictionary.SetItem(ByVal keyVal As ComArg, ByVal itemVal As ComVal)
	ComVB6Put(disp, "Item", keyVal, Cast(ComArg, itemVal))
End Sub
Sub ScriptingDictionary.RemoveAll()
	Dim unused As ComVal = ComVB6Call0(disp, "RemoveAll")
End Sub

' VB6 CreateObject 等价物
Function CreateFso() As FileSystemObject
	Return FileSystemObject(ComVB6Create("Scripting.FileSystemObject"))
End Function
Function CreateDict() As ScriptingDictionary
	Return ScriptingDictionary(ComVB6Create("Scripting.Dictionary"))
End Function

' ==================== 示例主流程 ====================
Dim Shared gLog As Long = 0

Sub LogIt(ByVal s As String)
	Print s
	Print #gLog, s
End Sub

Sub CheckIt(ByVal cond As Boolean, ByVal what As String)
	If cond Then
		LogIt "PASS: " & what
	Else
		LogIt "FAIL: " & what & "  (hr=0x" & Hex(ComLastError.hr) & " " & ComLastError.description & ")"
	End If
End Sub

ComInit()
gLog = FreeFile()
Open "ComVB6_out.txt" For Output As #gLog
LogIt "=== ComVB6 Example (FSO + Dictionary, VB6 style) ==="

Dim fso As FileSystemObject = CreateFso()
CheckIt(Not fso.IsNothing, "CreateFso / IsNothing")
LogIt "  TypeName(fso) = " & fso.TypeName
If fso.IsNothing Then
	Close #gLog
	ComUninit()
	End 1
End If

Dim sFile As String = ExePath & "\ComVB6_demo.txt"
If fso.FileExists(sFile) Then fso.DeleteFile sFile

' VB6: Set ts = fso.CreateTextFile(p, True) : ts.WriteLine "..." : ts.Close
Dim outStream As FsoTextStream = fso.CreateTextFile(sFile, True)
outStream.WriteLine "VB6 style COM in FreeBASIC"
outStream.Close
CheckIt(fso.FileExists(sFile), "CreateTextFile + WriteLine")

Dim inStream As FsoTextStream = fso.OpenTextFile(sFile)
Dim sContent As String = inStream.ReadAll()
inStream.Close
CheckIt(InStr(sContent, "VB6 style COM") > 0, "OpenTextFile + ReadAll")
LogIt "  ReadAll = " & Mid(sContent, 1, 40)

' VB6: For Each f In fso.GetFolder(p).Files
Dim folder As FsoFolder = fso.GetFolder(ExePath)
Dim files As FsoFiles = folder.Files
LogIt "  Folder.Files.Count = " & files.Count
Dim foundFile As Boolean = False
Dim foundName As String = ""
Dim fileIter As ComVB6Iterator = files.GetIterator()
While fileIter.MoveNext()
	Dim oneFile As FsoFile = FsoFile(fileIter.Value)
	Dim oneName As String = Cast(String, oneFile.Name)
	If InStr(oneName, "ComVB6_demo") > 0 Then
		foundFile = True
		foundName = oneName
	End If
Wend
LogIt "  For Each 找到: " & foundName
CheckIt(foundFile, "For Each 遍历 Folder.Files (_NewEnum / IEnumVARIANT)")

' VB6: dict.Add "k", v / dict.Exists("k") / dict("k")
Dim dict As ScriptingDictionary = CreateDict()
dict.Add "Excel", "Spreadsheet"
dict.Add "Word", "Document"
CheckIt(dict.Count = 2 AndAlso dict.Exists("Word"), "Dictionary.Add / Count / Exists")
CheckIt(Cast(String, dict.Item("Word")) = "Document", "Dictionary.Item 读取")
dict.SetItem "Word", "Document(MFF)"
CheckIt(Cast(String, dict.Item("Word")) = "Document(MFF)", "Dictionary.Item 写入")

' 清理
fso.DeleteFile sFile
CheckIt(Not fso.FileExists(sFile), "DeleteFile 清理")
fso.SetNothing()
CheckIt(fso.IsNothing, "Set fso = Nothing / IsNothing")

LogIt "=== 完成 ==="
Close #gLog
ComUninit()
