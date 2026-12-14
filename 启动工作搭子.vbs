' 工作搭子 launcher (no console window)
Option Explicit
Dim fso, sh, dir, f, ps1, cmd
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
ps1 = ""
For Each f In fso.GetFolder(dir).Files
    If LCase(fso.GetExtensionName(f.Name)) = "ps1" Then
        ps1 = f.Path
        Exit For
    End If
Next
If ps1 = "" Then
    MsgBox "Cannot find the main script (.ps1) in this folder.", 16, "WorkBuddy"
    WScript.Quit 1
End If
cmd = "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
sh.Run cmd, 0, False