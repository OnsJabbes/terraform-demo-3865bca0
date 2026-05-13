variable "aws_region" {
  type        = string
  description = "AWS region for deployment."
  default     = "us-east-1"
}

variable "db_username" {
  type        = string
  description = "Master username for the RDS instance."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Master password for the RDS instance."
  sensitive   = true
}

variable "db_name" {
  type        = string
  description = "Initial database name."
  default     = "demoapp"
}
