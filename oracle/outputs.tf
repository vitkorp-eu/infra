output "cluster_id" {
  value = oci_containerengine_cluster.main.id
}

output "bastion_id" {
  value = oci_bastion_bastion.main.id
}
