# Prompts Datadog + AWS (ejecutados en el proyecto)

Documentación de los prompts utilizados para configurar la integración Datadog–AWS con Terraform, el agente en EC2 y el dashboard. Cada prompt se ejecutó en orden (a → b → c → d) y los cambios quedaron aplicados en el repositorio.

---

## Prompt #1 (a) — Integración AWS–Datadog

**Se utilizó para:** Configurar la integración entre AWS y Datadog usando Terraform: crear el IAM Role que Datadog asume para leer métricas de CloudWatch y logs, con trust policy y External ID, y asociar la política de permisos ya existente.

**Archivos modificados/creados:** `tf/iam.tf` (rol `DatadogAWSIntegrationRole`, policy document de assume, attachment), variables en `tf/main.tf` (`datadog_aws_account_id`, `datadog_external_id`).

**Prompt utilizado:**

```
Actúa como un ingeniero DevOps senior especializado en AWS y Datadog.

Contexto:
- Estoy trabajando con Terraform en la carpeta `tf/` de un proyecto de monitoreo.
- En `tf/main.tf` ya tengo:
  - `terraform { required_providers { datadog { source = "DataDog/datadog" version = "~> 3.0" } } }`
  - `provider "aws"` configurado en `us-east-1`.
  - `provider "datadog"` usando `var.datadog_api_key` y `var.datadog_app_key`.
  - Una política IAM `aws_iam_policy.datadog_policy` que ya da permisos de lectura sobre CloudWatch, EC2, CloudWatch Logs y Tags.
  - Un recurso `datadog_dashboard.ec2_dashboard` básico.

Objetivo:
Quiero una **integración AWS–Datadog completa y alineada con buenas prácticas**, definida íntegramente con Terraform, que:

- Use un **IAM Role dedicado para Datadog** con la trust policy correcta.
- Asocie la política `aws_iam_policy.datadog_policy` (y las adicionales que recomiendes) al rol.
- Siga el patrón recomendado por la integración oficial de Datadog con AWS (uso de external ID si aplica, mínimo principio de privilegio razonable).
- Permita que la integración aparezca correctamente en Datadog como "AWS Integration" y habilite la ingesta de métricas y logs.

Lo que necesitas entregar:
1. Diseño de los recursos Terraform a crear o modificar:
   - `aws_iam_role` para Datadog (con la trust policy adecuada para la cuenta de Datadog).
   - `aws_iam_role_policy_attachment` u otros recursos necesarios para asociar políticas al rol.
2. Código Terraform completo listo para pegar, indicando:
   - Archivo recomendado para cada recurso (`iam.tf`, `main.tf`, etc.).
   - Nombres de recursos coherentes (`datadog_aws_integration_role`, `datadog_policy_attachment`, etc.).
3. Explicación breve (máx. 2–3 frases por bloque) de:
   - Qué hace cada recurso.
   - Cómo encaja en el flujo de integración AWS–Datadog.
4. Ten en cuenta:
   - No romper ni duplicar recursos existentes.
   - Mantener el código limpio, legible y fácil de extender.

Devuélveme solo Terraform y explicaciones breves, sin comandos CLI.
```

---

## Prompt #2 (b) — Configuración del provider Datadog

**Se utilizó para:** Parametrizar el provider de Datadog en Terraform: poder cambiar de site (us5, us3, eu, etc.) mediante una variable y construir `api_url` de forma dinámica, sin hardcodear el endpoint.

**Archivos modificados:** `tf/main.tf` (variable `datadog_site`, `api_url` del provider usando `var.datadog_site`).

**Prompt utilizado:**

