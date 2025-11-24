locals {
  cluster_name = var.create_cluster ? aws_ecs_cluster.this[0].name : var.cluster_name
  cluster_arn  = var.create_cluster ? aws_ecs_cluster.this[0].arn : data.aws_ecs_cluster.this[0].arn
}

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# -------------------------------------------------------------------------------------------------
# ECS Cluster
# -------------------------------------------------------------------------------------------------

resource "aws_ecs_cluster" "this" {
  count = var.create_cluster ? 1 : 0

  name = "${var.name_prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = var.tags
}

data "aws_ecs_cluster" "this" {
  count        = var.create_cluster ? 0 : 1
  cluster_name = var.cluster_name
}

# -------------------------------------------------------------------------------------------------
# CloudWatch Log Group
# -------------------------------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/ecs/${var.name_prefix}"
  retention_in_days = 30
  tags              = var.tags
}

# -------------------------------------------------------------------------------------------------
# IAM Roles
# -------------------------------------------------------------------------------------------------

# Task Execution Role (if not provided)
resource "aws_iam_role" "execution_role" {
  count = var.execution_role_arn == null ? 1 : 0

  name = "${var.name_prefix}-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "execution_role_policy" {
  count = var.execution_role_arn == null ? 1 : 0

  role       = aws_iam_role.execution_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Scheduler Role
resource "aws_iam_role" "scheduler_role" {
  name = "${var.name_prefix}-scheduler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "scheduler.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_policy" "scheduler_policy" {
  name = "${var.name_prefix}-scheduler-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:RunTask"
        ]
        Resource = [
          aws_ecs_task_definition.this.arn_without_revision,
          "${aws_ecs_task_definition.this.arn_without_revision}:*"
        ]
        Condition = {
          ArnLike = {
            "ecs:cluster" = local.cluster_arn
          }
        }
      },
      {
        Effect = "Allow"
        Action = "iam:PassRole"
        Resource = [
          var.execution_role_arn != null ? var.execution_role_arn : aws_iam_role.execution_role[0].arn,
          var.task_role_arn != null ? var.task_role_arn : "*" # Ideally restrict this if task_role is created
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "scheduler_policy_attachment" {
  role       = aws_iam_role.scheduler_role.name
  policy_arn = aws_iam_policy.scheduler_policy.arn
}

# -------------------------------------------------------------------------------------------------
# Task Definition
# -------------------------------------------------------------------------------------------------

resource "aws_ecs_task_definition" "this" {
  family                   = "${var.name_prefix}-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.container_cpu
  memory                   = var.container_memory
  execution_role_arn       = var.execution_role_arn != null ? var.execution_role_arn : aws_iam_role.execution_role[0].arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name        = "${var.name_prefix}-container"
      image       = var.container_image
      essential   = true
      environment = var.container_environment
      secrets     = var.container_secrets
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.this.name
          "awslogs-region"        = data.aws_region.current.id
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  tags = var.tags
}

# -------------------------------------------------------------------------------------------------
# EventBridge Scheduler
# -------------------------------------------------------------------------------------------------

resource "aws_scheduler_schedule" "this" {
  name       = "${var.name_prefix}-schedule"
  group_name = var.schedule_group_name
  state      = var.schedule_state

  flexible_time_window {
    mode = "OFF"
  }

  schedule_expression = var.schedule_expression

  target {
    arn      = local.cluster_arn
    role_arn = aws_iam_role.scheduler_role.arn

    ecs_parameters {
      task_definition_arn = aws_ecs_task_definition.this.arn_without_revision
      launch_type         = "FARGATE"
      platform_version    = "LATEST"

      network_configuration {
        subnets          = var.subnet_ids
        security_groups  = var.security_group_ids
        assign_public_ip = var.assign_public_ip
      }
    }
  }
}
