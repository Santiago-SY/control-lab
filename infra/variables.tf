variable "kubeconfig" {
  type    = string
  default = "~/.kube/config"
}

variable "grafana_admin_password" {
  type    = string
  default = "admin123"
}
