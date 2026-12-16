{{/* The shared Blackbox library validates the interval, severity and sensitivity.
     Ingress checks must also use HTTP, keep alerts active and target their own host. */}}
{{- define "chart.validateIngressCheck" -}}
{{- $check := .check -}}
{{- $unknown := omit $check "module" "path" "interval" "severity" "sensitivity" -}}
{{- if $unknown -}}
  {{- fail (printf "nginx-apps host %s: unsupported blackbox fields: %s" .host (keys $unknown | sortAlpha | join ", ")) -}}
{{- end -}}
{{- if not (regexMatch "^http([._][^[:space:]]+)?$" (toString $check.module)) -}}
  {{- fail (printf "nginx-apps host %s: blackbox.module must be an HTTP module" .host) -}}
{{- end -}}
{{- if and (hasKey $check "path") (not (regexMatch "^/[^[:space:]@#]*$" (toString $check.path))) -}}
  {{- fail (printf "nginx-apps host %s: blackbox.path must be a path starting with /" .host) -}}
{{- end -}}
{{- if eq $check.sensitivity "none" -}}
  {{- fail (printf "nginx-apps host %s: blackbox.sensitivity cannot be none, provide a skip reason instead" .host) -}}
{{- end -}}
{{- end -}}
