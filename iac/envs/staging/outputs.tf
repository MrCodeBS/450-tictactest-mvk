# Durchreichen der Modul-Outputs (Schnittstelle fuer Menschen und Pipeline)
output "frontend_url" { value = module.tictactest.frontend_url }
output "console_url" { value = module.tictactest.console_url }
output "version_url" { value = module.tictactest.version_url }
output "instance_id" { value = module.tictactest.instance_id }
output "public_ip" { value = module.tictactest.public_ip }
output "artifacts_bucket" { value = module.tictactest.artifacts_bucket }
output "frontend_bucket" { value = module.tictactest.frontend_bucket }
output "aws_region" { value = module.tictactest.aws_region }
output "github_variables" { value = module.tictactest.github_variables }
