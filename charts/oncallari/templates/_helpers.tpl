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
Whoever holds an API key can propose changes, and the worker can do anything
in the cluster, so a guessable key is a cluster credential; without a payload
key, request data sits in Temporal's history in plaintext; the A2A task store
is one pod's volume (or memory), so a second API replica would lose proposals
between pods; the sealing key is held only by the worker, so it comes only
from its own Secret.
*/}}
{{- define "insightfinder.ariK8sAgentValidate" -}}
{{- $a := .Values.ariK8sAgent -}}
{{- $s := $a.api.security -}}
{{- $mode := toString ($s.authMode | default "api_key") -}}
{{- if not (has $mode (list "api_key" "jwt" "api_key_or_jwt")) -}}
{{- fail (printf "ariK8sAgent.api.security.authMode must be api_key, jwt or api_key_or_jwt, not %q" $mode) -}}
{{- end -}}
{{- if not $a.existingSecret -}}
{{- if and (ne $mode "jwt") (not $a.agentApiKeysSecret.name) (or (not $a.agentApiKeys) (eq (toString $a.agentApiKeys) "change-me")) -}}
{{- fail "ariK8sAgent needs API keys: set agentApiKeysSecret.name (preferred) or agentApiKeys to a generated key (or use ariK8sAgent.existingSecret): any holder of one can propose cluster changes" -}}
{{- end -}}
{{- if and (not $a.temporalPayloadEncryptionKeySecret.name) (not $a.temporalPayloadEncryptionKey) -}}
{{- fail "ariK8sAgent needs a Temporal payload encryption key: set temporalPayloadEncryptionKeySecret.name (preferred) or temporalPayloadEncryptionKey" -}}
{{- end -}}
{{- end -}}
{{- if and $a.agentApiKeysSecret.mountAsFile (not $a.agentApiKeysSecret.name) -}}
{{- fail "ariK8sAgent.agentApiKeysSecret.mountAsFile needs agentApiKeysSecret.name" -}}
{{- end -}}
{{- if not $a.sealingKeySecret.name -}}
{{- fail "ariK8sAgent.sealingKeySecret.name is required: a Secret holding a random key of at least 32 characters that only the worker reads (without it the agent refuses generic operations)" -}}
{{- end -}}
{{- if gt (int $a.api.replicaCount) 1 -}}
{{- fail "ariK8sAgent.api.replicaCount must be 1: the A2A task store holding proposals that wait for approval belongs to one pod" -}}
{{- end -}}
{{- if and (not $a.serviceAccount.create) (not $a.serviceAccount.name) -}}
{{- fail "ariK8sAgent.serviceAccount.name is required when serviceAccount.create is false" -}}
{{- end -}}
{{- if ne $mode "api_key" -}}
{{- if not $s.jwt.publicKeys -}}
{{- fail (printf "ariK8sAgent.api.security.authMode %s needs api.security.jwt.publicKeys" $mode) -}}
{{- end -}}
{{- if or (not $s.jwt.audience) (eq (toString $s.jwt.audience) "http://localhost:8000") -}}
{{- fail (printf "ariK8sAgent.api.security.authMode %s needs api.security.jwt.audience set to the URL callers address (not http://localhost:8000)" $mode) -}}
{{- end -}}
{{- end -}}
{{- if and (not $s.approvals.publicKeys) (not $s.approvals.allowUnsigned) -}}
{{- fail "ariK8sAgent needs signed approvals: set api.security.approvals.publicKeys (a change is applied only with an approval signed by the approving service), or set api.security.approvals.allowUnsigned: true to accept a bare confirmation from any caller with a credential" -}}
{{- end -}}
{{- if and $s.approvals.publicKeys (eq (toString $s.approvals.publicKeys) (toString $s.jwt.publicKeys)) -}}
{{- fail "ariK8sAgent.api.security.approvals.publicKeys must differ from jwt.publicKeys: approvals are signed with their own key" -}}
{{- end -}}
{{- if and (gt (int $s.lockout.maxFailures) 0) $a.api.ingress.enabled (not $s.trustedProxyCidrs) -}}
{{- fail "ariK8sAgent.api.security.lockout.maxFailures needs api.security.trustedProxyCidrs when api.ingress is enabled: otherwise every caller shares the proxy's address and one bad client locks out all" -}}
{{- end -}}
{{- if and $a.networkPolicy.enabled (not $a.networkPolicy.from) -}}
{{- fail "ariK8sAgent.networkPolicy.enabled needs networkPolicy.from (the callers allowed to reach the API)" -}}
{{- end -}}
{{- if and $a.rbac.create (not $a.rbac.allowClusterAdmin) -}}
{{- range $a.rbac.rules -}}
{{- if or (has "*" (.apiGroups | default list)) (has "*" (.resources | default list)) (has "*" (.verbs | default list)) (has "*" (.nonResourceURLs | default list)) -}}
{{- fail "ariK8sAgent.rbac.rules contains \"*\", which grants the agent cluster-admin: set rbac.allowClusterAdmin: true to accept that, or list the rules without wildcards" -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end }}

