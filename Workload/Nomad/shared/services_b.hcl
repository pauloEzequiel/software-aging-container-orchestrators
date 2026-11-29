variable "replicas" {
  type    = number
  default = 1
}

job "services_rabbitmq" {
  datacenters = ["dc1"]
  type = "service"

  # Mantém a distribuição equilibrada entre os nós do cluster
  spread {
    attribute = "${node.unique.id}"
    weight    = 100
  }

  group "rabbitmq" {
    count = var.replicas

    restart {
      attempts = 3
      interval = "5m"
      delay    = "10s"
      mode     = "fail"
    }

    network {
      mode = "host"
      
      # Porta principal de comunicação do RabbitMQ (AMQP)
      port "amqp" {
        to = 5672
      }
      
      # Porta do painel de gerenciamento web HTTP
      port "management" {
        to = 15672
      }
    }

    task "rabbitmq" {
      driver = "docker"

      config {
        # A tag "-management" já traz o plugin da interface web ativado
        image = "rabbitmq:3-management" 
        ports = ["amqp", "management"]
      }

      resources {
        cpu    = 200
        memory = 256 
      }
    }

    # Registro do serviço de mensageria (TCP)
    service {
      name = "rabbitmq-amqp"
      port = "amqp"

      check {
        name     = "amqp-tcp-check"
        type     = "tcp"
        interval = "10s"
        timeout  = "2s"
      }
    }

    # Registro do serviço da interface web (HTTP)
    service {
      name = "rabbitmq-ui"
      port = "management"

      check {
        name     = "management-http-check"
        type     = "http"
        path     = "/"
        interval = "10s"
        timeout  = "2s"
      }
    }
  }
}
