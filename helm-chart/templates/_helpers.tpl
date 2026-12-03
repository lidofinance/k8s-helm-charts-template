{{- define "common.labels" -}}
app.kubernetes.io/version: {{ .Chart.Version }}
app.kubernetes.io/instance: {{ .Chart.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
{{- end -}}

{{- define "specific.labels" -}}
app.kubernetes.io/name: {{ .Values.name }}
app.kubernetes.io/component: {{ coalesce .Values.component .Values.name }}
team: {{ .Values.team }}
app: {{ .Values.name }}
env: {{ .Values.env }}
{{ include "common.labels" . }}
{{- end -}}

{{/*
Render a volumes list, defaulting a sizeLimit onto any emptyDir that omits one.
The cluster Kyverno policy require-emptydir-sizelimit (Audit) flags emptyDir
volumes without a sizeLimit, so this keeps rendered manifests off that report.
Usage: include "chart.renderVolumes" (dict "volumes" .Values.volumes "default" .Values.defaultEmptyDirSizeLimit)
*/}}
{{- define "chart.renderVolumes" -}}
{{- $default := .default -}}
{{- $volumes := .volumes -}}
{{- range $volumes -}}
{{- if hasKey . "emptyDir" -}}
{{- $ed := .emptyDir | default dict -}}
{{- if not $ed.sizeLimit -}}
{{- $_ := set $ed "sizeLimit" $default -}}
{{- $_ := set . "emptyDir" $ed -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- toYaml $volumes -}}
{{- end -}}

{{- define "chart.renderImage" -}}
{{- $imageName := default .root.Values.image.name .image.name -}}
{{- $imageTag := default .root.Values.image.tag .image.tag -}}
{{- $previewImage := "" -}}
{{- if hasSuffix "-previews" .root.Release.Namespace -}}
  {{- $preview := (.root.Values.global | default dict).preview | default dict -}}
  {{- if hasKey $preview "defaultImage" -}}
    {{- $previewImage = get $preview "defaultImage" -}}
    {{- if hasKey $preview "image" -}}
      {{- $previewImage = get $preview "image" -}}
    {{- end -}}
    {{- if or (not (kindIs "string" $previewImage)) (not (regexMatch "^[a-z0-9][a-z0-9.:-]*(/[a-z0-9][a-z0-9._-]*)+@sha256:[a-f0-9]{64}$" $previewImage)) -}}
      {{- fail "global.preview.image and global.preview.defaultImage require a full repository@sha256 digest reference" -}}
    {{- end -}}
  {{- else if or (hasKey $preview "imageTag") (hasKey $preview "defaultImageTag") -}}
    {{- $previewTag := get $preview "defaultImageTag" -}}
    {{- if hasKey $preview "imageTag" -}}
      {{- $previewTag = get $preview "imageTag" -}}
    {{- end -}}
    {{- if or (not (kindIs "string" $previewTag)) (not (regexMatch "^([A-Za-z0-9_][A-Za-z0-9_.-]{0,127}|sha256:[a-f0-9]{64})$" $previewTag)) -}}
      {{- fail "global.preview.imageTag and global.preview.defaultImageTag require a string image tag or sha256 digest" -}}
    {{- end -}}
    {{- $imageTag = $previewTag -}}
  {{- end -}}
{{- end -}}
{{- if $previewImage -}}
  {{- $previewImage -}}
{{- else if regexMatch "^sha256:[a-fA-F0-9]{64}$" ($imageTag | toString) -}}
  {{- printf "%s@%s" $imageName ($imageTag | toString) -}}
{{- else -}}
  {{- printf "%s:%s" $imageName ($imageTag | toString) -}}
{{- end -}}
{{- end -}}

{{/*
Render app containers and initContainers from the chart's shared container shape.
Regular containers require readiness and liveness probes; initContainers do not.
*/}}
{{- define "chart.renderContainers" -}}
{{- $root := .root -}}
{{- $containers := .containers -}}
{{- $requireProbes := .requireProbes -}}
{{- range $i, $c := $containers }}
{{- $containerName := default $root.Values.name $c.name }}
{{- if and $requireProbes (not $c.readinessProbe) }}{{- fail (printf "container %q: readinessProbe is required" $containerName) -}}{{- end }}
{{- if and $requireProbes (not $c.livenessProbe) }}{{- fail (printf "container %q: livenessProbe is required" $containerName) -}}{{- end }}
- name: {{ $containerName }}
  image: {{ include "chart.renderImage" (dict "root" $root "image" ($c.image | default dict)) | quote }}
  imagePullPolicy: {{ default "Always" $c.imagePullPolicy }}
  securityContext:
    runAsNonRoot: true
    privileged: false
    allowPrivilegeEscalation: false
    capabilities:
      drop: ["ALL"]
    seccompProfile:
      type: RuntimeDefault
    appArmorProfile:
      type: RuntimeDefault
    readOnlyRootFilesystem: {{ default $root.Values.securityContext.readOnlyRootFilesystem (and $c.securityContext $c.securityContext.readOnlyRootFilesystem) }}
    {{- with $c.securityContext }}
    {{- with .runAsUser }}
    runAsUser: {{ . }}
    {{- end }}
    {{- with .runAsGroup }}
    runAsGroup: {{ . }}
    {{- end }}
    {{- end }}
  {{- with $c.ports }}
  ports:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.resources }}
  resources:
    {{- toYaml . | nindent 4 }}
  {{- else }}
  resources:
    {{- $root.Values.resources | toYaml | nindent 4 }}
  {{- end }}
  {{- if $c.env }}
  env:
    {{- if kindIs "slice" $c.env }}
    {{- toYaml $c.env | nindent 4 }}
    {{- else }}
    {{- range $key, $value := $c.env }}
    - name: {{ $key }}
      value: {{ $value | quote }}
    {{- end }}
    {{- end }}
  {{- else if $c.envMap }}
  env:
    {{- range $key, $value := $c.envMap }}
    - name: {{ $key }}
      value: {{ $value | quote }}
    {{- end }}
  {{- end }}
  {{- with $c.command }}
  command:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.args }}
  args:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.startupProbe }}
  startupProbe:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.readinessProbe }}
  readinessProbe:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.livenessProbe }}
  livenessProbe:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- with $c.volumeMounts }}
  volumeMounts:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end }}
{{- end -}}

{{- define "chart.workloadKind" -}}
{{- if .Values.statefulset.enabled -}}StatefulSet{{- else -}}Deployment{{- end -}}
{{- end -}}

{{- define "chart.workloadResourceLabel" -}}
{{- if .Values.statefulset.enabled -}}statefulset{{- else -}}deployment{{- end -}}
{{- end -}}

{{/* Render ConfigMaps once so workload checksums cover the exact manifests. */}}
{{- define "chart.renderConfigMaps" -}}
{{- range .Values.configMaps }}
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ default $.Values.name .name }}
  namespace: {{ $.Release.Namespace }}
  labels:
    {{- include "specific.labels" $ | nindent 4 }}
    {{- with .labels }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
  {{- with .annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- with .data }}
data:
  {{- tpl (toYaml .) $ | nindent 2 }}
{{- end }}
{{- with .binaryData }}
binaryData:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}
{{- end -}}
