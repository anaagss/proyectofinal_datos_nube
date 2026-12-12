# Copia este fichero a terraform.tfvars (esta ignorado por Git) y rellena tus valores.
# Para plan en local. En el pipeline estos valores salen de las variables de GitHub
# ALLOWED_IPS y SSH_PUBLIC_KEY.
allowed_ips    = ["203.0.113.10", "203.0.113.11", "203.0.113.12", "203.0.113.13"]
ssh_public_key = "ssh-ed25519 AAAA... usuario@equipo"