```
Actúa como un DevOps senior con experiencia en Terraform y Datadog.

Contexto:
- Proyecto Terraform en la carpeta `tf/`.
- En `tf/main.tf` tengo:
  - `terraform { required_providers { datadog { source = "DataDog/datadog" version = "~> 3.0" } } }`
  - `provider "datadog"` con:
    - `api_key = var.datadog_api_key`
    - `app_key = var.datadog_app_key`
    - `api_url = "https://api.us5.datadoghq.com"`

Objetivo:
Quiero una **configuración de provider Datadog sólida y parametrizable**, pensada para múltiples entornos (dev/stage/prod) y distintos sites de Datadog, que:

- Evite hardcodear claves y endpoints.
- Permita cambiar de site (`us5`, `us3`, `eu`, etc.) vía variables.
- Se integre bien con variables de entorno y/o `terraform.tfvars`.

Lo que necesitas entregar:
1. Versión mejorada del provider `datadog` que:
   - Use variables claras (por ejemplo `var.datadog_site`) para controlar `api_url` o `api_endpoint`.
   - Permita leer `DATADOG_API_KEY` y `DATADOG_APP_KEY` desde variables de Terraform o de entorno, siguiendo buenas prácticas de seguridad.
2. Definiciones de variables necesarias (`variable "datadog_site"`, etc.) listas para incorporar en `main.tf` u otro archivo base.
3. Un ejemplo de cómo se vería un `terraform.tfvars` (solo como referencia) y cómo inyectar las variables de entorno en local/CI.
4. Asegúrate de que todo sea compatible con el provider `datadog` `~> 3.0` y coméntame cualquier matiz de esa versión que afecte a la configuración.

Quiero el bloque Terraform completo y una explicación corta de la estrategia de parametrización.
```

---

## Prompt #3 (c) — Instalar el agente Datadog en EC2 (user_data)

**Se utilizó para:** Modificar el `user_data` de las instancias EC2 (backend y frontend) para instalar y configurar el Datadog Agent de forma automática, inyectando `DD_API_KEY`, `DD_SITE` y tags desde Terraform (sin claves hardcodeadas en los scripts).

**Archivos modificados:** `tf/main.tf` (local `datadog_agent_site`), `tf/ec2.tf` (templatefile con `dd_api_key`, `dd_site`, `env_tag`, `service_tag`), `tf/scripts/backend_user_data.sh`, `tf/scripts/frontend_user_data.sh`.

**Prompt utilizado:**

```
Actúa como un DevOps senior con experiencia en automatización de agentes Datadog en EC2 usando Terraform.

Contexto:
- Proyecto Terraform en carpeta `tf/`.
- Tengo una instancia EC2 definida en `tf/ec2.tf` (o similar) que ya se lanza correctamente.
- El provider Datadog y las variables `var.datadog_api_key` / `var.datadog_app_key` ya están definidos en `main.tf`.
- Puedo ajustar la definición de `aws_instance` sin problema.

Objetivo:
Quiero que la instancia EC2 se levante con el **Datadog Agent instalado y configurado automáticamente** mediante `user_data`, siguiendo el procedimiento oficial.

Requisitos:
- Asume y especifica claramente si la AMI base es Amazon Linux 2 o Ubuntu (elige una y diseña el script para ella).
- El script debe:
  - Instalar el Datadog Agent usando el instalador oficial (curl + script de Datadog).
  - Configurar `DD_API_KEY` y `DD_SITE`.
  - Definir algunos tags básicos (`env`, `service`, `team`) si es razonable.
- Debe integrarse bien con Terraform:
  - Usar variables o `locals` para pasar `DD_API_KEY`, `DD_SITE` y tags al `user_data`.
  - Ser lo más idempotente/robusto posible para evitar fallos en reprovisiones.

Lo que necesitas entregar:
1. El recurso `aws_instance` completo (o la parte relevante) tal y como debería quedar en `ec2.tf`, incluyendo el bloque `user_data` o `user_data_base64`.
2. El script de `user_data` en shell, embebido en Terraform, listo para copiar/pegar (con la sintaxis correcta de Terraform para strings multilinea).
3. Definiciones de variables/locals adicionales que necesite (`datadog_site`, tags, etc.).
4. Una breve explicación de:
   - Qué hace el script paso a paso (en 4–5 puntos).
   - Qué debo adaptar (por ejemplo: nombre de recurso, AMI, tipo de instancia, valores de tags).

Dame solo Terraform y el script, muy orientado a producción.
```

