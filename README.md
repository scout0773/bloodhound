# Bloodhound

**Find the file, see what it is, and get back to work.** Bloodhound is a local-first terminal file explorer and search tool written in [Blood](https://blood-lang.org/) for Windows, macOS, and Linux.

Run `hound` to work across folders, jump to bookmarks, inspect files, search a tree, and organize files in batches. Press `:` or `Ctrl+P` for the command palette. Use `search`, `inspect`, `duplicates`, or the file-operation commands directly from scripts. Scans run locally on demand without a persistent index. Content search, previews, and hashing read file bytes when requested.

## Get Bloodhound

Download the package matching your machine from [GitHub Releases](https://github.com/scout0773/bloodhound/releases). You do **not** need the Blood compiler to run a release binary.

| Platform | Download | Requirements |
| --- | --- | --- |
| Windows x64 | `Windows-x64-Setup.exe` or `Windows-x64-Portable.zip` | Windows 11, 64-bit Intel or AMD |
| macOS Apple Silicon | `macOS-arm64.tar.gz` | macOS 15 or later |
| Linux x64 | `Linux-x64.tar.gz` | Ubuntu 24.04 or a compatible glibc distribution |
| Linux ARM64 | `Linux-arm64.tar.gz` | Ubuntu 24.04 or a compatible glibc distribution |

Intel Macs, Windows ARM64, mobile, BSD, and Alpine/musl do not have release builds.

### Windows setup

Run the installer, then open a **new terminal**:

```powershell
hound                              # Browse the current folder
hound 'C:\Work'                    # Browse a specific folder
hound --find README .              # Jump straight to recursive find
hound search --content 'release notes' .
hound --help
```

Check which executable runs with `Get-Command hound` and `hound --version`. If a new flag is reported as unexpected, run the latest installer over the existing installation, or invoke the freshly extracted portable `hound.exe` by its full path.

The installer needs no administrator rights. By default it adds `hound` to your user `PATH` and creates **Bloodhound** shortcuts in the Start Menu and on the desktop. You can turn off the desktop shortcut in Setup. Clicking either shortcut opens Bloodhound in your Windows console host, starting in Documents. Remove it through **Settings → Apps → Installed apps**. If you prefer no installation, extract the portable ZIP and double-click `hound.exe` or run it from an existing terminal. The packaged executable does not require the Blood developer toolchain.

### macOS and Linux setup

Extract the downloaded archive in a folder of your choice. From a terminal in that folder, run `./hound` to browse it or `./hound ~/Documents` to open Documents. To make the `hound` shorthand available in the current shell:

```sh
mkdir -p "$HOME/.local/bin"
install -m 755 ./hound "$HOME/.local/bin/hound"
export PATH="$HOME/.local/bin:$PATH"
hound --version
hound
```

If `~/.local/bin` is not already on your `PATH`, add the `export` line to your shell’s startup file (`~/.zshrc` for Zsh or `~/.bashrc` for Bash). The macOS build is not notarized. If macOS blocks the download, follow [Apple’s instructions for opening a trusted app](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unidentified-developer-mh40616/mac), or build from source below.

## Build from source

Install [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). Use Xcode Command Line Tools on macOS, Clang 16 or newer on Linux, or the requirements in the [Blood Windows guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md) on Windows. The manifest pins the Blood version.

From the checkout root:

```powershell
blood --version
blood pkg fetch
blood build -o build/hound.exe
.\build\hound.exe --help
.\build\hound.exe
.\build\hound.exe search --files --extension blood --exclude-dir build .blood .
```

On macOS or Linux:

```sh
blood pkg fetch
blood build -o build/hound
./build/hound
```

## Browse interactively

```powershell
hound 'C:\Work'
hound --find README .
hound --tab src --tab packaging --palette .
```

On Windows, bare `hound` shows a drive picker when multiple drives are available. Choose a drive or **Current folder**, or press `Esc` to stay where you started. An explicit directory, including `hound .`, skips the startup picker. Press `d` from the file listing to switch drives, or open one directly with `hound 'D:\'`.

| Key | Action |
| --- | --- |
| `↑` / `↓` or `k` / `j` | Move the selection |
| `Page Up` / `Page Down`, `Home` / `End` | Jump through the listing |
| `Enter` | Enter a directory or show the selected file's actions |
| `←`, `Backspace`, or `h` | Go to the parent directory |
| `/` | Filter names; `Enter` applies, `Esc` clears |
| `f` / `Shift+F` | Find by filename or query operators / search inside files |
| `v` / `i` | Inspect the selection / switch between preview and metadata in the inspector |
| `:` / `Ctrl+P` | Open the searchable command palette |
| `t` / `w` | Open / close a tab |
| `Tab` / `Shift+Tab` | Next / previous tab |
| `[` / `]` | Back / forward in the current tab |
| `b` / `Shift+B` / `1`–`9` | List bookmarks / save a bookmark / jump to an assigned bookmark |
| `Shift+H` | Search recent directories, viewed files, and opened files |
| `Space` | Mark or unmark items for a batch operation; look for `[x]` and the count in the footer |
| `p` | Copy the selected path to the clipboard, or export when started with `--pick-to` |
| `o` / `d` | Open with another app / switch drive or location |
| `.` / `r` | Toggle hidden entries / refresh the listing |
| `?` | Show the keyboard guide |
| `q` / `Ctrl+C` | Exit without picking a path |

Path copying keeps Bloodhound open. Windows uses the system clipboard; macOS and Linux send a clipboard request (OSC 52) to compatible terminals. For shell workflows, `--pick-to FILE` makes `p` export the selection to a new UTF-8 file and quit. It refuses to overwrite an existing file. Quitting without a selection creates no file. Use `hound search` for piped results.

**Command numbers:** Type an action name or its number in the palette, then press `Enter`. Numbers stay the same when you filter or mark entries. `35` quits Bloodhound; `36` requests closing the terminal after you type `YES`. The latter can close a standalone Windows console. For Windows Terminal or Unix shells, launch Bloodhound with `--terminal-exit` and have the shell exit only when Bloodhound returns `36`:

```powershell
hound --terminal-exit
if ($LASTEXITCODE -eq 36) { exit }
```

```sh
hound --terminal-exit
[ "$?" -ne 36 ] || exit
```

**Open with:** press `o` on a file, or `Enter` to show its file actions. On Windows, Bloodhound launches the selected executable or activates the selected packaged app directly. It lists registered apps it can launch explicitly; type to search additional programs on `PATH` and in Windows App Paths. Press `Enter` to open or `F2` to remember an app for the file extension. After that, `Enter` on a file of that type opens the preferred app; `o` still lets you choose another. Use palette command `38` to view or remove preferences, or `39` to set one for the selected file type. Preferences affect Bloodhound only and are stored with bookmarks and history. Native executables and shell links cannot be opened as documents.

On macOS, Open with offers the default macOS app through `/usr/bin/open`. On Linux, it offers the default desktop app when `xdg-open` is installed. On both, typing searches executable programs in absolute `PATH` directories. The default desktop option requires a graphical session; browsing, previewing, and search also work in an ordinary terminal without one.

**Recursive find:** `f` searches below the current folder. Plain queries match filename substrings, ignoring ASCII case, and rank exact names before stems, prefixes, and other matches. Enter operators like `ext:txt size:>=1KiB content:"release notes"` to combine filters. Use `Shift+F` for a literal content phrase. The background finder retains up to 200 matches. Use `/` to edit, `Enter` for file actions, and `Esc` to return to browsing and cancel the scan. `.git` directories are pruned for recursive browser scans. **Find duplicate files by hash** in the palette groups candidates by size, then reads matching-size files to compute BLAKE3 digests. Results show the group and size; the scan does not remove anything.

**Inspector:** `v` opens the inspector and `i` switches between preview and metadata. File metadata includes type, extension, size, UTC modification time, link count where available, and POSIX mode. A directory shows its direct entry count. Text preview displays up to 32 KiB or 240 lines and escapes terminal control characters; binary or non-UTF-8 files get a hex preview of the first 256 bytes. Use `hound inspect --hash PATH` to compute a regular file's BLAKE3 digest.

**Tabs and history:** each tab keeps its own directory, selection, scroll position, filter, recursive query, and back/forward history. Tabs last for the session. Bookmarks and recent history are shared across sessions and the CLI. To bookmark an entry, press `Shift+B`, supply a name, and optionally choose favorite status and a digit. A blank name bookmarks the current directory under its folder name. Use the palette to list favorites, remove a bookmark, search or clear history, or set retention (default 200, maximum 1000, `0` disables recording). State lives in `%LOCALAPPDATA%\bloodhound\workspace.json` on Windows and `$XDG_STATE_HOME/bloodhound/workspace.json` or `~/.local/state/bloodhound/workspace.json` elsewhere. Set `BLOODHOUND_STATE_DIR` to an absolute directory to override the location.

**File operations:** mark entries with `Space`, then press `:`. **Batch Copy, Move, Duplicate, and Delete** (commands `40`–`43`) appear at the top of the palette while anything is marked. The other file operations act on the highlighted entry. Marked entries show `[x]`, and the footer shows the count in both the browser and search results. Browser destination paths are relative to the current directory unless absolute. An existing directory receives each source under its original name. Bloodhound reports progress per item; type `YES` to replace an existing regular file or delete. Existing directories and links are never overwritten. Moves use a filesystem rename and require source and destination on the same volume. Directory copies decline trees containing links, special entries, or non-UTF-8 names. A batch can partially succeed; the results list identifies each failure.

**Recovery:** Delete moves each item to a reserved `.bloodhound-trash.blood-tmp-*` directory beside its original location. Use **Restore deleted items in this directory** from the original parent, or pass the `data` path printed by `hound delete --yes` to `hound restore`. Restore refuses to replace a newly created item at the original path. These recovery folders use disk space until restored or removed manually; there is no automatic expiry.

**Git:** when Git is on `PATH`, the browser shows porcelain status badges for changed entries in the current working tree. The first position is the index status and the second is the working-tree status; `??` means untracked and `**` means mixed statuses beneath a directory. Clean items have no badge. Refresh with `r`, toggle badges in the palette, or run `hound git-status [DIR]` for the directory summary.

For example, to pick a directory and change to it in the current PowerShell session:

```powershell
$selection = Join-Path ([IO.Path]::GetTempPath()) "bloodhound-$([guid]::NewGuid()).txt"
try {
    hound --pick-to $selection .
    if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $selection)) {
        $picked = Get-Content -LiteralPath $selection -Raw -Encoding UTF8
        $directory = $picked.TrimEnd("`n")
        if (Test-Path -LiteralPath $directory -PathType Container) {
            Set-Location -LiteralPath $directory
        }
    }
} finally {
    if (Test-Path -LiteralPath $selection) { Remove-Item -LiteralPath $selection }
}
```

## Search from the command line

```text
hound search [OPTIONS] QUERY [ROOT]
```

`ROOT` defaults to the current directory. The default query is a literal substring of a filename or directory name, ignoring ASCII case. `--full-path` searches the absolute path instead and accepts `/` or `\` in the query on Windows. Non-ASCII characters are matched literally. `--fuzzy` matches characters in order with gaps; it doesn't score or rank results.

Use `--advanced` to combine operators with AND. Put double quotes around a value containing spaces and pass the entire expression as one shell argument. Bare words in an advanced query match the filename. `--exact`, `--fuzzy`, and `--case-sensitive` affect the named filename and path terms; only `--case-sensitive` changes content matching.

| Operator | Example | Meaning |
| --- | --- | --- |
| `name:` | `name:"meeting notes"` | Match a filename or directory name |
| `path:` | `path:reports/2026` | Match the absolute path |
| `ext:` | `ext:md` | Match a file extension, ignoring ASCII case |
| `size:` | `size:>=64KiB` | Compare the file size in bytes, KiB, MiB, or GiB |
| `modified:` | `modified:>=2026-01-01` | Compare the UTC modification date (`YYYY-MM-DD`) |
| `content:` | `content:"release notes"` | Find a literal byte phrase in a file, folding ASCII case by default |

Size and date accept `=`, `<`, `<=`, `>`, and `>=`. Omitting the comparison means equality. `hound search --content QUERY [ROOT]` searches the same literal phrase without operator parsing. Content search reads the entire regular file in chunks and skips files containing a NUL byte. It does not extract text from PDF, Office, archive, or UTF-16 files.

For faster scans, start from the smallest useful root. With content search, `-e txt` skips opening other file types, `--exclude-dir node_modules` skips whole subtrees, and `--limit N` stops after enough matches. Filename searches only read directory listings; full-text scans also depend on how much data the drive has to read.

```powershell
# Names containing "report" under a specified root
hound search report 'C:\Work'

