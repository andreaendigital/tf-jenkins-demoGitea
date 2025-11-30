# 🔐 GUÍA COMPLETA: Configuración de Seguridad en AWS

## 📋 Orden de Ejecución

Sigue estos pasos **EN ORDEN** antes de ejecutar `terraform init`:

---

## PASO 1: Verificar tu usuario terraform-user en AWS ✅

### 1.1 Verificar que tienes AWS CLI configurado

```bash
aws sts get-caller-identity --profile terraform-user
```

**Salida esperada:**
```json
{
    "UserId": "AIDAXXXXXXXXXXXXX",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/terraform-user"
}
```

Si falla, ejecuta:
```bash
aws configure --profile terraform-user
```

---

## PASO 2: Agregar permisos SSM al usuario terraform-user 🔑

Tu usuario necesita permisos para **leer** parámetros de SSM Parameter Store.

### 2.1 Ir a AWS Console

1. Abre [AWS Console](https://console.aws.amazon.com/)
2. Ve a **IAM** → **Users** → **terraform-user**
3. Click en **Add permissions** → **Create inline policy**

### 2.2 Crear la política

Click en pestaña **JSON** y pega:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "JenkinsSSMReadAccess",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter",
        "ssm:GetParameters",
        "ssm:DescribeParameters"
      ],
      "Resource": [
        "arn:aws:ssm:us-east-1:*:parameter/jenkins/*"
      ]
    }
  ]
}
```

### 2.3 Nombrar y crear

- **Name**: `JenkinsSSMParameterReadAccess`
- Click **Create policy**

✅ **Verificación**: En la página del usuario terraform-user deberías ver la nueva política inline.

---

## PASO 3: Obtener tu IP pública 🌐

### Opción A: Desde terminal

**Linux/Mac:**
```bash
curl https://api.ipify.org
```

**Windows PowerShell:**
```powershell
Invoke-WebRequest -Uri https://api.ipify.org | Select-Object -ExpandProperty Content
```

### Opción B: Desde navegador

Visita: https://whatismyipaddress.com

**📝 ANOTA TU IP**: Ejemplo: `203.0.113.45`

---

## PASO 4: Crear el parámetro SSM en AWS 🔐

### 4.1 Crear el parámetro con tu IP

```bash
# Reemplaza 203.0.113.45 con TU IP real del PASO 3
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins EC2" \
    --region us-east-1 \
    --profile terraform-user
```

**Salida esperada:**
```json
{
    "Version": 1,
    "Tier": "Standard"
}
```

### 4.2 Verificar que se creó correctamente

```bash
aws ssm get-parameter \
    --name "/jenkins/admin_ips" \
    --region us-east-1 \
    --profile terraform-user
```

**Salida esperada:**
```json
{
    "Parameter": {
        "Name": "/jenkins/admin_ips",
        "Type": "StringList",
        "Value": "203.0.113.45/32",
        "Version": 1,
        "LastModifiedDate": "2025-11-30T14:30:00.000000-03:00",
        "ARN": "arn:aws:ssm:us-east-1:123456789012:parameter/jenkins/admin_ips",
        "DataType": "text"
    }
}
```

✅ **IMPORTANTE**: El campo `"Value"` debe mostrar tu IP con `/32` al final.

---

## PASO 5 (OPCIONAL): Agregar IP de tu compañero 👥

Si trabajas en equipo, tu compañero debe hacer PASO 3 (obtener su IP) y luego **TÚ** ejecutas:

```bash
# Ejemplo: Tu IP es 203.0.113.45 y la de tu compañero es 198.51.100.78
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "203.0.113.45/32,198.51.100.78/32" \
    --type "StringList" \
    --description "IP addresses allowed for SSH access to Jenkins EC2" \
    --region us-east-1 \
    --profile terraform-user \
    --overwrite
```

⚠️ **IMPORTANTE**: 
- Las IPs van **separadas por coma SIN ESPACIOS**
- Cada IP debe terminar en `/32`
- Usa `--overwrite` para actualizar el parámetro existente

### Verificar las IPs agregadas:

```bash
aws ssm get-parameter \
    --name "/jenkins/admin_ips" \
    --region us-east-1 \
    --profile terraform-user
