$ErrorActionPreference = 'Stop'
$metadata = ([xml](Get-Content "$PSScriptRoot\Package.nuspec" -Raw)).package.metadata
$testRoot = Join-Path $PSScriptRoot 'obj\nuget-test'
$root = (New-Item -ItemType Directory -Path (Join-Path $testRoot ([guid]::NewGuid()))).FullName

# Isolate the restore cache so a previous build of the same version cannot mask changes.
$package = "$root\packages\$($metadata.id.ToLowerInvariant())\$($metadata.version)\build"
foreach ($case in 'x64', 'x86', 'both', 'manual') {
    $dir = New-Item -ItemType Directory -Path "$root\$case"
    $tfm = if ($case -eq 'x86') { 'net462' } else { 'net8.0-windows' }
    $platform = if ($case -eq 'x86') { 'x86' } else { 'x64' }
    $attribute = if ($case -ne 'manual') { "LAVFiltersArchitecture=`"$case`"" }
    $expose = $case -eq 'both'
    @"
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>$tfm</TargetFramework>
    <PlatformTarget>$platform</PlatformTarget>
    <LAVFiltersExposePackagePaths>$expose</LAVFiltersExposePackagePaths>
    <DefineConstants Condition="'$expose' == 'True'">PACKAGE_PATHS</DefineConstants>
    <Video64>`$(LAVFiltersX64Dir)LAVVideo.ax</Video64>
    <Video86>`$(LAVFiltersX86Dir)LAVVideo.ax</Video86>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="$($metadata.id)" Version="[$($metadata.version)]" $attribute />
  </ItemGroup>
  <Target Name="CheckDirectories" BeforeTargets="PrepareForBuild">
    <Error Condition="!Exists('`$(Video64)') Or !Exists('`$(Video86)')" Text="Missing LAVFilters directory properties" />
  </Target>
</Project>
"@ | Set-Content "$dir\Consumer.csproj"
    @'
using System;
using System.IO;
using QuickLook.LAVFilters;

class Program
{
    static void Main(string[] args)
    {
        var root = AppContext.BaseDirectory;
        if (LAVFiltersPaths.X64 != Path.Combine(root, @"LAVFilters-x64\") ||
            LAVFiltersPaths.X86 != Path.Combine(root, @"LAVFilters-x86\") ||
            LAVFiltersPaths.Current != (IntPtr.Size == 8 ? LAVFiltersPaths.X64 : LAVFiltersPaths.X86))
            throw new Exception("Invalid runtime directories");
#if PACKAGE_PATHS
        if (LAVFiltersPaths.PackageX64 != Path.Combine(args[0], @"LAVFilters-x64\") ||
            LAVFiltersPaths.PackageX86 != Path.Combine(args[0], @"LAVFilters-x86\"))
            throw new Exception("Invalid package directories");
#else
        if (typeof(LAVFiltersPaths).GetField("PackageX64") != null)
            throw new Exception("Package path exposed without opt-in");
#endif
    }
}
'@ | Set-Content "$dir\Program.cs"

    dotnet publish "$dir\Consumer.csproj" -c Release --source $PSScriptRoot "-p:RestorePackagesPath=$root\packages" -p:NuGetAudit=false
    if ($LASTEXITCODE) { throw "Publish failed for $case" }
    $output = "$dir\bin\Release\$tfm"
    foreach ($folder in $output, "$output\publish") {
        foreach ($arch in 'x64', 'x86') {
            $dest = "$folder\LAVFilters-$arch"
            if ($case -notin $arch, 'both') {
                if (Test-Path $dest) { throw "Unexpected directory $dest" }
                continue
            }
            $expected = Get-ChildItem "$PSScriptRoot\..\lib\LAVFilters-$arch" -File | Where-Object Extension -in '.ax', '.dll', '.manifest'
            if (Compare-Object $expected.Name (Get-ChildItem $dest -File -Name)) { throw "Wrong files in $dest" }
        }
    }
    & "$output\publish\Consumer.exe" $package
    if ($LASTEXITCODE) { throw "Path checks failed for $case" }
    Write-Host "$tfm $case passed"
}

# Keep failed builds for inspection.
if ((Split-Path -Parent (Resolve-Path -LiteralPath $root).Path) -eq $testRoot) {
    Remove-Item -LiteralPath $root -Recurse -Force
}
