output "random_suffix" {
  value = random_string.suffix.result
}

output "scripts_bucket_name" {
  value = aws_s3_bucket.scripts.id
}

output "scripts_bucket_arn" {
  value = aws_s3_bucket.scripts.arn
}

output "temp_bucket_name" {
  value = aws_s3_bucket.temp.id
}

output "temp_bucket_arn" {
  value = aws_s3_bucket.temp.arn
}

output "output_bucket_name" {
  value = aws_s3_bucket.output.id
}

output "output_bucket_arn" {
  value = aws_s3_bucket.output.arn
}

output "vpc_id" {
  value = aws_vpc.demo.id
}

output "public_subnet_id" {
  value = aws_subnet.public.id
}

output "private_subnet_id" {
  value = aws_subnet.private.id
}

output "rds_security_group_id" {
  value = aws_security_group.rds.id
}

output "db_subnet_group_name" {
  value = aws_db_subnet_group.demo.name
}

output "db_instance_id" {
  value = aws_db_instance.demo.id
}

output "db_instance_arn" {
  value = aws_db_instance.demo.arn
}

output "db_instance_address" {
  value = aws_db_instance.demo.address
}

output "db_instance_endpoint" {
  value = aws_db_instance.demo.endpoint
}

output "db_instance_port" {
  value = aws_db_instance.demo.port
}

output "db_instance_resource_id" {
  value = aws_db_instance.demo.resource_id
}

output "pipeline_role_arn" {
  value = aws_iam_role.pipeline.arn
}

output "pipeline_role_name" {
  value = aws_iam_role.pipeline.name
}

output "pipeline_policy_arn" {
  value = aws_iam_policy.pipeline_s3_access.arn
}

output "rds_monitoring_role_arn" {
  value = aws_iam_role.rds_monitoring.arn
}

output "rds_s3_read_policy_arn" {
  value = aws_iam_policy.rds_s3_read.arn
}
