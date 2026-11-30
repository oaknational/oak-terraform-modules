variable "name_parts" {
  description = "The parts of the name, see the naming convention doc for more information"
  type = object({
    domain = string
    region = optional(string, "ldn")
    app    = string
  })
  nullable = false

  validation {
    condition     = can(regex("^[a-z]{2}$", var.name_parts.domain))
    error_message = "Domain part of the name should be exactly 2 lowercase chars"
  }

  validation {
    condition     = can(regex("^[a-z]{3}$", var.name_parts.region))
    error_message = "Region part of the name should be exactly 3 lowercase chars"
  }

  validation {
    condition     = can(regex("^[a-z-]+$", join("-", values(var.name_parts))))
    error_message = "Name parts should only contain lowercase letters or -"
  }
}

variable "cpu_allocation" {
  description = "The number of vCPUs allocated to the job (1, 2, 4, 6, or 8)"
  type        = number
  nullable    = false
  default     = 1

  validation {
    condition     = contains([1, 2, 4, 6, 8], var.cpu_allocation)
    error_message = "CPU allocation must be one of: 1, 2, 4, 6, 8."
  }
}

variable "memory_allocation" {
  description = "Memory allocation in Gi (0.5 or whole numbers between 1-32)"
  type        = number
  nullable    = false
  default     = 1

  validation {
    condition = (
      (var.memory_allocation == 0.5 ||
        (var.memory_allocation >= 1 &&
          var.memory_allocation <= 32 &&
      floor(var.memory_allocation) == var.memory_allocation))
    )
    error_message = "Memory allocation must be 0.5 or whole numbers between 1-32"
  }

  validation {
    condition = (
      (var.memory_allocation < 4 || var.cpu_allocation >= 2) &&
      (var.memory_allocation < 8 || var.cpu_allocation >= 4) &&
      (var.memory_allocation < 16 || var.cpu_allocation >= 6) &&
      (var.memory_allocation < 24 || var.cpu_allocation >= 8)
    )
    error_message = <<-EOT
    Memory allocation must respect CPU requirements:
    More than 4 GiB needs 2vCPU,
    More than 8 GiB needs 4vCPU,
    More than 16 GiB needs 6vCPU,
    More than 24 GiB needs 8vCPU.
    EOT
  }
}

variable "env" {
  description = "The environment"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]+$", var.env))
    error_message = "Env should only contain lower case letters"
  }
}

variable "docker_image" {
  description = "The id of the docker image to deploy"
  type        = string
  nullable    = false
}

variable "google_cloud_region" {
  description = "The Google Cloud region to deploy in (use Google Cloud names)"
  type        = string
  nullable    = false
  default     = "europe-west2"
}

variable "environment_variables" {
  description = "Environment variables for the job"
  type = list(object({
    name  = string
    value = string
  }))
  nullable = false
  default  = []
}

variable "job_service_account_email" {
  description = "The email of the service account used to run the Cloud Run job"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z-]+@[a-z-]+.iam.gserviceaccount.com$", var.job_service_account_email))
    error_message = "Service account is not a valid GCP account"
  }
}

variable "scheduler_service_account_email" {
  description = "The email of the service account used by Cloud Scheduler to authenticate and invoke the job"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z-]+@[a-z-]+.iam.gserviceaccount.com$", var.scheduler_service_account_email))
    error_message = "Service account is not a valid GCP account"
  }
}

variable "schedule" {
  description = "A list of crons formatted times to schedule a job execution"
  type = object({
    crons     = list(string)
    time_zone = optional(string, "Europe/London")
  })
  nullable = true
  default  = null

  validation {
    condition = alltrue([
      for c in try(var.schedule.crons, []) : can(
        regex("^[\\d\\*]{1,2} [\\d\\*]{1,2} [\\d\\*]{1,2} [\\d\\*]{1,2} [\\d\\*]$", c)
      )
    ])
    error_message = "Invalid formatted cron"
  }
}

variable "max_retries" {
  description = "How many times Cloud Run retries a failed task before failing the execution (0-10). Set 0 for jobs that must never be re-run automatically"
  type        = number
  nullable    = false
  default     = 3

  validation {
    condition     = var.max_retries >= 0 && var.max_retries <= 10 && floor(var.max_retries) == var.max_retries
    error_message = "Max retries must be a whole number between 0 and 10"
  }
}

variable "task_timeout_seconds" {
  description = "How long a task may run, in seconds, before Cloud Run stops it (1-86400, i.e. up to 24 hours)"
  type        = number
  nullable    = false
  default     = 600

  validation {
    condition = (
      var.task_timeout_seconds >= 1 &&
      var.task_timeout_seconds <= 86400 &&
      floor(var.task_timeout_seconds) == var.task_timeout_seconds
    )
    error_message = "Task timeout must be a whole number of seconds between 1 and 86400"
  }
}

variable "vpc_access" {
  description = <<-EOT
  Connect the job to a VPC with direct VPC egress, e.g. to reach Cloud SQL over private IP.
  network and subnetwork take a name or full resource name.
  egress is PRIVATE_RANGES_ONLY (default, public traffic goes straight to the internet) or ALL_TRAFFIC.
  Leave null for no VPC access.
  EOT
  type = object({
    network    = string
    subnetwork = string
    egress     = optional(string, "PRIVATE_RANGES_ONLY")
  })
  nullable = true
  default  = null

  validation {
    condition = var.vpc_access == null ? true : (
      var.vpc_access.network == null ? false : trimspace(var.vpc_access.network) != ""
    )
    error_message = "VPC network must not be empty"
  }

  validation {
    condition = var.vpc_access == null ? true : (
      var.vpc_access.subnetwork == null ? false : trimspace(var.vpc_access.subnetwork) != ""
    )
    error_message = "VPC subnetwork must not be empty"
  }

  validation {
    condition     = var.vpc_access == null ? true : contains(["PRIVATE_RANGES_ONLY", "ALL_TRAFFIC"], var.vpc_access.egress)
    error_message = "VPC egress must be PRIVATE_RANGES_ONLY or ALL_TRAFFIC"
  }
}

variable "secret_environment_variables" {
  description = <<-EOT
  Environment variables whose values come from Secret Manager.
  secret takes the secret name (same project) or projects/{project}/secrets/{name}.
  version defaults to "latest", so a new secret version is used from the next execution.
  The job service account needs roles/secretmanager.secretAccessor on each secret; this module does not grant it.
  EOT
  type = list(object({
    name    = string
    secret  = string
    version = optional(string, "latest")
  }))
  nullable = false
  default  = []

  validation {
    condition     = length(distinct([for v in var.secret_environment_variables : v.name])) == length(var.secret_environment_variables)
    error_message = "Secret environment variable names must be unique"
  }

  validation {
    condition = alltrue([
      for v in var.secret_environment_variables : v.secret == null ? false : trimspace(v.secret) != ""
    ])
    error_message = "Each secret environment variable needs a secret"
  }

  validation {
    condition = alltrue([
      for v in var.secret_environment_variables : trimspace(v.version) != ""
    ])
    error_message = "Secret version must not be empty. Use \"latest\" or a version number"
  }
}
