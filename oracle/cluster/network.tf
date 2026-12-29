locals {
  vcn_cidr      = "10.0.0.0/16"
  endpoint_cidr = "10.0.0.0/30"
  nodes_cidr    = "10.0.1.0/24"
  lb_cidr       = "10.0.2.0/24"
  bastion_cidr  = "10.0.3.0/24"

  tcp  = "6"
  icmp = "1"
}

data "oci_core_services" "all" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_vcn" "main" {
  compartment_id = var.oracle_compartment_id
  display_name   = "main"
  dns_label      = "main"
  cidr_blocks    = [local.vcn_cidr]
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "internet"
}

resource "oci_core_nat_gateway" "main" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "nat"
}

resource "oci_core_service_gateway" "main" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "oracle-services"

  services {
    service_id = data.oci_core_services.all.services[0].id
  }
}

resource "oci_core_route_table" "public" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "public"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_internet_gateway.main.id
  }
}

resource "oci_core_route_table" "private" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "private"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_nat_gateway.main.id
  }

  route_rules {
    destination_type  = "SERVICE_CIDR_BLOCK"
    destination       = data.oci_core_services.all.services[0].cidr_block
    network_entity_id = oci_core_service_gateway.main.id
  }
}

# The rules follow Oracle's example for flannel, a private API endpoint and private nodes.
resource "oci_core_security_list" "endpoint" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "endpoint"

  ingress_security_rules {
    protocol = local.tcp
    source   = local.bastion_cidr
    tcp_options {
      min = 6443
      max = 6443
    }
  }

  dynamic "ingress_security_rules" {
    for_each = [6443, 12250]
    content {
      protocol = local.tcp
      source   = local.nodes_cidr
      tcp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  ingress_security_rules {
    protocol = local.icmp
    source   = local.nodes_cidr
    icmp_options {
      type = 3
      code = 4
    }
  }

  egress_security_rules {
    protocol         = local.tcp
    destination_type = "SERVICE_CIDR_BLOCK"
    destination      = data.oci_core_services.all.services[0].cidr_block
  }

  egress_security_rules {
    protocol         = local.icmp
    destination_type = "SERVICE_CIDR_BLOCK"
    destination      = data.oci_core_services.all.services[0].cidr_block
    icmp_options {
      type = 3
      code = 4
    }
  }

  egress_security_rules {
    protocol    = local.tcp
    destination = local.nodes_cidr
  }

  egress_security_rules {
    protocol    = local.icmp
    destination = local.nodes_cidr
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_security_list" "nodes" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "nodes"

  ingress_security_rules {
    protocol = "all"
    source   = local.nodes_cidr
  }

  ingress_security_rules {
    protocol = local.tcp
    source   = local.endpoint_cidr
  }

  ingress_security_rules {
    protocol = local.icmp
    source   = "0.0.0.0/0"
    icmp_options {
      type = 3
      code = 4
    }
  }

  # Load balancer to node ports and to the kube-proxy health check.
  ingress_security_rules {
    protocol = local.tcp
    source   = local.lb_cidr
    tcp_options {
      min = 30000
      max = 32767
    }
  }

  ingress_security_rules {
    protocol = local.tcp
    source   = local.lb_cidr
    tcp_options {
      min = 10256
      max = 10256
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = local.nodes_cidr
  }

  egress_security_rules {
    protocol         = local.tcp
    destination_type = "SERVICE_CIDR_BLOCK"
    destination      = data.oci_core_services.all.services[0].cidr_block
  }

  # Covers the API endpoint and image pulls.
  egress_security_rules {
    protocol    = local.tcp
    destination = "0.0.0.0/0"
  }

  egress_security_rules {
    protocol    = local.icmp
    destination = "0.0.0.0/0"
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_security_list" "load_balancers" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "load-balancers"

  egress_security_rules {
    protocol    = local.tcp
    destination = local.nodes_cidr
    tcp_options {
      min = 30000
      max = 32767
    }
  }

  egress_security_rules {
    protocol    = local.tcp
    destination = local.nodes_cidr
    tcp_options {
      min = 10256
      max = 10256
    }
  }
}

resource "oci_core_subnet" "endpoint" {
  compartment_id             = var.oracle_compartment_id
  vcn_id                     = oci_core_vcn.main.id
  display_name               = "endpoint"
  dns_label                  = "endpoint"
  cidr_block                 = local.endpoint_cidr
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.endpoint.id]
  prohibit_public_ip_on_vnic = true
}

resource "oci_core_subnet" "nodes" {
  compartment_id             = var.oracle_compartment_id
  vcn_id                     = oci_core_vcn.main.id
  display_name               = "nodes"
  dns_label                  = "nodes"
  cidr_block                 = local.nodes_cidr
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.nodes.id]
  prohibit_public_ip_on_vnic = true
}

resource "oci_core_subnet" "load_balancers" {
  compartment_id    = var.oracle_compartment_id
  vcn_id            = oci_core_vcn.main.id
  display_name      = "load-balancers"
  dns_label         = "lb"
  cidr_block        = local.lb_cidr
  route_table_id    = oci_core_route_table.public.id
  security_list_ids = [oci_core_security_list.load_balancers.id]
}
