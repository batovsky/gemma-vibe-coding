# Bonus: Run Gemma on Cloud Run with a GPU

> **Optional extra — not part of the workshop.** The workshop runs Gemma
> locally (see the main [GUIDE](../GUIDE.md)). This tutorial is for the
> curious: deploy your *own* Gemma inference server on Google Cloud Run
> with an NVIDIA L4 GPU, in *your own* GCP project. Great for trying the
> larger models that don't fit a laptop.

> ⚠️ **This costs money.** A Cloud Run L4 GPU is billed while the service
> is running. It scales to zero when idle (no cost at rest), but every
> request spins it up. **Run `terraform destroy` when you're done.** You
> are responsible for the charges in your own project.

## What you'll build

An Ollama server, with a Gemma model baked into the container image,
running on Cloud Run behind a **private** (IAM-authenticated) URL. You
call it from your shell with the same `/api/generate` API you used
locally — the only difference is the URL and an identity token on each
request (the `env.sh` helper handles that for you).

## Prerequisites

- A GCP project with **billing enabled**.
- [`gcloud`](https://cloud.google.com/sdk/docs/install) and
  [`terraform`](https://developer.hashicorp.com/terraform/install).
- No local Docker needed — the image is built by Cloud Build.
- These files (from this `cloud-run/` folder): `main.tf`, `variables.tf`,
  `outputs.tf`, `Dockerfile`, `entrypoint.sh`, `env.sh`, and
  `terraform.tfvars.example`.

## 1. Sign in

```bash
gcloud auth login
gcloud auth application-default login
```

## 2. Enable the APIs

```bash
gcloud services enable \
  run.googleapis.com \
  artifactregistry.googleapis.com \
  cloudbuild.googleapis.com \
  --project=YOUR_PROJECT_ID
```

## 3. Set your inputs

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
project        = "YOUR_PROJECT_ID"
invoker_member = "user:you@example.com"   # your own account
```

## 4. Create the image repository

```bash
terraform init
terraform apply -target=google_artifact_registry_repository.gemma
```

## 5. Build the image (model baked in)

Cloud Build builds the container and pushes it to Artifact Registry. The
default model is `gemma4:12b-it-q4_K_M` (~7.5 GB), so this takes a while.

```bash
gcloud builds submit \
  --project=YOUR_PROJECT_ID \
  --tag europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/gemma/ollama:latest \
  --timeout=3600 .
```

> If you changed `region` in your tfvars, use that region in the tag too.

## 6. Deploy the GPU service

```bash
terraform apply
```

This takes several minutes — Cloud Run provisions the GPU and loads the
model. When it finishes, note the output:

```
service_url = "https://gemma-XXXXXXXX-ew.a.run.app"
```

## 7. Talk to it

The service is private, so each request needs an identity token. A helper
is provided:

```bash
source env.sh          # sets GEMMA_URL, defines gemma() and gemma_tags()

gemma_tags             # auth check — lists the model
gemma "Write a haiku about serverless GPUs"
```

Or with plain `curl`:

```bash
URL=$(terraform output -raw service_url)
TOKEN=$(gcloud auth print-identity-token)
curl -s -H "Authorization: Bearer $TOKEN" "$URL/api/generate" \
  -d '{"model":"gemma4:12b-it-q4_K_M","prompt":"hi","stream":false,"think":false}'
```

> **Cold start:** the first request after the service has been idle takes
> tens of seconds while the model loads into the GPU. Later requests are
> fast.

## 8. GPU quota

Cloud Run L4 GPUs are available in `europe-west1`, `europe-west4`,
`us-central1`, `us-east4`, and `asia-southeast1`. New projects get a small
default L4 quota per region on first deploy. If deployment fails with a
quota error, request an increase in the Cloud console (Quotas) or try
another supported region.

## 9. Stop paying: tear it down

```bash
terraform destroy
```

Scale-to-zero (`min_instances = 0`, the default) means an idle service
costs nothing, but `destroy` removes everything for good measure.

## 10. Try a bigger model

Edit the `MODEL` line at the top of the `Dockerfile`:

```dockerfile
ARG MODEL=gemma4:31b-it-q4_K_M
```

Then rebuild (step 5), redeploy (step 6), and point the helper at the new
model before calling it:

```bash
export GEMMA_MODEL=gemma4:31b-it-q4_K_M
source env.sh
gemma "hi"
```

> `gemma4:31b` is ~20 GB and tight on a single L4 — it may run out of GPU
> memory. `12b` is the safe default.
