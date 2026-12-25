# Bloodhound

Bloodhound is a local-first search engine written in [Blood](https://blood-lang.org/). Its goal is to find local files, content, and developer information quickly with low memory use and no network service.

Bloodhound currently runs on Windows x86-64. `search` is a scriptable filesystem search, and `browse` is a keyboard-first terminal explorer. Both read directory entries on demand. They don't index the drive, read file contents, or send paths over the network.

## Build and run on Windows

Use Windows 11 x86-64, PowerShell, [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23), and the native toolchain from the [Blood Windows guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md): Clang 16 or newer, `lld-link`, MSVC C++ tools, and the Windows SDK. Blood's Windows support is experimental; this milestone was verified with LLVM 23.1.7. The manifest pins the Blood version.

From the checkout root:

```powershell
blood --version
blood pkg fetch
blood build -o build/bloodhound.exe
.\build\bloodhound.exe --help
.\build\bloodhound.exe browse .
.\build\bloodhound.exe search --files --extension blood --exclude-dir build .blood .
```

## Browse interactively

```powershell
.\build\bloodhound.exe browse 'C:\Work'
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
| `p` | Pick the selected file or directory |
| `.` / `r` | Toggle hidden entries / refresh the listing |
| `q` / `Ctrl+C` | Exit without picking a path |

Picking prints the absolute path after the browser restores the terminal. For shell workflows, `--pick-to FILE` writes the selection to a new UTF-8 file instead; it refuses to overwrite an existing file. Quitting without a selection creates no file. `browse` needs interactive stdin and stdout; keep it out of pipelines and use `search` for piped results.

**File actions:** press `Enter` on a file, then choose **Open with…** (`o`), **Reveal in folder** (`g`), or **Pick path** (`p`). Open with hands the exact file path to Windows' own app chooser, which presents registered apps based on the file type. It requires a Windows desktop session. Bloodhound does not set a default app and does not launch a file until you explicitly request the chooser and select an app there. Native executable and shell-link file types are excluded from the chooser. The selected application may have its own behavior and privacy settings.

**Recursive find:** `f` searches filenames beneath the current folder using the same ASCII-insensitive substring matching as `search`. The browser stays usable while a worker scans. Results are capped at 200; use `/` to edit and submit a narrower query, `g` to reveal the highlighted file, and `Esc` to go back and cancel the scan. Cancellation is cooperative and can wait for the current filesystem call to finish. `.git` directories are pruned even when hidden entries are enabled.

For example, to pick a directory and change to it in the current PowerShell session, run this from the checkout root:

```powershell
$selection = Join-Path ([IO.Path]::GetTempPath()) "bloodhound-$([guid]::NewGuid()).txt"
try {
    .\build\bloodhound.exe browse --pick-to $selection .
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
bloodhound search [OPTIONS] QUERY [ROOT]
```

`ROOT` defaults to the current directory. The default query is a literal substring of a filename or directory name, ignoring ASCII case. `--full-path` searches the absolute path instead and accepts `/` or `\` in the query on Windows. Non-ASCII characters are matched literally. `--fuzzy` matches characters in order with gaps; it doesn't score or rank results.

```powershell
# Names containing "report" under a specified root
.\build\bloodhound.exe search report 'C:\Work'

# An exact, case-sensitive filename
.\build\bloodhound.exe search --exact --case-sensitive README.md .

# Files beneath paths containing "src/", with either extension
.\build\bloodhound.exe search -p --files -e blood -e md 'src/' 'C:\Work'

# Prune directories by name, skip logs, and stop after 20 matches
.\build\bloodhound.exe search --exclude-dir node_modules --exclude-dir build `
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
| [`src/browser/`](src/browser/) | Directory navigation, terminal rendering, recursive picker, and browser tests |
| [`src/search/`](src/search/) | Query matching, entry filters, filesystem traversal, and matching tests |
| [`src/platform/`](src/platform/) | Windows shell app chooser integration |
| [`src/benchmark/`](src/benchmark/) | Reproducible filesystem search benchmark |

The recursive picker runs on one scoped worker and ignores superseded results. The console is restored before opening the Windows app chooser, and the browser resumes when Windows returns control.

The search engine walks through `std.sys.Fs` and streams matches and diagnostics. It uses a directory worklist instead of recursive calls; its memory depends on pending directories and the current listing rather than the number of matches. A single very wide directory still requires a full listing. Browsing and search are not snapshots: concurrent changes can affect what they see.

```powershell
blood test
blood test --release
blood check
blood lint
```

## Benchmark

```powershell
blood build bloodhound.benchmark.main -o build/bloodhound-bench.exe
.\build\bloodhound-bench.exe
```

The Blood harness creates temporary trees with 100, 2,000, and 20,000 empty files, 100 files per subdirectory. It checks file, directory, and match counts, uses one warm-up and seven timed runs per case, and prints CSV with min/median/max time. Timings include path resolution, enumeration, and matching. They exclude fixture creation, process startup, and terminal result output. Peak RSS, when available, covers the whole benchmark process including fixture creation.

Measured on Windows 11 x86-64 (Ryzen 7 7800X3D, Blood 0.0.23, LLVM 23.1.7). Median milliseconds from one run:

| Files | Matches per hit query | Case-sensitive hit | Case-sensitive miss | Case-insensitive hit | Case-insensitive miss |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 10 | 0.316 | 0.318 | 0.310 | 0.309 |
| 2,000 | 200 | 1.492 | 1.475 | 1.485 | 1.465 |
| 20,000 | 2,000 | 15.779 | 16.198 | 15.832 | 15.433 |

Peak benchmark-process RSS was 5.29 MiB. These are warm, synthetic filesystem measurements.

## Roadmap

Next: measure the recursive picker on representative Windows project trees and improve relevance so an exact filename surfaces early in large result sets. Later milestones cover metadata, persistent incremental indexing and live updates, then full-text, developer, and document search.

## License

A license has not yet been selected.
