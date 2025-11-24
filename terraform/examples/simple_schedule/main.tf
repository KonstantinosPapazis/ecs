module "ecs_scheduled_task" {
  source = "../../modules/ecs_scheduled_task"

  name_prefix         = "example-task"
  schedule_expression = "rate(1 hour)"
  container_image     = "public.ecr.aws/docker/library/alpine:latest"

  # Using dummy subnet IDs for validation purposes
  subnet_ids = ["subnet-12345678", "subnet-87654321"]

  container_environment = [
    {
      name  = "EXAMPLE_VAR"
      value = "example_value"
    }
  ]

  tags = {
    Environment = "dev"
    Terraform   = "true"
  }
}

output "cluster_arn" {
  value = module.ecs_scheduled_task.cluster_arn
}
