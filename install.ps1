[CmdletBinding()]
param(
    [string]$Repo = 'houmu05/Lazer',
    [string]$Branch = '',
    [string]$GitUserName = '',
    [string]$GitUserEmail = '',
    [switch]$NoPush
)

$ErrorActionPreference = 'Stop'
$SourceDir = $PSScriptRoot

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw '未找到 git，请先安装 Git for Windows。'
}

$cloneDir = Join-Path $env:TEMP ("lazer-builder-" + [guid]::NewGuid().ToString('N'))
Write-Host "克隆 https://github.com/$Repo.git 到 $cloneDir"
git clone "https://github.com/$Repo.git" $cloneDir
if ($LASTEXITCODE -ne 0) { throw "git clone 失败：$Repo" }

Push-Location $cloneDir
try {
    # 没有全局 git 身份时，只给这个仓库配置作者，不动用户的全局设置。
    $configuredName = (git config user.name 2>$null)
    $configuredEmail = (git config user.email 2>$null)
    if (-not $configuredName) {
        if (-not $GitUserName) { $GitUserName = ($Repo -split '/')[0] }
        git config user.name $GitUserName
        Write-Host "已设置仓库级 git user.name=$GitUserName"
    }
    if (-not $configuredEmail) {
        if (-not $GitUserEmail) { $GitUserEmail = "$(($Repo -split '/')[0])@users.noreply.github.com" }
        git config user.email $GitUserEmail
        Write-Host "已设置仓库级 git user.email=$GitUserEmail"
    }

    if (-not $Branch) {
        $Branch = (git rev-parse --abbrev-ref HEAD 2>$null).Trim()
        if (-not $Branch -or $Branch -eq 'HEAD') { $Branch = 'main' }
    }
    Write-Host "目标分支：$Branch"

    New-Item -ItemType Directory -Force -Path '.github\workflows' | Out-Null
    New-Item -ItemType Directory -Force -Path 'packaging\windows' | Out-Null

    Copy-Item -LiteralPath (Join-Path $SourceDir '.github\workflows\upstream-build.yml') `
        -Destination '.github\workflows\upstream-build.yml' -Force
    Copy-Item -LiteralPath (Join-Path $SourceDir 'packaging\windows\Lazer.iss') `
        -Destination 'packaging\windows\Lazer.iss' -Force

    git add '.github/workflows/upstream-build.yml' 'packaging/windows/Lazer.iss'
    git diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host '文件没有变化，无需提交。'
    }
    else {
        git commit -m 'ci: 从上游自动构建 Lazer'
        if ($LASTEXITCODE -ne 0) { throw 'git commit 失败：检查 git 身份配置' }
    }

    if ($NoPush) {
        Write-Host "已写入 $cloneDir（未推送）。"
    }
    else {
        git push origin "HEAD:$Branch"
        if ($LASTEXITCODE -ne 0) { throw 'git push 失败：检查 GitHub 登录与仓库写权限' }
        Write-Host ''
        Write-Host "已推送。打开 https://github.com/$Repo/actions 手动运行一次「上游镜像构建」。"
    }
}
finally {
    Pop-Location
}
