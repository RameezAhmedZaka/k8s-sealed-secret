# ----------------------------
# Install Sealed Secrets via Helm
# -----------------------------

resource "helm_release" "sealed_secrets" {
  depends_on = [var.wait_for_ssm_id]

  name             = "sealed-secrets"
  repository       = "https://bitnami-labs.github.io/sealed-secrets"
  chart            = "sealed-secrets"
  namespace        = "kube-system"
  create_namespace = false
  version          = "2.16.2"
}

# ----------------------------
# Install kubeseal CLI + Seal and Apply Secret (Remote)
# -----------------------------
resource "aws_ssm_document" "install_kubeseal" {
  name          = "install_kubeseal"
  document_type = "Command"

  content = jsonencode({
    schemaVersion = "2.2",
    description   = "Run commands to install kubeseal",
    mainSteps = [
      {
        action = "aws:runShellScript",
        name   = "run_install_kubeseal",
        inputs = {
          runCommand = [
            "#!/bin/bash",
            "curl -OL https://github.com/bitnami-labs/sealed-secrets/releases/download/v0.32.2/kubeseal-0.32.2-linux-amd64.tar.gz",
            "tar -xvzf kubeseal-0.32.2-linux-amd64.tar.gz kubeseal",
            "sudo install -m 755 kubeseal /usr/local/bin/kubeseal",
            "export KUBECONFIG=/root/.kube/config",
            "kubeseal --fetch-cert --controller-name=sealed-secrets --controller-namespace=kube-system > my-cluster-cert.pem",
            "kubectl create secret generic my-secret --from-literal=username=admin --from-literal=password=Test123 --dry-run=client -o yaml > /tmp/my-secret.yaml",
            "kubeseal --cert my-cluster-cert.pem --format yaml < /tmp/my-secret.yaml > /tmp/my-secret-sealed.yaml",
            "kubectl apply -f /tmp/my-secret-sealed.yaml"
          ]
        }
      }
    ]
  })
}

resource "null_resource" "run_kubeseal_ssm" {
  depends_on = [aws_ssm_document.install_kubeseal, helm_release.sealed_secrets]
  triggers = {
    always_run = timestamp()  # This changes every apply
  }
  provisioner "local-exec" {
    command = <<EOT
aws ssm send-command \
  --targets "Key=instanceIds,Values=${var.manager_instance_id}" \
  --document-name ${aws_ssm_document.install_kubeseal.name} \
  --region us-east-1
EOT
  }
}
