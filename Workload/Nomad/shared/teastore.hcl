job "teastore" {
  datacenters = ["dc1"]
  type        = "service"

  # Evita rodar em nós sem Docker
  constraint {
    attribute = attr.driver.docker
    operator  = "is_set"
  }

  group "teastore" {
    count = 1

    network {
      port "registry" {
        static = 10000
        to     = 8080
      }

      port "db" {
        static = 3306
        to     = 3306
      }

      port "persistence" {
        static = 1111
        to     = 8080
      }

      port "auth" {
        static = 2222
        to     = 8080
      }

      port "recommender" {
        static = 3333
        to     = 8080
      }

      port "image" {
        static = 4444
        to     = 8080
      }

      port "webui" {
        static = 8080
        to     = 8080
      }
    }

    restart {
      attempts = 0
      interval = "30m"
      delay    = "15s"
      mode     = "fail"
    }

    task "registry" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-registry"
        ports = ["registry"]
      }

      env {
        HOST_NAME    = NOMAD_IP_registry
        SERVICE_PORT = NOMAD_PORT_registry
      }

      service {
        name = "teastore-registry"
        port = "registry"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 200
        memory = 256
      }
    }

    task "db" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-db"
        ports = ["db"]
      }

      service {
        name = "teastore-db"
        port = "db"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 300
        memory = 512
      }
    }

    task "persistence" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-persistence"
        ports = ["persistence"]
      }

      env {
        REGISTRY_HOST = NOMAD_IP_registry
        REGISTRY_PORT = NOMAD_PORT_registry
        HOST_NAME     = NOMAD_IP_persistence
        SERVICE_PORT  = NOMAD_PORT_persistence
        DB_HOST       = NOMAD_IP_db
        DB_PORT       = NOMAD_PORT_db
      }

      service {
        name = "teastore-persistence"
        port = "persistence"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 300
        memory = 512
      }
    }

    task "auth" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-auth"
        ports = ["auth"]
      }

      env {
        REGISTRY_HOST = NOMAD_IP_registry
        REGISTRY_PORT = NOMAD_PORT_registry
        HOST_NAME     = NOMAD_IP_auth
        SERVICE_PORT  = NOMAD_PORT_auth
      }

      service {
        name = "teastore-auth"
        port = "auth"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 200
        memory = 384
      }
    }

    task "recommender" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-recommender"
        ports = ["recommender"]
      }

      env {
        REGISTRY_HOST = NOMAD_IP_registry
        REGISTRY_PORT = NOMAD_PORT_registry
        HOST_NAME     = NOMAD_IP_recommender
        SERVICE_PORT  = NOMAD_PORT_recommender
      }

      service {
        name = "teastore-recommender"
        port = "recommender"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 200
        memory = 384
      }
    }

    task "image" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-image"
        ports = ["image"]
      }

      env {
        REGISTRY_HOST = NOMAD_IP_registry
        REGISTRY_PORT = NOMAD_PORT_registry
        HOST_NAME     = NOMAD_IP_image
        SERVICE_PORT  = NOMAD_PORT_image
      }

      service {
        name = "teastore-image"
        port = "image"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 200
        memory = 384
      }
    }

    task "webui" {
      driver = "docker"

      config {
        image = "docker.io/descartesresearch/teastore-webui"
        ports = ["webui"]
      }

      env {
        REGISTRY_HOST = NOMAD_IP_registry
        REGISTRY_PORT = NOMAD_PORT_registry
        HOST_NAME     = NOMAD_IP_webui
        SERVICE_PORT  = NOMAD_PORT_webui
      }

      service {
        name = "teastore-webui"
        port = "webui"

        check {
          type     = "tcp"
          interval = "10s"
          timeout  = "2s"
        }
      }

      resources {
        cpu    = 300
        memory = 512
      }
    }
  }
}

