terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.20"
    }
  }
}

# Auth uses Application Default Credentials. Run once:
#   gcloud auth application-default login
provider "google" {
  project = var.project
  region  = var.region
}

locals {
  image = "${var.region}-docker.pkg.dev/${var.project}/${var.repo_name}/ollama:${var.image_tag}"
}

# Dedicated Artifact Registry repo for the Gemma image.
resource "google_artifact_registry_repository" "gemma" {
  location      = var.region
  repository_id = var.repo_name
  format        = "DOCKER"
  description   = "Gemma Ollama inference image for Cloud Run"
}

# Private Cloud Run service with one L4 GPU, scale-to-zero.
resource "google_cloud_run_v2_service" "gemma" {
  name     = var.service_name
  location = var.region

  # A public URL exists, but access is gated by IAM (no allUsers below).
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    gpu_zonal_redundancy_disabled = true

    scaling {
      min_instance_count = var.min_instances
      max_instance_count = var.max_instances
    }

    # Model load into GPU memory takes time after a cold start.
    timeout = "600s"

    containers {
      image = local.image

      resources {
        cpu_idle          = false
        startup_cpu_boost = true
        limits = {
          cpu              = "8"
          memory           = "32Gi"
          "nvidia.com/gpu" = "1"
        }
      }

      ports {
        container_port = 8080
      }

      startup_probe {
        tcp_socket {
          port = 8080
        }
        initial_delay_seconds = 30
        period_seconds        = 10
        failure_threshold     = 30
        timeout_seconds       = 5
      }
    }

    node_selector {
      accelerator = "nvidia-l4"
    }

    labels = {
      model = lower(replace(replace(var.model, ":", "_"), ".", "-"))
    }
  }
}

# Private access: only the named member may invoke. No allUsers binding.
resource "google_cloud_run_v2_service_iam_member" "invoker" {
  project  = var.project
  location = var.region
  name     = google_cloud_run_v2_service.gemma.name
  role     = "roles/run.invoker"
  member   = var.invoker_member
}
