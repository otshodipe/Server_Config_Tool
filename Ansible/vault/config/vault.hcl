ui = true
disable_mlock = true

storage "file" {
  path = "/vault/file"
}

listener "tcp" {
  address = "0.0.0.0:8300"
  cluster_address = "0.0.0.0:8301"
  tls_disable = true
}

api_addr = "http://127.0.0.1:8300"
cluster_addr = "http://127.0.0.1:8301"