```

Deberías ver ambas IPs en `"Value"`: `"203.0.113.45/32,198.51.100.78/32"`

---

## PASO 6: Verificar configuración de Terraform 🚀

### 6.1 Verificar que el archivo terraform.tfvars NO tiene IPs hardcodeadas

```bash
cd /c/Users/Andrea/Documents/softserve/TF-JENKINS-DEMOGITEA
cat terraform.tfvars | grep -i admin
```

**NO DEBE APARECER NADA**. Si aparece algo como `admin_ips`, bórralo del archivo.

### 6.2 (Opcional) Crear configuración local para pruebas

Si quieres probar sin SSM primero:

```bash
cp terraform.tfvars.local.example terraform.tfvars.local
```

Editar `terraform.tfvars.local`:
```hcl
use_ssm_for_admin_ips = false
admin_ips_fallback = ["203.0.113.45/32"]  # TU IP aquí
```

---

## PASO 7: Ejecutar Terraform 🎯

Ahora sí, puedes inicializar y desplegar:

```bash
# Inicializar Terraform
terraform init

# Ver qué se va a crear
terraform plan

# Si todo se ve bien, aplicar
terraform apply
```

Durante `terraform plan`, deberías ver que Terraform lee correctamente las IPs de SSM:

```
data.aws_ssm_parameter.admin_ips[0]: Reading...
data.aws_ssm_parameter.admin_ips[0]: Read complete after 0s
```

---

## 🔍 Troubleshooting

### Error: "Parameter /jenkins/admin_ips not found"

**Causa**: El parámetro no existe en SSM.

**Solución**: Ejecuta PASO 4 nuevamente.

---

### Error: "AccessDeniedException when calling GetParameter"

**Causa**: terraform-user no tiene permisos para leer SSM.

**Solución**: 
1. Verifica PASO 2
2. Asegúrate de que la política esté adjunta al usuario
3. Espera 1-2 minutos para que los permisos se propaguen

---

### Error: "Invalid IP format"

**Causa**: La IP no está en formato CIDR correcto.

**Solución**: 
- Cada IP debe terminar en `/32`
- Ejemplo correcto: `203.0.113.45/32`
- Ejemplo incorrecto: `203.0.113.45` o `203.0.113.45/24`

---

### Mi IP cambió, ¿cómo la actualizo?

Si tu IP cambió (conexión móvil, cambio de red, etc.):

```bash
# 1. Obtener nueva IP
curl https://api.ipify.org

# 2. Actualizar el parámetro
aws ssm put-parameter \
    --name "/jenkins/admin_ips" \
    --value "NUEVA_IP/32" \
    --type "StringList" \
    --region us-east-1 \
    --profile terraform-user \
    --overwrite

# 3. Re-aplicar Terraform (actualiza el Security Group)
terraform apply
```

---

## 📊 Resumen de lo que configuraste

| Componente | Configuración | Propósito |
|------------|---------------|-----------|
| **SSM Parameter** | `/jenkins/admin_ips` | Almacena IPs autorizadas para SSH |
| **IAM Policy** | `JenkinsSSMParameterReadAccess` | Permite a Terraform leer el parámetro |
| **Security Group (SSH)** | Lee IPs de SSM | Solo IPs autorizadas pueden hacer SSH |
| **Security Group (Jenkins)** | Solo ALB | Port 8080 solo accesible via ALB |
| **Security Group (ALB)** | 0.0.0.0/0 | HTTP/HTTPS abierto al mundo |

---

## ✅ Checklist Final

Antes de ejecutar `terraform apply`, verifica:

- [ ] `aws sts get-caller-identity --profile terraform-user` funciona
- [ ] Usuario terraform-user tiene política `JenkinsSSMParameterReadAccess`
- [ ] Parámetro `/jenkins/admin_ips` existe en SSM (verificar con `aws ssm get-parameter`)
- [ ] Tu IP está en formato CIDR correcto (con `/32`)
- [ ] Si es en equipo, ambas IPs están en el parámetro separadas por coma sin espacios
- [ ] Archivo `terraform.tfvars` NO tiene IPs hardcodeadas

---

## 🎓 Para tu Compañero

Envíale esta mini-guía:

```
1. Obtén tu IP pública: curl https://api.ipify.org
2. Envíame tu IP
3. Yo la agregaré al parámetro SSM
4. Ejecuta: git pull
5. Ejecuta: terraform init && terraform plan
6. Deberías poder hacer SSH al EC2 con tu llave
```

---

## 🚀 ¡Listo para desplegar!

Con todo esto configurado, tu arquitectura de seguridad será:

```
Internet → ALB (cualquier IP puede acceder vía HTTP/HTTPS)
            ↓
          EC2 Jenkins
            ↑ (puerto 8080 solo desde ALB)
            ↑ (SSH solo desde IPs en SSM Parameter Store)
```

**¡Mucho más seguro que tener todo abierto a 0.0.0.0/0!**
