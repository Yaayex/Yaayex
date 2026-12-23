param(
    [string]$Login = "Yaayex",
    [string]$Token = $env:GH_TOKEN,
    [string]$FromFile = "",
    [string]$OutputDir = ""
)

$ErrorActionPreference = "Stop"

function Get-GitHubUser {
    param(
        [string]$UserLogin,
        [string]$AccessToken
    )

    if ([string]::IsNullOrWhiteSpace($AccessToken)) {
        throw "A GitHub token is required. Set GH_TOKEN or pass -Token, or use -FromFile for local data."
    }

    $query = @'
query ($login: String!) {
  user(login: $login) {
    name
    login
    repositories(first: 100, ownerAffiliations: OWNER, privacy: PUBLIC) {
      totalCount
    }
    contributionsCollection {
      contributionCalendar {
        totalContributions
        weeks {
          contributionDays {
            contributionCount
            date
          }
        }
      }
      totalCommitContributions
      totalPullRequestContributions
    }
  }
}
'@

    $payload = @{
        query = $query
        variables = @{ login = $UserLogin }
    } | ConvertTo-Json -Depth 6 -Compress
    $body = [System.Text.Encoding]::UTF8.GetBytes($payload)
    $headers = @{
        Authorization = "bearer $AccessToken"
        "User-Agent" = "yaayex-profile-metrics"
    }

    $response = Invoke-RestMethod `
        -Uri "https://api.github.com/graphql" `
        -Method Post `
        -Headers $headers `
        -ContentType "application/json; charset=utf-8" `
        -Body $body

    if ($null -ne $response.errors -and @($response.errors).Count -gt 0) {
        $messages = @($response.errors | ForEach-Object { $_.message }) -join "; "
        throw "GitHub GraphQL returned errors: $messages"
    }
    if ($null -eq $response.data -or $null -eq $response.data.user) {
        throw "GitHub GraphQL returned no user for login '$UserLogin'."
    }

    return $response.data.user
}

function Get-ActivePercentile {
    param(
        [int[]]$Values,
        [double]$Percentile
    )

    $rank = [Math]::Ceiling($Percentile * $Values.Length)
    $index = [Math]::Min($Values.Length - 1, [Math]::Max(0, [int]$rank - 1))
    return $Values[$index]
}

function Get-HeatmapThresholds {
    param([object[]]$Weeks)

    $activeCounts = @(
        foreach ($week in $Weeks) {
            foreach ($day in @($week.contributionDays)) {
                $count = [int]$day.contributionCount
                if ($count -gt 0) {
                    $count
                }
            }
        }
    ) | Sort-Object

    if ($activeCounts.Count -eq 0) {
        return @(2, 3, 4)
    }

    $level2 = [Math]::Max(2, (Get-ActivePercentile -Values $activeCounts -Percentile 0.25))
    $level3 = [Math]::Max($level2 + 1, (Get-ActivePercentile -Values $activeCounts -Percentile 0.50))
    $level4 = [Math]::Max($level3 + 1, (Get-ActivePercentile -Values $activeCounts -Percentile 0.75))
    return @($level2, $level3, $level4)
}

function Get-ContributionLevel {
    param(
        [int]$Count,
        [int[]]$Thresholds
    )

    if ($Count -le 0) { return 0 }
    if ($Count -ge $Thresholds[2]) { return 4 }
    if ($Count -ge $Thresholds[1]) { return 3 }
    if ($Count -ge $Thresholds[0]) { return 2 }
    return 1
}

function Escape-Xml {
    param([object]$Value)
    return [System.Security.SecurityElement]::Escape([string]$Value)
}

function Add-SvgLine {
    param(
        [System.Text.StringBuilder]$Builder,
        [AllowEmptyString()][string]$Line = ""
    )

    [void]$Builder.Append($Line)
    [void]$Builder.Append("`n")
}

