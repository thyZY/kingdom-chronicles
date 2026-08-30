[CmdletBinding()]
param(
	[Parameter(Mandatory = $false)]
	[string]$Script,
	[Parameter(Mandatory = $false)]
	[string]$Scene,
	[Parameter(Mandatory = $false)]
	[string]$ProjectPath = (Join-Path $PSScriptRoot ".."),
	[Parameter(Mandatory = $false)]
	[string]$GodotExe = "D:\Godot_v4.6.3\Godot_v4.6.3-stable_win64_console.exe",
	[Parameter(Mandatory = $false)]
	[int]$QuitAfter = 300,
	[Parameter(Mandatory = $false)]
	[switch]$QuitImmediately,
	[Parameter(Mandatory = $false)]
	[switch]$Editor,
	[Parameter(Mandatory = $false)]
	[switch]$RecoveryMode,
	[Parameter(Mandatory = $false)]
	[string[]]$ExtraArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not [string]::IsNullOrWhiteSpace($Script) -and -not [string]::IsNullOrWhiteSpace($Scene)) {
	throw "Specify only one of -Script or -Scene."
}

$resolvedProjectPath = [IO.Path]::GetFullPath($ProjectPath)
$resolvedGodotExe = [IO.Path]::GetFullPath($GodotExe)
if (-not (Test-Path -LiteralPath $resolvedGodotExe -PathType Leaf)) {
	throw "Pinned Godot executable not found: $resolvedGodotExe"
}
if (-not (Test-Path -LiteralPath $resolvedProjectPath -PathType Container)) {
	throw "Project directory not found: $resolvedProjectPath"
}

$diagnosisDirectory = Join-Path $resolvedProjectPath "reports\godot_runtime_diagnosis"
New-Item -ItemType Directory -Force -Path $diagnosisDirectory | Out-Null
$stamp = Get-Date -Format "yyyyMMdd_HHmmss_fff"
$baseLog = Join-Path $diagnosisDirectory ("runner_{0}" -f $stamp)
$stdoutLog = "$baseLog.stdout.log"
$stderrLog = "$baseLog.stderr.log"
$combinedLog = "$baseLog.combined.log"
$godotLog = "$baseLog.godot.log"

$arguments = [Collections.Generic.List[string]]::new()
$arguments.Add("--headless")
$arguments.Add("--verbose")
if ($Editor) {
	$arguments.Add("--editor")
}
if ($RecoveryMode) {
	$arguments.Add("--recovery-mode")
}
$arguments.Add("--path")
$arguments.Add($resolvedProjectPath)
$arguments.Add("--log-file")
$arguments.Add($godotLog)
if (-not [string]::IsNullOrWhiteSpace($Script)) {
	$arguments.Add("--script")
	$arguments.Add($Script)
}
if (-not [string]::IsNullOrWhiteSpace($Scene)) {
	$arguments.Add($Scene)
}
if ($QuitImmediately) {
	$arguments.Add("--quit")
} else {
	$arguments.Add("--quit-after")
	$arguments.Add([string]$QuitAfter)
}
if ($null -ne $ExtraArgs -and $ExtraArgs.Count -gt 0) {
	$arguments.Add("--")
	foreach ($extraArg in $ExtraArgs) {
		$arguments.Add($extraArg)
	}
}

$commandText = '"{0}" {1}' -f $resolvedGodotExe, (($arguments | ForEach-Object {
		if ($_ -match '[\s"]') { '"' + $_.Replace('"', '\"') + '"' } else { $_ }
	}) -join ' ')
$header = @(
	"RUNNER_START=$([DateTime]::UtcNow.ToString('o'))",
	"GODOT_EXE=$resolvedGodotExe",
	"PROJECT_PATH=$resolvedProjectPath",
	"COMMAND=$commandText"
)
$header | Set-Content -LiteralPath $stdoutLog -Encoding UTF8
$header | Set-Content -LiteralPath $stderrLog -Encoding UTF8

$startInfo = [Diagnostics.ProcessStartInfo]::new()
$startInfo.FileName = $resolvedGodotExe
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
foreach ($argument in $arguments) {
	$startInfo.ArgumentList.Add($argument)
}

$process = [Diagnostics.Process]::new()
$process.StartInfo = $startInfo
if (-not $process.Start()) {
	throw "Failed to start Godot: $resolvedGodotExe"
}
$stdoutTask = $process.StandardOutput.ReadToEndAsync()
$stderrTask = $process.StandardError.ReadToEndAsync()
$process.WaitForExit()
$stdout = $stdoutTask.GetAwaiter().GetResult()
$stderr = $stderrTask.GetAwaiter().GetResult()
$exitCode = $process.ExitCode

$stdout | Add-Content -LiteralPath $stdoutLog -Encoding UTF8
$stderr | Add-Content -LiteralPath $stderrLog -Encoding UTF8
"EXIT_CODE=$exitCode" | Add-Content -LiteralPath $combinedLog -Encoding UTF8
@($header + "EXIT_CODE=$exitCode", "=== STDOUT ===", $stdout, "=== STDERR ===", $stderr) | Set-Content -LiteralPath $combinedLog -Encoding UTF8

Write-Output "GODOT_RUNNER_EXIT=$exitCode"
Write-Output "GODOT_RUNNER_LOG=$combinedLog"
Write-Output "GODOT_ENGINE_LOG=$godotLog"
if ($stdout) { Write-Output $stdout }
if ($stderr) {
	Write-Output "=== GODOT_STDERR ==="
	Write-Output $stderr
}

$signal11 = $exitCode -eq -1073741819 -or $exitCode -eq 3221225477 -or $stdout.Contains("Program crashed with signal 11") -or $stderr.Contains("Program crashed with signal 11")
if ($signal11) {
	Write-Error "GODOT_RUNNER_SIGNAL11=true"
}
exit $exitCode
