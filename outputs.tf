output "bucket" { value = aws_s3_bucket.assets.id }
output "cloudfront_url" { value = "https://${aws_cloudfront_distribution.cdn.domain_name}/static/index.html" }
output "instance_ids" { value = { for k, v in aws_instance.app : k => v.id } }
output "efs_id" { value = aws_efs_file_system.shared.id }
