terraform {
  required_version = ">= 1.9.0"
}

variable "replicas" {
  description = "How many copies to run."
  type        = number
  default     = 2

  validation {
    condition     = var.replicas >= 2
    error_message = "Run at least two copies, so one can be replaced safely."
  }
}

output "replicas" {
  description = "How many copies will run."
  value       = var.replicas
}