---

## Prompt #4 (d) — Dashboard avanzado en Datadog

**Se utilizó para:** Ampliar el dashboard de Datadog definido en Terraform con más métricas útiles para operación: CPU, Network In/Out, Status Check Failed, Top N instancias por CPU y un widget de resumen (Avg CPU).

**Archivos modificados:** `tf/main.tf` (recurso `datadog_dashboard.ec2_dashboard` con nuevos widgets: timeseries para Status Check Failed, toplist y query_value).

**Prompt utilizado:**

```
Actúa como un ingeniero de observabilidad senior especializado en Datadog.

Contexto:
- En `tf/main.tf` ya tengo un recurso:
  - `datadog_dashboard "ec2_dashboard"` con:
    - Título "EC2 Monitoring Dashboard".
    - 3 widgets básicos: CPU Utilization, Network In, Network Out para AWS EC2.

Objetivo:
Quiero un **dashboard avanzado de EC2 en Datadog**, definido con Terraform, que sea realmente útil en operaciones diarias. Debe:

- Cubrir:
  - CPU (`aws.ec2.cpuutilization`).
  - Network In/Out (`aws.ec2.network_in`, `aws.ec2.network_out`).
  - Status checks (`aws.ec2.status_check_failed` y similares).
  - Opcionalmente, métricas de disco (EBS) si es razonable.
- Incluir distintos tipos de widgets:
  - Time series para tendencias.
  - Toplist o query value para resaltar "outliers".
  - Opcionalmente un hostmap o un widget de resumen por tags.
- Usar filtros por tags cuando tenga sentido (ej. `{env:dev}` o `*` si no hay tags definidos aún).

Lo que necesitas entregar:
1. Una definición de dashboard en Terraform:
   - Puedes mejorar el recurso existente `datadog_dashboard.ec2_dashboard` o crear uno nuevo (`datadog_dashboard.ec2_advanced_dashboard`); indica cuál recomiendas y por qué.
2. Código Terraform completo del recurso `datadog_dashboard`, con varios widgets bien pensados, por ejemplo:
   - CPU por `instance_id`.
   - Status checks fallidos.
   - Network in/out.
   - Top N instancias por CPU.
   - Algún widget de overview (si aplica).
3. Consultas Datadog (`q`) correctas y realistas, por ejemplo:
   - `avg:aws.ec2.cpuutilization{*} by {instance_id}`
   - `sum:aws.ec2.network_in{*} by {instance_id}`
   - `max:aws.ec2.status_check_failed{*} by {instance_id}`
4. Una explicación muy breve (1 frase por widget) de la intención de cada uno.

Asegúrate de que la sintaxis encaje con el provider Datadog `~> 3.0` y que el recurso sea copiable y aplicable tal cual.
```

---

## Resumen de ejecución

| Prompt | Objetivo                         | Archivos tocados                                      |
|--------|----------------------------------|--------------------------------------------------------|
| **#1 (a)** | Integración AWS–Datadog (IAM)   | `tf/iam.tf`, `tf/main.tf` (variables)                 |
| **#2 (b)** | Provider Datadog parametrizado | `tf/main.tf`                                          |
| **#3 (c)** | Agente Datadog en EC2          | `tf/main.tf`, `tf/ec2.tf`, `tf/scripts/*.sh`          |
| **#4 (d)** | Dashboard avanzado             | `tf/main.tf`                                          |

Para aplicar los cambios: configurar `datadog_api_key`, `datadog_app_key` y `datadog_external_id` (por ejemplo en `terraform.tfvars` o variables de entorno) y ejecutar `terraform init`, `terraform plan` y `terraform apply`.
