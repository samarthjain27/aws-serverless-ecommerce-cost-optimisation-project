# AWS Serverless E-Commerce Application

A scalable, secure, event-driven AWS Serverless E-Commerce application built using Terraform (Infrastructure as Code).

This project demonstrates modular infrastructure provisioning using reusable Terraform modules and AWS managed services.

## Architecture Overview

The application uses the following AWS services:

| Layer | AWS Services |
|---|---|
| Frontend | Amazon S3, Amazon CloudFront |
| Web Security | AWS WAF |
| Authentication | Amazon Cognito |
| API Management | Amazon API Gateway |
| Compute | AWS Lambda |
| Database | Amazon DynamoDB |
| Messaging | Amazon SQS |
| Event Processing | Amazon EventBridge |
| Monitoring | Amazon CloudWatch |
| Audit & Security | AWS CloudTrail, AWS IAM |

## Project Structure

```text
.
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf
├── terraform.tfvars.example
├── modules/
│   ├── frontend/
│   ├── authentication/
│   ├── api/
│   ├── compute/
│   │   └── lambda/
│   │       ├── cart/
│   │       ├── orders/
│   │       ├── products/
│   │       └── order_processor/
│   ├── database/
│   ├── messaging/
│   ├── monitoring/
│   └── audit/
└── README.md
```

## Terraform Modules

- **Frontend:** Private S3 website, CloudFront distribution and WAF.
- **Authentication:** Amazon Cognito user pool and application client.
- **API:** API Gateway HTTP API with Cognito JWT authorization.
- **Compute:** Lambda functions for products, cart, orders and order processing.
- **Database:** DynamoDB tables for products, cart and orders.
- **Messaging:** SQS queue, dead-letter queue and EventBridge event bus.
- **Monitoring:** CloudWatch dashboard, alarms and logging.
- **Audit:** CloudTrail and its S3 logging bucket.

## Order Processing Workflow

1. A customer authenticates using Amazon Cognito.
2. The frontend communicates with API Gateway.
3. API Gateway invokes the relevant Lambda function.
4. The order Lambda stores the order in DynamoDB.
5. The order is sent to an SQS queue.
6. The order processor Lambda consumes the message.
7. The order status is updated in DynamoDB.
8. An OrderProcessed event is published to EventBridge.
9. EventBridge delivers the event to CloudWatch Logs.

## Prerequisites

- AWS account
- AWS CLI
- Terraform
- Git
- Configured AWS credentials

Verify AWS credentials:

```bash
aws sts get-caller-identity
```

## Deployment

### 1. Clone the repository

```bash
git clone https://github.com/samarthjain27/aws-serverless-ecommerce-cost-optimisation-project.git
cd aws-serverless-ecommerce-cost-optimisation-project
```

### 2. Configure Terraform variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with the required configuration.

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Format and validate

```bash
terraform fmt -recursive
terraform validate
```

### 5. Review infrastructure changes

```bash
terraform plan
```

### 6. Deploy infrastructure

```bash
terraform apply
```

Review the plan before approving deployment.

### 7. View Terraform outputs

```bash
terraform output
```

## Testing

The deployed application can be validated by testing:

- Cognito user authentication.
- Products and cart API endpoints.
- Order creation.
- SQS asynchronous processing.
- DynamoDB order status updates.
- EventBridge event delivery.
- CloudWatch logs and monitoring.
- CloudTrail audit logging.

## Security Considerations

- Cognito JWT authorization protects API routes.
- IAM roles and policies control AWS service permissions.
- S3 frontend access is restricted through CloudFront.
- SQS dead-letter queue captures repeatedly failed messages.
- CloudTrail records AWS account activity.
- Terraform state and sensitive variable files must not be committed to Git.

## Cost Considerations

This project provisions AWS resources that may incur charges, including CloudFront, WAF, DynamoDB, CloudWatch and other services.

The default AWS region is `ap-south-1` (Mumbai). CloudFront-scoped WAF resources are provisioned in `us-east-1`.

Review AWS pricing and your Terraform plan before deployment.

To remove Terraform-managed infrastructure when it is no longer needed:

```bash
terraform destroy
```

Review the destruction plan before confirming.

---

**Built with:** AWS | Terraform | Python | Git | GitHub
