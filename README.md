# 🚀 AWS Serverless E-Commerce Application | Terraform

A scalable, secure, and event-driven AWS Serverless E-Commerce Application built using **Terraform (Infrastructure as Code)**.

This project demonstrates how to provision and manage a modular, serverless AWS architecture using reusable Terraform modules. It uses AWS managed services to build an application with authentication, API management, compute, database storage, asynchronous order processing, monitoring, and security.

## 🏗️ Architecture Overview

The architecture follows a modular serverless design using AWS services.

### AWS Services Used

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

## 📂 Project Structure

The infrastructure is organized into independent Terraform modules for better maintainability, reusability, and scalability.

```text
aws-serverless-ecommerce-terraform/
│
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf
├── terraform.tfvars.example
├── README.md
│
└── modules/
    ├── frontend/
    ├── authentication/
    ├── api/
    ├── compute/
    │   └── lambda/
    │       ├── products/
    │       ├── cart/
    │       ├── orders/
    │       └── order_processor/
    │
    ├── database/
    ├── messaging/
    ├── monitoring/
    └── audit/
```

### Module Description

- **Frontend:** Hosts the frontend application using S3 and distributes content through CloudFront.
- **Authentication:** Implements user registration and login using Amazon Cognito.
- **API:** Creates API Gateway HTTP APIs with Cognito JWT authorization.
- **Compute:** Deploys Lambda functions for product, cart, order, and order-processing operations.
- **Database:** Creates separate DynamoDB tables for products, cart, and orders.
- **Messaging:** Configures SQS queues, a dead-letter queue, and EventBridge for asynchronous processing.
- **Monitoring:** Creates CloudWatch dashboards, alarms, and monitoring resources.
- **Audit:** Configures CloudTrail and S3 storage for audit logs.

## ⚙️ Application Workflow

1. Customers access the application through a web browser.
2. Amazon CloudFront delivers the frontend hosted in Amazon S3.
3. AWS WAF provides web application protection.
4. Amazon Cognito handles user registration and authentication.
5. Authenticated requests are sent to Amazon API Gateway.
6. API Gateway invokes the appropriate Lambda functions.
7. Lambda functions interact with DynamoDB to manage products, cart information, and orders.
8. Order requests are processed asynchronously through Amazon SQS.
9. An order-processing Lambda function consumes messages and publishes events to Amazon EventBridge.
10. CloudWatch and CloudTrail provide monitoring and auditing capabilities.

## 🛠️ Prerequisites

Before deploying the infrastructure, install:

- AWS CLI
- Terraform
- Visual Studio Code
- Git
- An AWS account with appropriate IAM permissions

## 🚀 Deployment Guide

### Step 1: Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
```

Navigate into the project directory:

```bash
cd aws-serverless-ecommerce-terraform
```

### Step 2: Configure AWS Credentials

```bash
aws configure
```

Verify your AWS identity:

```bash
aws sts get-caller-identity
```

### Step 3: Configure Terraform Variables

Copy the example variables file:

**PowerShell:**
```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Update the values in `terraform.tfvars` according to your requirements.

### Step 4: Initialize Terraform

```bash
terraform init
```

### Step 5: Format Terraform Files

```bash
terraform fmt -recursive
```

### Step 6: Validate Configuration

```bash
terraform validate
```

### Step 7: Review Infrastructure Plan

```bash
terraform plan
```

### Step 8: Deploy Infrastructure

```bash
terraform apply
```

Type `yes` when Terraform requests confirmation.

### Step 9: Retrieve Application URL

```bash
terraform output cloudfront_url
```

Use the generated CloudFront URL to access the frontend application.

## 🔐 Security Implementation

- AWS WAF for web application protection.
- Amazon Cognito for user authentication.
- JWT authorization for API requests.
- IAM roles and policies for Lambda execution permissions.
- Private S3 origin access through CloudFront.
- CloudTrail for AWS account activity auditing.

## 📊 Monitoring

Amazon CloudWatch is used for:

- Lambda execution logs.
- Application metrics.
- CloudWatch alarms.
- Infrastructure monitoring dashboards.

AWS CloudTrail provides an audit trail of supported AWS API activity.

## 🧹 Infrastructure Cleanup

To remove the Terraform-managed infrastructure when it is no longer required:

```bash
terraform destroy
```

Review the destruction plan before confirming.

## 🌟 Key Learning Outcomes

Through this project, I explored and implemented:

- Infrastructure as Code using Terraform.
- Modular Terraform architecture.
- AWS Serverless Architecture.
- Lambda-based application development.
- API Gateway integration.
- Cognito authentication and JWT authorization.
- DynamoDB database integration.
- Asynchronous processing using SQS.
- Event-driven architecture using EventBridge.
- CloudFront and AWS WAF integration.
- CloudWatch monitoring and CloudTrail auditing.
- IAM roles and permission management.

## ⚠️ Important Notes

- Default deployment region: `ap-south-1` (Mumbai).
- CloudFront-scoped AWS WAF resources are created in `us-east-1`.
- AWS resources may incur charges depending on usage.
- The frontend is a starter application and product data is not pre-populated.
- Review Terraform plans and AWS pricing before deployment.
- Terraform state files and AWS credentials should never be committed to GitHub.

## 👨‍💻 Author

**Samarth Jain**

Aspiring DevOps / Cloud Engineer

Interested in AWS, Terraform, Infrastructure as Code, Cloud Computing, and DevOps Automation.

---

⭐ If you find this project useful, feel free to explore the repository and share your feedback.

**Built with Terraform | Powered by AWS**
