#!/usr/bin/env bash
# End-to-end test of the deployed API. Usage:
#   ./scripts/test_api.sh http://<EC2_PUBLIC_IP>:3000
set -euo pipefail
API="${1:?Pass the API base URL, e.g. http://1.2.3.4:3000}"
API="${API%/}"
pp() { if command -v jq >/dev/null; then jq .; else cat; echo; fi; }

echo "== 0. HEALTH (EC2 -> RDS connectivity)"
curl -s "$API/health" | pp

echo "== 1. CREATE (POST /loans)"
CREATED=$(curl -s -X POST "$API/loans" -H "Content-Type: application/json" \
  -d '{"equipmentName":"Multimeter Fluke 115","borrowerName":"Akmal Rafli Fauzan","borrowerId":"24/533033/TK/59053","dueDate":"2026-12-04"}')
echo "$CREATED" | pp
LOAN_ID=$(echo "$CREATED" | sed -n 's/.*"loanId":"\([^"]*\)".*/\1/p')
echo "loanId = $LOAN_ID"

echo "== 2. READ ALL (GET /loans)"
curl -s "$API/loans" | pp

echo "== 3. READ ONE (GET /loans/$LOAN_ID)"
curl -s "$API/loans/$LOAN_ID" | pp

echo "== 4. UPDATE (PUT /loans/$LOAN_ID)"
curl -s -X PUT "$API/loans/$LOAN_ID" -H "Content-Type: application/json" \
  -d '{"status":"RETURNED","notes":"Returned in good condition"}' | pp

echo "== 5. DELETE (DELETE /loans/$LOAN_ID)"
curl -s -X DELETE "$API/loans/$LOAN_ID" | pp

echo "== 6. CONFIRM DELETED (expect 404)"
curl -s -w "\nHTTP %{http_code}\n" "$API/loans/$LOAN_ID"
