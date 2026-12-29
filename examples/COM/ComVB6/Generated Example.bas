'###############################################################################
'#  Generated Example.bas - as in VB6: type library -> wrapper -> typed calls  #
'#                                                                              #
'#  Step 1 (once, the same as Project > References of VB6):                    #
'#    Generate Wrapper.exe C:\Windows\System32\scrrun.dll generated\ScrrunVB6.bi SCR
'#  Step 2: #include the generated .bi and call the members by name.           #
'#                                                                              #
'#  mff/ComVB6Gen.bi makes it from the dispinterfaces of the type library;     #
'#  calls are late bound (Invoke); a returned object goes to a typed wrapper.  #
'###############################################################################

#include once "generated/ScrrunVB6.bi"

Sub CheckIt(ByVal cond As Boolean, ByVal what As String)
	If cond Then Print "PASS: "; what Else Print "FAIL: "; what
End Sub

ComInit()

' VB6: Set fso = CreateObject("Scripting.FileSystemObject")
Dim fso As SCR_IFileSystem
fso.Create("Scripting.FileSystemObject")
CheckIt(Not fso.IsNothing, "Create(Scripting.FileSystemObject) / IsNothing")
Print "  TypeName = "; fso.TypeName

Dim sFile As String = ExePath & "\GeneratedVB6_demo.txt"
If Cast(Boolean, fso.FileExists(sFile)) Then fso.DeleteFile(sFile)

' The generated CreateTextFile returns a ComVal; SCR_ITextStream of the same file wraps it for typed calls
Dim createdVal As ComVal = fso.CreateTextFile(sFile, True)
Dim outStream As SCR_ITextStream = SCR_ITextStream(createdVal)
outStream.WriteLine("Generated wrapper works")
outStream.Close()
CheckIt(Cast(Boolean, fso.FileExists(sFile)), "CreateTextFile + WriteLine")

Dim openedVal As ComVal = fso.OpenTextFile(sFile)
Dim inStream As SCR_ITextStream = SCR_ITextStream(openedVal)
Dim sContent As String = Cast(String, inStream.ReadAll())
inStream.Close()
CheckIt(InStr(sContent, "Generated wrapper") > 0, "OpenTextFile + ReadAll")

' Another coclass of the same type library: Scripting.Dictionary
Dim dict As SCR_IDictionary
dict.Create("Scripting.Dictionary")
dict.Add("Excel", "Spreadsheet")
CheckIt(Cast(Long, dict.Count) = 1, "Dictionary.Add / Count")
CheckIt(Cast(Boolean, dict.Exists("Excel")), "Dictionary.Exists")
CheckIt(Cast(String, dict.Item("Excel")) = "Spreadsheet", "Dictionary.Item")

fso.DeleteFile(sFile)
CheckIt(Not Cast(Boolean, fso.FileExists(sFile)), "DeleteFile")
ComUninit()
