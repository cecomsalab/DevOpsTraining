# quota

- Purpose: a sandbox namespace where experiments cannot use more than a fixed amount of resources.
- Creates: namespace `sandbox`, ResourceQuota `sandbox-quota`, LimitRange `sandbox-defaults`, ConfigMap `team-info`.
- Variables: `quota_enabled` (true), `quota_max_pods` ("10").
- Verify: `kubectl describe resourcequota -n sandbox`, `kubectl describe limitrange -n sandbox`.
- Cost: none (Kubernetes objects only).
