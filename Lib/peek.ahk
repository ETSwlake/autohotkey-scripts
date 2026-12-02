#Requires AutoHotkey v2.0
#Include <explorerTools>

zenPath := FindZenBrowser()
if zenPath {
    HotIf((*) => WinActive("ahk_class CabinetWClass") || WinActive("ahk_class ExploreWClass"))
    Hotkey("^Space", OpenSelectedFilesInZen)
    HotIf()
}

FindZenBrowser() {
    paths := [
        A_AppData "\Programs\Zen Browser\zen.exe",
        A_ProgramFiles "\Zen Browser\zen.exe"
    ]

    programFilesX86 := EnvGet("ProgramFiles(x86)")
    if programFilesX86
        paths.Push(programFilesX86 "\Zen Browser\zen.exe")

    appPathKeys := [
        "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\App Paths\zen.exe",
        "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\App Paths\zen.exe",
        "HKEY_LOCAL_MACHINE\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\zen.exe"
    ]
    for key in appPathKeys {
        try paths.Push(RegRead(key))
    }

    for path in paths {
        if FileExist(path)
            return path
    }
    return ""
}

OpenSelectedFilesInZen(*) {
    if (selected := GetExplorerSelection()) {
        if selected.Count > 1 {
            ToolTip("Select one file at a time")
            SetTimer () => ToolTip(), -3000
            return
        }

        existingWindows := Map()
        for hwnd in WinGetList("ahk_exe zen.exe")
            existingWindows[hwnd] := true

        openedFile := false
        for item in selected {
            path := item.Path
            attributes := FileExist(path)
            if attributes && !InStr(attributes, "D") {
                Run('"' zenPath '" "' FilePathToUrl(path) '"')
                openedFile := true
            }
        }

        if openedFile
            ActivateNewZenWindow(existingWindows)
    } else {
        ToolTip("No files selected")
        SetTimer () => ToolTip(), -3000
    }
}

ActivateNewZenWindow(existingWindows, deadline := 0) {
    if !deadline
        deadline := A_TickCount + 5000

    for hwnd in WinGetList("ahk_exe zen.exe") {
        if !existingWindows.Has(hwnd) {
            WinActivate("ahk_id " hwnd)
            return
        }
    }

    if A_TickCount < deadline
        SetTimer(() => ActivateNewZenWindow(existingWindows, deadline), -100)
}
