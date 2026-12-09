# =============================================================================
# Uebernahme der bestehenden Umgebung (bis 2026-12 "tictactest-dev" im Root-Modul iac/)
# als staging. Die moved-Bloecke sagen OpenTofu, dass die Ressourcen jetzt im Modul liegen -
# ohne sie wuerde "tofu plan" alles loeschen und neu erstellen (neue IP, neue Buckets, neue URLs).
# =============================================================================

moved {
  from = aws_security_group.tictactest_sg
  to   = module.tictactest.aws_security_group.tictactest_sg
}
moved {
  from = aws_vpc_security_group_ingress_rule.http
  to   = module.tictactest.aws_vpc_security_group_ingress_rule.http
}
moved {
  from = aws_vpc_security_group_egress_rule.all
  to   = module.tictactest.aws_vpc_security_group_egress_rule.all
}
moved {
  from = aws_instance.tictactest_server
  to   = module.tictactest.aws_instance.tictactest_server
}
moved {
  from = aws_eip.tictactest
  to   = module.tictactest.aws_eip.tictactest
}
moved {
  from = aws_cloudformation_stack.buckets
  to   = module.tictactest.aws_cloudformation_stack.buckets
}
moved {
  from = aws_s3_bucket_public_access_block.artifacts
  to   = module.tictactest.aws_s3_bucket_public_access_block.artifacts
}
moved {
  from = aws_s3_bucket_ownership_controls.frontend
  to   = module.tictactest.aws_s3_bucket_ownership_controls.frontend
}
moved {
  from = aws_s3_bucket_public_access_block.frontend
  to   = module.tictactest.aws_s3_bucket_public_access_block.frontend
}
moved {
  from = aws_s3_bucket_policy.frontend_public_read
  to   = module.tictactest.aws_s3_bucket_policy.frontend_public_read
}
moved {
  from = aws_s3_bucket_website_configuration.frontend
  to   = module.tictactest.aws_s3_bucket_website_configuration.frontend
}
moved {
  from = aws_s3_object.frontend_config
  to   = module.tictactest.aws_s3_object.frontend_config
}
