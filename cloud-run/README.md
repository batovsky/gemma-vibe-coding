# Gemma on Cloud Run (GPU) — optional bonus

> **Not part of the workshop.** The workshop runs Gemma locally (see the
> main [GUIDE](../GUIDE.md)). This folder is for the curious: deploy your
> own Gemma inference server on Google Cloud Run with an NVIDIA L4 GPU, in
> your own GCP project — handy for trying the larger models that don't fit
> a laptop.

⚠️ **This costs money.** A Cloud Run L4 GPU bills while it runs (it scales
to zero when idle). Always `terraform destroy` when you're done.

## Start here

**→ [TUTORIAL.md](TUTORIAL.md)** — step-by-step deployment guide.

## What's in this folder

| File | Purpose |
|---|---|
| [`TUTORIAL.md`](TUTORIAL.md) | Step-by-step guide (sign-in → deploy → use → tear down) |
| `main.tf` | Artifact Registry repo + private, scale-to-zero Cloud Run GPU service |
| `variables.tf` | Inputs — `project` and `invoker_member` are required |
| `outputs.tf` | Service URL, image, model |
| `Dockerfile` | Ollama image with the Gemma model baked in |
| `entrypoint.sh` | Container start script |
| `env.sh` | Shell helper: `gemma` / `gemma_tags` (adds the identity token) |
| `terraform.tfvars.example` | Copy to `terraform.tfvars` and fill in your values |

## In one glance

```bash
gcloud auth login && gcloud auth application-default login
cp terraform.tfvars.example terraform.tfvars   # set project + invoker_member
terraform init
terraform apply -target=google_artifact_registry_repository.gemma
gcloud builds submit --project=YOUR_PROJECT_ID \
  --tag europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/gemma/ollama:latest --timeout=3600 .
terraform apply
source env.sh && gemma "Write a haiku about serverless GPUs"
# when done:
terraform destroy
```

See [TUTORIAL.md](TUTORIAL.md) for the full explanation of each step,
GPU quota notes, and how to swap in a bigger model.
