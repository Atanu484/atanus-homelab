# Talos machine-config patches

ArgoCD only manages things inside Kubernetes. Talos machine config is applied
through the Talos API, so it is not synced automatically. Patches live here as
the source of truth and are applied with `talosctl`.

The full `controlplane.yaml` / `worker.yaml` / `talosconfig` contain secrets and
are git-ignored. Only secret-free patches belong in this folder.

## Patches

| File | Why | Apply to |
|------|-----|----------|
| [patches/tuppr-api-access.yaml](patches/tuppr-api-access.yaml) | Lets tuppr (namespace `system-upgrade`) call the Talos API | every node |
| [patches/spegel-containerd.yaml](patches/spegel-containerd.yaml) | Keeps unpacked image layers so Spegel can share them between nodes | every node |

## Apply to a running node

```sh
talosctl -n <node-ip> patch machineconfig --patch @talos/patches/tuppr-api-access.yaml
```

The Spegel patch changes containerd's config, which containerd only reads at
start, so Talos may reboot the node. Apply it one node at a time and wait for
the node to be `Ready` (and Longhorn volumes healthy) before the next one:

```sh
talosctl -n <node-ip> patch machineconfig --patch @talos/patches/spegel-containerd.yaml
```

## Include in new or rebuilt nodes

Pass the patch when generating or applying configs so a fresh node comes up
with it:

```sh
talosctl gen config <cluster> https://<endpoint>:6443 \
  --config-patch @talos/patches/tuppr-api-access.yaml
```

or, for an existing generated file:

```sh
talosctl machineconfig patch worker.yaml \
  --patch @talos/patches/tuppr-api-access.yaml -o worker.patched.yaml
```

(Use a git-ignored output name; the result contains secrets.)

## Check

```sh
kubectl get crd serviceaccounts.talos.dev   # exists once the control plane has the patch
kubectl -n system-upgrade get secret tuppr-talosconfig

# Spegel patch: the file exists and containerd picked it up
talosctl -n <node-ip> read /etc/cri/conf.d/20-customization.part
```
