# Task 2: Jenkins CI/CD Pipeline

## Objective
Set up a Jenkins pipeline to automate building, testing, and deploying a Node.js application using Docker.

## Repository Structure
```
├── Jenkinsfile                  # Declarative pipeline definition
├── Dockerfile                   # Multi-stage Docker build
├── app/
│   ├── index.js                 # Node.js Express application
│   ├── package.json             # Dependencies & scripts
│   └── test.js                  # Unit tests (7 tests, all passing)
├── scripts/
│   └── setup_jenkins.sh         # Jenkins + Docker setup script
├── config/
│   └── PIPELINE_CONFIG.md       # Pipeline architecture & configuration
└── README.md
```

## Pipeline Stages

| # | Stage | Description |
|---|-------|-------------|
| 1 | **Checkout** | Clone source from GitHub |
| 2 | **Install** | `npm ci` for reproducible dependency install |
| 3 | **Lint** | ESLint code quality check |
| 4 | **Test** | Jest unit tests + coverage report |
| 5 | **Build** | Build the application |
| 6 | **Docker Build** | Multi-stage Docker image build |
| 7 | **Smoke Test** | Run container, verify HTTP 200 health check |
| 8 | **Docker Push** | Push to DockerHub (`:latest` + `:<build-number>`) |
| 9 | **Deploy** | Deploy to staging (develop) or production (main) |

## Architecture

```
GitHub Push → Webhook → Jenkins → Checkout → Install → Lint → Test → Build → Docker Build → Smoke Test → Push → Deploy
```

## Quick Start

### 1. Setup Jenkins Server
```bash
sudo bash scripts/setup_jenkins.sh
```

### 2. Configure Jenkins
- Access: `http://<server>:8080`
- Install suggested plugins
- Add credentials:
  - `github-creds`: GitHub username/PAT
  - `dockerhub-creds`: DockerHub username/password

### 3. Create Pipeline Job
- New Item → Pipeline
- Definition: "Pipeline script from SCM"
- SCM: Git → repo URL
- Script path: `Jenkinsfile`

### 4. Configure Webhook (Auto-trigger)
- GitHub repo → Settings → Webhooks
- URL: `http://<jenkins-server>/github-webhook/`
- Events: Push

## Docker Image

Multi-stage build for optimized production:
- **Stage 1 (builder)**: Install all deps, run tests, build
- **Stage 2 (production)**: Copy only production deps + built app
- **Health check**: `GET /health` returns HTTP 200
- **Non-root user**: Runs as `appuser` for security

## Verification

### App Tests
```bash
cd app && node test.js
# ✅ 7 tests passed
```

### Health Check
```bash
node index.js &
curl http://localhost:3000/health
# {"status":"healthy","uptime":1.2,"timestamp":"..."}
```

## Branch Strategy
| Branch | Docker Push | Deploy Target | Port |
|--------|-------------|---------------|------|
| `main` | ✅ Yes | Production | 3000 |
| `develop` | ❌ No | Staging | 3001 |
| Other | ❌ No | Build + Test only | — |
