# Create namespace untuk Jenkins
resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = "jenkins"
  }
}

# Create PersistentVolumeClaim (storage untuk Jenkins data)
resource "kubernetes_persistent_volume_claim" "jenkins_pvc" {
  metadata {
    name      = "jenkins-pvc"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  spec {
    access_modes = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = "10Gi"
      }
    }
  }
}

# Install Jenkins via Helm
resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  namespace  = kubernetes_namespace.jenkins.metadata[0].name
  version    = "4.9.2"

  values = [
    yamlencode({
      controller = {
        serviceType = "NodePort"
        nodePort    = 30081

        # Override image version agar kompatibel dengan plugin modern
        image = "jenkins/jenkins"
        tag   = "2.462.3-jdk17"

        # Admin credentials
        admin = {
          existingSecret = ""
          userKey        = "jenkins-admin-user"
          passwordKey    = "jenkins-admin-password"
        }

        adminUser     = "admin"
        adminPassword = "admin123"

        # Install required plugins
        installPlugins = [
          "kubernetes:latest",
          "workflow-aggregator:latest",
          "git:latest",
          "configuration-as-code:latest",
          "docker-workflow:latest",
          "github:latest",
          "pipeline-stage-view:latest",
          "credentials-binding:latest"
        ]

        # JVM options
        javaOpts = "-Xms512m -Xmx2048m"
      }

      persistence = {
        enabled       = true
        existingClaim = kubernetes_persistent_volume_claim.jenkins_pvc.metadata[0].name
      }
    })
  ]

  depends_on = [kubernetes_persistent_volume_claim.jenkins_pvc]
}

# Output info Jenkins
output "jenkins_info" {
  value = <<-EOT

    ================================
    Jenkins Installation Complete!
    ================================

    Access Jenkins UI:
    URL: http://$(minikube ip):30081

    Username: admin
    Password: admin123

  EOT
}
