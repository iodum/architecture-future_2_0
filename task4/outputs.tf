output "dwh_server_ip" {
  description = "Внутренний IP адрес DWH сервера"
  value       = aws_instance.dwh_server.private_ip
}

output "etl_server_ip" {
  description = "Внутренний IP адрес ETL сервера"
  value       = aws_instance.etl_server.private_ip
}

output "portal_external_ip" {
  description = "Внешний IP адрес портала самообслуживания"
  value       = aws_instance.portal_server.public_ip
}

output "portal_lb_dns" {
  description = "DNS имя Load Balancer портала"
  value       = aws_lb.portal_lb.dns_name
}

output "rds_endpoint" {
  description = "Endpoint RDS базы данных"
  value       = aws_db_instance.analytics_db.endpoint
}

output "data_lake_bucket" {
  description = "Имя бакета Data Lake"
  value       = aws_s3_bucket.data_lake.bucket
}

output "vpc_id" {
  description = "ID созданной VPC"
  value       = aws_vpc.analytics_vpc.id
}
