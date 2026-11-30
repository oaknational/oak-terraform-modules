module "hosting" {
  source = "../../modules/gcp_job"

  # Follows the Oak standard naming convention
  name_parts = {
    domain = "xx"
    app    = "demo"
  }

  env = var.env

  docker_image = "europe-west2-docker.pkg.dev/example-org/xx/demo:${var.tag_id}"

  job_service_account_email       = var.job_service_account_email
  scheduler_service_account_email = var.scheduler_service_account_email

  max_retries          = 0
  task_timeout_seconds = 3600

  vpc_access = {
    network    = var.vpc_network
    subnetwork = var.vpc_subnetwork
  }

  environment_variables = [
    {
      name  = "ENV",
      value = var.env,
    },
  ]

  secret_environment_variables = [
    {
      name   = "DATABASE_PASSWORD"
      secret = "xx-demo-database-password"
    },
  ]

  schedule = {
    crons = ["25 * * * *"]
  }
}
