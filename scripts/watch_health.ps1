# Calls /health through the load balancer once per second and prints which
# EC2 instance answered. Use it to show load balancing, and keep it running
# while you stop or terminate an instance to show the failure/recovery behaviour.
#   .\scripts\watch_health.ps1 -Api http://<ALB_DNS_NAME>
# Stop with Ctrl+C.
param(
  [Parameter(Mandatory = $true)][string]$Api,
  [int]$IntervalSeconds = 1
)
$Api = $Api.TrimEnd('/')
$ok = 0; $fail = 0
while ($true) {
  $time = Get-Date -Format 'HH:mm:ss'
  try {
    $r = Invoke-RestMethod -Uri "$Api/health" -TimeoutSec 5 -UseBasicParsing
    $ok++
    Write-Host ("{0}  200  {1,-20} {2,-11} db={3}   ok={4} fail={5}" -f $time, $r.instanceId, $r.availabilityZone, $r.database, $ok, $fail) -ForegroundColor Green
  } catch {
    $fail++
    $code = try { [int]$_.Exception.Response.StatusCode } catch { 'ERR' }
    Write-Host ("{0}  {1}  request failed: {2}   ok={3} fail={4}" -f $time, $code, $_.Exception.Message, $ok, $fail) -ForegroundColor Red
  }
  Start-Sleep -Seconds $IntervalSeconds
}
