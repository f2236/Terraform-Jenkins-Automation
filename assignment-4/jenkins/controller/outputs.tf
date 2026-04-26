output "jenkins_controller_public_ip" {
  description = "Public IP address of Jenkins controller"
  value       = aws_eip.jenkins_controller.public_ip
}

output "jenkins_controller_private_ip" {
  description = "Private IP address of Jenkins controller"
  value       = aws_instance.jenkins_controller.private_ip
}

output "jenkins_controller_security_group_id" {
  description = "Security Group ID for Jenkins controller"
  value       = aws_security_group.jenkins_controller.id
}

output "jenkins_agent_private_ip" {
  description = "Private IP address of Jenkins build agent"
  value       = aws_instance.jenkins_agent.private_ip
}

output "jenkins_agent_security_group_id" {
  description = "Security Group ID for Jenkins agent"
  value       = aws_security_group.jenkins_agent.id
}

output "jenkins_url" {
  description = "Jenkins UI URL"
  value       = "http://${aws_eip.jenkins_controller.public_ip}:8080"
}

output "jenkins_controller_iam_role" {
  description = "IAM role name for Jenkins controller"
  value       = aws_iam_role.jenkins_controller_role.name
}

output "jenkins_agent_iam_role" {
  description = "IAM role name for Jenkins agent"
  value       = aws_iam_role.jenkins_agent_role.name
}
