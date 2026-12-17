# Role for the EC2 instances: Session Manager + upload to uploads/ only
resource "aws_iam_role" "ec2" {
  name = "lab4-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "upload" {
  name = "uploads-put"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "s3:PutObject"
      Resource = "${aws_s3_bucket.assets.arn}/uploads/*"
    }]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "lab4-ec2-role"
  role = aws_iam_role.ec2.name
}
