#Requires AutoHotkey v2.0
#Include <explorerTools>

peekapp := "zen.exe"
peekdir := "Zen Browser"

peekPath := FindExecPath(peekapp, peekdir)
if peekPath {
    HotIf((*) => WinActive("ahk_class CabinetWClass") || WinActive("ahk_class ExploreWClass"))
    Hotkey("^Space", OpenPeek)
    HotIf()
}

OpenPeek(*) {
    if (selected := GetExplorerSelection()) {
        if selected.Count > 1 {
            ToolTip("Select one file at a time")
            SetTimer () => ToolTip(), -3000
            return
        }

        existingWindows := Map()
        for hwnd in WinGetList("ahk_exe" peekapp)
            existingWindows[hwnd] := true

        openedFile := false
        for item in selected {
            if FileExist(path := item.Path) {
                Run('"' peekPath '" "' FilePathToUrl(path) '"')
                openedFile := true
            }
        }

        if openedFile
            FocusPeek(existingWindows)
    } else {
        ToolTip("No files selected")
        SetTimer () => ToolTip(), -3000
    }
}

FocusPeek(existingWindows, deadline := 0) {
    if !deadline
        deadline := A_TickCount + 5000

    for hwnd in WinGetList("ahk_exe" peekapp) {
        if !existingWindows.Has(hwnd) {
            WinActivate("ahk_id " hwnd)
            return
        }
    }

    if A_TickCount < deadline
        SetTimer(() => FocusPeek(existingWindows, deadline), -100)
}
