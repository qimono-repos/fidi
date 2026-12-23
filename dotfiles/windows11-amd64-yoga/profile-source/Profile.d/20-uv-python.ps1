# 20-uv-python.ps1 - Python policy (Windows edition of 20-uv-python.zsh).
#
# * uv must NEVER download its own CPython.
# * uv uses the system interpreter ONLY (a real python.org build, pinned by
#   UV_PYTHON); the WindowsApps MSIX alias is never used for dev.
# * QIMONO_QUANTUM_HOME + qimono-quantum alias mirror the Linux pack.

$env:UV_PYTHON_PREFERENCE = 'only-system'
$env:UV_PYTHON_DOWNLOADS  = 'never'
if ($env:UV_PYTHON -and -not (Test-Path -LiteralPath $env:UV_PYTHON)) {
    Remove-Item Env:UV_PYTHON -ErrorAction SilentlyContinue
    Write-Warning '20-uv-python: UV_PYTHON pointed at a missing file; cleared. Re-pin it to a real python.org build.'
}

$env:QIMONO_QUANTUM_HOME = if ($env:QIMONO_QUANTUM_HOME) { $env:QIMONO_QUANTUM_HOME } else {
    Join-Path $HOME 'quantum'
}
function qimono-quantum {
    if (Test-Path -LiteralPath $env:QIMONO_QUANTUM_HOME) {
        Set-Location -LiteralPath $env:QIMONO_QUANTUM_HOME
    } else {
        Write-Warning "qimono-quantum: workspace does not exist yet: $env:QIMONO_QUANTUM_HOME"
    }
}
Set-Alias -Name qq -Value qimono-quantum -Scope Global
