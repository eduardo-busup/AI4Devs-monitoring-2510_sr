terraform {
  required_providers {
    datadog = {
      source  = "DataDog/datadog"
      version = "~> 3.0"
    }
  }
}

# Configuración del proveedor de AWS
provider "aws" {
  region = "us-east-1" # Cambia a la región donde están tus instancias EC2
}

# Configuración del proveedor de Datadog (parametrizada por site)
provider "datadog" {
  api_key = var.datadog_api_key
  app_key = var.datadog_app_key
  api_url = "https://api.${var.datadog_site}.datadoghq.com"
}

# Variables de entorno para las claves de Datadog
variable "datadog_api_key" {
  description = "API Key para Datadog"
  type        = string
}

variable "datadog_app_key" {
  description = "App Key para Datadog"
  type        = string
}

variable "datadog_site" {
  description = "Site de Datadog (us5, us3, eu, etc.). Define api_url automáticamente."
  type        = string
  default     = "us5"
}

variable "datadog_aws_account_id" {
  description = "ID de la cuenta AWS de Datadog (ej. 464622532012 para US)"
  type        = string
  default     = "464622532012"
}

variable "datadog_external_id" {
  description = "External ID generado en Datadog para la integración AWS (seguridad)"
  type        = string
}

# Site completo para el agente (us5 -> us5.datadoghq.com; us1 -> datadoghq.com)
locals {
  datadog_agent_site = var.datadog_site == "us1" ? "datadoghq.com" : "${var.datadog_site}.datadoghq.com"
}

# Política de IAM para permitir a Datadog acceder a CloudWatch
resource "aws_iam_policy" "datadog_policy" {
  name        = "DatadogPolicy"
  description = "Política para permitir a Datadog acceder a CloudWatch"
  policy      = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Action": [
          "cloudwatch:GetMetricData",
          "cloudwatch:ListMetrics",
          "ec2:DescribeInstances",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
          "logs:GetLogEvents",
          "logs:FilterLogEvents",
          "tag:GetResources",
          "tag:GetTagKeys",
          "tag:GetTagValues"
        ],
        "Resource": "*"
      }
    ]
  })
}

# Obtener los nombres de las instancias EC2 automáticamente
data "aws_instances" "all" {
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

# Dashboard avanzado EC2 en Datadog (métricas clave para operación)
resource "datadog_dashboard" "ec2_dashboard" {
  title       = "EC2 Monitoring Dashboard"
  description = "Dashboard para monitorizar instancias EC2: CPU, red, status checks y top por utilización"
  layout_type = "ordered"

  # CPU por instancia (tendencia)
  widget {
    timeseries_definition {
      title = "CPU Utilization"
      request {
        q = "avg:aws.ec2.cpuutilization{*} by {instance_id}"
      }
    }
  }

  # Status checks fallidos (detección rápida de problemas)
  widget {
    timeseries_definition {
      title = "Status Check Failed"
      request {
        q = "max:aws.ec2.status_check_failed{*} by {instance_id}"
      }
    }
  }

  # Network In por instancia
  widget {
    timeseries_definition {
      title = "Network In"
      request {
        q = "avg:aws.ec2.network_in{*} by {instance_id}"
      }
    }
  }

  # Network Out por instancia
  widget {
    timeseries_definition {
      title = "Network Out"
      request {
        q = "avg:aws.ec2.network_out{*} by {instance_id}"
      }
    }
  }

  # Top N instancias por CPU (outliers)
  widget {
    toplist_definition {
      title = "Top instances by CPU"
      request {
        q          = "avg:aws.ec2.cpuutilization{*} by {instance_id}"
        aggregator = "max"
      }
    }
  }

  # Resumen: CPU global (query value)
  widget {
    query_value_definition {
      title = "Avg CPU (all instances)"
      request {
        q          = "avg:aws.ec2.cpuutilization{*}"
        aggregator = "avg"
      }
    }
  }
}
