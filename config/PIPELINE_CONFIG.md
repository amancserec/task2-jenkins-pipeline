# Jenkins CI/CD Pipeline Configuration

## Pipeline Architecture

```
Developer Push → GitHub Webhook → Jenkins Trigger
                                          ↓
                              ┌─────────────────────┐
                              │   Jenkins Pipeline   │
                              │   (Jenkinsfile)      │
                              └─────────────────────┘
                                          ↓
                    ┌─────────────────────┼─────────────────────┐
                    ↓                     ↓                     ↓
              ┌──────────┐          ┌──────────┐          ┌──────────┐
              │ Checkout │          │  Install  │          │   Lint   │
              │  (git)   │ ───────→ │  (npm ci) │ ──────→ │ (ESLint) │
              └──────────┘          └──────────┘          └──────────┘
                                                                  ↓
              ┌──────────┐          ┌──────────┐          ┌──────────┐
              │  Deploy  │ ←─────── │  Docker   │ ←─────── │  Build   │
              │(staging/ │          │Push (Hub) │          │ (npm)    │
              │  prod)   │          └──────────┘          └──────────┘
              └──────────┘               ↑                     ↑
                    ↑               ┌──────────┐          ┌──────────┐
                    └───────────────│  Docker   │ ←─────── │   Test   │
                                    │  Build    │          │  (Jest)  │
                                    └──────────┘          └──────────┘
                                          ↑
                                    ┌──────────┐
                                    │  Smoke   │
                                    │  Test    │
                                    └──────────┘
```

## Stages Description

| # | Stage | Description | Failure Handling |
|---|-------|-------------|-----------------|
| 1 | Checkout | Clone repo from GitHub | Pipeline fails |
| 2 | Install | `npm ci` for reproducible install | Pipeline fails |
| 3 | Lint | ESLint code quality check | Warning threshold: 10 |
| 4 | Test | Jest tests + coverage report | Pipeline fails, results published |
| 5 | Build | `npm run build` | Pipeline fails |
| 6 | Docker Build | Multi-stage Docker image build | Pipeline fails |
| 7 | Docker Smoke Test | Run container, HTTP 200 health check | Pipeline fails, logs captured |
| 8 | Docker Push | Push `:latest` and `:<build-number>` to DockerHub | Pipeline fails (main only) |
| 9 | Deploy | SSH to server, pull & restart container | Pipeline fails (main only) |

## GitHub Webhook Configuration

1. Go to GitHub repo → Settings → Webhooks → Add webhook
2. Payload URL: `http://<jenkins-server>/github-webhook/`
3. Content type: `application/json`
4. Events: Just the push event
5. Active: ✓

## Jenkins Credentials Required

| ID | Type | Description |
|----|------|-------------|
| `github-creds` | Username/Password or PAT | GitHub access for checkout |
| `dockerhub-creds` | Username/Password | DockerHub push authentication |

## Jenkins Setup

For quick setup on Ubuntu/Debian, run:
```bash
sudo bash scripts/setup_jenkins.sh
```

## Pipeline Trigger

- **Automatic**: Push to any branch triggers the pipeline (via GitHub webhook)
- **Manual**: Jenkins dashboard → Pipeline → Build Now
- **Branch-based deployment**:
  - `main` → Production deploy + DockerHub push
  - `develop` → Staging deploy (port 3001)
  - Other branches → Build + Test only
