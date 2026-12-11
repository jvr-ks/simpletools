/*
 *********************************************************************************
 * 
 * clipboardForce.ahk
 * 
 * use UTF-8 BOM codec
 * 
 * Version :  1.00 
 * 
 * Copyright (c) 2025 jvr.de. All rights reserved.
 *
 *
 *********************************************************************************
*/
/*
 *********************************************************************************
 * 
 * MIT License
 * 
 * 
 * Copyright (c) 2025 jvr.de. All rights reserved.
 
 * Permission is hereby granted, free of charge, to any person obtaining a copy of
 * this software and associated documentation files (the "Software"), to deal in
 * the Software without restriction, including without limitation the rights to
 * use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies 
 * of the Software, and to permit persons to whom the Software is furnished to do
 * so, subject to the following conditions:

 * The above copyright notice and this permission notice shall be included in all 
 * copies or substantial portions of the Software.

 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR 
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE 
 * UTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
 * WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN 
 * CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 *
  *********************************************************************************
*/

#Requires Autohotkey v2.0
#SingleInstance Force
#Warn

;#Include %A_ScriptDir%

#Include "lib\Gdip_All.ahk" ; all files in lib\ are already AHK 2 code!

;---------------------------------------------------------------
; Coordinate mode
;--------------------------------------------------------------
CoordMode("Pixel", "Screen")
CoordMode("Mouse", "Screen")
CoordMode("ToolTip", "Screen")

SetTitleMatchMode(2)

SetWorkingDir(A_ScriptDir)

hasParams := A_Args.Length
if (hasParams != 0){
  Loop hasParams
  {
    if(eq(A_Args[A_index],"remove")){
      ExitApp 0
    }
  }
}

wrkDir := A_ScriptDir . "\"

appName := "clipboardForce"
appVersion := "1.00"
app := appName . " " . appVersion . " [ AHK " . A_AhkVersion . " ]"

configFile := A_ScriptDir . "\clipboardForce.ini"

gdiToken := 0
cursorChanged := 0

x1 := 0
y1 := 0
x2 := 0
y2 := 0

holdtime := 3000
holdtimeshort := 2000
holdtimelong := 10000
ocrHotkeyDefault := "!y"

ClipboardDataType := 0

firstclick := false

/*
ClipboardDataType:
0 = Clipboard is now empty.
1 = Clipboard contains something that can be expressed as text (this includes files copied from an Explorer window).
2 = Clipboard contains something entirely non-text such as a picture.
*/

  
tesseractPath := iniReadSave("tesseractPath", "tesseract", "C:\Program Files\Tesseract-OCR\tesseract.exe")
lang := iniReadSave("lang", "tesseract", "eng+deu+chi_sim+rus")
psm := iniReadSave("psm", "tesseract", 6 )
imagenameTmp := iniReadSave("imagenameTmp", "tesseract", "_tmp.png")
tesseracOutputbase := iniReadSave("tesseracOutputbase", "tesseract", "tmp")
  
ocrHotkey := iniReadSave("ocrHotkey", "hotkeys", ocrHotkeyDefault)

killswitch := iniReadSave("killswitch", "dev", 1)

debug := iniReadSave("debug", "dev", 0)

OnExit(resetCursor)

OnClipboardChange(ClipChanged, -1) ; start monitoring

Hotkey(ocrHotkey, ocr, "On")

if (killswitch){
  msg := "OCR select area started,`nHotkey is: " . hotkeyToText(ocrHotkey) . "`nKillSwitch is [Ctrl]+[Escape]"
} else {
  msg := "OCR select area started,`nHotkey is: " . hotkeyToText(ocrHotkey)  
}
msg := msg . "`n`nThe integrated ClipToKeys function uses`n [Ctrl] + [Shift] + [Right-Mouseclick] Hotkey!"


tipTop(msg, holdtimelong)

hotkey("+^RButton", sendTextAsKeys)


