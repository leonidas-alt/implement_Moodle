# Evidências de Execução — Moodle Docker AWS Challenge

**Data:** 10-12-2026  
**Aluna:** Emilly Santos de Oliveira  
**RA:** 4023575

---

## Evidência 1 — Health Check ✅

```
[✓] Moodle está respondendo em http://ec2-54-159-50-213.compute-1.amazonaws.com
```

Verificações realizadas pelo script `scripts/health-check.sh`:
- (a) HTTP 200 na URL raiz
- (b) HTTP 200 em `/login/index.php`
- (c) String `Moodle` presente no corpo da resposta

---

## Evidência 2 — Terraform Outputs ✅

```
ec2_public_dns = "ec2-54-159-50-213.compute-1.amazonaws.com"
rds_endpoint   = "moodle-challenge-rds.cicnl1gbmfuv.us-east-1.rds.amazonaws.com:5432"
vpc_id         = "vpc-0223337c43b7a2cc8"
```

---

## Evidência 3 — Recursos AWS Provisionados ✅

### EC2
| Campo   | Valor                                        |
|---------|----------------------------------------------|
| ID      | `i-072bf8a3a1991bd02`                        |
| State   | `running`                                    |
| Type    | `t3.medium`                                  |
| DNS     | `ec2-54-159-50-213.compute-1.amazonaws.com`  |

### RDS PostgreSQL
| Campo   | Valor                   |
|---------|-------------------------|
| ID      | `moodle-challenge-rds`  |
| Status  | `available`             |
| Engine  | `postgres 17.9`         |
| Class   | `db.t3.micro`           |
| Public  | `False`                 |

---

## Evidência 4 — Testes Automatizados: 64/64 ✅

```
platform linux -- Python 3.14.4, pytest-9.2.0
collected 64 items

tests/test_architecture_template_sections.py    .        [  1%]
tests/test_compose_no_hardcoded_creds.py        .....    [  9%]
tests/test_dockerfile_extensions.py            ............ [ 28%]
tests/test_docs_exist.py                        ........  [ 40%]
tests/test_gitignore_patterns.py                ..       [ 43%]
tests/test_health_check.py                      ......   [ 53%]
tests/test_terraform_module_structure.py        .......... [ 68%]
tests/test_todo_comments.py                     ................... [ 98%]
tests/test_workflow_step_comments.py            .        [100%]

64 passed in 0.67s
```

---

## Evidência 5 — Moodle Acessível via HTTP ✅

```
HTTP Status: 200
URL final:   http://ec2-54-159-50-213.compute-1.amazonaws.com/login/index.php
Tempo:       0.70s
```

---

## Evidência 6 — Container Docker em Execução na EC2 ✅

```
NAMES             IMAGE                  STATUS                   PORTS
moodle-moodle-1   erseco/alpine-moodle   Up 9 minutes (healthy)   0.0.0.0:80->8080/tcp
```

---

## Módulos Terraform Implementados ✅

| Módulo       | Recursos                                                                 |
|--------------|--------------------------------------------------------------------------|
| `networking` | VPC, subnet pública, 2 subnets privadas (us-east-1a/b), IGW, route table, SG EC2, SG RDS |
| `compute`    | EC2 t3.medium (Amazon Linux 2023), LabInstanceProfile, aws_key_pair, user_data.sh |
| `database`   | RDS PostgreSQL 17 db.t3.micro, DB subnet group (2 AZs), publicly_accessible=false |

---

## Documento de Arquitetura ✅

Arquivo presente: `docs/architecture-design.md`
