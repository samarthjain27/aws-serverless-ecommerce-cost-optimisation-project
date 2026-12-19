# AWS Serverless E-Commerce — Modular Terraform

## Modules
- `modules/frontend`: private S3 website, CloudFront, CloudFront-scoped WAFv2
- `modules/authentication`: Cognito user pool and browser app client
- `modules/api`: API Gateway HTTP API, Cognito JWT authorizer, Lambda routes
- `modules/compute`: four Lambda functions, execution roles/policies, log groups and SQS event source mapping
- `modules/database`: Products, cart and orders DynamoDB tables
- `modules/messaging`: SQS queue + DLQ, EventBridge bus and event logging
- `modules/monitoring`: CloudWatch alarms and dashboard
- `modules/audit`: CloudTrail and its S3 bucket

## Deploy (PowerShell)
1. Open this folder in VS Code.
2. Run `Copy-Item terraform.tfvars.example terraform.tfvars` and edit values if needed.
3. Configure AWS credentials with `aws configure`; check with `aws sts get-caller-identity`.
4. Run `terraform init`, `terraform fmt -recursive`, `terraform validate`, `terraform plan`, then `terraform apply`.
5. Get the website address with `terraform output cloudfront_url`.

Default region is `ap-south-1`; CloudFront WAF is provisioned in `us-east-1`. This creates billable AWS resources. Review the plan and AWS pricing before applying. `terraform destroy` removes managed resources.

The frontend is a starter page; product data is not pre-populated. Test authentication, API routes and order processing after deployment.
