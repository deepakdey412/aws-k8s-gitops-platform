; ==============================================================================
; inventory.tpl
; Template rendered by Terraform (templatefile) into
; ansible/inventory/hosts.ini using live IP addresses from the apply.
; ==============================================================================

[jenkins]
${jenkins_name} ansible_host=${jenkins_public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${ssh_key_path}

[k8s_master]
${k8s_master_name} ansible_host=${k8s_master_private_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${ssh_key_path} ansible_ssh_common_args='-o ProxyJump=ubuntu@${jenkins_public_ip}'

[k8s_workers]
${k8s_worker1_name} ansible_host=${k8s_worker1_private_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${ssh_key_path} ansible_ssh_common_args='-o ProxyJump=ubuntu@${jenkins_public_ip}'
${k8s_worker2_name} ansible_host=${k8s_worker2_private_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${ssh_key_path} ansible_ssh_common_args='-o ProxyJump=ubuntu@${jenkins_public_ip}'

[k8s_cluster:children]
k8s_master
k8s_workers

[all:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_extra_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
