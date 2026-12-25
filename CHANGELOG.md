# Changelog

## [1.13.0] - 19-12-2026

- Added: an app will be also published under every domain from infra lists
  in `global.cluster.injectedDomains`, in a form of `<name>-<namespace>.<domain>`,
  a separate `<name>-injected` Ingress (class `nginx-apps`).
  It needs `ingress.enabled` and an enabled Service with an `http` port. Without the value,
  the rendered output is unchanged.
  If injectedDomains is empty, it should produce same configuration as 1.12.0.

## [1.12.0] - 09-11-2026

- Added: ServiceMonitor endpoints pass through optional `relabelings` and `metricRelabelings` rules, enabling pod-derived labels such as ClickHouse primary/replica roles and metric filtering.

## [1.11.3] - 06-11-2026

- Changed: blackbox-checks always sets `scrapeInterval`, 60s when a check gives none. The cluster ScrapeConfig policy now requires the field.

## [1.11.2] - 29-10-2026

- Fixed: blackbox-checks fails the render for an interval below 30s, the same floor the cluster ScrapeConfig policy enforces. Before, 10s to 29s rendered and was then denied at admission.

## [1.11.1] - 15-10-2026

- Fixed: blackbox-checks ScrapeConfigs scrape the sensors over HTTPS with basic auth from the `blackbox-scraper-auth` Secret, as the cluster ScrapeConfig policy requires.

## [1.11.0] - 02-10-2026

- Added: `servicemonitor.enabled` can suppress ServiceMonitor rendering; enabling it without endpoints now fails at template time.
- Added: pod affinity and anti-affinity can be configured for Deployment and StatefulSet workloads through `affinity`.
- Added: chart-managed ConfigMaps are checksummed in the pod template so configuration changes trigger a workload rollout.
- Fixed: PodDisruptionBudget now keeps `minAvailable: 1` as an effective default without merging it with an explicitly configured `maxUnavailable`; explicit zero values are preserved.
- Fixed: blackbox probe annotations are no longer applied to every Service by default; HTTP Services can opt in through `service.annotations`.
- Migration: remove `minAvailable: 0` when it was used only to clear the old default alongside `maxUnavailable`.

## [1.10.0] - 14-09-2026

- Added: Service rendering now supports annotations, `clusterIP`, and `publishNotReadyAddresses`; this enables headless peer-discovery services for StatefulSet/quorum workloads.
- Added: Deployment strategy can now be configured via `deployment.strategy`, while preserving the existing RollingUpdate defaults and top-level `maxSurge` / `maxUnavailable` compatibility.
- Added: optional `configMaps` rendering and shared `initContainers` support for Deployment and StatefulSet pods.
- Added: optional StatefulSet rendering with `serviceName`, `podManagementPolicy`, `updateStrategy`, and `volumeClaimTemplates`; HPA and PDB targets now follow the enabled workload kind.

## [1.9.4] - 10-09-2026

- Re-release of 1.9.3 with no functional changes. The 1.9.3 version was
  consumed by a failed immutable release and cannot be reused.

## [1.9.3] - 10-09-2026

- Fixed HPA-enabled deployments continuously reconciling between
  `Deployment.spec.replicas` and the replica count managed by the HPA. The
  deployment template now renders `spec.replicas` only when HPA is disabled.

## [1.9.2] - 26-08-2026

- Added default `limits.ephemeral-storage` and `requests.ephemeral-storage`.
- Changed PodDisruptionBudget defaults.

## [1.9.1] - 21-08-2026

- Changed: the `blackbox-checks` library now also rejects an `interval` below 10s at template time, matching the platform's server-side floor (the Kyverno ScrapeConfig policy and the SRE main-stack validation). Previously only the 60s ceiling was enforced here, so a sub-10s interval passed `helm template` and failed later at admission. Lockstep version bump across all charts; no other chart changes.

## [1.9.0] - 11-08-2026

- Added: new `alertmanager-routes/` library chart. `lido.alertmanagerRoutes.render` renders team `AlertmanagerConfig` resources from parent-chart files; prometheus-operator merges them into the team Alertmanager, composing with the infra-provided OpsGenie catch-all. Team receiver credentials are not shipped as Secrets: infra injects them into the team Alertmanager from OpenBao as files. Slack inherits an Alertmanager `global.*_file` (a route omits the credential to inherit it); Telegram is referenced per-receiver as `botTokenFile`.

- Added: `defaultEmptyDirSizeLimit` (default `1Gi`). Any `emptyDir` volume in `volumes` that does not set its own `sizeLimit` now renders with this default on both Deployment and CronJob templates. The `require-emptydir-sizelimit` Kyverno policy (Audit) flags `emptyDir` volumes without a `sizeLimit`; this default keeps rendered manifests off that report. Volumes that already set `sizeLimit`, and non-`emptyDir` volumes, are unchanged.

