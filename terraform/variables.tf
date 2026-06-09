variable "proxmox_api_url" {
  type        = string
  description = "Proxmox API endpoint, e.g. https://192.168.1.10:8006/"
}

variable "proxmox_node" {
  type        = string
  description = "Proxmox node name (run 'pvesh get /nodes' to find it)"
}

variable "proxmox_api_user" {
  type    = string
  default = "root@pam"
}

variable "proxmox_api_token_id" {
  type    = string
  default = "ansible"
}

variable "proxmox_api_token_secret" {
  type      = string
  sensitive = true
}

variable "proxmox_storage" {
  type    = string
  default = "raid1pool"
}
