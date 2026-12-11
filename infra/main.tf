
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



