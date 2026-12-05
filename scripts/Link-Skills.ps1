<#
.SYNOPSIS
  skills/<분류>/<스킬명>/ 폴더마다 Claude Code와 Codex의 스킬 폴더에 <스킬명> junction을 만들고,
  이 저장소를 가리키는 낡은 링크를 정리한다.
.DESCRIPTION
  기본 연결 대상: ~/.claude/skills, $CODEX_HOME/skills (CODEX_HOME이 없으면 ~/.codex/skills).
  도구의 홈 폴더(~/.claude, ~/.codex)가 없으면 그 도구는 건너뛴다.
.EXAMPLE
  .\scripts\Link-Skills.ps1           # 연결
  .\scripts\Link-Skills.ps1 -WhatIf   # 바꿀 내용만 보기
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string[]]$Destination
)
$ErrorActionPreference = 'Stop'

$repo       = Split-Path -Parent $PSScriptRoot
$skillsRoot = Join-Path $repo 'skills'
# 앱이 관리하는 폴더: Claude(synced, .trash), Codex(.system)
$reserved   = @('synced', '.trash', '.system')
$warnings   = 0

function Write-Warn([string]$msg) { $script:warnings++; Write-Host "경고: $msg" -ForegroundColor Yellow }
function Get-NormPath([string]$p) { [IO.Path]::GetFullPath($p).TrimEnd('\') }

if (-not $Destination) {
    $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE '.codex' }
    $Destination = @()
    foreach ($toolHome in @((Join-Path $env:USERPROFILE '.claude'), $codexHome)) {
        if (Test-Path -LiteralPath $toolHome) { $Destination += (Join-Path $toolHome 'skills') }
        else { Write-Host "건너뜀: $toolHome 없음" }
    }
}

# 1. 저장소의 스킬 목록과 검사
$skills = @{}
if (Test-Path -LiteralPath $skillsRoot) {
    foreach ($file in Get-ChildItem -LiteralPath $skillsRoot -Recurse -Filter 'SKILL.md' -File) {
        $dir = $file.Directory
        $rel = $dir.FullName.Substring($skillsRoot.Length).Trim('\')
        $name = $dir.Name
        $parts = $rel -split '\\'
        if ($parts.Count -ne 2) {
            # 스킬 안의 references/ 등에 든 SKILL.md는 스킬이 아니므로 조용히 건너뛴다
            $inSkill = $parts.Count -gt 2 -and (Test-Path -LiteralPath (Join-Path $skillsRoot "$($parts[0])\$($parts[1])\SKILL.md"))
            if (-not $inSkill) { Write-Warn "skills\$rel : skills\<분류>\<스킬명>\ 깊이가 아니라 건너뜀" }
            continue
        }
        $bytes = [IO.File]::ReadAllBytes($file.FullName)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            # Codex는 BOM이 있으면 frontmatter를 못 읽고 스킬을 조용히 무시한다 (Claude Code는 읽음)
            Write-Warn "skills\$rel\SKILL.md : UTF-8 BOM이 있어 Codex가 무시함. BOM 없는 UTF-8로 저장"
        }
        $text = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8)
        if ($text -notmatch '(?s)^﻿?---\r?\n(.*?)\r?\n---') { Write-Warn "skills\$rel : frontmatter(---) 없음"; continue }
        $fm = $Matches[1]
        $fmName = if ($fm -match '(?m)^name:\s*(.+?)\s*$') { $Matches[1].Trim('"', "'") } else { '' }
        if ($name -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') { Write-Warn "skills\$rel : 폴더 이름은 소문자·숫자·'-'만"; continue }
        if ($fmName -ne $name) { Write-Warn "skills\$rel : name '$fmName'이 폴더 이름과 다름"; continue }
        if ($fm -notmatch '(?m)^description:\s*\S') { Write-Warn "skills\$rel : description 없음"; continue }
        if ($reserved -contains $name) { Write-Warn "skills\$rel : '$name'은 예약된 이름"; continue }
        if ($skills.ContainsKey($name)) { Write-Warn "skills\$rel : 스킬명 '$name' 중복 ($($skills[$name]))"; continue }
        $skills[$name] = Get-NormPath $dir.FullName
    }
}

$repoSkillsPrefix = (Get-NormPath $skillsRoot) + '\'

# 2. 대상 폴더마다 정리 후 연결
foreach ($dest in $Destination) {
    $created = 0; $kept = 0; $removed = 0

    if (-not (Test-Path -LiteralPath $dest)) {
        if ($PSCmdlet.ShouldProcess($dest, '폴더 만들기')) { New-Item -ItemType Directory -Path $dest | Out-Null }
    }

    # 낡은 링크: 이 저장소를 가리키는데 원본이 없거나 위치가 바뀐 것
    if (Test-Path -LiteralPath $dest) {
        foreach ($item in Get-ChildItem -LiteralPath $dest -Force -Directory) {
            if ($reserved -contains $item.Name) { continue }
            if ($item.LinkType -notin @('Junction', 'SymbolicLink')) { continue }
            $target = Get-NormPath (@($item.Target)[0])
            if (-not $target.StartsWith($repoSkillsPrefix, [StringComparison]::OrdinalIgnoreCase)) { continue }
            $want = $skills[$item.Name]
            if ($want -and $want -ieq $target) { continue }
            if ($PSCmdlet.ShouldProcess($item.FullName, '낡은 링크 삭제')) {
                [IO.Directory]::Delete($item.FullName, $false)   # 링크만 지운다 (원본 내용은 건드리지 않음)
                Write-Host "삭제: $($item.FullName)"
            }
            $removed++
        }
    }

    foreach ($name in ($skills.Keys | Sort-Object)) {
        $link = Join-Path $dest $name
        $source = $skills[$name]
        $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
        if ($existing) {
            if ($existing.LinkType -in @('Junction', 'SymbolicLink') -and (Get-NormPath (@($existing.Target)[0])) -ieq $source) { $kept++; continue }
            Write-Warn "$link 이(가) 이미 있음 (이 저장소의 링크가 아님). 직접 확인 후 지우고 다시 실행"
            continue
        }
        if ($PSCmdlet.ShouldProcess($link, "junction -> $source")) {
            New-Item -ItemType Junction -Path $link -Target $source | Out-Null
            Write-Host "연결: $link"
        }
        $created++
    }

    Write-Host ("{0}: 새로 연결 {1}, 유지 {2}, 낡은 링크 삭제 {3}" -f $dest, $created, $kept, $removed)
}

Write-Host ("스킬 {0}개, 경고 {1}" -f $skills.Count, $warnings)
if ($warnings -gt 0) { exit 1 } else { exit 0 }
