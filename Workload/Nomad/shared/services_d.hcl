variable "replicas" {
  type    = number
  default = 1
}

job "services_postgres" {
  datacenters = ["dc1"]
  type = "service"

  group "postgres" {
    count = var.replicas

    network {
      mode = "host"
      port "db" {
        to = 5432
      }
    }

    task "postgres" {
      driver = "docker"

      env {
        POSTGRES_USER     = "admin"
        POSTGRES_PASSWORD = "password123"
        POSTGRES_DB       = "teastore"
      }

      config {
        image = "postgres:15-alpine"
        ports = ["db"]
      }

      resources {
        cpu    = 300
        memory = 512
      }
    }

    service {
      name = "postgres"
      port = "db"

      check {
        type     = "tcp"
        interval = "10s"
        timeout  = "5s"
      }
    }
  }
}
