# Calls /health through the load balancer once per second and prints which
# EC2 instance answered. Use it to show load balancing, and keep it running
# while you stop or terminate an instance to show the failure/recovery behaviour.
#   .\scripts\watch_health.ps1 -Api http://<ALB_DNS_NAME>
# Stop with Ctrl+C.
#
# Uses curl.exe (built into Windows 10/11) with a new connection per request,
# so a connection stuck on a terminated instance cannot affect later requests.
param(
  [Parameter(Mandatory = $true)][string]$Api,
  [int]$IntervalSeconds = 1
)
$Api = $Api.TrimEnd('/')
$ok = 0; $fail = 0
while ($true) {
  $time = Get-Date -Format 'HH:mm:ss'
  $out = & curl.exe -s -m 5 -w "`n%{http_code}" "$Api/health" 2>$null
  $lines = @($out -split "`n")
  $code = $lines[-1].Trim()
  $body = ($lines[0..($lines.Count - 2)] -join "`n")
  if ($code -eq '200') {
    $ok++
    $r = $body | ConvertFrom-Json
    Write-Host ("{0}  200  {1,-20} {2,-11} db={3}   ok={4} fail={5}" -f $time, $r.instanceId, $r.availabilityZone, $r.database, $ok, $fail) -ForegroundColor Green
  } else {
    $fail++
    if ($code -eq '000' -or -not $code) { $msg = 'no response (timeout or connection refused)' } else { $msg = "HTTP $code" }
    Write-Host ("{0}  {1}  request failed: {2}   ok={3} fail={4}" -f $time, $code, $msg, $ok, $fail) -ForegroundColor Red
  }
  Start-Sleep -Seconds $IntervalSeconds
}
