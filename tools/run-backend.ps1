#requires -Version 5.1
<#
  一键起后端（Spring Boot + MySQL），给本地联调用。
  用法：
    powershell -ExecutionPolicy Bypass -File tools\run-backend.ps1
    powershell -ExecutionPolicy Bypass -File tools\run-backend.ps1 -Init      # 首次：建表 + 灌数据
    powershell -ExecutionPolicy Bypass -File tools\run-backend.ps1 -Check     # 只看环境是否就绪

  前提：JDK 25、Maven 3.9+、MySQL 8 已装；dandanyun 库已建。
  数据库连接可用参数或环境变量覆盖：
    -DbPassword 你的密码   /   $env:DB_PASSWORD
#>
param(
    [switch]$Init,
    [switch]$Check,
    [string]$DbUrl = 'jdbc:mysql://127.0.0.1:3306/dandanyun?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true&useSSL=false',
    [string]$DbUser = 'root',
    [string]$DbPassword = ''
)

$ErrorActionPreference = 'Stop'
$backend = Join-Path (Split-Path $PSScriptRoot -Parent) 'backend'
$jar = Join-Path $backend 'target\dandanyun-server-0.0.1-SNAPSHOT.jar'

function Find-Jdk {
    if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME 'bin\java.exe'))) { return $env:JAVA_HOME }
    # 便携版 JDK 优先（下载到 .tools 的那种）
    $local = Get-ChildItem 'C:\Users\LTQ\work\.tools' -Directory -Filter 'jdk-*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($local) { return $local.FullName }
    $javaCmd = Get-Command java -ErrorAction SilentlyContinue
    if ($javaCmd) { return (Split-Path (Split-Path $javaCmd.Source -Parent) -Parent) }
    return $null
}

function Find-Mvn {
    $mvnCmd = Get-Command mvn -ErrorAction SilentlyContinue
    if ($mvnCmd) { return $mvnCmd.Source }
    $local = Get-ChildItem 'C:\Users\LTQ\work\.tools' -Directory -Filter 'apache-maven-*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($local) { return (Join-Path $local.FullName 'bin\mvn.cmd') }
    return $null
}

$jdk = Find-Jdk
$mvn = Find-Mvn
$env:JAVA_HOME = $jdk
if ($jdk) { $env:PATH = (Join-Path $jdk 'bin') + ';' + (Split-Path $mvn -Parent) + ';' + $env:PATH }

Write-Host ("JDK  : " + ($(if ($jdk) { $jdk } else { '未找到（需要 JDK 25）' })))
Write-Host ("Maven: " + ($(if ($mvn) { $mvn } else { '未找到（需要 Maven 3.9+）' })))
Write-Host ("jar  : " + ($(if (Test-Path $jar) { $jar } else { '尚未构建' })))
if ($jdk) {
    # java -version 是往 stderr 输出的，在 $ErrorActionPreference='Stop' 下会被当成异常，这里单独兜住
    try {
        $ver = & (Join-Path $jdk 'bin\java.exe') -version 2>&1 | Select-Object -First 1
        Write-Host ("java : " + $ver)
    } catch {
        Write-Host 'java : 版本读取被跳过（不影响启动）'
    }
}

if ($Check) { return }
if (-not $jdk) { throw '请先安装 JDK 25，或设置 JAVA_HOME' }

if (-not (Test-Path $jar)) {
    if (-not $mvn) { throw '没有 jar 也没有 Maven，无法构建' }
    Write-Host '开始构建（首次会下载依赖，约 1~3 分钟）...'
    Push-Location $backend
    & $mvn -B -DskipTests package
    Pop-Location
    if (-not (Test-Path $jar)) { throw '构建失败，请看上面的 Maven 输出' }
}

if (-not $DbPassword) { $DbPassword = $env:DB_PASSWORD }
$env:DB_URL = $DbUrl
$env:DB_USERNAME = $DbUser
$env:DB_PASSWORD = $DbPassword
$env:DB_INIT_MODE = $(if ($Init) { 'always' } else { 'never' })

Write-Host ("DB   : " + $DbUrl)
Write-Host ("初始化: " + $env:DB_INIT_MODE + $(if ($Init) { '（首次会建表并灌演示数据）' } else { '' }))
Write-Host '启动后端 → http://127.0.0.1:8080/health'

Push-Location $backend
& (Join-Path $jdk 'bin\java.exe') -jar $jar
Pop-Location
