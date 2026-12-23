# Atanu's Homelab

My personal homelab — a bare-metal Kubernetes cluster I tinker with at home. Everything here is self-hosted, version-controlled, and deployed through GitOps. Started as a way to learn k8s properly and kind of snowballed into this.

## How it's built

Running [Kubernetes](https://kubernetes.io/) v1.35.0 on [Talos Linux](https://www.talos.dev/) — Talos is an immutable, API-only OS built specifically for k8s, no SSH, no package manager, config is applied via files. Takes a bit to get used to but it's really solid once it clicks.

Everything is deployed through [ArgoCD](https://argo-cd.readthedocs.io/) using the App-of-Apps pattern — this repo is the source of truth. Push a change, ArgoCD picks it up. No manual `kubectl apply` anywhere.

| Layer | What I'm using |
|-------|---------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/talos.png" width="18"> OS | [Talos Linux](https://www.talos.dev/) — immutable, no SSH |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> Orchestration | [Kubernetes](https://kubernetes.io/) v1.35.0 |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/argo-cd.png" width="18"> GitOps | [ArgoCD](https://argo-cd.readthedocs.io/) — App-of-Apps |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/traefik.png" width="18"> Ingress | [Traefik](https://traefik.io/) with auto HTTPS |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/longhorn.png" width="18"> Storage | [Longhorn](https://longhorn.io/) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/cert-manager.png" width="18"> TLS | [cert-manager](https://cert-manager.io/) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> Secrets | [Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets) — encrypted in Git |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/renovate.png" width="18"> Updates | [Renovate](https://github.com/renovatebot/renovate) — runs in GitHub Actions (daily); add repo secret `RENOVATE_TOKEN` (PAT with `repo` scope) |

## What's running

### Platform & Networking

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/argo-cd.png" width="18"> [ArgoCD](https://argo-cd.readthedocs.io/) | Watches this repo and keeps the cluster in sync |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/cilium.png" width="18"> [Cilium](https://cilium.io/) | eBPF-based CNI — networking, network policy, and Hubble observability |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/traefik.png" width="18"> [Traefik](https://traefik.io/) | Handles all ingress and terminates TLS |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/cert-manager.png" width="18"> [cert-manager](https://cert-manager.io/) | Auto-renews TLS certs, forget it exists |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/cert-manager.png" width="18"> [trust-manager](https://cert-manager.io/docs/trust/trust-manager/) | Distributes CA trust bundles (the homelab CA, public CAs) to namespaces as ConfigMaps. Operator only, bundles are added per need |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Sealed Secrets](https://github.com/bitnami-labs/sealed-secrets) | Lets me commit encrypted secrets to Git safely |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/coredns.png" width="18"> [CoreDNS](https://coredns.io/) | Cluster DNS with some custom overrides |

### Storage

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/longhorn.png" width="18"> [Longhorn](https://longhorn.io/) | Distributed block storage — handles PVCs across nodes |

### Observability

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/prometheus.png" width="18"> [kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) | Prometheus, Alertmanager, node exporters, the works |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/grafana.png" width="18"> [Grafana](https://grafana.com/) | Where I actually look at all the metrics |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/loki.png" width="18"> [Loki](https://grafana.com/oss/loki/) | Log aggregation, pairs with Grafana |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/tempo.png" width="18"> [Tempo](https://grafana.com/oss/tempo/) | Distributed tracing backend, receives OTLP via Alloy and shows up in Grafana |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Kubetail](https://www.kubetail.com/) | Live log viewer straight from the nodes, no Loki query needed. Signs in with a ServiceAccount token (a read-only one is in the app folder) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/alloy.png" width="18"> [Grafana Alloy](https://grafana.com/oss/alloy-opentelemetry-collector/) | Ships logs and traces to Loki/Tempo |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/fluent-bit.png" width="18"> [Fluent Bit](https://fluentbit.io/) | Lightweight log processor and forwarder |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/victoriametrics.png" width="18"> [VictoriaMetrics](https://victoriametrics.com/) | Long-term metrics storage |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/opensearch.png" width="18"> [OpenSearch](https://opensearch.org/) + Dashboards | Log search when Loki isn't enough |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/uptime-kuma.png" width="18"> [Uptime Kuma](https://github.com/louislam/uptime-kuma) | Keeps an eye on all my services |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/gatus.png" width="18"> [Gatus](https://gatus.io/) | Config-as-code status page, probes services in-cluster and through ingress |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [PMM](https://www.percona.com/software/database-tools/percona-monitoring-and-management) | Database monitoring |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [smartctl-exporter](https://github.com/prometheus-community/smartctl_exporter) | SMART disk health from every node's NVMe/SATA drives, with alerts for failing drives. Privileged DaemonSet, metrics only (no web UI) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Kubeshark](https://kubeshark.com/) | Wireshark for the cluster: captures pod-to-pod traffic and decodes HTTP, DNS, gRPC. Only through the basicauth ingress (it shows payloads, so no NodePort); noisy system namespaces are excluded |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Beyla](https://grafana.com/oss/beyla-ebpf/) | Traces and RED metrics for the app namespaces via eBPF, no code changes. Traces go to Tempo through Alloy. Privileged DaemonSet, metrics only |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Inspektor Gadget](https://inspektor-gadget.io/) | Watch what a pod really does (files opened, DNS lookups, TCP connections, syscalls) with `kubectl gadget run`. Privileged DaemonSet, no web UI |

### Security & Identity

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/keycloak.png" width="18"> [Keycloak](https://www.keycloak.org/) | SSO for everything — OIDC, SAML, the lot |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/vaultwarden.png" width="18"> [Vaultwarden](https://github.com/dani-garcia/vaultwarden) | Self-hosted Bitwarden, been using it for years |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Falco](https://falco.org/) | Runtime security, alerts on sketchy syscalls |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Tetragon](https://tetragon.io/) | eBPF process and syscall visibility (no web UI; events in pod logs, metrics in Prometheus) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Trivy](https://trivy.dev/) | Container & workload scanning (CVEs, misconfig, secrets); reports as CRDs + CI on this repo |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Kubescape](https://kubescape.io/) | Weekly score against the NSA and MITRE benchmarks; the report is in the job's logs (so in Loki). Read-only, never changes anything |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [SPIRE](https://spiffe.io/) | Issues short-lived SPIFFE identities to pods labelled `spiffe.io/spiffe-id: "true"`. Here for learning, not wired into Cilium |

### Cluster Management

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Goldilocks](https://github.com/FairwindsOps/goldilocks) | Tells me if my resource requests are too high/low |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [VPA](https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler) | Automatically right-sizes pod resources |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Descheduler](https://github.com/kubernetes-sigs/descheduler) | Moves pods around to keep nodes balanced |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/talos.png" width="18"> [tuppr](https://github.com/home-operations/tuppr) | Rolls Talos and Kubernetes upgrades from a version in Git (needs `kubernetesTalosAPIAccess` on the nodes) |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Metrics Server](https://github.com/kubernetes-sigs/metrics-server) | Needed for `kubectl top` and HPA |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/portainer.png" width="18"> [Portainer](https://www.portainer.io/) | GUI for when I don't feel like typing kubectl |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Radar](https://radarhq.io/) | Kubernetes UI: topology, event timeline and live traffic, plus Argo CD views. Read-only RBAC, behind basicauth |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Chaos Mesh](https://chaos-mesh.org/) | Chaos engineering: kill pods, add network faults, stress CPU. Only namespaces annotated `chaos-mesh.org/inject=enabled` can be targeted; dashboard needs a ServiceAccount token |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Popeye](https://popeyecli.io/) | Weekly report card for the cluster (bad probes, missing limits, dangling references), in the job's logs. Read-only |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [Kor](https://github.com/yonahd/kor) | Finds leftover ConfigMaps, Secrets, PVCs and other objects nothing uses. Counts of unused objects are exported to Prometheus; deleting stays manual |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kubernetes.png" width="18"> [netshoot](https://github.com/nicolaka/netshoot) | A toolbox pod with `tcpdump`, `dig`, `iperf3` and friends: `kubectl -n netshoot exec -it deploy/netshoot -- bash` |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/renovate.png" width="18"> [Renovate](https://github.com/renovatebot/renovate) | Opens PRs whenever a Helm chart has a new version |

### Productivity

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/paperless-ngx.png" width="18"> [Paperless-ngx](https://docs.paperless-ngx.com/) | Scan, OCR and search all my documents |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/memos.png" width="18"> [Memos](https://usememos.com/) | Quick notes, like a self-hosted Twitter for myself |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/karakeep.png" width="18"> [KaraKeep](https://karakeep.app/) | Bookmark manager, replaces my messy browser bookmarks |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/searxng.png" width="18"> [SearXNG](https://searxng.github.io/searxng/) | Private search engine, aggregates results without tracking |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/myspeed.png" width="18"> [MySpeed](https://myspeed.dev/) | Logs internet speed over time, useful for ISP complaints |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/kanboard.png" width="18"> [Kanboard](https://kanboard.org/) | Kanban project management |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/syncthing.png" width="18"> [Syncthing](https://syncthing.net/) | Continuous peer-to-peer file sync across devices |

### Media

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/jellyfin.png" width="18"> [Jellyfin](https://jellyfin.org/) | Media server for movies and TV |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/metube.png" width="18"> [MeTube](https://github.com/alexta69/metube) | yt-dlp with a web UI |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/filebrowser.png" width="18"> [Miniserve](https://github.com/svenstaro/miniserve) | Quickly serve files over HTTP |

### Dev stuff

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/gitea.png" width="18"> [Gitea](https://gitea.io/) | Self-hosted Git, mirror of my GitHub repos |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/ntfy.png" width="18"> [ntfy](https://ntfy.sh/) | Push notifications — alerts, cronjob failures, etc |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/netbox.png" width="18"> [NetBox](https://netboxlabs.com/oss/netbox/) | Source of truth for IP addresses, devices and cabling. Postgres runs under CloudNativePG, with a small Valkey for the cache and queue. Needs a login |

### Dashboards

| App | What it does |
|-----|-------------|
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/homepage.png" width="18"> [Homepage](https://gethomepage.dev/) | Main dashboard, shows status of everything |
| <img src="https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/glance.png" width="18"> [Glance](https://github.com/glanceapp/glance) | Feed dashboard — news, weather, stocks |

### Just for fun

| App | What it does |
|-----|-------------|

## Repo layout

```
atanus-homelab/
├── argocd/
│   ├── root-app.yaml       # bootstrap — apply this once to get everything else
│   └── apps/               # one file per app (includes trivy-operator for in-cluster scanning)
│       └── argocd.yaml     # Argo CD self-management (Argo deploys itself from Helm)
├── talos/                  # Talos machine-config patches (applied with talosctl, see talos/README.md)
├── scripts/
│   └── render-apps.sh      # renders every app's Helm chart to plain manifests (used by the Pluto workflow)
├── .github/workflows/      # CI: Renovate (daily), Trivy (push/PR + weekly), Pluto, Argo CD diff preview
├── coredns.yaml            # custom CoreDNS config
└── renovate.json           # Renovate config
```

The whole thing is driven by ArgoCD's App-of-Apps pattern. You apply `root-app.yaml` once, and ArgoCD takes it from there — syncing, pruning, and healing automatically. Adding a new app is just dropping a new file in `argocd/apps/`.

**Checks before merging:** two workflows watch pull requests. [argocd-diff-preview](https://github.com/dag-andersen/argocd-diff-preview) spins up a throw-away kind cluster and comments on each PR with exactly what would change in the cluster (skipped for Renovate PRs that auto-merge within seconds; Talos/Kubernetes bumps do get one). [Pluto](https://github.com/FairwindsOps/pluto) renders every app and fails the PR when an API would be removed by the Kubernetes version a tuppr bump upgrades to; the same check also runs every Monday against the *next* minor version as an early warning. Both only read the repo, they never touch the real cluster.

**Argo CD self-management:** The `argocd` app in `argocd/apps/argocd.yaml` deploys Argo CD from the official Helm chart so Argo CD manages its own workloads (server, repo-server, controller, redis). That file is also the **GitOps export of manual config**: server NodePort (30110/30111), `argocd-cm` (url, timeouts, resource exclusions for Cilium/Kyverno/cert-manager, ignore diffs), `argocd-cmd-params-cm` (e.g. leader election), and `argocd-rbac-cm` (policy, scopes). Repo credentials (private Git repos) and the admin password stay in-cluster in Secrets; use Sealed Secrets or document them locally if you need to recreate. After you push, sync the root-app so it creates the `argocd` Application, which then syncs the chart.