# An exact, case-sensitive filename
hound search --exact --case-sensitive README.md .

# Files beneath paths containing "src/", with either extension
hound search -p --files -e blood -e md 'src/' 'C:\Work'

hound search --advanced 'ext:md modified:>=2026-01-01 content:"release notes"' .
hound search --content 'release notes' .

# Prune directories by name, skip logs, and stop after 20 matches
hound search --exclude-dir node_modules --exclude-dir build `
    --exclude-extension log --max-depth 4 --limit 20 config .
```

- `--files` and `--dirs` select regular files or directories; by default both are eligible. The root itself is never a result.
- `--extension` (`-e`) and `--exclude-extension` are repeatable. An extension is the suffix after the final dot and can be supplied with or without a leading dot. An include filter selects files, and an exclusion takes precedence. Extension and excluded-directory name comparisons always ignore ASCII case.
- `--hidden` (`-H`) includes Windows hidden entries and dot-prefixed names. Without it, hidden directories are pruned. Explicitly excluded directories are always pruned. An explicitly selected root is resolved, but links and junctions found below it are skipped.
- `--max-depth 1` searches direct children only; depth `0` validates the root without listing it. `--limit N` stops as soon as N matches have been emitted; `--limit 0` emits nothing. Results are in traversal order.
- Stdout contains one absolute path per line. Stderr contains elapsed search time, counts, and diagnostics. Examined counts include entries encountered before filtering; they don't include descendants of pruned directories. Scans that hit permission or listing errors continue where possible and report incomplete results.
- Exit codes: `0` for a successful search (including no matches) or help/version; `1` for a filesystem/output error or incomplete search; `2` for invalid arguments.

