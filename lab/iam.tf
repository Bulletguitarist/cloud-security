# ---------- Human access: read-only auditor, MFA required ----------
resource "aws_iam_group" "auditors" {
  name = "seclab-auditors"
}

resource "aws_iam_user" "auditor" {
  name          = "seclab-auditor"
  force_destroy = true
}

resource "aws_iam_user_group_membership" "auditor" {
  user   = aws_iam_user.auditor.name
  groups = [aws_iam_group.auditors.name]
}

resource "aws_iam_group_policy_attachment" "audit" {
  group      = aws_iam_group.auditors.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

data "aws_iam_policy_document" "require_mfa" {
  statement {
    sid    = "DenyWithoutMFA"
    effect = "Deny"
    not_actions = [
      "iam:ChangePassword",
      "iam:GetUser",
      "iam:CreateVirtualMFADevice",
      "iam:EnableMFADevice",
      "iam:ListMFADevices",
      "iam:ListVirtualMFADevices",
      "iam:ResyncMFADevice",
      "sts:GetSessionToken"
    ]
    resources = ["*"]
    condition {
      test     = "BoolIfExists"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["false"]
    }
  }
  statement {
    sid       = "ManageOwnMFA"
    actions   = ["iam:ChangePassword", "iam:GetUser", "iam:EnableMFADevice", "iam:ListMFADevices", "iam:ResyncMFADevice", "iam:CreateVirtualMFADevice"]
    resources = ["arn:aws:iam::*:user/$${aws:username}", "arn:aws:iam::*:mfa/$${aws:username}"]
  }
}

resource "aws_iam_group_policy" "mfa" {
  name   = "require-mfa"
  group  = aws_iam_group.auditors.name
  policy = data.aws_iam_policy_document.require_mfa.json
}

# ---------- Workload access: EC2 role, one bucket, read only ----------
data "aws_iam_policy_document" "assume_ec2" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = "seclab-app-role"
  assume_role_policy = data.aws_iam_policy_document.assume_ec2.json
}

data "aws_iam_policy_document" "app" {
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.data.arn}/*"]
  }
}

resource "aws_iam_role_policy" "app" {
  name   = "read-data-bucket"
  role   = aws_iam_role.app.id
  policy = data.aws_iam_policy_document.app.json
}
