'##################################################################################
'#  ComVB6 Example.bas - VB6 style wrappers for any COM component                 #
'#                                                                                #
'#  Shown with Scripting.FileSystemObject / Scripting.Dictionary (part of         #
'#  Windows, no Office). The wrappers are defined here with ComLateDecl/Impl: the #
'#  layer is not only for Office, any IDispatch component can be wrapped this way.#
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
'#  For Each uses _NewEnum / IEnumVARIANT as VBA does (ComLateIterator),          #
'#  so collections without a numeric Item(i) work too.                            #
'##################################################################################

#include once "mff/ComLate.bi"

' ==================== Scripting.File wrapper ====================
Type FsoFile
	ComLateDecl(FsoFile)
	Declare Property Name() As ComVal
	Declare Property Size() As ComVal
End Type
ComLateImpl(FsoFile)
Property FsoFile.Name() As ComVal
	Return ComLateGet(disp, "Name")
End Property
Property FsoFile.Size() As ComVal
	Return ComLateGet(disp, "Size")
End Property

' ==================== Scripting.Files collection ====================
Type FsoFiles
	ComLateDecl(FsoFiles)
	ComLateCollectionDecl(FsoFile)
End Type
ComLateImpl(FsoFiles)
ComLateCollectionImpl(FsoFiles, FsoFile)

' ==================== Scripting.Folder ====================
Type FsoFolder
	ComLateDecl(FsoFolder)
	Declare Property Files() As FsoFiles
End Type
ComLateImpl(FsoFolder)
Property FsoFolder.Files() As FsoFiles
	Return FsoFiles(ComLateChild(disp, "Files"))
End Property

' ==================== Scripting.TextStream ====================
Type FsoTextStream
	ComLateDecl(FsoTextStream)
	Declare Sub WriteLine(ByVal textVal As ComArg)
	Declare Function ReadAll() As String
	Declare Sub Close()
End Type
ComLateImpl(FsoTextStream)
Sub FsoTextStream.WriteLine(ByVal textVal As ComArg)
	ComLateCall(disp, "WriteLine", textVal)
End Sub
Function FsoTextStream.ReadAll() As String
	Return Cast(String, ComLateCall0(disp, "ReadAll"))
End Function
Sub FsoTextStream.Close()
	Dim unused As ComVal = ComLateCall0(disp, "Close")
End Sub

' ==================== Scripting.FileSystemObject ====================
Type FileSystemObject
	ComLateDecl(FileSystemObject)
	Declare Function FileExists(ByVal pathName As ComArg) As Boolean
	Declare Function CreateTextFile(ByVal pathName As ComArg, ByVal overwrite As ComArg) As FsoTextStream
	Declare Function OpenTextFile(ByVal pathName As ComArg) As FsoTextStream
	Declare Function GetFolder(ByVal pathName As ComArg) As FsoFolder
	Declare Sub DeleteFile(ByVal pathName As ComArg)
End Type
ComLateImpl(FileSystemObject)
Function FileSystemObject.FileExists(ByVal pathName As ComArg) As Boolean
	Return Cast(Boolean, ComLateCall(disp, "FileExists", pathName))
End Function
Function FileSystemObject.CreateTextFile(ByVal pathName As ComArg, ByVal overwrite As ComArg) As FsoTextStream
	Return FsoTextStream(ComLateCallObj(disp, "CreateTextFile", pathName, overwrite))
End Function
Function FileSystemObject.OpenTextFile(ByVal pathName As ComArg) As FsoTextStream
	Return FsoTextStream(ComLateCallObj(disp, "OpenTextFile", pathName))
End Function
Function FileSystemObject.GetFolder(ByVal pathName As ComArg) As FsoFolder
	Return FsoFolder(ComLateCallObj(disp, "GetFolder", pathName))
End Function
Sub FileSystemObject.DeleteFile(ByVal pathName As ComArg)
	ComLateCall(disp, "DeleteFile", pathName)
End Sub

' ==================== Scripting.Dictionary ====================
Type ScriptingDictionary
	ComLateDecl(ScriptingDictionary)
	Declare Sub Add(ByVal keyVal As ComArg, ByVal itemVal As ComArg)
	Declare Function Exists(ByVal keyVal As ComArg) As Boolean
	Declare Property Count() As Long
	Declare Function Item(ByVal keyVal As ComArg) As ComVal
	Declare Sub SetItem(ByVal keyVal As ComArg, ByVal itemVal As ComVal)
	Declare Sub RemoveAll()
End Type
ComLateImpl(ScriptingDictionary)
Sub ScriptingDictionary.Add(ByVal keyVal As ComArg, ByVal itemVal As ComArg)
	ComLateCall(disp, "Add", keyVal, itemVal)
End Sub
Function ScriptingDictionary.Exists(ByVal keyVal As ComArg) As Boolean
	Return Cast(Boolean, ComLateCall(disp, "Exists", keyVal))
End Function
Property ScriptingDictionary.Count() As Long
	Return Cast(Long, ComLateGet(disp, "Count"))
End Property
Function ScriptingDictionary.Item(ByVal keyVal As ComArg) As ComVal
	Return ComLateGet(disp, "Item", keyVal)
End Function
Sub ScriptingDictionary.SetItem(ByVal keyVal As ComArg, ByVal itemVal As ComVal)
	ComLatePut(disp, "Item", keyVal, Cast(ComArg, itemVal))
End Sub
Sub ScriptingDictionary.RemoveAll()
	Dim unused As ComVal = ComLateCall0(disp, "RemoveAll")
End Sub

' The same as CreateObject of VB6
Function CreateFso() As FileSystemObject
	Return FileSystemObject(ComLateCreate("Scripting.FileSystemObject"))
End Function
Function CreateDict() As ScriptingDictionary
	Return ScriptingDictionary(ComLateCreate("Scripting.Dictionary"))
End Function

' ==================== Main program ====================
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
Dim fileIter As ComLateIterator = files.GetIterator()
While fileIter.MoveNext()
	Dim oneFile As FsoFile = FsoFile(fileIter.Value)
	Dim oneName As String = Cast(String, oneFile.Name)
	If InStr(oneName, "ComVB6_demo") > 0 Then
		foundFile = True
		foundName = oneName
	End If
Wend
LogIt "  For Each found: " & foundName
CheckIt(foundFile, "For Each over Folder.Files (_NewEnum / IEnumVARIANT)")

' VB6: dict.Add "k", v / dict.Exists("k") / dict("k")
Dim dict As ScriptingDictionary = CreateDict()
dict.Add "Excel", "Spreadsheet"
dict.Add "Word", "Document"
CheckIt(dict.Count = 2 AndAlso dict.Exists("Word"), "Dictionary.Add / Count / Exists")
CheckIt(Cast(String, dict.Item("Word")) = "Document", "Dictionary.Item read")
dict.SetItem "Word", "Document(MFF)"
CheckIt(Cast(String, dict.Item("Word")) = "Document(MFF)", "Dictionary.Item written")

' Clean up
fso.DeleteFile sFile
CheckIt(Not fso.FileExists(sFile), "DeleteFile")
fso.SetNothing()
CheckIt(fso.IsNothing, "Set fso = Nothing / IsNothing")

LogIt "=== Done ==="
Close #gLog
ComUninit()

Sleep