## Other command-line actions

```text
hound bookmark --add Docs --path ./docs --favorite --key 1
hound bookmark --favorites
hound bookmark --remove Docs
hound history Opened
hound history --retain 100
hound history --clear

hound copy --to ./archive a.txt b.txt
hound move --to ./archive notes.txt
hound rename draft.txt final.txt
hound duplicate final.txt
hound delete --yes final.txt
hound restore PATH_PRINTED_BY_DELETE

hound inspect --hash final.txt
hound duplicates .
hound git-status .
```

For `copy`, `move`, and `rename`, pass `--overwrite` to authorize replacing regular-file collisions. Copy and move take one or more source paths; a batch requires an existing destination directory. Progress goes to stderr; successful paths go to stdout. Duplicate scanning lists each group under its size and BLAKE3 digest.

## Architecture and development

| Path | Responsibility |
| --- | --- |
| [`src/main.blood`](src/main.blood) | Entry point and host service wiring |
| [`src/cli/`](src/cli/) | Typed argument parsing, search output, and CLI tests |
| [`src/browser/`](src/browser/) | Tabs, palette, persistent workspace, terminal UI, and inspector |
| [`src/search/`](src/search/) | Filesystem traversal, query operators, content scanning, and duplicate groups |
| [`src/files/`](src/files/) | File-operation planning and execution, recoverable deletion, and Git status |
| [`src/platform/`](src/platform/) | Desktop openers, executable discovery, and native no-replace rename |
| [`src/benchmark/`](src/benchmark/) | Reproducible filesystem search benchmark |
| [`packaging/`](packaging/) | Desktop release packaging and Windows installer |

