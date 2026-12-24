;=====================================================================
; Screen text recognition (#Include by Translator.ahk)
; Split into three steps so each can be replaced on its own:
;   1. capture   send the system's own shortcut ([Hotkey] ocr_action, default Win+Shift+T = Windows text extractor)
;   2. receive   wait for the recognized text to arrive on the clipboard
;   3. translate hand it to TranslateText(), the same path selected text takes
; The wait is a timer, not ClipWait, so the program stays responsive while the user drags a region.
;=====================================================================

global ocrSaved := 0        ; the user's clipboard, put back afterwards
global ocrWaiting := false
global ocrStart := 0

OnOcr(*) {
    global cfg, busy, paused, pinned, ocrSaved, ocrWaiting, ocrStart, lastFg
    if (busy || paused)
        return
    ; Our own modifiers must be up first: with Alt or Shift still held, Windows would see a different combination
    for key in ["LWin", "RWin", "Alt", "Shift", "Ctrl"]
        if !KeyWait(key, "T3")
            return
    OcrCancel()                       ; pressed again while waiting: start over
    if !pinned
        DestroyGui()                  ; an old popup should not end up in the capture
    lastFg := DllCall("GetForegroundWindow", "ptr")
    ocrSaved := ClipboardAll()
    A_Clipboard := ""
    ocrWaiting := true
    ocrStart := A_TickCount
    SendInput(cfg["ocr_action"])
    SetTimer(OcrPoll, 100)
}

OcrPoll() {
    global ocrWaiting, ocrStart, selX, selY, forceAnchor
    if !ocrWaiting
        return
    local text := A_Clipboard
    if (text = "") {
        ; Given up: Esc closes the capture overlay, and after a minute nothing is coming any more
        if (GetKeyState("Esc", "P") || A_TickCount - ocrStart > 60000)
            OcrCancel()
        return
    }
    OcrCancel()
    text := Trim(text, " `t`r`n")
    if (text = "")
        return
    ResolveAnchor(&selX, &selY)       ; the drag that marked the region places the popup
    forceAnchor := false
    TranslateText(text)
}

; Stop waiting and give the user their clipboard back
OcrCancel() {
    global ocrSaved, ocrWaiting
    if !ocrWaiting
        return
    SetTimer(OcrPoll, 0)
    ocrWaiting := false
    A_Clipboard := ocrSaved
    ocrSaved := 0
}
