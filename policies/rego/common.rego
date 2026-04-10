package common.secrets

# Deny hardcoded credentials
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]

  # Check environment variables for potential secrets
  env := container.env[_]
  contains(lower(env.name), "password")
  contains(env.value, "$")

  msg := sprintf("Container '%s' has potential secret in env variable '%s'", [container.name, env.name])
}

# Deny secrets in configmaps
deny[msg] {
  input.kind == "ConfigMap"
  data := input.data
  some key
  contains(lower(key), "secret") == false

  # Don't alert on non-secret configmaps
  count(data) > 0
}

# Check for empty passwords
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]

  env := container.env[_]
  env.name == "PASSWORD"
  env.value == ""

  msg := sprintf("Container '%s' has empty PASSWORD environment variable", [container.name])
}

package common.network

# Deny services without selector
deny[msg] {
  input.kind == "Service"
  not input.spec.selector
  not input.spec._namespace
  msg := "Service must have a selector"
}

# Deny services with ClusterIP type for production
deny[msg] {
  input.kind == "Service"
  input.metadata.labels.environment == "production"
  input.spec.type == "ClusterIP"
  msg := "Production services should use LoadBalancer or NodePort"
}
