# Question 2 | CRD, Helm, cert-manager
#
# Install cert-manager using Helm in Namespace cert-manager. Then configure and
# create a ClusterIssuer resource:
#
# Task
# 1. Create Namespace cert-manager
# 2. Install Helm chart jetstack/cert-manager (with crds.enabled=true) into the
#    new Namespace. The Helm Release should be called cert-manager
# 3. Update the ClusterIssuer resource in /course/2/cluster-issuer.yaml to include
#    crlDistributionPoints: ["http://example.com/crl"] under spec.selfSigned
# 4. Create the ClusterIssuer resource from /course/2/cluster-issuer.yaml
#
# Note: It is not required for cert-manager to issue real certificates. Installing
# the Helm Chart and the ClusterIssuer resource as requested is enough
#
# Documentation Reference
# https://helm.sh/docs/
# https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/
