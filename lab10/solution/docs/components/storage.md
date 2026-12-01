# storage

- Purpose: application data storage, with its settings published to the cluster.
- Creates: storage account `st<prefix>data<suffix>`, private blob container `appdata`, namespace `storage`, ConfigMap `storage-settings`.
- Variables: `storage_enabled` (true), `storage_container_name` (appdata).
- Verify: `kubectl get configmap storage-settings -n storage -o yaml`, `az storage account show -n <name> -g <rg> -o table`.
- Cost: Standard LRS, a few cents per month for small data.
