#Include %A_LineFile%\..\I18n.ahk
#Include %A_LineFile%\..\Json.ahk
;=====================================================================
; Translation history (#Include by Translator.ahk). Off by default ([Behavior] save_history).
; Stored as history.jsonl next to the program (personal data, not tracked by git), one entry per line, newest last:
;   {"ts":"20261223101500","src":"apple","out":"...","engine":"ECDICT"}
; A translation only appends a line. Duplicates and entries over the limit ([Behavior] history_max) are
; removed by HistCompact, which runs once in the background after the program starts (and when the limit
; is changed); reading applies the same rules, so the window is always right.
;=====================================================================

global histGui := 0, histLv := 0, histSearch := 0, histDetail := 0
global histRows := []          ; entries in list order

HistPath() {
    local env := EnvGet("SELTR_HISTORY")     ; for tests, to avoid touching real data
    return env != "" ? env : AppDir() . "\history.jsonl"
}

HistMax() {
    global cfg
    local n := cfg.Has("history_max") ? cfg["history_max"] : ""
    return (IsInteger(n) && n >= 1) ? Integer(n) : 500
}

; The entries to keep, oldest first: the latest one per source text, at most HistMax(). A damaged line is skipped.
; Returns [entries, lines], `lines` being the matching raw lines (so that compacting does not re-encode them).
HistRead() {
    local path := HistPath(), entries := [], lines := []
    if !FileExist(path)
        return [entries, lines]
    local raw := StrSplit(FileRead(path, "UTF-8"), "`n", "`r"), seen := Map(), max := HistMax()
    local i := raw.Length
    while (i >= 1 && entries.Length < max) {
        local ln := raw[i--]
        if (ln = "")
            continue
        try {
            local it := JsonParse(ln)
            if (it is Map && it.Has("src") && it.Has("out") && !seen.Has(it["src"])) {
                seen[it["src"]] := true
                entries.InsertAt(1, it)
                lines.InsertAt(1, ln)
            }
        }
    }
    return [entries, lines]
}

HistLoad() => HistRead()[1]

HistAdd(src, out, engine) {
    Critical                  ; a timer (HistCompact) must not rewrite the file in the middle of this
    FileAppend('{"ts":' . JsonStr(A_Now) . ',"src":' . JsonStr(src) . ',"out":' . JsonStr(out)
        . ',"engine":' . JsonStr(engine) . "}`n", HistPath(), "UTF-8-RAW")
}

; Rewrites the file with only the entries that are kept
HistCompact() {
    Critical
    local path := HistPath()
    if !FileExist(path)
        return
    try {
        local s := ""
        for ln in HistRead()[2]
            s .= ln . "`n"
        local tmp := path . ".tmp"
        local f := FileOpen(tmp, "w", "UTF-8-RAW")
        f.Write(s)
        f.Close()
        FileMove(tmp, path, 1)          ; write then replace, so a crash cannot leave half a file
    }
}

HistClear() {
    if FileExist(HistPath())
        FileDelete(HistPath())
}

;------------------------------ window -------------------------------
ShowHistory(*) {
    global histGui, histLv, histSearch, histDetail
    if (histGui != 0) {
        histGui.Show()
        HistRefresh()
        return
    }
    local g := Gui("+AlwaysOnTop +OwnDialogs", Tr("hist.title"))
    g.MarginX := 14, g.MarginY := 12
    g.SetFont("s10", "Microsoft YaHei")
    histSearch := g.Add("Edit", "x14 y12 w560 h28")
    SendMessage(0x1501, 1, StrPtr(Tr("bm.search")), histSearch)      ; EM_SETCUEBANNER
    histSearch.OnEvent("Change", (*) => HistRefresh())
    histLv := g.Add("ListView", "x14 y48 w560 r12 -Multi", [Tr("hist.col.time"), Tr("popup.source"), Tr("popup.translation")])
    histLv.OnEvent("ItemFocus", (ctl, row) => HistShowRow(row))
    histDetail := g.Add("Edit", "x14 y+8 w560 h110 ReadOnly Multi")
    g.Add("Button", "x14 y+10 w130 h28", Tr("hist.clear")).OnEvent("Click", (*) => HistAskClear())
    g.Add("Button", "x494 yp w80 h28", Tr("bm.close")).OnEvent("Click", (*) => CloseHistory())
    g.OnEvent("Close", (*) => CloseHistory())
    g.OnEvent("Escape", (*) => CloseHistory())
    histGui := g
    HistRefresh()
    g.Show("w588")
}

HistRefresh() {
    global histLv, histSearch, histDetail, histRows
    local list := HistLoad(), q := Trim(histSearch.Value)
    histRows := []
    histLv.Delete()
    histDetail.Value := ""
    loop list.Length {
        local it := list[list.Length - A_Index + 1]        ; newest first
        if (q != "" && !InStr(it["src"], q) && !InStr(it["out"], q))
            continue
        histRows.Push(it)
        local t := ""
        try t := FormatTime(it["ts"], "MM-dd HH:mm")
        histLv.Add("", t, RegExReplace(it["src"], "\s+", " "), RegExReplace(it["out"], "\s+", " "))
    }
    histLv.ModifyCol(1, 90), histLv.ModifyCol(2, 220), histLv.ModifyCol(3, 228)
}

HistShowRow(row) {
    global histRows, histDetail
    if (row < 1 || row > histRows.Length)
        return
    local it := histRows[row]
    histDetail.Value := StrReplace(it["src"] . "`n`n" . it["out"], "`n", "`r`n")
}

HistAskClear() {
    global histGui
    if !Confirm(Tr("hist.title"), Tr("hist.clear.heading"), Tr("hist.clear.msg"), "", Tr("hist.clear"), true, Map("owner", histGui.Hwnd))
        return
    HistClear()
    HistRefresh()
}

CloseHistory() {
    global histGui
    if (histGui = 0)
        return
    try histGui.Destroy()
    histGui := 0
}
