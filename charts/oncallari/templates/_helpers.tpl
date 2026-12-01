{{/*
Trimmed from the insightfinder umbrella chart's own _helpers.tpl: this is a
standalone chart, so only the helpers these templates actually reference are
kept. The `insightfinder.*` names are deliberately unchanged -- renaming them
would touch every template for no functional gain, and keeping them makes the
templates diff cleanly against the umbrella-chart original they came from.
*/}}

{{/*
Expand the name of the chart.
*/}}
{{- define "insightfinder.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "insightfinder.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "insightfinder.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "insightfinder.labels" -}}
helm.sh/chart: {{ include "insightfinder.chart" . }}
{{ include "insightfinder.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "insightfinder.selectorLabels" -}}
app.kubernetes.io/name: {{ include "insightfinder.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
ARI On-Call Agent
*/}}
{{- define "insightfinder.ariOncallAgentApiServiceName" -}}
{{- printf "%s-api" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariOncallAgentWorkerName" -}}
{{- printf "%s-worker" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariOncallAgentSecretName" -}}
{{- .Values.ariOncallAgent.existingSecret | default (printf "%s-secret" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.ariOncallAgentRepoCacheClaimName" -}}
{{- .Values.ariOncallAgent.persistence.repoCache.existingClaim | default (printf "%s-repo-cache" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.ariOncallAgentBuildCacheClaimName" -}}
{{- .Values.ariOncallAgent.persistence.buildCache.existingClaim | default (printf "%s-build-cache" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.ariOncallAgentTaskStoreClaimName" -}}
{{- .Values.ariOncallAgent.persistence.taskStore.existingClaim | default (printf "%s-task-store" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
ARI Jenkins Agent

Distinct "-jenkins-*" suffixes (rather than reusing the oncall agent's
"-api"/"-worker"/"-secret") so both agents' resources can coexist under one
Helm release without name collisions -- these are two independently
toggleable agent kinds sharing one chart and one Temporal server, not
variants of the same deployment.
*/}}
{{- define "insightfinder.ariJenkinsAgentApiServiceName" -}}
{{- printf "%s-jenkins-api" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariJenkinsAgentWorkerName" -}}
{{- printf "%s-jenkins-worker" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariJenkinsAgentSecretName" -}}
{{- .Values.ariJenkinsAgent.existingSecret | default (printf "%s-jenkins-secret" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
Same reasoning as the "-jenkins-*" suffixes above: a third independently
toggleable agent kind under the same release needs its own "-action-*"
names. This kind's images come from a different repository entirely
(insightfinder/ari-agent-demo), so unlike the other two it does NOT share
the ari-agent-api image -- see values.yaml's ariActionAgent.api.image.
*/}}
{{- define "insightfinder.ariActionAgentApiServiceName" -}}
{{- printf "%s-action-api" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariActionAgentWorkerName" -}}
{{- printf "%s-action-worker" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariActionAgentSecretName" -}}
{{- .Values.ariActionAgent.existingSecret | default (printf "%s-action-secret" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
ARI Kubernetes Agent -- a fourth independently toggleable kind; "-k8s-*"
suffixes keep its resources from colliding with the other kinds' under one
release. Its ServiceAccount (and the cluster-scoped RBAC names) are only
used by the worker.
*/}}
{{- define "insightfinder.ariK8sAgentApiServiceName" -}}
{{- printf "%s-k8s-api" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariK8sAgentWorkerName" -}}
{{- printf "%s-k8s-worker" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariK8sAgentSecretName" -}}
{{- .Values.ariK8sAgent.existingSecret | default (printf "%s-k8s-secret" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.ariJenkinsAgentTaskStoreClaimName" -}}
{{- .Values.ariJenkinsAgent.persistence.taskStore.existingClaim | default (printf "%s-jenkins-task-store" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.ariK8sAgentTaskStoreClaimName" -}}
{{- .Values.ariK8sAgent.persistence.taskStore.existingClaim | default (printf "%s-k8s-task-store" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
Refuses an ariK8sAgent configuration that would run but be unsafe or broken.
Whoever holds an API key can both propose and approve changes, and the worker
can patch Deployments cluster-wide, so a guessable key is a cluster credential;
without a payload key, request data sits in Temporal's history in plaintext;
the A2A task store is one pod's volume (or memory), so a second API replica
would lose proposals between pods.
*/}}
{{- define "insightfinder.ariK8sAgentValidate" -}}
{{- $a := .Values.ariK8sAgent -}}
{{- if not $a.existingSecret -}}
{{- if or (not $a.agentApiKeys) (eq (toString $a.agentApiKeys) "change-me") -}}
{{- fail "ariK8sAgent.agentApiKeys must be set to a generated key (or use ariK8sAgent.existingSecret): any holder of it can approve cluster changes" -}}
{{- end -}}
{{- if and (not $a.temporalPayloadEncryptionKeySecret.name) (not $a.temporalPayloadEncryptionKey) -}}
{{- fail "ariK8sAgent needs a Temporal payload encryption key: set temporalPayloadEncryptionKeySecret.name (preferred) or temporalPayloadEncryptionKey" -}}
{{- end -}}
{{- end -}}
{{- if gt (int $a.api.replicaCount) 1 -}}
{{- fail "ariK8sAgent.api.replicaCount must be 1: the A2A task store holding proposals that wait for approval belongs to one pod" -}}
{{- end -}}
{{- if and (not $a.serviceAccount.create) (not $a.serviceAccount.name) -}}
{{- fail "ariK8sAgent.serviceAccount.name is required when serviceAccount.create is false" -}}
{{- end -}}
{{- end }}

{{- define "insightfinder.ariK8sAgentServiceAccountName" -}}
{{- .Values.ariK8sAgent.serviceAccount.name | default (printf "%s-k8s" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
Name shared by the ClusterRole and ClusterRoleBinding (and the prefix of the
kube-system Role/RoleBinding). Release-prefixed because these are cluster
scoped / live outside the release namespace.
*/}}
{{/*
Workloads the k8s agent never changes, comma-separated <namespace>/<name>:
the configured ones (a bare name is in the release namespace) plus the
agent's own API and worker.
*/}}
{{- define "insightfinder.ariK8sAgentProtectedWorkloads" -}}
{{- $out := list (printf "%s/%s" .Release.Namespace (include "insightfinder.ariK8sAgentApiServiceName" .)) (printf "%s/%s" .Release.Namespace (include "insightfinder.ariK8sAgentWorkerName" .)) -}}
{{- range .Values.ariK8sAgent.protection.workloads -}}
{{- $out = append $out (ternary . (printf "%s/%s" $.Release.Namespace .) (contains "/" .)) -}}
{{- end -}}
{{- join "," (uniq $out) -}}
{{- end }}

{{/*
Whether the k8s agent's ValidatingAdmissionPolicy is rendered: "render",
"skip" (protection.admissionPolicy is auto and the cluster does not serve
admissionregistration.k8s.io/v1 ValidatingAdmissionPolicy, Kubernetes < 1.30)
or "off". Set to true, a cluster without the API fails the render.
*/}}
{{- define "insightfinder.ariK8sAgentAdmissionPolicy" -}}
{{- $mode := toString .Values.ariK8sAgent.protection.admissionPolicy -}}
{{- $served := .Capabilities.APIVersions.Has "admissionregistration.k8s.io/v1/ValidatingAdmissionPolicy" -}}
{{- if not .Values.ariK8sAgent.enabled -}}off
{{- else if eq $mode "false" -}}off
{{- else if $served -}}render
{{- else if eq $mode "true" -}}
{{- fail "ariK8sAgent.protection.admissionPolicy is true, but this cluster does not serve ValidatingAdmissionPolicy (admissionregistration.k8s.io/v1, Kubernetes >= 1.30); use auto or false" -}}
{{- else -}}skip
{{- end -}}
{{- end }}

{{/*
CEL that is true when each of .fields is the same on .a and .b (both set
and equal, or both unset), for the k8s agent's admission policy.
*/}}
{{- define "insightfinder.ariK8sAgentSameFields" -}}
{{- $a := .a -}}
{{- $b := .b -}}
{{- $parts := list -}}
{{- range .fields -}}
{{- $parts = append $parts (printf "(has(%s.%s) == has(%s.%s) && (!has(%s.%s) || %s.%s == %s.%s))" $a . $b . $a . $a . $b .) -}}
{{- end -}}
{{- join "\n            && " $parts -}}
{{- end }}

{{- define "insightfinder.ariK8sAgentRbacName" -}}
{{- printf "%s-k8s" (include "insightfinder.fullname" .) }}
{{- end }}

{{/*
TEMPORAL_PAYLOAD_ENCRYPTION_KEY from a pre-existing Secret (preferred).
Renders nothing when temporalPayloadEncryptionKeySecret.name is unset, in
which case the key (if any) comes from the release Secret via envFrom.
*/}}
{{- define "insightfinder.ariK8sAgentEncryptionKeyEnv" -}}
{{- with .Values.ariK8sAgent.temporalPayloadEncryptionKeySecret }}
{{- if .name }}
- name: TEMPORAL_PAYLOAD_ENCRYPTION_KEY
  valueFrom:
    secretKeyRef:
      name: {{ .name }}
      key: {{ .key | default "TEMPORAL_PAYLOAD_ENCRYPTION_KEY" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Shared multi-agent Ingress (routes one domain's path prefixes to each
agent kind's own, already-existing API Service -- see values.yaml's
sharedIngress block and templates/shared-agents-ingress.yaml)
*/}}
{{- define "insightfinder.sharedAgentsStripPrefixMiddlewareName" -}}
{{- printf "%s-agents-strip-prefix" (include "insightfinder.fullname" .) }}
{{- end }}

{{/*
Coordinator (the open-source edition's router in front of the agents; orchestration: coordinator)
*/}}
{{- define "insightfinder.coordinatorName" -}}
{{- printf "%s-coordinator" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.coordinatorSecretName" -}}
{{- .Values.coordinator.existingSecret | default (printf "%s-coordinator-secret" (include "insightfinder.fullname" .)) }}
{{- end }}

{{- define "insightfinder.coordinatorKeyEnv" -}}
{{- printf "COORDINATOR_AGENT_%s_API_KEY" (. | upper | replace "-" "_") }}
{{- end }}

{{- define "insightfinder.coordinatorEnabled" -}}
{{- if eq (toString .Values.orchestration) "coordinator" }}true{{- else if eq (toString .Values.orchestration) "mcp" }}{{- else }}{{- fail (printf "orchestration must be mcp or coordinator, got %v" .Values.orchestration) }}{{- end }}
{{- end }}
