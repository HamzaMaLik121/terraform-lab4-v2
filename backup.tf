resource "aws_backup_vault" "main" {
  name          = "bootcamp-vault"
  force_destroy = true
}

resource "aws_backup_vault" "dr" {
  provider      = aws.dr
  name          = "bootcamp-vault-dr"
  force_destroy = true
}

resource "aws_backup_plan" "daily" {
  name = "bootcamp-daily"
  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.main.name
    schedule          = "cron(0 19 * * ? *)" # 00:00 Pakistan time
    lifecycle { delete_after = 7 }
    copy_action {
      destination_vault_arn = aws_backup_vault.dr.arn
      lifecycle { delete_after = 7 }
    }
  }
}

resource "aws_iam_role" "backup" {
  name = "bootcamp-backup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "backup.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.backup.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_backup_selection" "tagged" {
  name         = "tag-backup-daily"
  plan_id      = aws_backup_plan.daily.id
  iam_role_arn = aws_iam_role.backup.arn
  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Backup"
    value = "daily"
  }
  depends_on = [aws_iam_role_policy_attachment.backup]
}
