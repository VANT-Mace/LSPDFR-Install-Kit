# LSPDFR Setup Kit

Windows PowerShell 5.1 scripts in `files/`, with a C# 5 WinForms window built into `LSPDFR Setup Kit.exe`.
The kit's Update kit button reads `files/version.txt` and downloads this repo's `main`, so whatever is on `main` goes to users.

## Every update
1. Work on a branch, never directly on `main`.
2. Raise `files/version.txt`, then run `dev/build.sh <folder>`. It builds the exe and the release zip.
3. Verify before merging: scripts parse, the window opens, and the changed steps, a full install, Check and repair, and Undo all work on a mock game folder.
4. Open a pull request that says what was tested, and merge it.
5. Release it as `v<version>`. Claude's chat sessions cannot publish releases, so give the owner a prefilled release link.

## Rules
- Only build the exe with `dev/build.sh`. It uses the real .NET Framework 4.8 reference files; a plain `mcs` build runs on Linux but crashes on Windows.
- Scripts and C# stay ASCII with CRLF line endings.
- No mod files, API keys, logs or personal paths in the repo.
- Mods from lcpdfr.com are opened in the browser for the user to download. Only GitHub files are downloaded directly.
- An older shared DLL must never replace a newer one, and Undo has to restore everything the kit changed.
