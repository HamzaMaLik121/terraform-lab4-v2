# AWS Lab 4: CloudFront, S3, EFS and AWS Backup

Built with Terraform in ap-south-1.

## Architecture

```mermaid
flowchart TB
  user["User: browser and curl"]
  cdn["CloudFront with OAC"]
  subgraph s3["S3: bootcamp-hamza-ali-assets (private, versioned)"]
    index["static/index.html"]
    uploads["uploads/ (lifecycle rule)"]
  end
  user --> cdn --> index
  user -. "Presigned PUT" .-> uploads

  subgraph vpc["bootcamp-vpc 10.0.0.0/16"]
    igw["Internet gateway"]
    subgraph puba["public-a 10.0.0.0/24"]
      nat["NAT gateway + Elastic IP"]
    end
    subgraph pubb["public-b 10.0.1.0/24"]
      empty["Empty"]
    end
    subgraph appa["app-a 10.0.10.0/24"]
      ec2a["EC2 app-a (lab4-ec2-role)"] --> mta["Mount target (efs-sg)"]
    end
    subgraph appb["app-b 10.0.11.0/24"]
      ec2b["EC2 app-b (lab4-ec2-role)"] --> mtb["Mount target (efs-sg)"]
    end
    efs[("EFS shared")]
    ec2a --> nat
    ec2b --> nat
    nat --> igw
    mta --> efs
    mtb --> efs
  end

  plan["bootcamp-daily backup plan"]
  vault["bootcamp-vault (ap-south-1)"]
  dr["bootcamp-vault-dr (ap-southeast-1)"]
  ec2a -- "EBS volume" --> plan
  efs --> plan
  plan --> vault --> dr
```

## Run
Change `your_name` in `terraform.tfvars` if the bucket name is taken. Terraform creates the EC2 role.

```bash
terraform init
terraform plan
terraform apply
```

## Check (save output in ~/bootcamp/notes/aws-lab4.md)
- Direct S3 URL of static/index.html gives AccessDenied.
- `curl -sI <cloudfront_url> | grep -i x-cache` twice: Miss, then Hit.
- Upload a file to uploads/ twice, delete it, list versions, remove the delete marker to restore.
- Connect to app-a with Session Manager and create the presigned URL (below). PUT it from your laptop with curl.
- Write a file in /mnt/shared on app-a, read it on app-b.
- AWS Backup console: run an on-demand backup of the EFS and the app-a volume.

## Presigned URL (replace BUCKET)
```bash
python3 - <<'PY'
import boto3
from botocore.config import Config
s3 = boto3.client("s3", region_name="ap-south-1",
    endpoint_url="https://s3.ap-south-1.amazonaws.com",
    config=Config(signature_version="s3v4"))
print(s3.generate_presigned_url("put_object",
    Params={"Bucket": "BUCKET", "Key": "uploads/photo.jpg", "ContentType": "image/jpeg"},
    ExpiresIn=300))
PY
```

```bash
curl -X PUT -H "Content-Type: image/jpeg" --upload-file photo.jpg "PRESIGNED_URL"
```

## Teardown
Run `terraform destroy` when done. It permanently deletes the bucket, EFS and backups.

## Not included
The optional second CloudFront origin for the Lab 3 ALB.

<img width="637" height="724" alt="Screenshot 2026-12-17 at 12 30 13 PM" src="https://github.com/user-attachments/assets/2d000715-4415-4e40-93b1-b2540d3fc4f1" />

