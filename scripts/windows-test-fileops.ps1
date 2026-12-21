# SPDX-License-Identifier: Apache-2.0
# A native child can still hold an image open briefly after its launcher
# returns. Retry only access denied and sharing violations on test fixtures.
function Invoke-BkTestFileOperation {
    param([string]$Source, [scriptblock]$Operation, [string]$Destination)
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $reported = $false
    while ($true) {
        try {
            & $Operation
            return
        } catch {
            $cause = $_.Exception.GetBaseException()
            $code = $cause.HResult -band 0xffff
            if ($code -notin 5,32 -or $timer.Elapsed.TotalSeconds -ge 15 -or
                ![IO.Directory]::Exists($Source) -or
                ($Destination -and (Test-Path -LiteralPath $Destination))) {
                throw
            }
            if (!$reported) {
                Write-Host "Retrying test file operation on $Source after Windows error $code"
                $reported = $true
            }
            Start-Sleep -Milliseconds 200
        }
    }
}
