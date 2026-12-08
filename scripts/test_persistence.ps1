# Data persistence test, in two parts.
#   Part 1 (before the failure):  .\scripts\test_persistence.ps1 -Api http://<ALB_DNS_NAME> -Step create
#     Creates a loan and saves its ID to persistence-loan-id.txt.
#   Then terminate or replace the EC2 instances (for example, terminate both
#   Auto Scaling instances and wait until new ones are healthy).
#   Part 2 (after recovery):      .\scripts\test_persistence.ps1 -Api http://<ALB_DNS_NAME> -Step verify
#     Reads the same loan back. It is still there because data lives in RDS, not on the instances.
param(
  [Parameter(Mandatory = $true)][string]$Api,
  [Parameter(Mandatory = $true)][ValidateSet('create', 'verify')][string]$Step
)
$Api = $Api.TrimEnd('/')
$idFile = Join-Path $PSScriptRoot 'persistence-loan-id.txt'

if ($Step -eq 'create') {
  $health = Invoke-RestMethod -Uri "$Api/health" -UseBasicParsing
  Write-Host "Answered by instance $($health.instanceId) ($($health.availabilityZone))"
  $body = @{
    equipmentName = 'Persistence test - Arduino Uno kit'
    borrowerName  = 'Akmal Rafli Fauzan'
    borrowerId    = '24/533033/TK/59053'
    dueDate       = (Get-Date).AddDays(3).ToString('yyyy-MM-dd')
    notes         = "Created at $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') before instance failure"
  } | ConvertTo-Json -Compress
  $loan = Invoke-RestMethod -Uri "$Api/loans" -Method POST -ContentType 'application/json' -Body $body -UseBasicParsing
  $loan.loanId | Set-Content $idFile
  Write-Host "Created loan:" -ForegroundColor Green
  $loan | Format-List
} else {
  $loanId = (Get-Content $idFile).Trim()
  $health = Invoke-RestMethod -Uri "$Api/health" -UseBasicParsing
  Write-Host "Answered by instance $($health.instanceId) ($($health.availabilityZone))"
  $loan = Invoke-RestMethod -Uri "$Api/loans/$loanId" -UseBasicParsing
  Write-Host "Loan $loanId still exists after the instances were replaced:" -ForegroundColor Green
  $loan | Format-List
}
