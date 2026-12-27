# Clean Folders (Windows)

Simple, dependency-free Windows utility that clears your **Downloads** and **Screenshots** folders in one click, with an option to run automatically on Windows startup.

## Download

- **[CleanFolders.zip](https://github.com/lodaq/clean-folders/releases/latest/download/CleanFolders.zip)** (both files together — extract and keep them in the same folder)
- Individual files:
  - [CleanFolders.cmd](https://github.com/lodaq/clean-folders/releases/latest/download/CleanFolders.cmd)
  - [CleanFolders.ps1](https://github.com/lodaq/clean-folders/releases/latest/download/CleanFolders.ps1)

## What it does

- **Windows-only** — uses built-in Windows PowerShell 5.1 and WinForms (no install, no `.exe`, no third-party dependencies).
- **One-click cleanup** — double-click `CleanFolders.cmd` and click **Clean Now** (or press `Enter`).
- **Optional auto-run on startup** — tick **Run automatically on Windows startup** to create or remove `CleanFolders.lnk` in your user Startup folder (`-Auto` mode runs silently on login and only shows a dialog if an item fails to move). No admin rights required.
- **Handles redirected folders** — looks up `Downloads` and `Screenshots` via Windows `User Shell Folders` GUIDs (works with OneDrive or custom folder locations), with standard fallbacks.
- **Safety defaults**:
  - Sends items to the **Recycle Bin** instead of permanently deleting them.
  - Keeps the folders themselves and `desktop.ini`.
  - Refuses to touch drive roots, `%USERPROFILE%`, or your `Pictures` folder.
  - Skips locked files and reports them instead of aborting the whole run.

## Usage

1. Download and extract `CleanFolders.zip` into a folder where you want to keep it.
2. Double-click `CleanFolders.cmd`.
3. Click **Clean Now** to move the contents of Downloads and Screenshots to the Recycle Bin.
4. Optionally check **Run automatically on Windows startup**.

## Notes

- If you move the folder after enabling startup, uncheck and recheck **Run automatically on Windows startup** so the shortcut points to the new path.
- Windows may show a SmartScreen warning the first time you run a downloaded `.cmd` file.
- Auto-cleaning `Downloads` on every login will sweep files you haven't moved yet (though they stay recoverable in the Recycle Bin until emptied).
- If you only want timed `Downloads` cleanup, Windows **Storage Sense** already has that built in (without `Screenshots` support or a one-click button).
- Source files are pure ASCII with CRLF line endings for Windows PowerShell 5.1 compatibility. Not yet tested on a Windows machine.