## [1.8.0] - 04-08-2026

- Added: new `blackbox-checks` library chart. Renders prometheus-operator `ScrapeConfig` resources for blackbox-exporter probes from a simple `checks:` values list; the sensor fan-out uses file_sd files from the platform-managed `blackbox-sensors` ConfigMap mount. Validation of the legacy blackbox-checks contract (name/module protocol prefixes, sensitivity/severity enums, interval <= 60s, forbidden scrape timeout, reserved labels, duplicate names) fails at template time. No changes to the other charts; version bump is lockstep-only.

## [1.7.0] - 23-06-2026

- Added: the projected OpenBao token carries a fixed `openbao` JWT audience on Deployments and CronJobs, so it is not a valid kube-apiserver credential. The audience matches the OpenBao k8s auth role and is owned by infra, not chart-configurable.

## [1.6.1] - 18-06-2026

- Re-release of 1.6.0 with no functional changes. The 1.6.0 tag was consumed by a failed release run and cannot be reused (immutable releases), so the probe-guard change ships as 1.6.1.

## [1.6.0] - 17-06-2026

- Added: `helm template` now fails fast when a Deployment container is missing `readinessProbe` or `livenessProbe`, instead of rendering a probe-less container rejected at Kyverno admission time. `startupProbe` remains optional.

## [1.5.7] - 04-06-2026

- Added: PodDisruptionBudget is auto-suppressed when the workload's effective max replicas is <= 1 (i.e. `replicas: 1` AND either HPA disabled or HPA `maxReplicas <= 1`). Prevents rendering ineffective PDBs for single-pod charts. No consumer values changes are required.
- Added: `helm template` now fails fast when both `PodDisruptionBudget.maxUnavailable` and `PodDisruptionBudget.minAvailable` are set (whenever the PDB is enabled, regardless of replica count), instead of producing an invalid PDB spec rejected at admission time.

## [1.5.6] - 19-05-2026

- Updating release-helmchart.yml github workflow; no functional changes.

## [1.5.5] - 19-05-2026

- Re-release of 1.5.4; no functional changes — 1.5.4 was never published.

## [1.5.4] - 13-05-2026

- Added: `serviceAccount.automountServiceAccountToken` (default `false`) on Deployment and CronJob templates so workloads no longer mount a Kubernetes API token by default.
- Added: dedicated projected ServiceAccount token volume for the OpenBao agent sidecar (configurable via `openbao.serviceAccountToken.volumeName` / `expirationSeconds`) so OpenBao injection continues to work when `automountServiceAccountToken: false`. The token volume is not mounted into application containers.

## [1.5.3] - 06-05-2026

- Fixed: PDB resource affected all Pods with label name. Even CronJobs.

## [1.5.2] - 05-05-2026

- Fixed: OpenBao sidecar container causing CronJobs to get stuck in the Progressing state.

## [1.5.1] - 24-04-2026

- Added CronJob support. See README.md and values.yaml for details.

## [1.4.1] - 15-04-2026

- Documented `ephemeral-storage` usage in chart values and README examples
- Added CI values and deployment tests covering `resources.requests/limits.ephemeral-storage`
- Added deployment test coverage for container-specific `containers[].resources.ephemeral-storage` overrides

## [1.4.0] - 10-04-2026

- Added support for `containers[].args` in the deployment template
- Added support for native Kubernetes `EnvVar` arrays via `containers[].env`
- Added `containers[].envMap` as a compatibility shortcut for simple key/value environment variables

## [1.3.9] - 03-04-2026

- Added support for `containers[].command` to override the container entrypoint in the deployment template
- Added example values and deployment tests covering command overrides

## [1.3.8] - 03-04-2026

- Fixed container image rendering in the deployment template so digest-based image references use `image@sha256:...` instead of a tag-style `image:sha256:...` format

## [1.3.7] - 26-03-2026

- Added support for container-level environment variables in the deployment template
- Added example `env` configuration and deployment tests for rendered environment variables

## [1.3.6] - 10-12-2025

- Added OCI chart publishing to GitHub Container Registry in the release workflow

## [1.3.5] - 04-12-2025

- Fixed the PodDisruptionBudget template so `maxUnavailable` and `minAvailable` are rendered only when explicitly set
- Added mandatory `team`, `app`, and `env` labels to the shared template labels
- Added `team` and `env` top-level values to support the new labels

## [1.3.4] - 04-12-2025

- Added OpenBao (Vault) agent injector configuration to chart values and documentation
- Added `minAvailable` support to the PodDisruptionBudget template and CI values