{{- define "insightfinder.ariK8sAgentServiceAccountName" -}}
{{- .Values.ariK8sAgent.serviceAccount.name | default (printf "%s-k8s" (include "insightfinder.fullname" .)) }}
{{- end }}

{{/*
Name of the k8s agent's ClusterRole and ClusterRoleBinding. Release-prefixed
because they are cluster scoped.
*/}}
{{- define "insightfinder.ariK8sAgentRbacName" -}}
{{- printf "%s-k8s" (include "insightfinder.fullname" .) }}
{{- end }}

{{/*
AGENT_API_KEYS from a pre-existing Secret (preferred).
Renders nothing when agentApiKeysSecret.name is unset, in which case the keys
come from the release Secret via envFrom.
*/}}
{{- define "insightfinder.ariK8sAgentApiKeysEnv" -}}
{{- with .Values.ariK8sAgent.agentApiKeysSecret }}
{{- if .name }}
- name: AGENT_API_KEYS
  valueFrom:
    secretKeyRef:
      name: {{ .name }}
      key: {{ .key | default "AGENT_API_KEYS" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "insightfinder.ariK8sAgentApiKeysDir" -}}/etc/ari-k8s-agent/api-keys{{- end }}
{{- define "insightfinder.ariK8sAgentWritesSwitchDir" -}}/etc/ari-k8s-agent/writes-switch{{- end }}

{{- define "insightfinder.ariK8sAgentIngressName" -}}
{{- printf "%s-k8s-api-ingress" (include "insightfinder.fullname" .) }}
{{- end }}

{{- define "insightfinder.ariK8sAgentNetworkPolicyName" -}}
{{- printf "%s-k8s-api" (include "insightfinder.fullname" .) }}
{{- end }}

{{/*
K8S_AGENT_SEALING_KEY, worker only, from its own Secret.
*/}}
{{- define "insightfinder.ariK8sAgentSealingKeyEnv" -}}
{{- with .Values.ariK8sAgent.sealingKeySecret }}
- name: K8S_AGENT_SEALING_KEY
  valueFrom:
    secretKeyRef:
      name: {{ .name }}
      key: {{ .key | default "K8S_AGENT_SEALING_KEY" }}
{{- end }}
{{- end }}

{{/*
The agent's own objects, comma-separated, for K8S_AGENT_SELF_NAMES. A listed
name also covers objects named "<name>-..." (its pods and ReplicaSets), so
only full object names go in here.
*/}}
{{- define "insightfinder.ariK8sAgentSelfNames" -}}
{{- $a := .Values.ariK8sAgent -}}
{{- $names := list
  (include "insightfinder.ariK8sAgentApiServiceName" .)
  (include "insightfinder.ariK8sAgentWorkerName" .)
  (include "insightfinder.ariK8sAgentServiceAccountName" .)
  (include "insightfinder.ariK8sAgentRbacName" .)
  (include "insightfinder.ariK8sAgentSecretName" .)
  (include "insightfinder.ariK8sAgentTaskStoreClaimName" .)
  (include "insightfinder.ariK8sAgentIngressName" .)
  (include "insightfinder.ariK8sAgentNetworkPolicyName" .)
  $a.agentApiKeysSecret.name
  $a.temporalPayloadEncryptionKeySecret.name
  $a.sealingKeySecret.name
  $a.writes.switchConfigMap.name -}}
{{- $names = concat $names ($a.extraSelfNames | default list) -}}
{{- join "," (uniq (compact $names)) -}}
{{- end }}

