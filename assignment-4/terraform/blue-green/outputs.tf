output "alb_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.app.dns_name
}

output "alb_arn" {
  description = "ARN of the load balancer"
  value       = aws_lb.app.arn
}

output "blue_target_group_arn" {
  description = "ARN of blue target group"
  value       = aws_lb_target_group.blue.arn
}

output "green_target_group_arn" {
  description = "ARN of green target group"
  value       = aws_lb_target_group.green.arn
}

output "blue_asg_name" {
  description = "Name of blue Auto Scaling Group"
  value       = aws_autoscaling_group.blue.name
}

output "green_asg_name" {
  description = "Name of green Auto Scaling Group"
  value       = aws_autoscaling_group.green.name
}

output "main_listener_arn" {
  description = "ARN of main listener (production)"
  value       = aws_lb_listener.main.arn
}

output "test_listener_arn" {
  description = "ARN of test listener (smoke testing)"
  value       = aws_lb_listener.test.arn
}
