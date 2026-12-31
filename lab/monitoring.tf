# ---------- Logging ----------
resource "aws_cloudwatch_log_group" "trail" {
  name              = "/seclab/cloudtrail"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "flow" {
  name              = "/seclab/vpc-flow"
  retention_in_days = 30
}

data "aws_iam_policy_document" "assume_logs" {
  for_each = toset(["cloudtrail", "vpc-flow-logs"])
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["${each.key}.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "logs" {
  for_each           = data.aws_iam_policy_document.assume_logs
  name               = "seclab-${each.key}-logs"
  assume_role_policy = each.value.json
}

resource "aws_iam_role_policy" "logs" {
  for_each = aws_iam_role.logs
  name     = "write-logs"
  role     = each.value.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogGroups", "logs:DescribeLogStreams"]
      Resource = "arn:aws:logs:${var.region}:${local.account}:log-group:/seclab/*"
    }]
  })
}

resource "aws_cloudtrail" "lab" {
  name                          = "seclab-trail"
  s3_bucket_name                = aws_s3_bucket.logs.id
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.trail.arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.logs["cloudtrail"].arn
  depends_on                    = [aws_s3_bucket_policy.logs, aws_iam_role_policy.logs]
}

resource "aws_flow_log" "lab" {
  vpc_id          = aws_vpc.lab.id
  traffic_type    = "ALL"
  log_destination = aws_cloudwatch_log_group.flow.arn
  iam_role_arn    = aws_iam_role.logs["vpc-flow-logs"].arn
}

# ---------- Alerts ----------
resource "aws_sns_topic" "alerts" {
  name = "seclab-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

locals {
  alerts = {
    unauthorized-api = "{ ($.errorCode = \"*UnauthorizedOperation\") || ($.errorCode = \"AccessDenied*\") }"
    root-usage       = "{ $.userIdentity.type = \"Root\" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != \"AwsServiceEvent\" }"
    sg-changes       = "{ ($.eventName = AuthorizeSecurityGroupIngress) || ($.eventName = RevokeSecurityGroupIngress) || ($.eventName = CreateSecurityGroup) || ($.eventName = DeleteSecurityGroup) }"
  }
}

resource "aws_cloudwatch_log_metric_filter" "alert" {
  for_each       = local.alerts
  name           = each.key
  log_group_name = aws_cloudwatch_log_group.trail.name
  pattern        = each.value
  metric_transformation {
    name      = each.key
    namespace = "SecLab"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "alert" {
  for_each            = local.alerts
  alarm_name          = "seclab-${each.key}"
  namespace           = "SecLab"
  metric_name         = each.key
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