The recursive picker and file-operation queue run on scoped workers. The picker ignores superseded results, and operations report per-item progress back to the terminal. Bookmarks and history are updated under a file lock and saved with an atomic replace.

The search engine walks through `std.sys.Fs` and streams matches and diagnostics. It uses a directory worklist instead of recursive calls; its memory depends on pending directories and the current listing rather than the number of matches. A single very wide directory still requires a full listing. Browsing and search are not snapshots: concurrent changes can affect what they see.

```powershell
blood test
blood test --release
blood check
blood lint
```

### Package a desktop release

On Windows with Inno Setup 6 installed, run `.\packaging\windows\build-release.ps1`. Pass `-InnoCompiler 'C:\path\to\ISCC.exe'` if necessary. On macOS or Linux, run `sh packaging/unix/build-release.sh`. Packages appear in `build/release/`. The [desktop release workflow](.github/workflows/release.yml) builds and tests each target. A version tag matching `package.blood` creates a **draft** GitHub Release with SHA-256 checksums; a maintainer reviews and publishes it.

## Benchmark

```powershell
blood build bloodhound.benchmark.main -o build/bloodhound-bench.exe
.\build\bloodhound-bench.exe
```

The Blood harness creates temporary trees with 100, 2,000, and 20,000 empty files, 100 files per subdirectory. It checks file, directory, and match counts, uses one warm-up and seven timed runs per case, and prints CSV with min/median/max time. Timings include path resolution, enumeration, and matching. They exclude fixture creation, process startup, and terminal result output. Peak RSS, when available, covers the whole benchmark process including fixture creation.

Measured on Windows 11 x86-64 (Ryzen 7 7800X3D, Blood 0.0.23, LLVM 23.1.7). Median milliseconds from one run of the sequential search benchmark, which does not time the browser's ranking or preview:

| Files | Matches per hit query | Case-sensitive hit | Case-sensitive miss | Case-insensitive hit | Case-insensitive miss |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 10 | 0.350 | 0.344 | 0.342 | 0.339 |
| 2,000 | 200 | 1.480 | 1.484 | 1.484 | 1.450 |
| 20,000 | 2,000 | 15.006 | 14.936 | 14.808 | 14.817 |

Peak benchmark-process RSS was 5.29 MiB. These are warm, synthetic filesystem measurements.

## Roadmap

Future work includes incremental indexing, live filesystem updates, richer content snippets, and document-format search.

## License

A license has not yet been selected.
