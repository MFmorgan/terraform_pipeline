terraform {
  required_version = "~> 1.9"

  required_providers {
    hostinger = {
      source  = "hostinger/hostinger"
      version = "~> 0.1.3"
    }
  }
}

provider "hostinger" {
}

resource "hostinger_vps" "box" {
  plan              = "hostingercom-vps-kvm2-usd-1m"
  data_center_id    = 13
  template_id       = 1002
  hostname          = "example.hostinger-vps.com"
  password          = "SecurePassword123!"

  lifecycle {
    prevent_destroy = true
  }

}



