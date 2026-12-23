# Run only in the fresh workspace of the dedicated Windows job.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$src = (Resolve-Path src).Path
$build = Join-Path $PWD 'build'
$logs = (Resolve-Path logs).Path
$sha = $env:REVISION
if ($sha -cnotmatch '\A[0-9a-f]{40}\z') { throw 'Missing revision' }
function Assert-CleanCheckout {
    if ((git -C $src rev-parse HEAD) -cne $sha) { throw 'Source revision changed' }
    if (git -C $src status --porcelain --untracked-files=all) { throw 'Source checkout is dirty' }
}
function Assert-BuildPaths {
    $cache = Get-Content "$build/CMakeCache.txt"
    foreach ($pair in "CMAKE_HOME_DIRECTORY:INTERNAL=$src","CMAKE_CACHEFILE_DIR:INTERNAL=$build",'USE_SCCACHE:BOOL=OFF') {
        if ($cache -notcontains $pair.Replace('\','/')) { throw "Unexpected cache entry for $pair" }
    }
    $commands = Get-Content -Raw "$build/compile_commands.json" | ConvertFrom-Json
    if (!$commands) { throw 'Missing compile commands' }
    foreach ($cmd in $commands) {
        $path = [IO.Path]::GetFullPath($cmd.file, $cmd.directory)
        if (!$path.StartsWith("$src\", 'OrdinalIgnoreCase') -and !$path.StartsWith("$build\", 'OrdinalIgnoreCase')) {
            throw "Foreign compilation source $path"
        }
    }
}
Assert-CleanCheckout
if (Test-Path -LiteralPath $build) { throw 'Build directory must be new' }
if ($env:VSCMD_ARG_TGT_ARCH -ne 'x86') { throw 'Expected an x86 toolchain' }
$env:CL = $env:LINK = $env:_LINK_ = ''
$env:_CL_ = '/wd4127'
$env:TEMP = $env:TMP = (New-Item -ItemType Directory 'compile-tmp').FullName
$options = @(
    '-G','Ninja','-DApplications=JA2;JA2UB','-DJA2_TESTS=ON','-DBUILD_VFSTREE=OFF',
    '-DCMAKE_BUILD_TYPE=Release','-DCMAKE_C_COMPILER=cl','-DCMAKE_CXX_COMPILER=cl',
    '-DCMAKE_TRY_COMPILE_CONFIGURATION=Release','-DCMAKE_EXPORT_COMPILE_COMMANDS=ON',
    '-DCMAKE_POLICY_DEFAULT_CMP0141=NEW','-DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=Embedded',
    '-DUSE_SCCACHE=OFF',"-DCMAKE_RUNTIME_OUTPUT_DIRECTORY=$build/bin",
    "-DGIT_SHA=$($sha.Substring(0,9))","-DGAME_BUILD_INFORMATION=Verification $sha"
)
cmake -S $src -B $build @options 2>&1 | Tee-Object "$logs/configure.log"
Assert-BuildPaths
cmake --build $build --parallel 4 --target JA2 JA2UB ja2_tests 2>&1 | Tee-Object "$logs/build.log"
ctest --test-dir $build --output-on-failure --no-tests=error --output-junit "$logs/results.xml" 2>&1 | Tee-Object "$logs/ctest.log"
# CTest's human-readable summary varies between releases.
[xml]$report = Get-Content -Raw -LiteralPath "$logs/results.xml"
$count = $report.SelectNodes('//testcase').Count
if (!$count -or $report.SelectSingleNode('//failure | //error | //skipped')) {
    throw 'Expected a nonempty JUnit report with every test passing'
}
Get-FileHash "$build/bin/JA2.exe","$build/bin/JA2UB.exe","$build/tests/ja2_tests.exe" |
    Select-Object Algorithm,Hash,Path | ConvertTo-Json | Set-Content "$logs/hashes.json"
Assert-BuildPaths
Assert-CleanCheckout
"JA2 and JA2UB built from $sha. All $count CTest cases passed. Verified clean checkout and build paths." |
    Tee-Object "$logs/result.txt" >> $env:GITHUB_STEP_SUMMARY
