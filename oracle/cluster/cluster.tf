data "oci_identity_availability_domains" "all" {
  compartment_id = var.oracle_compartment_id
}

data "oci_containerengine_node_pool_option" "all" {
  node_pool_option_id = "all"
  compartment_id      = var.oracle_compartment_id
}

locals {
  # Image names carry the OS, architecture, date and Kubernetes version.
  node_images = {
    for source in data.oci_containerengine_node_pool_option.all.sources :
    source.source_name => source.image_id
    if can(regex("aarch64-[0-9.]+-[0-9]+-OKE-${trimprefix(var.kubernetes_version, "v")}-", source.source_name))
  }
  node_image_id = local.node_images[reverse(sort(keys(local.node_images)))[0]]
}

resource "oci_containerengine_cluster" "main" {
  compartment_id     = var.oracle_compartment_id
  vcn_id             = oci_core_vcn.main.id
  name               = "main"
  type               = "BASIC_CLUSTER"
  kubernetes_version = var.kubernetes_version

  cluster_pod_network_options {
    cni_type = "FLANNEL_OVERLAY"
  }

  endpoint_config {
    subnet_id            = oci_core_subnet.endpoint.id
    is_public_ip_enabled = false
  }

  options {
    service_lb_subnet_ids = [oci_core_subnet.load_balancers.id]
  }
}

resource "oci_containerengine_node_pool" "main" {
  compartment_id     = var.oracle_compartment_id
  cluster_id         = oci_containerengine_cluster.main.id
  name               = "main"
  kubernetes_version = var.kubernetes_version
  node_shape         = "VM.Standard.A1.Flex"

  node_shape_config {
    ocpus         = var.node_ocpus
    memory_in_gbs = var.node_memory_gb
  }

  node_source_details {
    source_type             = "IMAGE"
    image_id                = local.node_image_id
    boot_volume_size_in_gbs = 50
  }

  node_config_details {
    size = var.node_count

    placement_configs {
      availability_domain = data.oci_identity_availability_domains.all.availability_domains[0].name
      subnet_id           = oci_core_subnet.nodes.id
    }

    node_pool_pod_network_option_details {
      cni_type = "FLANNEL_OVERLAY"
    }
  }
}
