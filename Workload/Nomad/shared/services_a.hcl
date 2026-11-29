variable "replicas" {
  type    = number
  default = 1
}

job "services_nginx" {
  datacenters = ["dc1"]
  type = "service"

  spread {
    attribute = "${node.unique.id}"
    weight    = 100
  }

  group "nginx" {
    count = var.replicas

    restart {
      attempts = 3
      interval = "5m"
      delay    = "10s"
      mode     = "fail"
    }

    network {
      mode = "host"
      port "http" {
        to = 80
      }
    }

    task "nginx" {
      driver = "docker"

      config {
        image = "nginx:1.16.1"
        ports = ["http"]
      }

      resources {
        cpu    = 50
        memory = 64
      }
    }

    service {
      name = "nginx"
      port = "http"

      check {
        type     = "http"
        path     = "/"
        interval = "10s"
        timeout  = "2s"
      }
    }
  }
}
