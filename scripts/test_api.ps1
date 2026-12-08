# Functional test of the deployed API through the Application Load Balancer.
# Run from PowerShell (Windows PowerShell 5.1 or PowerShell 7):
#   .\scripts\test_api.ps1 -Api http://<ALB_DNS_NAME>
# Prints each request, the HTTP status code, and the JSON response.
param(
  [Parameter(Mandatory = $true)][string]$Api
)
$Api = $Api.TrimEnd('/')

function Call([string]$Method, [string]$Path, $Body = $null) {
  Write-Host ""
  Write-Host "==> $Method $Path" -ForegroundColor Cyan
  $params = @{ Uri = "$Api$Path"; Method = $Method; ContentType = 'application/json'; UseBasicParsing = $true }
  if ($null -ne $Body) {
    $params.Body = ($Body | ConvertTo-Json -Compress)
    Write-Host "    body: $($params.Body)"
  }
  try {
    $res = Invoke-WebRequest @params -ErrorAction Stop
    $status = [int]$res.StatusCode
    $content = $res.Content
  } catch {
    $status = [int]$_.Exception.Response.StatusCode
    $content = $_.ErrorDetails.Message
  }
  Write-Host "    HTTP $status" -ForegroundColor Yellow
  Write-Host "    $content"
  return $content
}

Write-Host "Testing $Api  ($(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))"

Write-Host ""
Write-Host "---- Health and CRUD ----" -ForegroundColor Magenta
Call GET '/health' | Out-Null

$created = Call POST '/loans' @{
  equipmentName = 'Multimeter Fluke 115'
  borrowerName  = 'Akmal Rafli Fauzan'
  borrowerId    = '24/533033/TK/59053'
  dueDate       = (Get-Date).AddDays(7).ToString('yyyy-MM-dd')
  notes         = 'Week 14 functional test'
}
$loanId = ($created | ConvertFrom-Json).loanId
Write-Host "    loanId = $loanId" -ForegroundColor Green

Call GET '/loans' | Out-Null
Call GET "/loans/$loanId" | Out-Null
Call PUT "/loans/$loanId" @{ status = 'RETURNED'; notes = 'Returned in good condition' } | Out-Null
Call GET '/loans?status=RETURNED' | Out-Null

Write-Host ""
Write-Host "---- Validation and error handling ----" -ForegroundColor Magenta
Call POST '/loans' @{ equipmentName = 'Oscilloscope' } | Out-Null                                                     # expect 400
Call POST '/loans' @{ equipmentName = 'X'; borrowerName = 'Y'; borrowerId = 'Z'; dueDate = '2026-13-45' } | Out-Null # expect 400
Call GET '/loans/does-not-exist' | Out-Null                                                                            # expect 404
Call GET '/loans?status=LOST' | Out-Null                                                                               # expect 400

Write-Host ""
Write-Host "---- Delete ----" -ForegroundColor Magenta
Call DELETE "/loans/$loanId" | Out-Null
Call GET "/loans/$loanId" | Out-Null                                                                                   # expect 404
