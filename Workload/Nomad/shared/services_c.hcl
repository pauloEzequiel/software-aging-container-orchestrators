variable "replicas" {
  type    = number
  default = 1
}

job "services_redis" {
  datacenters = ["dc1"]
  type = "service"

  group "redis" {
    count = var.replicas

    network {
      mode = "host"
      port "db" {
        to = 6379
      }
    }

    task "redis" {
      driver = "docker"

      config {
        image = "redis:7.0-alpine"
        ports = ["db"]
      }

      resources {
        cpu    = 100
        memory = 128
      }
    }

    service {
      name = "redis"
      port = "db"

      check {
        type     = "tcp"
        interval = "10s"
        timeout  = "2s"
      }
    }
  }
}
