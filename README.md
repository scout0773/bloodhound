# Bloodhound

Bloodhound is a local-first search engine written in [Blood](https://blood-lang.org/). Its goal is to find local files, content, and developer information quickly with low memory use and no network service.

The first release milestone is a Windows x86-64 CLI that searches files and directories by name or absolute path. It reads directory entries on demand. There is no persistent index, content search, background process, or application dependency beyond Blood's standard library.

## Build and run on Windows

Use Windows 11 x86-64, PowerShell, [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23), and the native toolchain from the [Blood Windows guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md): Clang 16 or newer, `lld-link`, MSVC C++ tools, and the Windows SDK. Blood's Windows support is experimental; this milestone was verified with LLVM 23.1.7. The manifest pins the Blood version.

From the checkout root:

```powershell
blood --version
blood build -o build/bloodhound.exe
.\build\bloodhound.exe --help
.\build\bloodhound.exe search --help
.\build\bloodhound.exe search --files --extension blood --exclude-dir build .blood .
```

## Usage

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

`main.blood` wires the host services. `cli.blood` parses typed options and renders output. `query.blood` owns matching and entry filters. `search.blood` walks the filesystem through `std.sys.Fs` and streams matches and diagnostics through a sink shared by the CLI and the benchmark. The walk uses a directory worklist instead of recursive calls; its memory depends on the pending directories and current listing rather than the number of matches. A single very wide directory still requires a full listing. Scans are not snapshots: concurrent changes can affect what they see.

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

Next: harden Windows traversal and cancellation, measure startup and representative directory trees, and use those measurements to evaluate streaming enumeration and parallelism. Later milestones cover metadata, persistent incremental indexing and live updates, then full-text, developer, and document search with relevance ranking.

## License

A license has not yet been selected.
