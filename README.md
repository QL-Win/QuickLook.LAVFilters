# QuickLook.LAVFilters

This is a part of the QuickLook program.

This package uses the x64 and x86 binaries from [LAV Filters releases](https://github.com/Nevcairiel/LAVFilters/releases).

LAV Filters Nightly Build from https://files.1f0.de/lavf/nightly/

LAV Filters - ffmpeg based DirectShow Splitter and Decoders

LAV Filters are a set of DirectShow filters based on the libavformat and libavcodec libraries
from the ffmpeg project, which will allow you to play virtually any format in a DirectShow player.

The filters are still under development, so not every feature is finished, or every format supported.

# Package Reference

Starting with 0.83.0, add one entry to an `ItemGroup` in your SDK-style project to copy all x64 filters and their dependencies on build and publish.

```xml
<PackageReference Include="QuickLook.LAVFilters" Version="0.83.0" LAVFiltersArchitecture="x64" />
```

Use `x86` for 32-bit processes or `both` for AnyCPU applications that can run either way. Files go into `LAVFilters-x64\` and/or `LAVFilters-x86\` under the output directory. This setting only selects files. It does not change your project's platform target.

Remove the old per-file `Content` entries when enabling automatic copying. Omit `LAVFiltersArchitecture` to manage copying yourself.

## Paths in MSBuild

Both properties are available in your project after restore, even if automatic copying is off. Each points to the installed package version and includes the trailing separator.

| Property | Directory relative to the package root |
| --- | --- |
| `$(LAVFiltersX64Dir)` | `build\LAVFilters-x64\` |
| `$(LAVFiltersX86Dir)` | `build\LAVFilters-x86\` |

For example, use `$(LAVFiltersX64Dir)LAVVideo.ax` in a custom build target.

## Paths in C#

The included source generator (Roslyn 4.3.1 or later) adds an internal class to your project.

```csharp
using QuickLook.LAVFilters;

string directory = LAVFiltersPaths.Current;
string splitter = System.IO.Path.Combine(directory, "LAVSplitter.ax");
```

`X64` and `X86` give the corresponding directories beside the consuming assembly, with a trailing separator. `Current` selects one by process bitness. These paths only contain files for the architectures you copied.

For local tools that need the NuGet cache itself, set `<LAVFiltersExposePackagePaths>true</LAVFiltersExposePackagePaths>` in a `PropertyGroup`. This also generates `LAVFiltersPaths.PackageX64` and `LAVFiltersPaths.PackageX86`. Enabling this embeds absolute build-machine paths in the assembly. Use the runtime paths for deployed applications.

Compiling
=============================

Compiling is pretty straightforward using VS2019 (included project files).
Older versions of Visual Studio are not officially supported, but may still work.

It does, however, require that you build your own ffmpeg and libbluray.
You need to place the full ffmpeg package in a directory called "ffmpeg" in the
main source directory (the directory this file was in). There are scripts to
build a proper ffmpeg included.

I recommend using my fork of ffmpeg, as it includes additional patches for
media compatibility:
https://gitea.1f0.de/LAV/FFmpeg

libbluray is compiled with the MSVC project files, however, a specially modified
version of libbluray is required. Similar to ffmpeg, just place the full tree
inside the "libbluray" directory in the main directory.

You can get the modified version here:
https://gitea.1f0.de/LAV/libbluray

Feedback
=============================
GitHub Project: https://github.com/Nevcairiel/LAVFilters
Doom9: https://forum.doom9.org/showthread.php?t=156191
