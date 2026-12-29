# The only way to reach the private API endpoint from outside.
resource "oci_core_security_list" "bastion" {
  compartment_id = var.oracle_compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "bastion"

  egress_security_rules {
    protocol    = local.tcp
    destination = local.endpoint_cidr
    tcp_options {
      min = 6443
      max = 6443
    }
  }
}

resource "oci_core_subnet" "bastion" {
  compartment_id             = var.oracle_compartment_id
  vcn_id                     = oci_core_vcn.main.id
  display_name               = "bastion"
  dns_label                  = "bastion"
  cidr_block                 = local.bastion_cidr
  security_list_ids          = [oci_core_security_list.bastion.id]
  prohibit_public_ip_on_vnic = true
}

resource "oci_bastion_bastion" "main" {
  compartment_id   = var.oracle_compartment_id
  bastion_type     = "STANDARD"
  name             = "main"
  target_subnet_id = oci_core_subnet.bastion.id

  # Access is controlled by the Oracle login, not by address.
  client_cidr_block_allow_list = ["0.0.0.0/0"]
}
