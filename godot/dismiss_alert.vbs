Set WshShell = CreateObject("WScript.Shell")
For i = 1 To 100
    WScript.Sleep 500
    If WshShell.AppActivate("Error") Then
        WshShell.SendKeys "{ENTER}"
        Exit For
    End If
    If WshShell.AppActivate("Godot Engine - Error") Then
        WshShell.SendKeys "{ENTER}"
        Exit For
    End If
    If WshShell.AppActivate("!. .NET assemblies not found") Then
        WshShell.SendKeys "{ENTER}"
        Exit For
    End If
    If WshShell.AppActivate(".NET assemblies not found") Then
        WshShell.SendKeys "{ENTER}"
        Exit For
    End If
    If WshShell.AppActivate("!.") Then
        WshShell.SendKeys "{ENTER}"
        Exit For
    End If
Next
