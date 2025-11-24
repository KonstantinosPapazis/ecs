output "cluster_arn" {
  description = "ARN of the ECS Cluster"
  value       = local.cluster_arn
}

output "task_definition_arn" {
  description = "ARN of the Task Definition"
  value       = aws_ecs_task_definition.this.arn
}

output "schedule_arn" {
  description = "ARN of the EventBridge Schedule"
  value       = aws_scheduler_schedule.this.arn
}

output "log_group_name" {
  description = "Name of the CloudWatch Log Group"
  value       = aws_cloudwatch_log_group.this.name
}
