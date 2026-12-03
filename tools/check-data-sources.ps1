param(
    [int] $Season = 2026,
    [string] $Country = 'Mexico',
    [int] $Round = 19,
    [string] $OutputPath
)

$ErrorActionPreference = 'Stop'
$checks = [Collections.Generic.List[object]]::new()

function Read-PublicFeed([string] $Url) {
    Start-Sleep -Milliseconds 450
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $entry = [ordered]@{ url = $Url; checkedAt = [DateTime]::UtcNow.ToString('o'); status = $null; durationMs = 0 }
    try {
        $response = Invoke-WebRequest -Uri $Url -TimeoutSec 25
        $entry.status = [int]$response.StatusCode
        $entry.contentType = [string]$response.Headers['Content-Type']
        $jsonOptions = @{ InputObject = $response.Content; NoEnumerate = $true }
        if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) { $jsonOptions.DateKind = 'String' }
        $data = ConvertFrom-Json @jsonOptions
        $entry.json = $true
        if ($data -is [array]) {
            $entry.rows = $data.Count
            $entry.drivers = @($data.driver_number | Where-Object { $null -ne $_ } | Sort-Object -Unique).Count
        }
        $entry.durationMs = $timer.ElapsedMilliseconds
        $checks.Add([pscustomobject]$entry)
        return [pscustomobject]@{ Data = $data }
    } catch {
        if ($_.Exception.Response) { $entry.status = [int]$_.Exception.Response.StatusCode }
        $entry.durationMs = $timer.ElapsedMilliseconds
        $entry.errorType = $_.Exception.GetType().Name
        $checks.Add([pscustomobject]$entry)
        return [pscustomobject]@{ Data = $null }
    }
}

$calendar = (Read-PublicFeed "https://api.jolpi.ca/ergast/f1/$Season.json").Data
$calendarRace = @($calendar.MRData.RaceTable.Races | Where-Object { [int]$_.round -eq $Round }) | Select-Object -First 1
$sessions = (Read-PublicFeed ("https://api.openf1.org/v1/sessions?year=$Season&country_name=" + [Uri]::EscapeDataString($Country))).Data
$raceDate = if ($calendarRace) { [DateTimeOffset]::Parse($calendarRace.date + 'T' + ($calendarRace.time ?? '00:00:00Z')) } else { $null }
$practices = @($sessions | Where-Object {
    $_.session_name -match '^Practice [123]$' -and
    [DateTimeOffset]$_.date_end -lt [DateTimeOffset]::UtcNow -and
    ($null -eq $raceDate -or ([DateTimeOffset]$_.date_start -ge $raceDate.AddDays(-5) -and [DateTimeOffset]$_.date_start -le $raceDate))
} | Sort-Object date_start | Select-Object -Last 3)
foreach ($practice in $practices) {
    $key = [int]$practice.session_key
    $null = Read-PublicFeed "https://api.openf1.org/v1/drivers?session_key=$key"
    $laps = (Read-PublicFeed "https://api.openf1.org/v1/laps?session_key=$key").Data
    if (-not $laps) { $null = Read-PublicFeed "https://api.openf1.org/v1/session_result?session_key=$key" }
}
$schedule = (Read-PublicFeed 'https://fantasy.formula1.com/feeds/v2/schedule/raceday_en.json').Data
$fixture = @($schedule.Data.fixtures | Where-Object { [int]$_.GDIsCurrent -eq 1 }) | Select-Object -First 1
if ($fixture) {
    $day = [int]$fixture.GamedayId
    $assets = (Read-PublicFeed "https://fantasy.formula1.com/feeds/drivers/${day}_en.json").Data
    $assetRows = @($assets.Data.Value)
} else { $assetRows = @() }
$report = [ordered]@{
    generatedAt = [DateTime]::UtcNow.ToString('o')
    season = $Season; round = $Round; country = $Country
    calendarRace = if ($calendarRace) { @{ name = $calendarRace.raceName; date = $calendarRace.date; time = $calendarRace.time; country = $calendarRace.Circuit.Location.country } } else { $null }
    practices = @($practices | Select-Object session_key, meeting_key, session_name, date_start, date_end)
    fantasyCurrent = if ($fixture) { @{ gameDay = $fixture.GamedayId; meeting = $fixture.MeetingName; phase = $fixture.PhaseId; assets = $assetRows.Count } } else { $null }
    checks = $checks.ToArray()
    authenticatedLeagueTest = 'pending: no real account or device used'
}
$json = $report | ConvertTo-Json -Depth 8
if ($OutputPath) { [IO.File]::WriteAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath), $json) }
$json
