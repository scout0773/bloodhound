# Bloodhound

**Find the file, see what it is, and get back to work.** Bloodhound is a local-first terminal file explorer and search tool written in [Blood](https://blood-lang.org/) for Windows, macOS, and Linux.

Use `browse` to navigate a project, rank filename matches, preview source or logs, and open a file or hand its path to PowerShell. Use `search` for scripts and pipelines. Both commands scan on demand without a persistent index or network service. Bloodhound reads file contents only when you explicitly request a preview.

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
hound browse 'C:\Work'             # Browse a specific folder
hound browse --find README .       # Jump straight to recursive find
hound search --files -e txt notes  # Search from a script or pipeline
hound --help
```

The installer needs no administrator rights. By default it adds `hound` to your user `PATH` and creates **Bloodhound** shortcuts in the Start Menu and on the desktop. You can turn off the desktop shortcut in Setup. Clicking either shortcut opens Bloodhound in your Windows console host, starting in Documents. Remove it through **Settings → Apps → Installed apps**. If you prefer no installation, extract the portable ZIP and double-click `hound.exe` or run it from an existing terminal. The packaged executable does not require the Blood developer toolchain.

### macOS and Linux setup

Extract the downloaded archive in a folder of your choice. From a terminal in that folder, run `./hound` to browse it or `./hound browse ~/Documents` to open Documents. To make the `hound` shorthand available in the current shell:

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
hound browse 'C:\Work'
hound browse --find README .
```

The browser starts in the current directory if you omit the path. Folders appear first, and filtering searches the current directory's names as you type. The starting directory is not a sandbox; you can navigate to its parent.

| Key | Action |
| --- | --- |
| `↑` / `↓` or `k` / `j` | Move the selection |
| `Page Up` / `Page Down`, `Home` / `End` | Jump through the listing |
| `Enter` | Enter a directory or show the selected file's actions |
| `←`, `Backspace`, or `h` | Go to the parent directory |
| `/` | Filter names; `Enter` applies, `Esc` clears |
| `f` | Find files recursively under the current folder; type a name and press `Enter` |
| `v` | Preview the selected file without opening another application |
| `p` | Pick the selected file or directory |
| `.` / `r` | Toggle hidden entries / refresh the listing |
| `?` | Show the keyboard guide |
| `q` / `Ctrl+C` | Exit without picking a path |

Picking prints the absolute path after the browser restores the terminal. For shell workflows, `--pick-to FILE` writes the selection to a new UTF-8 file instead; it refuses to overwrite an existing file. Quitting without a selection creates no file. `browse` needs interactive stdin and stdout; keep it out of pipelines and use `search` for piped results.

**File actions:** press `Enter` on a file for **Open with…** (`o`), **Reveal in folder** (`g`), **Pick path** (`p`), or **Preview text** (`v`). Open with starts with apps Windows recommends for the extension. Type an app or executable name to fuzzy-search those apps, Windows App Paths registrations, and `.exe` files in local, absolute `PATH` directories. For example, `Z` or `Zd` can find `Zed.exe` even for a file type Zed hasn't registered. `[program]` results may not support the file type. The selected executable's absolute path appears below the list when available. Use arrows to select, `Enter` to open, or `Esc` to go back. Bloodhound leaves default associations alone. The chosen app may open its own window. Native executable and shell-link files cannot be opened as documents.

On macOS, Open with offers the default macOS app through `/usr/bin/open`. On Linux, it offers the default desktop app when `xdg-open` is installed. On both, typing searches executable programs in absolute `PATH` directories. The default desktop option requires a graphical session; browsing, previewing, and search also work in an ordinary terminal without one.

**Recursive find:** `f` searches below the current folder using ASCII-insensitive substring matching. Start directly in this view with `browse --find QUERY [ROOT]`. Exact filenames come first, then exact stems, prefixes, and other substring matches. Shallower files win ties within each group, followed by name and path. A background worker scans the tree and keeps the best 200 results in memory, so a strong match near the end of the scan can still rank first. Use `/` to edit the query, `g` to reveal a file, and `Esc` to return to browsing and cancel the scan. Cancellation may wait for the current filesystem call. `.git` directories are always pruned in this view.

**Preview:** `v` shows file size, UTC modification time, and up to the first 32 KiB (plus up to three bytes to finish a UTF-8 character) or 240 lines. Long lines are clipped and terminal control characters are escaped before display. Binary and non-UTF-8 files show a message. Use arrows, `j`/`k`, or page keys to scroll, `Enter` for file actions, and `Esc` to go back. Preview is read-only and does not follow a link at the selected file.

For example, to pick a directory and change to it in the current PowerShell session:

```powershell
$selection = Join-Path ([IO.Path]::GetTempPath()) "bloodhound-$([guid]::NewGuid()).txt"
try {
    hound browse --pick-to $selection .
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

```powershell
# Names containing "report" under a specified root
hound search report 'C:\Work'

# An exact, case-sensitive filename
hound search --exact --case-sensitive README.md .

# Files beneath paths containing "src/", with either extension
hound search -p --files -e blood -e md 'src/' 'C:\Work'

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

## Architecture and development

| Path | Responsibility |
| --- | --- |
| [`src/main.blood`](src/main.blood) | Entry point and host service wiring |
| [`src/cli/`](src/cli/) | Typed argument parsing, search output, and CLI tests |
| [`src/browser/`](src/browser/) | Directory navigation, terminal UI, bounded result ranking, file preview, and browser tests |
| [`src/search/`](src/search/) | Query matching, entry filters, filesystem traversal, and matching tests |
| [`src/platform/`](src/platform/) | Desktop openers and executable discovery |
| [`src/benchmark/`](src/benchmark/) | Reproducible filesystem search benchmark |
| [`packaging/`](packaging/) | Desktop release packaging and Windows installer |

The recursive picker runs on one scoped worker and ignores superseded results. The app picker queries Windows Shell associations on demand and invokes the exact registered handler the user selects. The browser keeps its state and remains in the terminal.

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

Next: measure ranked picking on representative Windows projects and improve navigation across large workspaces. Later milestones cover metadata, persistent incremental indexing and live updates, then full-text, developer, and document search.

## License

A license has not yet been selected.
