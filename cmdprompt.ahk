/*
 *********************************************************************************
 *
 * cmdprompt.ahk
 *
 * all files are UTF-8 no BOM encoded
 *
 * Version -> appVersion
 *
 * Copyright (c) 2021 jvr.de. All rights reserved.
 *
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

;@Ahk2Exe-ConsoleApp

Run(A_ComSpec ' /c cd > cd.tmp', , "Min")
Sleep(2000)

curDir := Trim(FileRead("cd.tmp"), "`r`n")

Run(A_ComSpec " /k", curDir)
Sleep(1000)

try {
    FileDelete(curDir "\cd.tmp")
} catch {
    MsgBox('Failed to delete the temporary file "cd.tmp"')
}

Sleep(500)
ExitApp()
