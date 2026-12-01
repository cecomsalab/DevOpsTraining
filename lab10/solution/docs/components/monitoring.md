# monitoring

- Purpose: audit logs and metrics of the cluster in Log Analytics.
- Creates: Log Analytics workspace `log-<prefix>-cap` (30 days, 0.5 GB daily cap), diagnostic setting on the AKS cluster.
- Variables: `monitoring_enabled` (true), `monitoring_retention_days` (30).
- Verify: Azure portal > Log Analytics workspace > Logs, query `AKSAuditAdmin | take 10` (data arrives after a few minutes).
- Cost: pay per GB ingested, capped by the daily quota.
