;=====================================================================
; Start with Windows (#Include by Translator.ahk): a shortcut in the user's Startup folder.
; The shortcut itself is the setting (nothing is stored in config.ini), so deleting it by hand or
; through Task Manager's folder view is reflected the next time Settings is opened.
;=====================================================================

AutostartLink() {
    local dir := EnvGet("SELTR_STARTUP_DIR")     ; for tests, so that they never touch the real Startup folder
    return (dir != "" ? dir : A_Startup) . "\SelectionTranslator.lnk"
}

; What the shortcut should point at: the exe itself, or AutoHotkey plus this script when running from source
AutostartTarget() => A_IsCompiled ? A_ScriptFullPath : A_AhkPath
AutostartArgs() => A_IsCompiled ? "" : '"' . A_ScriptFullPath . '"'

; 1 only if the shortcut exists and starts this copy of the program (a moved folder counts as off)
AutostartEnabled() {
    local link := AutostartLink()
    if !FileExist(link)
        return 0
    try {
        local target := "", args := ""
        FileGetShortcut(link, &target, , &args)
        return (target = AutostartTarget() && args = AutostartArgs()) ? 1 : 0
    }
    return 0
}

AutostartSet(on) {
    local link := AutostartLink()
    if on
        FileCreateShortcut(AutostartTarget(), link, A_ScriptDir, AutostartArgs(), "Selection Translator")
    else if FileExist(link)
        FileDelete(link)
}
