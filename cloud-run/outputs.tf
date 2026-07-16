output "service_url" {
  description = "HTTPS URL of the private Cloud Run service"
  value       = google_cloud_run_v2_service.gemma.uri
}

output "image" {
  description = "Container image the service runs"
  value       = local.image
}

output "model" {
  description = "Model baked into the image"
  value       = var.model
}
