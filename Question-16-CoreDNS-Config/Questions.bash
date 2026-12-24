# Question 16 | Update CoreDNS Configuration
#
# The CoreDNS configuration in the cluster needs to be updated:
#
# Task
# 1. Make a backup of the existing configuration YAML and store it at
#    /course/16/coredns_backup.yaml. You should be able to fast recover from the backup
# 2. Update the CoreDNS configuration in the cluster so that
#    SERVICE.NAMESPACE.custom-domain resolves the same as
#    SERVICE.NAMESPACE.cluster.local (in addition to it)
#
# Test your configuration for example from a Pod with busybox:1 image. These
# commands should result in an IP address:
#
#   nslookup kubernetes.default.svc.cluster.local
#   nslookup kubernetes.default.svc.custom-domain
#
# Documentation Reference
# https://kubernetes.io/docs/tasks/administer-cluster/dns-custom-nameservers/
# https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