function New-TelemetrySvg {
    param(
        [object]$User,
        [object[]]$Weeks,
        [int]$Contributions,
        [int]$Commits,
        [int]$PublicRepos,
        [int[]]$Thresholds,
        [ValidateSet("dark", "light")][string]$Theme
    )

    if ($Theme -eq "dark") {
        $colors = @{
            canvasStart = "#07090D"
            canvasMiddle = "#0A111B"
            canvasEnd = "#102030"
            border = "#FFFFFF"
            borderOpacity = "0.14"
            text = "#EEF2F5"
            secondary = "#A5B0BC"
            muted = "#74818E"
            steel = "#A8B6C4"
            cyan = "#70CCDC"
            empty = "#FFFFFF"
            glassStart = "#FFFFFF"
            glassStartOpacity = "0.065"
            glassEnd = "#FFFFFF"
            glassEndOpacity = "0.018"
            glassStroke = "#FFFFFF"
            glassStrokeOpacity = "0.10"
            shineOpacity = "0.12"
            shadowOpacity = "0.24"
        }
        $levels = @("#3E5C6B", "#477E8E", "#56A9B9", "#70CCDC")
    }
    else {
        $colors = @{
            canvasStart = "#F7F9FA"
            canvasMiddle = "#EDF2F5"
            canvasEnd = "#E4EBF0"
            border = "#102030"
            borderOpacity = "0.12"
            text = "#111820"
            secondary = "#4D5B68"
            muted = "#6B7885"
            steel = "#53687B"
            cyan = "#167D91"
            empty = "#102030"
            glassStart = "#FFFFFF"
            glassStartOpacity = "0.64"
            glassEnd = "#FFFFFF"
            glassEndOpacity = "0.24"
            glassStroke = "#FFFFFF"
            glassStrokeOpacity = "0.76"
            shineOpacity = "0.72"
            shadowOpacity = "0.10"
        }
        $levels = @("#B4CBD3", "#74A7B3", "#3795A5", "#167D91")
    }

    $svg = New-Object System.Text.StringBuilder
    Add-SvgLine $svg '<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="280" viewBox="0 0 1200 280" role="img" aria-labelledby="title description">'
    Add-SvgLine $svg ("  <title id=`"title`">{0} &#8212; engineering telemetry</title>" -f (Escape-Xml $User.login))
    Add-SvgLine $svg ("  <desc id=`"description`">{0} contributions and {1} commits in the last 12 months, across {2} public repositories.</desc>" -f $Contributions, $Commits, $PublicRepos)
    Add-SvgLine $svg "  <defs>"
    Add-SvgLine $svg ("    <linearGradient id=`"canvas`" x1=`"0`" y1=`"0`" x2=`"1`" y2=`"1`"><stop offset=`"0`" stop-color=`"{0}`"/><stop offset=`"0.52`" stop-color=`"{1}`"/><stop offset=`"1`" stop-color=`"{2}`"/></linearGradient>" -f $colors.canvasStart, $colors.canvasMiddle, $colors.canvasEnd)
    Add-SvgLine $svg ("    <radialGradient id=`"ambient`" cx=`"100%`" cy=`"0%`" r=`"78%`"><stop offset=`"0`" stop-color=`"{0}`" stop-opacity=`"0.10`"/><stop offset=`"1`" stop-color=`"{0}`" stop-opacity=`"0`"/></radialGradient>" -f $colors.cyan)
    Add-SvgLine $svg ("    <linearGradient id=`"glass`" x1=`"0`" y1=`"0`" x2=`"0`" y2=`"1`"><stop offset=`"0`" stop-color=`"{0}`" stop-opacity=`"{1}`"/><stop offset=`"1`" stop-color=`"{2}`" stop-opacity=`"{3}`"/></linearGradient>" -f $colors.glassStart, $colors.glassStartOpacity, $colors.glassEnd, $colors.glassEndOpacity)
    Add-SvgLine $svg ('    <filter id="panelShadow" x="-10%" y="-20%" width="120%" height="150%"><feDropShadow dx="0" dy="5" stdDeviation="8" flood-color="#000000" flood-opacity="{0}"/></filter>' -f $colors.shadowOpacity)
    Add-SvgLine $svg ('    <filter id="activeGlow" x="-60%" y="-60%" width="220%" height="220%"><feDropShadow dx="0" dy="0" stdDeviation="1.6" flood-color="{0}" flood-opacity="0.28"/></filter>' -f $colors.cyan)
    Add-SvgLine $svg "  </defs>"
    Add-SvgLine $svg "  <style>"
    Add-SvgLine $svg "    .sans { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Inter, sans-serif; }"
    Add-SvgLine $svg "    .mono { font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, 'Liberation Mono', monospace; }"
    Add-SvgLine $svg "    .number { font-size: 30px; font-weight: 500; letter-spacing: -1.2px; }"
    Add-SvgLine $svg "    .metric { font-size: 10px; font-weight: 500; letter-spacing: 0.65px; }"
    Add-SvgLine $svg "    .small { font-size: 9px; font-weight: 400; letter-spacing: 0.55px; }"
    Add-SvgLine $svg "    .day { fill: $($colors.muted); font-size: 8px; }"
    Add-SvgLine $svg "    .h0 { fill: $($colors.empty); fill-opacity: 0.06; stroke: $($colors.empty); stroke-opacity: 0.06; stroke-width: 0.7; }"
    for ($i = 0; $i -lt 4; $i++) {
        Add-SvgLine $svg ("    .h{0} {{ fill: {1}; }}" -f ($i + 1), $levels[$i])
    }
    Add-SvgLine $svg "  </style>"

    Add-SvgLine $svg '  <rect x="1" y="1" width="1198" height="278" rx="28" fill="url(#canvas)"/>'
    Add-SvgLine $svg '  <rect x="1" y="1" width="1198" height="278" rx="28" fill="url(#ambient)"/>'
    Add-SvgLine $svg ("  <rect x=`"1`" y=`"1`" width=`"1198`" height=`"278`" rx=`"28`" fill=`"none`" stroke=`"{0}`" stroke-opacity=`"{1}`"/>" -f $colors.border, $colors.borderOpacity)
    Add-SvgLine $svg ("  <path d=`"M30 2H1170`" stroke=`"#FFFFFF`" stroke-opacity=`"{0}`" stroke-linecap=`"round`"/>" -f $colors.shineOpacity)

    Add-SvgLine $svg ("  <text x=`"40`" y=`"31`" class=`"sans`" fill=`"{0}`" font-size=`"11`" font-weight=`"600`" letter-spacing=`"2.2`">ENGINEERING TELEMETRY</text>" -f $colors.secondary)
    Add-SvgLine $svg ("  <circle cx=`"1006`" cy=`"27`" r=`"3`" fill=`"{0}`"/>" -f $colors.cyan)
    Add-SvgLine $svg ("  <text x=`"1160`" y=`"31`" text-anchor=`"end`" class=`"mono small`" fill=`"{0}`">LIVE DATA &#183; SYNCED WEEKLY</text>" -f $colors.muted)

    Add-SvgLine $svg ("  <g filter=`"url(#panelShadow)`"><rect x=`"28`" y=`"52`" width=`"280`" height=`"196`" rx=`"20`" fill=`"url(#glass)`" stroke=`"{0}`" stroke-opacity=`"{1}`"/></g>" -f $colors.glassStroke, $colors.glassStrokeOpacity)
    Add-SvgLine $svg ("  <g filter=`"url(#panelShadow)`"><rect x=`"324`" y=`"52`" width=`"844`" height=`"196`" rx=`"20`" fill=`"url(#glass)`" stroke=`"{0}`" stroke-opacity=`"{1}`"/></g>" -f $colors.glassStroke, $colors.glassStrokeOpacity)
    Add-SvgLine $svg ("  <path d=`"M49 53H287M345 53H1147`" stroke=`"#FFFFFF`" stroke-opacity=`"{0}`" stroke-linecap=`"round`"/>" -f $colors.shineOpacity)

    $metricRows = @(
        @{ Value = $Contributions; Label = "CONTRIBUTIONS &#183; 12M"; NumberY = 89; LabelY = 85 },
        @{ Value = $Commits; Label = "COMMITS &#183; 12M"; NumberY = 141; LabelY = 137 },
        @{ Value = $PublicRepos; Label = "PUBLIC REPOS"; NumberY = 193; LabelY = 189 }
    )
    foreach ($metric in $metricRows) {
        Add-SvgLine $svg ("  <text x=`"48`" y=`"{0}`" class=`"mono number`" fill=`"{1}`">{2}</text>" -f $metric.NumberY, $colors.text, $metric.Value)
        Add-SvgLine $svg ("  <text x=`"137`" y=`"{0}`" class=`"mono metric`" fill=`"{1}`">{2}</text>" -f $metric.LabelY, $colors.secondary, $metric.Label)
    }
    Add-SvgLine $svg ("  <rect x=`"46`" y=`"211`" width=`"244`" height=`"27`" rx=`"9`" fill=`"{0}`" fill-opacity=`"0.045`" stroke=`"{0}`" stroke-opacity=`"0.09`"/>" -f $colors.border)
    Add-SvgLine $svg ("  <rect x=`"58`" y=`"220`" width=`"3`" height=`"9`" rx=`"1.5`" fill=`"{0}`"/>" -f $colors.cyan)
    Add-SvgLine $svg ("  <text x=`"70`" y=`"229`" class=`"mono`" fill=`"{0}`" font-size=`"10`" letter-spacing=`"0.35`">CORE: GO &#183; BACKEND &#183; P2P</text>" -f $colors.steel)

    Add-SvgLine $svg ("  <text x=`"348`" y=`"80`" class=`"sans`" fill=`"{0}`" font-size=`"10`" font-weight=`"600`" letter-spacing=`"1.15`">CONTRIBUTION MAP &#183; LAST 12 MONTHS</text>" -f $colors.secondary)
    Add-SvgLine $svg ("  <text x=`"1144`" y=`"80`" text-anchor=`"end`" class=`"mono small`" fill=`"{0}`">{1} WEEKS</text>" -f $colors.muted, $Weeks.Count)
    Add-SvgLine $svg ("  <text x=`"376`" y=`"124`" text-anchor=`"end`" class=`"mono day`">M</text>")
    Add-SvgLine $svg ("  <text x=`"376`" y=`"152`" text-anchor=`"end`" class=`"mono day`">W</text>")
    Add-SvgLine $svg ("  <text x=`"376`" y=`"180`" text-anchor=`"end`" class=`"mono day`">F</text>")

    for ($weekIndex = 0; $weekIndex -lt $Weeks.Count; $weekIndex++) {
        $days = @($Weeks[$weekIndex].contributionDays)
        for ($dayIndex = 0; $dayIndex -lt $days.Count; $dayIndex++) {
            $day = $days[$dayIndex]
            $count = [int]$day.contributionCount
            $level = Get-ContributionLevel -Count $count -Thresholds $Thresholds
            $x = 390 + ($weekIndex * 14)
            $y = 100 + ($dayIndex * 14)
            $glow = ""
            if ($level -eq 4) {
                $glow = ' filter="url(#activeGlow)"'
            }
            Add-SvgLine $svg ("  <rect x=`"{0}`" y=`"{1}`" width=`"10`" height=`"10`" rx=`"2.5`" class=`"h{2}`"{3}><title>{4} &#183; {5} contributions</title></rect>" -f $x, $y, $level, $glow, (Escape-Xml $day.date), $count)
        }
    }

    Add-SvgLine $svg ("  <path d=`"M348 210H1144`" stroke=`"{0}`" stroke-opacity=`"0.08`"/>" -f $colors.border)
    Add-SvgLine $svg ("  <text x=`"348`" y=`"231`" class=`"mono small`" fill=`"{0}`">PUBLIC CONTRIBUTIONS / DAILY</text>" -f $colors.muted)
    Add-SvgLine $svg ("  <text x=`"954`" y=`"231`" class=`"mono small`" fill=`"{0}`">less</text>" -f $colors.muted)
    for ($level = 0; $level -le 4; $level++) {
        $x = 984 + ($level * 15)
        Add-SvgLine $svg ("  <rect x=`"{0}`" y=`"223`" width=`"9`" height=`"9`" rx=`"2`" class=`"h{1}`"/>" -f $x, $level)
    }
    Add-SvgLine $svg ("  <text x=`"1064`" y=`"231`" class=`"mono small`" fill=`"{0}`">more</text>" -f $colors.muted)
    Add-SvgLine $svg "</svg>"

    return $svg.ToString()
}

function Write-Utf8Svg {
    param(
        [string]$Path,
        [string]$Content
    )

    $normalized = $Content.Replace("`r`n", "`n").Replace("`r", "`n")
    [xml]$null = $normalized
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $normalized, $encoding)
}

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $OutputDir = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "../assets/metrics"))
}
else {
    $OutputDir = [System.IO.Path]::GetFullPath($OutputDir)
}
[void][System.IO.Directory]::CreateDirectory($OutputDir)

if (-not [string]::IsNullOrWhiteSpace($FromFile)) {
    $json = [System.IO.File]::ReadAllText($FromFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($null -eq $json.data -or $null -eq $json.data.user) {
        throw "The input file must contain data.user."
    }
    $user = $json.data.user
}
else {
    $user = Get-GitHubUser -UserLogin $Login -AccessToken $Token
}

$calendar = $user.contributionsCollection.contributionCalendar
$weeks = @($calendar.weeks)
$contributions = [int]$calendar.totalContributions
$commits = [int]$user.contributionsCollection.totalCommitContributions
$publicRepos = [int]$user.repositories.totalCount
$thresholds = [int[]](Get-HeatmapThresholds -Weeks $weeks)

$darkSvg = New-TelemetrySvg -User $user -Weeks $weeks -Contributions $contributions -Commits $commits -PublicRepos $publicRepos -Thresholds $thresholds -Theme "dark"
$lightSvg = New-TelemetrySvg -User $user -Weeks $weeks -Contributions $contributions -Commits $commits -PublicRepos $publicRepos -Thresholds $thresholds -Theme "light"

$darkPath = Join-Path $OutputDir "telemetry-dark.svg"
$lightPath = Join-Path $OutputDir "telemetry-light.svg"
Write-Utf8Svg -Path $darkPath -Content $darkSvg
Write-Utf8Svg -Path $lightPath -Content $lightSvg

Write-Output "Wrote $darkPath (contributions=$contributions, commits=$commits, repos=$publicRepos)"
Write-Output "Wrote $lightPath (contributions=$contributions, commits=$commits, repos=$publicRepos)"
