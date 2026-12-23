run "uses_two_by_default" {
  command = plan

  assert {
    condition     = output.replicas == 2
    error_message = "The default should be two."
  }
}

run "rejects_one" {
  command = plan

  variables {
    replicas = 1
  }

  expect_failures = [var.replicas]
}
