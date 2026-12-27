<!--
Purpose: Standard operating reference for K3s / Kubernetes clusters.
Usage: Read before inspecting or modifying pods, deployments, or K3s services.
Editable: Read-Only (Reference).
-->
# Service: `k8s` (K3s)

- **Read-Only / Guided:**
  - `kubectl get nodes -o wide`
  - `kubectl get pods -A`
  - `kubectl logs --tail=50 -n <ns> <pod>`
  - `kubectl describe pod -n <ns> <pod>`
- **Admin (confirm per action):**
  - `kubectl rollout restart`, `kubectl apply -f`, `kubectl delete pod`
- **Safety:** Never drain nodes, delete namespaces, or restart `k3s` control-plane without explicit `Admin` confirmation. Note K3s requires `>2 GiB RAM`.
- **Ref:** `kubectl --help`, `k9s help` | [K3s Docs](https://docs.k3s.io/)
