locals {
  app_name_title  = title(replace(var.name_parts.app, "-", " "))
  env_var_records = { for v in var.environment_variables : v.name => v.value }
  secret_env_var_records = {
    for v in var.secret_environment_variables : v.name => { secret = v.secret, version = v.version }
  }
}

resource "google_cloud_run_v2_job" "this" {
  name = "${var.name_parts.domain}-${var.env}-${var.name_parts.region}-${var.name_parts.app}"

  location            = var.google_cloud_region
  deletion_protection = false

  template {
    template {
      containers {
        image = var.docker_image

        dynamic "env" {
          for_each = local.env_var_records

          content {
            name  = env.key
            value = env.value
          }
        }

        dynamic "env" {
          for_each = local.secret_env_var_records

          content {
            name = env.key

            value_source {
              secret_key_ref {
                secret  = env.value.secret
                version = env.value.version
              }
            }
          }
        }

        resources {
          limits = {
            cpu    = var.cpu_allocation
            memory = "${var.memory_allocation}Gi"
          }
        }
      }
      timeout         = "${var.task_timeout_seconds}s"
      max_retries     = var.max_retries
      service_account = var.job_service_account_email

      dynamic "vpc_access" {
        for_each = var.vpc_access == null ? [] : [var.vpc_access]

        content {
          egress = vpc_access.value.egress

          network_interfaces {
            network    = vpc_access.value.network
            subnetwork = vpc_access.value.subnetwork
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = length(setintersection(keys(local.env_var_records), keys(local.secret_env_var_records))) == 0
      error_message = "A name is used in both environment_variables and secret_environment_variables: ${join(", ", setintersection(keys(local.env_var_records), keys(local.secret_env_var_records)))}"
    }
  }
}

resource "google_cloud_scheduler_job" "this" {
  for_each = toset(try(var.schedule.crons, []))

  name        = "${var.name_parts.domain}-${var.env}-${var.name_parts.region}-${var.name_parts.app}-cron"
  description = "Do a daily update of ${var.env} ${local.app_name_title}"
  schedule    = each.key
  time_zone   = var.schedule.time_zone

  region = var.google_cloud_region

  http_target {
    http_method = "POST"
    uri = join("", [
      "https://",
      google_cloud_run_v2_job.this.location,
      "-run.googleapis.com/apis/run.googleapis.com/v1/namespaces/",
      google_cloud_run_v2_job.this.project,
      "/jobs/",
      google_cloud_run_v2_job.this.name,
      ":run"
    ])
    oauth_token {
      service_account_email = var.scheduler_service_account_email
      scope                 = "https://www.googleapis.com/auth/cloud-platform"
    }
  }
}
