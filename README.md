# Flask API — Examen Práctico DevOps Módulo 3

Despliegue de una REST API con Flask + Gunicorn sobre infraestructura AWS aprovisionada con Terraform y configurada con Ansible, integrado en un pipeline CI/CD con Jenkins.

---

## Estructura del proyecto

```
project/
├── app/
│   ├── main.py              # Flask REST API
│   ├── requirements.txt     # Dependencias Python
│   └── tests/
│       └── test_basic.py    # Pruebas unitarias
├── terraform/
│   ├── main.tf              # Infraestructura AWS (VPC, SG, EC2, CloudWatch)
│   └── variables.tf         # Variables: región y clave PEM
├── ansible/
│   ├── inventory            # Hosts EC2 y variables de conexión SSH
│   ├── ansible.cfg          # Configuración Ansible
│   ├── playbook.yml         # Playbook de despliegue con Gunicorn
│   └── templates/
│       └── flask-app.service.j2  # Template systemd
└── Jenkinsfile              # Pipeline CI/CD declarativo (5 stages)
```

---

## Requisitos

| Herramienta | Versión mínima |
|-------------|---------------|
| Python      | 3.10+         |
| Terraform   | 1.9+          |
| Ansible     | 2.15+         |
| Jenkins     | 2.440+        |
| AWS CLI     | 2.x (opcional)|

---

## Endpoints de la API

| Método | Ruta         | Descripción                        |
|--------|--------------|------------------------------------|
| GET    | `/`          | Estado general de la API           |
| GET    | `/health`    | Health check                       |
| GET    | `/api/items` | Listar todos los items             |
| POST   | `/api/items` | Crear un item `{"nombre": "..."}` |

---

## 1. Pruebas unitarias (local)

```bash
cd app
pip install -r requirements.txt
pytest tests/ -v
```

---

## 2. Terraform

### Credenciales AWS

Exportar las credenciales antes de ejecutar Terraform:

```bash
export AWS_ACCESS_KEY_ID="TU_ACCESS_KEY"
export AWS_SECRET_ACCESS_KEY="TU_SECRET_KEY"
```

### Inicializar y validar

```bash
cd terraform
terraform init
terraform validate
```

### Planificar el despliegue

```bash
terraform plan -var="ruta_private_key=~/ParaAnsible.pem"
```

### Aplicar la infraestructura

```bash
terraform apply -var="ruta_private_key=~/ParaAnsible.pem"
```

> Al finalizar, Terraform muestra las IPs públicas de las instancias EC2 en el output `ip_flask_server`.

### Destruir la infraestructura

```bash
terraform destroy -var="ruta_private_key=~/ParaAnsible.pem"
```

### Workspaces (ambientes)

```bash
# Ambiente desarrollo (1 instancia EC2)
terraform workspace new dev
terraform apply -var="ruta_private_key=~/ParaAnsible.pem"

# Ambiente producción (2 instancias EC2)
terraform workspace new produccion
terraform apply -var="ruta_private_key=~/ParaAnsible.pem"
```

---

## 3. Ansible

### Actualizar el inventario

Reemplazar `<IP_INSTANCIA_EC2>` en `ansible/inventory` con la IP obtenida del output de Terraform:

```ini
[flask]
54.123.45.67

[flask:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/ParaAnsible.pem
```

### Verificar sintaxis del playbook

```bash
cd ansible
ansible-playbook playbook.yml --syntax-check
```

### Ejecutar el playbook

```bash
cd ansible
ansible-playbook -i inventory playbook.yml
```

### Verificar el despliegue

```bash
curl http://<IP_EC2>:5000/health
# {"status": "healthy"}
```

---

## 4. Pipeline Jenkins

### Credenciales requeridas en Jenkins

| ID en Jenkins      | Tipo                         | Descripción                        |
|--------------------|------------------------------|------------------------------------|
| `aws-credentials`  | AWS Credentials              | Access Key + Secret Key de AWS     |
| `pem-key`          | Secret file                  | Archivo `.pem` para SSH a EC2      |

### Herramientas requeridas en Jenkins

- Terraform `1.9` (configurado en *Global Tool Configuration*)

### Stages del pipeline

| Stage               | Descripción                                              |
|---------------------|----------------------------------------------------------|
| Checkout            | Clona el repositorio                                     |
| Pruebas             | Instala dependencias y ejecuta `pytest`                  |
| Terraform           | `init` → `validate` → `plan` → `apply`                  |
| Deploy con Ansible  | Ejecuta `ansible-playbook` contra las instancias EC2     |
| Terraform Destroy   | Solicita confirmación manual y destruye la infraestructura |

---

## Variables de Terraform

| Variable           | Tipo   | Default      | Descripción                              |
|--------------------|--------|--------------|------------------------------------------|
| `aws_region`       | string | `us-east-1`  | Región AWS de despliegue                 |
| `ruta_private_key` | string | —            | Ruta al archivo `.pem` para SSH          |
