variable "name_prefix" {
  description = "Prefix to be used for all resources"
  type        = string
}

variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
  default     = {}
}

# ECS Cluster
variable "create_cluster" {
  description = "Whether to create a new ECS cluster"
  type        = bool
  default     = true
}

variable "cluster_name" {
  description = "Name of the ECS cluster. If create_cluster is false, this must be the name of an existing cluster."
  type        = string
  default     = null
}

# Task Definition
variable "container_image" {
  description = "The image used to start a container"
  type        = string
}

variable "container_cpu" {
  description = "The number of cpu units used by the task"
  type        = number
  default     = 256
}

variable "container_memory" {
  description = "The amount (in MiB) of memory used by the task"
  type        = number
  default     = 512
}

variable "container_environment" {
  description = "The environment variables to pass to a container"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "container_secrets" {
  description = "The secrets to pass to the container"
  type = list(object({
    name      = string
    valueFrom = string
  }))
  default = []
}

variable "task_role_arn" {
  description = "ARN of IAM role that allows your Amazon ECS container task to make calls to other AWS services"
  type        = string
  default     = null
}

variable "execution_role_arn" {
  description = "ARN of the task execution role that the Amazon ECS container agent and the Docker daemon can assume"
  type        = string
  default     = null
}

# Network
variable "subnet_ids" {
  description = "List of subnet IDs for the task"
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security groups for the task"
  type        = list(string)
  default     = []
}

variable "assign_public_ip" {
  description = "Assign a public IP address to the ENI (Fargate launch type only)"
  type        = bool
  default     = false
}

# Schedule
variable "schedule_expression" {
  description = "The scheduling expression. For example, 'cron(0 20 * * ? *)' or 'rate(5 minutes)'"
  type        = string
}

variable "schedule_state" {
  description = "State of the schedule. Can be ENABLED or DISABLED"
  type        = string
  default     = "ENABLED"
}

variable "schedule_group_name" {
  description = "Name of the schedule group. If not provided, 'default' is used."
  type        = string
  default     = "default"
}
