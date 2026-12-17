# SPDX-License-Identifier: Apache-2.0
# Validate concrete PE machine types without an external toolchain.
function Assert-BkPEMachine {
    param(
        [Parameter(Mandatory=$true)][string]$Path,
        [ValidateSet('x86_64','i686','aarch64')][string]$Architecture
    )
    $machine = @{ x86_64 = 0x8664; i686 = 0x014c; aarch64 = 0xaa64 }[$Architecture]
    $stream = [IO.File]::OpenRead($Path)
    try {
        $reader = [IO.BinaryReader]::new($stream)
        try {
            if ($stream.Length -lt 64 -or $reader.ReadUInt16() -ne 0x5a4d) { throw "Not an MZ image: $Path" }
            $stream.Position = 0x3c
            $offset = $reader.ReadUInt32()
            if ($offset -lt 64 -or $offset -gt ($stream.Length - 24)) { throw "Invalid PE offset: $Path" }
            $stream.Position = $offset
            if ($reader.ReadUInt32() -ne 0x00004550 -or $reader.ReadUInt16() -ne $machine) {
                throw "Expected $Architecture PE image: $Path"
            }
        } finally { $reader.Dispose() }
    } finally { $stream.Dispose() }
}
