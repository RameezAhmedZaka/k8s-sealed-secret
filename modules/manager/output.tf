output "bastion_instance_id" {
  value = aws_instance.manager.id
}

output "manager_public_ip" {
  value = aws_instance.manager.public_ip
}

output "fetch_kubeconfig_id" {
  value = null_resource.fetch_kubeconfig.id
}
output "wait_for_ssm_id" {
  value = null_resource.wait_for_ssm.id
}

output "manager_instance_id" {
  value = aws_instance.manager.id
}

