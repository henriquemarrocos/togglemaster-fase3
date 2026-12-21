# Este módulo usa o provider "random" (geração de senha), além do "aws".
# Declarar aqui deixa explícito de onde cada provider vem.
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
    random = {
      source = "hashicorp/random"
    }
  }
}
