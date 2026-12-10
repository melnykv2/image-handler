output "state_machine_arn" {
  description = "Start an execution of this state machine to run a measurement."
  value       = aws_serverlessapplicationrepository_cloudformation_stack.this.outputs["StateMachineARN"]
}

output "function_arn" {
  description = "ARN of the copy to pass as lambdaARN when starting a measurement."
  value       = aws_lambda_function.copy.arn
}
