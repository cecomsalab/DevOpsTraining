# Component: web
# Owner: peer 1
# A public web page running in its own namespace.
# Rules: every name starts with "web", the file depends only on core.tf.

variable "web_enabled" {
  description = "Deploy the web component."
  type        = bool
  default     = true
}

variable "web_replicas" {
  description = "Number of web pods."
  type        = number
  default     = 1
}

variable "web_image" {
  description = "Container image of the web page."
  type        = string
  default     = "mcr.microsoft.com/azuredocs/aks-helloworld:v1"
}

locals {
  web_count  = var.web_enabled ? 1 : 0
  web_labels = { app = "web", component = "web" }
}

resource "kubernetes_namespace_v1" "web" {
  count = local.web_count

  metadata {
    name   = "web"
    labels = { component = "web", managed_by = "terraform" }
  }
}

resource "kubernetes_deployment_v1" "web" {
  count = local.web_count

  metadata {
    name      = "web"
    namespace = kubernetes_namespace_v1.web[0].metadata[0].name
    labels    = local.web_labels
  }

  spec {
    replicas = var.web_replicas

    selector {
      match_labels = local.web_labels
    }

    template {
      metadata {
        labels = local.web_labels
      }

      spec {
        container {
          name  = "web"
          image = var.web_image

          port {
            container_port = 80
          }

          env {
            name  = "TITLE"
            value = "DevOps course capstone: ${var.team_name}"
          }

          resources {
            requests = { cpu = "50m", memory = "64Mi" }
            limits   = { cpu = "250m", memory = "128Mi" }
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "web" {
  count = local.web_count

  metadata {
    name      = "web"
    namespace = kubernetes_namespace_v1.web[0].metadata[0].name
  }

  spec {
    selector = local.web_labels
    type     = "LoadBalancer"

    port {
      port        = 80
      target_port = 80
    }
  }
}

output "web_url" {
  description = "Public URL of the web page (null when the component is disabled)."
  value       = try("http://${kubernetes_service_v1.web[0].status[0].load_balancer[0].ingress[0].ip}", null)
}