return
;------------------------------------ ocr ------------------------------------
ocr(*){
  global
  
  changeCursor()
  
  startGDI()
  
  overlay := Gui("-Caption +E0x80000 +LastFound +AlwaysOnTop +ToolWindow +OwnDialogs"), overlayHWND := overlay.Hwnd
  overlay.Show("x0 y0 w" . A_ScreenWidth . " h" . A_ScreenHeight)
  
  theHbm := CreateDIBSection(A_ScreenWidth, A_ScreenHeight)
  theHdc := CreateCompatibleDC()
  theObm := SelectObject(theHdc, theHbm)
  theGraphics := Gdip_GraphicsFromHDC(theHdc)
  Gdip_SetSmoothingMode(theGraphics, 4)
  
  theBrush := Gdip_BrushCreateSolid(0x660000ff)
  
  theImgx := 0
  theImgy := 0
  theHeight := 0
  theWidth := 0

  thePen := Gdip_CreatePen(0xffff0000, 3)

  MouseGetPos(&x1, &y1)
  tooltipText := "Release [y] key or press [ESCAPE] to kill the app!"
  if (debug)
    tooltipText := "Release [y] key or press [ESCAPE] to kill the app! (Mem: " . GetProcessMemoryUsage() . " MB)"
    
  ToolTip(tooltipText, x1 + 50, y1 - 50, 2)
    
  ErrorLevel := !KeyWait("y")
  ToolTip(, , , 2)
  SetTimer(ocrLoop,-10)
  
}
;---------------------------------- ocrLoop ----------------------------------
ocrLoop(){
  global 
  
  if(GetKeyState("Alt", "P")){
    MouseGetPos(&x2, &y2)
    Gdip_GraphicsClear(theGraphics)
    
    theImgx := min(x1, x2)
    theImgy := min(y1, y2)
    theWidth := abs(x2 - x1)
    theHeight := abs(y2 - y1)
    
    Gdip_FillRoundedRectangle(theGraphics, theBrush, theImgx, theImgy, theWidth, theHeight, 2)
    UpdateLayeredWindow(overlayHWND, theHdc, 0, 0, A_ScreenWidth, A_ScreenHeight)
    
    tooltipText := "Select the area with a mouse movement,`nthen release the [ALT] key!`n(No mouse dragging or clicking!)"
    if (debug)
      tooltipText := tooltipText .  "(Mem: " . GetProcessMemoryUsage() . " MB)"
      
    ToolTip(tooltipText, x2 + 50, y2 - 50, 2)
    SetTimer(ocrLoop,-10)
  } else {
    SetTimer(ocrLoop, 0)
    ToolTip(, , , 2)
    resetCursor()
  
    if (isSet(overlay)){
      Try overlay.Destroy()
    }

    Image := Gdip_Bitmapfromscreen(theImgx "|" theImgy "|" theWidth "|" theHeight)
  
    Gdip_Savebitmaptofile(Image, imagenameTmp)
    Gdip_DisposeImage(Image)
    
    Gdip_DeleteBrush(theBrush)
    SelectObject(theHdc, theObm)
    DeleteObject(theHbm)
    DeleteDC(theHdc)
    Gdip_DeleteGraphics(theGraphics)
    ShutdownGdip()
    
    ; Do the OCR
    txtExtension :=  ".txt"
    outputfile := wrkDir . tesseracOutputbase . txtExtension
    
    if (FileExist(outputfile))
      Try FileDelete(outputfile)

    if (FileExist(tesseractPath)){
      RunWait(tesseractPath " " imagenameTmp " " tesseracOutputbase " -l " lang " --psm " psm, , "Hide")
      data := ""
      if (FileExist(outputfile)){
        try {
          data := FileRead(outputfile)
          tipTop(data, holdtimelong)
          A_Clipboard := data
        } catch as e {
          MsgBox "An error (OCR-error) was thrown!`nSpecifically: " e.Message
          Exit
        }
      } else {
        tipTop("Tesseract-error occured (missing file: " outputfile "), produced no output!", holdtime)
      }
    } else {
      tipTop("Tesseract installation missing, file " . tesseractPath . " not found!", holdtime)
    }
  }
  
  return
}
;-------------------------------- resetCursor --------------------------------
resetCursor(*){
  global cursorChanged

  if (cursorChanged)
    changeCursor()

  return
}
;-------------------------------- iniReadSave --------------------------------
iniReadSave(name, section, defaultValue){
  global
  
  r := ""
  r := IniRead(configFile, section, name, defaultValue)
  if (r == "" || r == "ERROR")
    r := defaultValue
    
  if (r == "#empty!")
    r := ""
    
  return r
}
;------------------------------- changeCursor -------------------------------
changeCursor(){
  global

  NULL:=""
  IDC_APPSTARTING := 32650
  IDC_HAND := 32649
  IDC_ARROW := 32512
  IDC_CROSS := 32515
  IDC_IBEAM := 32513
  IDC_ICON := 32641
  IDC_NO := 32648
  IDC_SIZE := 32640
  IDC_SIZEALL := 32646
  IDC_SIZENESW := 32643
  IDC_SIZENS := 32645
  IDC_SIZENWSE := 32642
  IDC_SIZEWE := 32644
  IDC_UPARROW := 32516
  IDC_WAIT := 32514

  hCursor := DllCall("LoadCursorW", "Ptr", 0, "Int", IDC_CROSS, "Ptr")
  DllCall("SetSystemCursor", "Ptr", hCursor, "UInt", IDC_ARROW, "Int")

  cursorChanged := !cursorChanged
}
;--------------------------------- startGDI ---------------------------------
startGDI(){
  global 

  gdiToken := Gdip_Startup()
  If (!gdiToken){
    MsgBox("Gdiplus failed to start. Please ensure you have gdiplus on your system")
    ExitApp(1)
  }
}
;---------------------------------- stopGDI ----------------------------------
stopGDI(){
; already AHK 2
  global
  
  DllCall("CloseClipboard")
  Gdip_Shutdown(gdiToken)
  gdiToken := 0
}
;------------------------------- ShutdownGdip -------------------------------
ShutdownGdip() {
  global
  
  if (!gdiToken)
    return

  Gdip_Shutdown(gdiToken)
}
;------------------------------------ eq ------------------------------------
eq(a, b) {
  if (InStr(a, b) && InStr(b, a))
    return 1
  return 0
}
;--------------------------------- tipTop ---------------------------------
tipTop(msg, t := 3000, n := 1){

  s := StrReplace(msg, "^", ",")
  
  toolX := Floor(A_ScreenWidth / 2)
  toolY := 2

  ToolTip(s, toolX, toolY, n)
  
  WinGetPos(&X, &Y, &W, &H, "ahk_class tooltips_class32")

  toolX := (A_ScreenWidth / 2) - W / 2
  
  ToolTip(s, toolX, toolY, n)
  
  if (t > 0){
    tvalue := -1 * t
    SetTimer(tipTopClose,tvalue)
  }
  
  return
}
;------------------------------ tipTopClose ------------------------------
tipTopClose(){
  
  Loop 20
  {
    ToolTip(, , , A_Index)
  }
  
  return
}
;----------------------------------- exit -----------------------------------
exit() {
  global 
  
  Static CCM_SETCOLORSCHEME := 0x2002 ; (CCM_FIRST + 2) lParam is color scheme

  tipTop("`"" . app . "`" closed and removed from memory!", holdtimelong)
  
  ShutdownGdip()
   
  Sleep(3000)
  
  ExitApp()
}
;------------------------------ hkToDescription ------------------------------
hkToDescription(c) {
  s := ""
  
  switch c
  {
    case "^":
      s := "[CTRL]"
    case "!":
      s := "[ALT]"
    case "#":
      s := "[WIN]"
    case "+":
      s := "[SHIFT]"
    case ">":
      s := "Right"
    case "<":
      s := "Left"
    case "$":
      s := "[Alt] + [Tab]"
    default:
      s := "[" . c . "]"
  }
  
  return s
}
;------------------------------- hotkeyToText -------------------------------
hotkeyToText(h) {
  
  h := StrLower(h)
  
  ; h := extractHotkey(h)
  
  isOff := ""
  if (InStr(h, "off") > 0){
    h := RegExReplace(h, "i)off", "")
    isOff := " (is off!)"
  }
  
  if (InStr(h, "tab") > 0){
    h := RegExReplace(h, "i)alt & tab", "$")
  }
  
  hk := StrSplit(StrRev(h))
  s := ""
  l := hk.Length - 1
  
  
  Loop l
  {
    s := hkToDescription(hk[A_Index + 1]) . " + " . s
  }
  s := s . hkToDescription(hk[1])
  
  return s . isOff
}
;---------------------------------- StrRev ----------------------------------
StrRev(inp) {
  out := ""
  Loop Parse, inp
    out := A_LoopField out
  return out
}
;--------------------------- GetProcessMemoryUsage ---------------------------
GetProcessMemoryUsage() {
  ; PROCESS_MEMORY_COUNTERS_EX:
  ; 2 DWORDs + 9 SIZE_T-Fields
  counters := Buffer(8 + 9 * A_PtrSize, 0)
  NumPut("UInt", counters.Size, counters)

  ok := DllCall(
    "Psapi\GetProcessMemoryInfo",
    "Ptr", -1,                 ; Pseudo-handle for the current process
    "Ptr", counters,
    "UInt", counters.Size,
    "Int"
  )

  if !ok
    throw OSError()

  ; PrivateUsage is the last field in the structure
  bytes := NumGet(counters, 8 + 8 * A_PtrSize, A_PtrSize = 8 ? "UInt64" : "UInt")
  return Format("{:.1f} MB", bytes / 1024**2)
}
;-------------------------------- ClipChanged --------------------------------
ClipChanged(DataType) {
  global
  
  ClipboardDataType := DataType
}
;-------------------------------- sendTextAsKeys --------------------------------
sendTextAsKeys(ThisHotkey, *) {
  global
  
  if (ClipboardDataType = 0) {
      tipTop("clipToKeys warning:`nClipboard contains no data!")
  } else if (ClipboardDataType = 1) {
      contents := A_Clipboard
      SetKeyDelay(20, 2)
      SendEvent("{Text} " contents)       ; send literal text {Text}
  } else {
      tipTop("clipToKeys ERROR:`nClipboard contains non-text data!", 4000)
  }
}
;----------------------------------------------------------------------------

