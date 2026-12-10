/*
 *********************************************************************************
 *
 * quicksave.ahk
 *
 * Version -> appVersion
 *
 * Copyright (c) 2021 jvr.de. All rights reserved.
 *
 *********************************************************************************
*/
/*
 *********************************************************************************
 *
 * GNU GENERAL PUBLIC LICENSE
 *
 * A copy is included in the file "license.txt"
 *
 *********************************************************************************
*/

#Requires AutoHotkey >=2.0

#SingleInstance Force
#Warn


appname := "quicksave"
useDir := A_InitialWorkingDir
param1 := A_Args.Length >= 1 ? A_Args[1] : ""


;------------------------------ start-parameter ------------------------------
if (param1 = "context" || GetKeyState("Alt")) {
    appPath := StrReplace(A_InitialWorkingDir . "\", "\", "\\")

    code := "Windows Registry Editor Version 5.00`n`n"
    code .= "[HKEY_CLASSES_ROOT\Directory\shell\" . appname . "]`n"
    code .= '"ICON"="' . appPath . appname . '.exe"`n`n'
    code .= "[HKEY_CLASSES_ROOT\Directory\shell\" . appname . "\command]`n"
    code .= '@="' . appPath . appname . '.exe %1"`n'

    if FileExist("quicksave.reg")
        FileDelete("quicksave.reg")

    FileAppend(code, "quicksave.reg", "UTF-16")

    answer := MsgBox(code . "`n`nAdd it to the registry now?", 'Generated file "quicksave.reg"', "YesNo")
    if (answer = "Yes")
        Run(A_ComSpec . ' /C quicksave.reg')

    ExitApp()
}

if (param1 = "createlink" || (GetKeyState("Shift") && param1 = "")) {
    appSource := A_ScriptDir . "\" . appname . ".exe"
    code := MakeShortcutBatch(appSource, A_InitialWorkingDir)

    targetFile := "quicksaveCreatelink.bat"
    if FileExist(targetFile)
        FileDelete(targetFile)

    FileAppend(code, targetFile)
    Run(A_ComSpec . " /C " . targetFile)

    Sleep(6000)

    if FileExist(targetFile)
        FileDelete(targetFile)

    ExitApp()
}

if (param1 != "") {
    useDir := param1  ; call via context menu or command line

    if GetKeyState("Shift") {
        appSource := A_ScriptDir . "\" . appname . ".exe"
        code := MakeShortcutBatch(appSource, useDir)

        targetFile := "quicksaveCreatelink.bat"
        targetPath := useDir . "\" . targetFile

        if FileExist(targetPath)
            FileDelete(targetPath)

        Sleep(500)
        FileAppend(code, targetPath)
        Sleep(1000)
        Run(A_ComSpec . " /C " . targetFile, useDir)

        Sleep(6000)

        if FileExist(targetPath)
            FileDelete(targetPath)

        ExitApp()
    }
}

targetDir := "C:\___SAVE"

qst := EnvGet("QUICKSAVETARGET")
if (qst != "")
    targetDir := qst

quickSaveOptions := ' "tmp" "target" "streams" ".git" '

qsOptions := EnvGet("QUICKSAVEOPTIONS")
if (qsOptions != "")
    quickSaveOptions := qsOptions

if (targetDir != "") {
    SplitPath(useDir, &name)

    p := targetDir . "\" . name
    t := FormatTime(A_Now, "yyyy_MM_dd_HH_mm_ss")
    saveToPath := p . "_" . t

    command := "robocopy " . QuoteArg(useDir) . " " . QuoteArg(saveToPath)
        . " /XD " . quickSaveOptions
        . " /XF *.lnk /XJF /MIR /XO /TEE /FFT /W:1 /R:2 /NP"

    Run(command)
    FileSetTime(, saveToPath, , "FD")
} else {
    MsgBox('Path-error: "' . useDir . '" -> "' . saveToPath . '"')
}

MakeShortcutBatch(appSource, workingDir) {
    ; Escape apostrophes in paths for PowerShell single-quoted strings.
    appSource := StrReplace(appSource, "'", "''")
    workingDir := StrReplace(workingDir, "'", "''")

    return 'powershell "$s=(New-Object -COM WScript.Shell).CreateShortcut('
        . "'______quicksave.lnk');"
        . "$s.TargetPath='" . appSource . "';"
        . "$s.WorkingDirectory='" . workingDir . "';"
        . '$s.Save()"' . "`n"
}

QuoteArg(value) {
    return '"' . value . '"'
}
