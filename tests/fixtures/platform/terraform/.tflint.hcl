plugin "terraform" {
  enabled = true
  preset  = "all"
}

# The fixtures are single files, so the standard file layout does not apply.
rule "terraform_standard_module_structure" {
  enabled = false
}
