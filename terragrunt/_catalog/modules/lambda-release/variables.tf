variable "function_name" {
  description = "Name of the Lambda function to release"
  type        = string
}

variable "initial_version" {
  description = "Version the alias points to when it is created. Later changes are made by CodeDeploy"
  type        = string
}

variable "deployment_config_name" {
  description = "CodeDeploy rollout strategy, e.g. CodeDeployDefault.LambdaCanary10Percent5Minutes."
  type        = string

  validation {
    condition     = startswith(var.deployment_config_name, "CodeDeployDefault.Lambda")
    error_message = "deployment_config_name must be a CodeDeployDefault.Lambda* configuration."
  }
}
