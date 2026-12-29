param(
	[ValidateSet("check", "import", "script")]
	[string]$Mode = "check",
	[string]$Script = "",
	[int]$TimeoutSec = 30
)

$ErrorActionPreference = "Stop"
$godotExe = "C:\Godot\Godot_v4.7.2-stable_mono_win64_console.exe"
$projectPath = "c:\Work\pulse\godot"

if (-not (Test-Path $godotExe)) {
	Write-Error "Godot executable not found: $godotExe"
	exit 1
}

$argList = @("--headless", "--path", $projectPath)
switch ($Mode) {
	"script" {
		if ([string]::IsNullOrWhiteSpace($Script)) {
			Write-Error "Mode 'script' requires -Script 'res://...'"
			exit 1
		}
		$argList += @("--check-only", "--script", $Script)
	}
	"import" {
		$argList += @("--import", "--quit")
	}
	default {
		$argList += @("res://tools/verify_dynamic_scripts.tscn")
	}
}

$outFile = [System.IO.Path]::GetTempFileName()
$errFile = [System.IO.Path]::GetTempFileName()

try {
	$proc = Start-Process -FilePath $godotExe -ArgumentList $argList -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
	$null = $proc.Handle

	if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
		try { $proc.Kill() } catch {}
		Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
		Write-Host "GODOT_VERIFY_TIMEOUT: Killed Godot after ${TimeoutSec}s"
		exit 1
	}

	$lines = @()
	if (Test-Path $outFile) { $lines += Get-Content $outFile -ErrorAction SilentlyContinue }
	if (Test-Path $errFile) { $lines += Get-Content $errFile -ErrorAction SilentlyContinue }

	$errPattern = "SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed to instantiate|Cannot call method|Identifier .* not declared"
	$matches = $lines | Select-String -Pattern $errPattern -Context 0,1

	$dynSummary = $lines | Select-String -Pattern "\[VERIFY_DYNAMIC\]" | Select-Object -First 1
	if ($dynSummary) {
		Write-Host $dynSummary.Line
	}

	if ($matches) {
		$matches | ForEach-Object { $_.ToString() }
		exit 1
	}

	if ($proc.ExitCode -ne 0) {
		Write-Host "GODOT_VERIFY_FAIL (mode=$Mode): exit code $($proc.ExitCode)"
		exit $proc.ExitCode
	}

	Write-Host "GODOT_VERIFY_PASS (mode=$Mode): 0 script/parse errors"
	exit 0
}
finally {
	Remove-Item $outFile, $errFile -Force -ErrorAction SilentlyContinue
}
