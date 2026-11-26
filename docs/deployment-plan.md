# Deployment Plan

Target environment: **AWS Academy Learner Lab**, region **us-east-1 (N. Virginia)**.

## Learner Lab constraints that shape this plan

| Constraint | Impact on design |
|---|---|
| Students cannot create IAM roles | Lambda runs with the pre-created **`LabRole`**. The least-privilege policy we would use in production is kept in `iam/lambda-dynamodb-policy.json` for documentation. |
| Session credentials expire after a few hours | Deploy manually through the console for Week 12; no long-lived access keys are stored in the repo. |
| Budget is limited | All services are pay-per-request (DynamoDB on-demand, Lambda, HTTP API), so idle cost is close to zero. |

## Resource names

| Resource | Name / setting |
|---|---|
| DynamoDB table | `EquipmentLoans`, partition key `loanId` (String), capacity mode On-demand |
| Lambda function | `equipment-loan-api`, runtime Python 3.12, role `LabRole`, env `TABLE_NAME=EquipmentLoans` |
| API Gateway | HTTP API `equipment-loan-http-api`, stage `$default` with auto-deploy |
| Logs | CloudWatch log group `/aws/lambda/equipment-loan-api` (created automatically) |

## Phase 1 (Week 12): Provision and verify connectivity

1. **Start the lab.** Open Learner Lab, click *Start Lab*, wait until the indicator is green, then click *AWS*. Confirm the region (top right) is `us-east-1`.
2. **Create the table.** DynamoDB > Tables > *Create table*.
   - Table name: `EquipmentLoans`
   - Partition key: `loanId`, type String
   - Table settings: *Customize settings* > Capacity mode **On-demand** (or keep defaults)
   - Create, wait until status is *Active*.
3. **Create the function.** Lambda > *Create function* > *Author from scratch*.
   - Function name: `equipment-loan-api`
   - Runtime: Python 3.12, Architecture: x86_64
   - *Change default execution role* > **Use an existing role** > `LabRole`
   - Create. In the *Code* tab, replace the contents of `lambda_function.py` with `src/app.py` and click **Deploy**. (Handler stays `lambda_function.lambda_handler`.)
   - *Configuration* > *Environment variables* > add `TABLE_NAME` = `EquipmentLoans`.
4. **Test the function directly (function test).** *Test* tab > create a test event from `events/create.json` > *Test*. Expect `statusCode: 201`. Then run `events/list.json`. Copy a `loanId` into `events/get.json`, `update.json`, `delete.json` and run them too.
5. **Create the API (API route).** API Gateway > *Create API* > **HTTP API** > *Build*.
   - Integrations: Lambda > `equipment-loan-api`
   - API name: `equipment-loan-http-api`
   - Routes (all to the same integration):
     `POST /loans`, `GET /loans`, `GET /loans/{loanId}`, `PUT /loans/{loanId}`, `DELETE /loans/{loanId}`
   - Stage: `$default`, auto-deploy on > *Create*.
   - Copy the **Invoke URL**.
6. **Test end to end.** Run `./scripts/test_api.sh <INVOKE_URL>` (or use Postman). Each step should return 200/201, and the last step 404.
7. **Verify storage permissions.** DynamoDB > `EquipmentLoans` > *Explore table items*: the created loan appears after step 4/6. CloudWatch > Log groups > `/aws/lambda/equipment-loan-api`: invocation logs show the `routeKey` line.

## Phase 2 (later weeks): Planned improvements

- Infrastructure as code with AWS SAM or CloudFormation (`template.yaml`) using `LabRole`, so the stack can be rebuilt in one command after each lab reset.
- Add a Global Secondary Index on `status` to replace `Scan` with `Query` for the list filter.
- Input schema validation and CORS settings for a simple web frontend.
- API protection (API key / usage plan or JWT authorizer) once a frontend exists.

## Rollback / cleanup

Delete in reverse order: API Gateway API, Lambda function, DynamoDB table, CloudWatch log group. Ending the lab session stops billing for the session but does not delete resources.
