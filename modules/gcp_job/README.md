# Google Cloud Run Job

Deploys a single Cloud Run job which can be triggered by one or more cron schedules.

## Example

```hcl
module "instance" {
  source = "github.com/oaknational/oak-terraform-modules//modules/gcp_job"

  name_parts = {
    domain   = "eg"
    app      = "example"
  }

  env = "prod"

  docker_image = "europe-west2-docker.pkg.dev/example-org/xx/demo:v0.0.0"
  
  job_service_account_email = "example@example-org.iam.gserviceaccount.com"
  
  scheduler_service_account_email = "example@example-org.iam.gserviceaccount.com"

  environment_variables = [
    {
      name  = "ENV",
      value = var.env,
    },
  ]

  schedule = {
    crons = ["* * * * *"]
  }
}
```

## Optional settings

Every input, with its default and allowed values, is described in [variables.tf](variables.tf).

### Secrets

```hcl
secret_environment_variables = [
  {
    name   = "DATABASE_PASSWORD"
    secret = "eg-prod-database-password" # or projects/{project}/secrets/{name}
    # version = "latest" (default)
  },
]
```

With `version = "latest"`, each execution reads the newest secret version, so a rotation needs no apply. Pin a version number to control when a change rolls out.

The module does not grant access. Give the job service account `roles/secretmanager.secretAccessor` on each secret, or executions will fail.

### VPC access

```hcl
vpc_access = {
  network    = "projects/{project}/global/networks/{vpc}"
  subnetwork = "projects/{project}/regions/europe-west2/subnetworks/{subnet}"
  # egress = "PRIVATE_RANGES_ONLY" (default) or "ALL_TRAFFIC"
}
```

This uses direct VPC egress, not a Serverless VPC Access connector. The subnetwork needs enough free IPs for the job's tasks. With `PRIVATE_RANGES_ONLY`, traffic to private IPs (e.g. Cloud SQL) goes through the VPC, and public traffic goes straight to the internet.

### Following an image tag

`docker_image` can be a moving tag such as `…/demo:release`. Cloud Run jobs resolve a tag to a digest each time the job executes, so the next run uses whatever the tag points at, without a Terraform apply. Every task in one execution uses the same digest. Pin a version tag or a digest (`…/demo@sha256:…`) when each change should go through Terraform.
