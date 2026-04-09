variable "aws_region" {
  type      = string
  default   = "us-east-1"
  sensitive = true
}

variable "ruta_private_key" {
  description = "Ruta del archivo PEM para conexión SSH a las instancias EC2"
  type        = string
}
