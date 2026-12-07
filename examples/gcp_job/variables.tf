variable "region" {
  description = "The Google Cloud region to deploy in (use Google Cloud names)"
  type        = string
  nullable    = false
  default     = "europe-west2"
}

variable "job_service_account_email" {
  description = "The email of the service account the job runs as"
  type        = string
}

variable "scheduler_service_account_email" {
  description = "The email of the service account Cloud Scheduler uses to run the job"
  type        = string
}

variable "env" {
  description = "The environment name"
  type        = string
}

variable "tag_id" {
  description = "The tag id of the docker image"
  type        = string
  nullable    = false
}

variable "vpc_network" {
  description = "The VPC network the job connects to, e.g. the Cloud SQL private network"
  type        = string
}

variable "vpc_subnetwork" {
  description = "The subnetwork in that VPC that the job takes its IPs from"
  type        = string
}
