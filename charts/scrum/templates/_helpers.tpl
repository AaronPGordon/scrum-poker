{{- define "scrum.name" -}}
{{- if eq .Release.Name "soa-architecture" }}
{{- printf "%s-scrum" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s" .Values.name }}
{{- end }}
{{- end }}

{{- define "scrum.envValues" }}
- name: JWT_PUBLIC_KEY
  valueFrom:
    secretKeyRef:
        name: scrum.shared.secret
        key: JWT_PUBLIC_KEY
        optional: true
{{- end }}
