variable "project" {
  description = "Your GCP project ID (must have billing enabled)"
  type        = string
  # No default on purpose — set this in terraform.tfvars.
}

variable "invoker_member" {
  description = "IAM member allowed to call the private service, e.g. user:you@example.com"
  type        = string
  # No default on purpose — set this in terraform.tfvars.
}

variable "region" {
  description = "Region with Cloud Run L4 GPU support (europe-west1, europe-west4, us-central1, us-east4, asia-southeast1)"
  type        = string
  default     = "europe-west1"
}

variable "service_name" {
  description = "Cloud Run service name"
  type        = string
  default     = "gemma"
}

variable "repo_name" {
  description = "Artifact Registry repository name"
  type        = string
  default     = "gemma"
}

variable "image_tag" {
  description = "Container image tag (built via gcloud builds submit)"
  type        = string
  default     = "latest"
}

variable "model" {
  description = "Ollama model baked into the image (used for a label)"
  type        = string
  default     = "gemma4:12b-it-q4_K_M"
}

variable "min_instances" {
  description = "Min instances; 0 = scale to zero (no idle GPU cost)"
  type        = number
  default     = 0
}

variable "max_instances" {
  description = "Max instances"
  type        = number
  default     = 1
}
