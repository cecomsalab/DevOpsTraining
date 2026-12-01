# web

- Purpose: public web page that proves the cluster serves traffic.
- Creates: namespace `web`, deployment `web` (aks-helloworld image), service `web` of type LoadBalancer (public IP).
- Variables: `web_enabled` (true), `web_replicas` (1), `web_image`.
- Verify: `kubectl get pods,svc -n web`, then open the `web_url` output in a browser.
- Cost: one Standard public IP while the service exists.
