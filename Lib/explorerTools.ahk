#Requires AutoHotkey v2.0

GetExplorerSelection(hwnd := WinExist("A")) {
    activeTab := 0
    try activeTab := ControlGetHwnd("ShellTabWindowClass1", hwnd)
    for window in ComObject("Shell.Application").Windows {
        if (window.hwnd != hwnd)
            continue
        if activeTab {
            static IID_IShellBrowser := "{000214E2-0000-0000-C000-000000000046}"
            shellBrowser := ComObjQuery(window, IID_IShellBrowser, IID_IShellBrowser)
            ComCall(3, shellBrowser, "uint*", &thisTab := 0)
            if (thisTab != activeTab)
                continue
        }
        return window.Document.SelectedItems
    }
    return false
}

DriveGetNetworkRoot(driveLetter) {
    try {
        cmd := ComObject("WScript.Shell").Exec('cmd.exe /c net use ' driveLetter)
        output := cmd.StdOut.ReadAll()

        ; Extract UNC path from the output using RegExMatch
        if RegExMatch(output, "\\\\[^\s]+", &match)
            return match[0]
    }
    return ""
}

DrivePathToNetworkPath(filePath) {
    if (SubStr(filePath, 2, 1) = ":") {
        driveLetterPath := SubStr(filePath, 1, 2)
        networkPath := DriveGetNetworkRoot(driveLetterPath)
        if networkPath {
            return StrReplace(filePath, driveLetterPath, networkPath)
        } else return filePath
    } else return filePath
}

FilePathToUrl(path) {
    urlBuffer := Buffer(32768)
    urlLength := urlBuffer.Size // 2
    result := DllCall(
        "Shlwapi\UrlCreateFromPathW",
        "Str", path,
        "Ptr", urlBuffer,
        "UInt*", &urlLength,
        "UInt", 0,
        "Int"
    )
    if result
        throw OSError(result)
    return StrGet(urlBuffer, "UTF-16")
}

FindExecPath(app, parent) {
    paths := [
        A_AppData parent "\" app,
        A_AppData "\Programs\" parent "\" app,
        EnvGet("LocalAppData") parent "\" app,
        EnvGet("LocalAppData") "\Programs\" parent "\" app,
        A_ProgramFiles "\" parent "\" app
    ]

    programFilesX86 := EnvGet("ProgramFiles(x86)")
    if programFilesX86
        paths.Push(programFilesX86 "\" parent "\" app)

    appPathKeys := [
        "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\App Paths\" app,
        "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\App Paths\" app,
        "HKEY_LOCAL_MACHINE\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\" app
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