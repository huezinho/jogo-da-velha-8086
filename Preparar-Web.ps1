# Ferramenta de empacotamento. O programa do jogo continua somente em Assembly.
# Execute novamente depois de montar uma nova versao de JogoDaVelha.com.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
$pastaProjeto = $PSScriptRoot
$executavel = Join-Path $pastaProjeto 'JogoDaVelha.com'
$destinoPacote = Join-Path $pastaProjeto 'jogo.jsdos'
if (-not (Test-Path -LiteralPath $executavel)) { throw 'Monte JogoDaVelha.com primeiro.' }
$configuracao = @'
[sdl]
autolock=false
[dosbox]
machine=vgaonly
memsize=2
[cpu]
core=normal
cycles=fixed 3000
[mixer]
nosound=true
[autoexec]
@echo off
mount c .
c:
VELHA.COM
'@
$arquivoPacote = [System.IO.File]::Open($destinoPacote,[System.IO.FileMode]::Create)
try {
    $pacote = [System.IO.Compression.ZipArchive]::new($arquivoPacote,[System.IO.Compression.ZipArchiveMode]::Create,$true)
    try {
        foreach ($nomeEntrada in @('.jsdos/dosbox.conf','VELHA.COM')) {
            $entrada = $pacote.CreateEntry($nomeEntrada,[System.IO.Compression.CompressionLevel]::Optimal)
            $entrada.LastWriteTime = [DateTimeOffset]::new(2000,1,1,0,0,0,[TimeSpan]::Zero)
            $fluxoEntrada = $entrada.Open()
            try {
                if ($nomeEntrada -eq 'VELHA.COM') { $conteudo = [System.IO.File]::ReadAllBytes($executavel) }
                else { $conteudo = [System.Text.Encoding]::ASCII.GetBytes($configuracao.Replace("`r`n","`n")) }
                $fluxoEntrada.Write($conteudo,0,$conteudo.Length)
            } finally { $fluxoEntrada.Dispose() }
        }
    } finally { $pacote.Dispose() }
} finally { $arquivoPacote.Dispose() }
$versaoPacote = (Get-FileHash -LiteralPath $destinoPacote -Algorithm SHA256).Hash.Substring(0,16).ToLowerInvariant()
$caminhoIntegracao = Join-Path $pastaProjeto 'site.js'
$integracao = [System.IO.File]::ReadAllText($caminhoIntegracao)
$integracao = [regex]::Replace($integracao,'const VERSAO_PACOTE = "[^"]+";',('const VERSAO_PACOTE = "'+$versaoPacote+'";'))
[System.IO.File]::WriteAllText($caminhoIntegracao,$integracao,[System.Text.UTF8Encoding]::new($false))
Write-Output "Pacote web atualizado: $destinoPacote"