{{/*
Secrets whose change restarts the pod (secret.reloader.stakater.com/reload).
Secrets and ConfigMaps mounted as files are left out: the agent re-reads
those itself, without a restart. .component is "api" or "worker".
*/}}
{{- define "insightfinder.ariK8sAgentReloadSecrets" -}}
{{- $a := .root.Values.ariK8sAgent -}}
{{- $names := list (include "insightfinder.ariK8sAgentSecretName" .root) $a.temporalPayloadEncryptionKeySecret.name -}}
{{- if eq .component "worker" -}}
{{- $names = append $names $a.sealingKeySecret.name -}}
{{- else if not $a.agentApiKeysSecret.mountAsFile -}}
{{- $names = append $names $a.agentApiKeysSecret.name -}}
{{- end -}}
{{- join "," (uniq (compact $names)) -}}
{{- end }}

{{/*
The API's entry-security env. Each variable is rendered only when its value
differs from the agent's own default, so an unset value leaves that control
off.
*/}}
{{- define "insightfinder.ariK8sAgentApiSecurityEnv" -}}
{{- $a := .Values.ariK8sAgent -}}
{{- $s := $a.api.security -}}
{{- if and $s.authMode (ne (toString $s.authMode) "api_key") }}
- name: AGENT_AUTH_MODE
  value: {{ $s.authMode | quote }}
{{- end }}
{{- if $a.agentApiKeysSecret.mountAsFile }}
- name: AGENT_API_KEYS_FILE
  value: {{ printf "%s/%s" (include "insightfinder.ariK8sAgentApiKeysDir" .) ($a.agentApiKeysSecret.key | default "AGENT_API_KEYS") | quote }}
{{- end }}
{{- if $s.apiKeyIds }}
- name: AGENT_API_KEY_IDS
  value: "true"
{{- end }}
{{- with $s.trustedProxyCidrs }}
- name: AGENT_TRUSTED_PROXY_CIDRS
  value: {{ join "," . | quote }}
{{- end }}
{{- if gt (int $s.lockout.maxFailures) 0 }}
- name: AGENT_AUTH_MAX_FAILURES
  value: {{ $s.lockout.maxFailures | toString | quote }}
{{- with $s.lockout.failureWindowSeconds }}
- name: AGENT_AUTH_FAILURE_WINDOW_SECONDS
  value: {{ . | toString | quote }}
{{- end }}
{{- with $s.lockout.lockoutSeconds }}
- name: AGENT_AUTH_LOCKOUT_SECONDS
  value: {{ . | toString | quote }}
{{- end }}
{{- end }}
{{- with $s.jwt.publicKeys }}
- name: AGENT_JWT_PUBLIC_KEYS
  value: {{ . | quote }}
{{- end }}
{{- with $s.jwt.issuers }}
- name: AGENT_JWT_ISSUERS
  value: {{ join "," . | quote }}
{{- end }}
{{- with $s.jwt.audience }}
- name: AGENT_JWT_AUDIENCE
  value: {{ . | quote }}
{{- end }}
{{- with $s.jwt.algorithms }}
- name: AGENT_JWT_ALGORITHMS
  value: {{ join "," . | quote }}
{{- end }}
{{- with $s.jwt.maxLifetimeSeconds }}
- name: AGENT_JWT_MAX_LIFETIME_SECONDS
  value: {{ . | toString | quote }}
{{- end }}
{{- with $s.jwt.clockSkewSeconds }}
- name: AGENT_TOKEN_CLOCK_SKEW_SECONDS
  value: {{ . | toString | quote }}
{{- end }}
{{- if $s.approvals.allowUnsigned }}
- name: AGENT_ALLOW_UNSIGNED_APPROVALS
  value: "true"
{{- end }}
{{- with $s.approvals.publicKeys }}
- name: AGENT_APPROVAL_PUBLIC_KEYS
  value: {{ . | quote }}
{{- with $s.approvals.maxLifetimeSeconds }}
- name: AGENT_APPROVAL_MAX_LIFETIME_SECONDS
  value: {{ . | toString | quote }}
{{- end }}
{{- end }}
{{- if eq (toString $a.writes.enabled) "false" }}
- name: AGENT_WRITES_ENABLED
  value: "false"
{{- end }}
{{- with $a.writes.switchConfigMap.name }}
- name: AGENT_WRITES_SWITCH_FILE
  value: {{ printf "%s/%s" (include "insightfinder.ariK8sAgentWritesSwitchDir" $) ($a.writes.switchConfigMap.key | default "writes-enabled") | quote }}
{{- end }}
{{- if $s.auditLog }}
- name: AGENT_AUDIT_LOG
  value: "true"
{{- end }}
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
