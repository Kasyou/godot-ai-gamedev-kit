param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("create", "list", "remove")]
    [string]$Action,

    [string]$Branch = "",

    [string]$BaseBranch = "main",

    [switch]$SeedCache
)

# Generic Godot 4 git worktree helper.
# Creates sibling worktrees at "<parent>/<repo_name>_worktrees/<branch_slug>"
# with optional independent physical copy of ".godot/imported/" (never symlinks).

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$repoName = Split-Path $repoRoot -Leaf
$wtBase = Join-Path (Split-Path $repoRoot -Parent) "${repoName}_worktrees"

function Get-SafeSlug([string]$name) {
    $slug = $name -replace '[\\/:\*\?"<>\| ]', '-'
    $slug = $slug -replace '-+', '-'
    return $slug.Trim('-')
}

if ($Action -eq "list") {
    Push-Location $repoRoot
    try {
        git worktree list
    } finally {
        Pop-Location
    }
    exit 0
}

if ([string]::IsNullOrWhiteSpace($Branch)) {
    throw "Parameter -Branch is required for action '$Action'."
}

$slug = Get-SafeSlug $Branch
$wtPath = Join-Path $wtBase $slug

if ($Action -eq "create") {
    if ($SeedCache) {
        $godotProcs = Get-Process *godot* -ErrorAction SilentlyContinue
        if ($godotProcs) {
            throw "Godot process is currently running. Close Godot Editor/CLI before using -SeedCache."
        }
    }

    if (Test-Path $wtPath) {
        throw "Worktree path already exists: $wtPath"
    }

    New-Item -ItemType Directory -Force -Path $wtBase | Out-Null

    Push-Location $repoRoot
    try {
        $branchExists = git branch --list $Branch
        if ($branchExists) {
            git worktree add $wtPath $Branch
        } else {
            git worktree add $wtPath -b $Branch $BaseBranch
        }
        if ($LASTEXITCODE -ne 0) {
            throw "git worktree add failed with exit code $LASTEXITCODE"
        }
    } finally {
        Pop-Location
    }

    if ($SeedCache) {
        $srcImported = Join-Path $repoRoot ".godot\imported"
        $dstGodot = Join-Path $wtPath ".godot"
        $dstImported = Join-Path $dstGodot "imported"
        if (Test-Path $srcImported) {
            New-Item -ItemType Directory -Force -Path $dstGodot | Out-Null
            Write-Host "Seeding independent .godot/imported cache to $dstImported ..."
            robocopy $srcImported $dstImported /MIR /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
            if ($LASTEXITCODE -ge 8) {
                throw "robocopy failed with exit code $LASTEXITCODE"
            }
            Write-Host "Independent cache seeded successfully."
        } else {
            Write-Warning "Source cache not found: $srcImported (skipped seeding)."
        }
    }

    Write-Host "Worktree ready:"
    Write-Host "  Branch : $Branch"
    Write-Host "  Path   : $wtPath"
    exit 0
}

if ($Action -eq "remove") {
    if (-not (Test-Path $wtPath)) {
        throw "Worktree path not found: $wtPath"
    }

    Push-Location $wtPath
    try {
        $dirty = git status --porcelain
        if ($dirty) {
            throw "Worktree has uncommitted changes at $wtPath. Commit or discard them before removal."
        }
    } finally {
        Pop-Location
    }

    Push-Location $repoRoot
    try {
        git worktree remove $wtPath
        if ($LASTEXITCODE -ne 0) {
            throw "git worktree remove failed with exit code $LASTEXITCODE"
        }
    } finally {
        Pop-Location
    }

    Write-Host "Removed worktree: $wtPath (branch '$Branch' kept safely)."
    exit 0
}
