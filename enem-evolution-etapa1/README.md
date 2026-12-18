# ENEM Evolution — Etapa 1

Plataforma independente de preparação para o ENEM. **Não é oficial do Inep nem do Governo Federal.**
Esta etapa entrega a fundação executável: monorepo, PostgreSQL, Redis, API FastAPI, interface Next.js, schema relacional inicial e testes de saúde.

## Requisitos
- Docker Desktop ou Docker Engine + Docker Compose
- Git (opcional)
- Para execução local sem Docker: Python 3.12+ e Node.js 22+

## Executar com Docker
1. Copie `.env.example` para `.env` e altere a senha.
2. Na raiz do projeto, execute:
   ```bash
   docker compose up --build
   ```
3. Acesse:
   - Interface: http://localhost:3000
   - API: http://localhost:8000
   - OpenAPI/Swagger: http://localhost:8000/docs
   - Saúde da API: http://localhost:8000/health

O schema SQL é aplicado automaticamente na primeira inicialização do volume PostgreSQL.
Para recriar o banco do zero (APAGA os dados locais):
```bash
docker compose down -v
docker compose up --build
```

## Testes da API
```bash
cd backend
python -m venv .venv
# Linux/macOS:
source .venv/bin/activate
# Windows PowerShell:
# .venv\\Scripts\\Activate.ps1
pip install -r requirements.txt
pytest
```

## Estrutura
```text
backend/              API FastAPI e testes
database/schema.sql   Modelo relacional PostgreSQL
data/seeds/           Dados de referência e seeds
frontend/             Aplicação Next.js
scripts/              Ferramentas auxiliares
docker-compose.yml    PostgreSQL + Redis + API + Web
```

## Decisões e limites desta etapa
- Pesos de cursos são configuráveis e não são apresentados como pesos oficiais do Inep.
- `source_url` é obrigatório em provas e questões para rastreabilidade.
- Questões extraídas entram como `pending_review`; extração automática não equivale a validação editorial.
- Notas de redação guardam avaliador, competência, justificativa e versão do prompt.
- Dados de menores: a estrutura prevê consentimento de responsável; fluxo jurídico e telas de consentimento serão implementados antes de produção.
- A autenticação, ingestão robusta, motor de plano, IA e gamificação serão entregues nas próximas etapas.
- O schema é uma base inicial e receberá migrações Alembic nas etapas seguintes; nesta etapa o bootstrap é SQL idempotente para ambiente novo.

## Fonte oficial de provas
Página de Provas e Gabaritos do Inep:
https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enem/provas-e-gabaritos
Somente edições de 2009 em diante devem entrar no MVP.
