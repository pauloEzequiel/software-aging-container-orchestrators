job "teastore-minimal" {
  datacenters = ["dc1"]
  type        = "service"

  ################################
  # 1. DATABASE
  ################################
  group "db" {
    count = 1
    network {
      mode = "bridge"
      port "db" { to = 3306 }
    }
    service {
      name = "teastore-db"
      port = "3306"
      connect { 
        sidecar_service {} 
      }
    }
    task "mariadb" {
      driver = "docker"
      config { image = "descartesresearch/teastore-db" }
      resources { 
        cpu    = 500
        memory = 700 
      }
    }
  }

  ################################
  # 2. REGISTRY
  ################################
  group "registry" {
    count = 1
    network {
      mode = "bridge"
      port "http" { to = 8080 }
    }
    service {
      name = "teastore-registry"
      port = "8080"
       connect { 
        sidecar_service {} 
      }
    }
    task "registry" {
      driver = "docker"
      config { image = "descartesresearch/teastore-registry" }
      env {
        HOST_NAME    = "${NOMAD_IP_http}"
        SERVICE_PORT = "8080"
      }
      resources { 
        cpu    = 300
        memory = 512 
      }
    }
  }

  ################################
  # 3. PERSISTENCE
  ################################
  group "persistence" {
    count = 1
    network {
      mode = "bridge"
      port "http" { to = 8080 }
    }
    service {
      name = "teastore-persistence"
      port = "8080"
      connect {
        sidecar_service {
          proxy {
            upstreams {
              destination_name = "teastore-db"
              local_bind_port  = 3306
            }
            upstreams {
              destination_name = "teastore-registry"
              local_bind_port  = 9001
            }
          }
        }
      }
    }
    task "persistence" {
      driver = "docker"
      config { image = "descartesresearch/teastore-persistence" }
      env {
        DB_HOST       = "127.0.0.1"
        DB_PORT       = "3306"
        REGISTRY_HOST = "127.0.0.1"
        REGISTRY_PORT = "9001"
        HOST_NAME     = "127.0.0.1"
        SERVICE_PORT  = "8081" 
      }
      resources { 
        cpu    = 800
        memory = 750 
      }
    }
  }
  
  # AUTH
  ################################
  group "auth" {
    count = 1

    network {
      mode = "bridge"
      port "http" {
        to = 8080
      }
    }

    service {
      name = "teastore-auth"
      port = "8080"

      connect {
        sidecar_service {
          proxy {
            upstreams {
              destination_name = "teastore-registry"
              local_bind_port  = 9001
            }
            upstreams { 
              destination_name = "teastore-persistence" 
              local_bind_port = 8081 
            }
          }
        }
      }
    }

    task "auth" {
      driver = "docker"

      config {
        image = "descartesresearch/teastore-auth"
      }

      env {
        REGISTRY_HOST = "127.0.0.1"
        REGISTRY_PORT = "9001"
        HOST_NAME     = "127.0.0.1"
        SERVICE_PORT  = "8080"
      }

      resources {
        cpu    = 300
        memory = 512
      }
    }
  }


  ################################
  # 4. IMAGE (Grupo Isolado)
  ################################
  group "image-service" {
    count = 1
    network { mode = "bridge" }
    service {
      name = "teastore-image"
      port = "8080"
      connect {
        sidecar_service {
          proxy {
            upstreams { 
              destination_name = "teastore-registry"    
              local_bind_port = 9001 
            }
            upstreams { 
              destination_name = "teastore-persistence" 
              local_bind_port = 8081 
            }
          }
        }
      }
    }
    task "image" {
      driver = "docker"
      config { image = "descartesresearch/teastore-image" }
      env {
        REGISTRY_HOST = "127.0.0.1"
        REGISTRY_PORT = "9001"
        HOST_NAME     = "127.0.0.1"
        SERVICE_PORT  = "8080"
      }
       resources { 
        cpu    = 300
        memory = 512
      }
    }
  }

  ################################
  # 5. RECOMMENDER (Grupo Isolado)
  ################################
  group "recommender-service" {
    count = 1
    network { mode = "bridge" }
    service {
      name = "teastore-recommender"
      port = "8080"
      connect {
        sidecar_service {
          proxy {
            upstreams { 
              destination_name = "teastore-registry"    
              local_bind_port = 9001 
            }
            upstreams { 
              destination_name = "teastore-persistence" 
              local_bind_port = 8081 
            }
          }
        }
      }
    }
    task "recommender" {
      driver = "docker"
      config { image = "descartesresearch/teastore-recommender" }
      env {
        REGISTRY_HOST = "127.0.0.1"
        REGISTRY_PORT = "9001"
        HOST_NAME     = "127.0.0.1"
        SERVICE_PORT  = "8080"
      }
      resources { 
        cpu    = 300
        memory = 512
      }
    }
  }

  ################################
  # 6. WEBUI (Front-end)
  ################################
  group "webui" {
    count = 1
    network {
      mode = "bridge"
      port "http" {
        static = 8080
        to     = 8080
      }
    }
    service {
      name = "teastore-webui"
      port = "8080"
      connect {
        sidecar_service {
          proxy {
            upstreams { 
              destination_name = "teastore-registry" 
              local_bind_port = 9001 
            }
            upstreams { 
              destination_name = "teastore-persistence" 
              local_bind_port = 8081 
            }
          }
        }
      }
    }
    task "webui" {
      driver = "docker"
      config { image = "descartesresearch/teastore-webui" }
      env {
        REGISTRY_HOST = "127.0.0.1"
        REGISTRY_PORT = "9001"
        HOST_NAME     = "${NOMAD_IP_http}"
        SERVICE_PORT  = "8080"
      }
      resources { 
        cpu    = 300
        memory = 600 
      }
    }
  }
}