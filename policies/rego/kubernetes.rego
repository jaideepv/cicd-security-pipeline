package kubernetes.common

import data.kubernetes

# Deny containers running as root
deny[msg] {
  input.kind == "Deployment"
  not input.spec.template.spec.securityContext.runAsNonRoot
  msg := "Containers must not run as root. Add 'securityContext.runAsNonRoot: true'"
}

# Deny containers without resource limits
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  not container.resources.limits
  msg := sprintf("Container '%s' must have resource limits defined", [container.name])
}

# Deny containers without liveness probe
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  not container.livenessProbe
  msg := sprintf("Container '%s' must have a liveness probe", [container.name])
}

# Deny containers without readiness probe
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  not container.readinessProbe
  msg := sprintf("Container '%s' must have a readiness probe", [container.name])
}

# Deny privileged containers
deny[msg] {
  input.kind == "Deployment"
  container := input.spec.template.spec.containers[_]
  container.securityContext.privileged == true
  msg := sprintf("Container '%s' must not be privileged", [container.name])
}

# Deny host networking
deny[msg] {
  input.kind == "Deployment"
  input.spec.template.spec.hostNetwork == true
  msg := "Deployment must not use hostNetwork"
}

# Deny host PID
deny[msg] {
  input.kind == "Deployment"
  input.spec.template.spec.hostPID == true
  msg := "Deployment must not use hostPID"
}

# Deny allow privilege escalation
deny[msg] {
  input.kind == "Deployment"
  input.spec.template.spec.securityContext.allowPrivilegeEscalation == true
  msg := "Containers must not allow privilege escalation"
}

# Require non-root user
deny[msg] {
  input.kind == "Deployment"
  not input.spec.template.spec.securityContext.runAsUser
  msg := "Must specify runAsUser to run as non-root"
}
