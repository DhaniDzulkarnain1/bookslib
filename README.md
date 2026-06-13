# BooksLib - DevSecOps Implementation

**BooksLib** adalah aplikasi manajemen perpustakaan modern berbasis arsitektur mikroservis dengan implementasi **DevSecOps CI/CD Pipeline** yang komprehensif.

> **Technical Test Submission** untuk IT Security DevSecOps Internship - PT Sat Nusapersada Tbk (Track A)

---

## 📋 Table of Contents

- [Arsitektur Sistem](#-arsitektur-sistem)
- [DevSecOps Pipeline](#-devsecops-pipeline)
- [Security Scanning Implementation](#-security-scanning-implementation)
- [Zero-Downtime Deployment](#-zero-downtime-deployment-k8s)
- [Git Flow Strategy](#-git-flow-strategy)
- [Cara Menjalankan](#-cara-menjalankan)
- [Trade-offs & Decisions](#-trade-offs--technical-decisions)
- [Challenges & Future Improvements](#-challenges--future-improvements)

---

## 🏗️ Arsitektur Sistem

### Microservices Architecture

```
┌─────────────┐
│   Frontend  │ (React + Vite)
│  Port: 3000 │
└──────┬──────┘
       │
       ├─────────┬─────────────┬──────────────┐
       │         │             │              │
   ┌───▼───┐ ┌──▼────┐  ┌─────▼─────┐   ┌────▼────┐
   │ Auth  │ │ Books │  │  Reviews  │   │Postgres │
   │  :8081│ │ :8082 │  │   :8083   │   │  :5432  │
   └───────┘ └───────┘  └───────────┘   └─────────┘
    (Go)      (.NET)      (Django)        (DB)
```

| Layanan | Teknologi | Fungsi Utama | Port |
| --- | --- | --- | --- |
| **Frontend** | ReactJS (Vite) | Antarmuka pengguna | `3000` |
| **Auth Service** | Golang | Autentikasi & otorisasi | `8081` |
| **Books Service** | .NET 8 Core | CRUD manajemen buku | `8082` |
| **Reviews Service** | Python Django | Review & rating buku | `8083` |
| **Database** | PostgreSQL 15 | Persistent storage | `5432` |

---

## 🔒 DevSecOps Pipeline

### Pipeline Architecture

Implementasi **Secure SDLC (Software Development Lifecycle)** dengan Jenkins sebagai CI/CD orchestrator.

```
┌─────────────────────────────────────────────────────────────┐
│                    JENKINS CI/CD PIPELINE                   │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
    [Checkout]
         │
         ▼
    [Secret Scanning] ──► Gitleaks
         │                  │
         │                  └──► Detect hardcoded secrets
         ▼
    [SAST Analysis] ──────► SonarQube
         │                  │
         │                  └──► Code quality & security bugs
         ▼
    [Dependency Check] ────► Multi-language scanning
         │                  ├──► Go: Nancy
         │                  ├──► .NET: OWASP Dependency Check
         │                  ├──► Python: Safety
         │                  └──► NPM: npm audit
         ▼
    [Build Images] ────────► Docker build (parallel)
         │
         ▼
    [Container Scan] ──────► Trivy
         │                  │
         │                  └──► CVE scanning on images
         ▼
    [Deploy] ──────────────► Automated deployment
         │
         ▼
    [Health Check] ────────► Service verification
         │
         ▼
    ✓ Success / ✗ Fail (Create GitHub Issue)
```

### Jenkinsfile Stages

**File:** `Jenkinsfile`

1. **Checkout** - Pull source code dari repository
2. **Secret Scanning** - Deteksi credentials/API keys dengan Gitleaks
3. **SAST** - Static Application Security Testing dengan SonarQube
4. **Dependency Check** - Scan vulnerabilities di dependencies (parallel untuk semua bahasa)
5. **Build** - Docker image build untuk semua services (parallel)
6. **Container Scan** - Trivy untuk scan CVE di container images
7. **Deploy** - Automated deployment
8. **Health Check** - Verify semua services running properly

---

## 🛡️ Security Scanning Implementation

### 1. Secret Detection - Gitleaks

**Purpose:** Mencegah hardcoded secrets masuk ke repository

**Implementation:**
```bash
docker run --rm -v $(pwd):/path zricethezav/gitleaks:latest \
    detect --source="/path" -v --no-git
```

**Detects:**
- API keys & tokens
- Database passwords
- Private keys (RSA, SSH)
- AWS credentials
- Generic secrets patterns

### 2. SAST - SonarQube

**Purpose:** Analisis kode untuk security vulnerabilities & code quality

**Configuration:** `sonar-project.properties`

**Detects:**
- SQL Injection vulnerabilities
- XSS (Cross-Site Scripting)
- Insecure cryptographic usage
- Code smells & bugs
- Security hotspots

**Integration:**
```bash
docker run --rm --network jenkins-network \
    -e SONAR_HOST_URL="http://sonarqube:9000" \
    -v "$(pwd):/usr/src" \
    sonarsource/sonar-scanner-cli
```

### 3. Dependency Vulnerability Scanning

**Multi-language support:**

| Language | Tool | Command |
|----------|------|---------|
| **Go** | Nancy | `nancy sleuth` |
| **.NET** | OWASP Dependency Check | Built-in scan |
| **Python** | Safety | `safety check` |
| **JavaScript** | npm audit | `npm audit` |

**Purpose:** Detect known vulnerabilities (CVE) di third-party libraries

### 4. Container Security - Trivy

**Purpose:** Scan Docker images untuk OS & application vulnerabilities

**Implementation:**
```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    aquasec/trivy:latest image \
    --severity HIGH,CRITICAL \
    bookslib-auth:latest
```

**Scans:**
- Base image vulnerabilities
- Application dependencies
- OS packages (Alpine, Debian, etc.)
- Configuration issues

---

## 🚀 Zero-Downtime Deployment (K8s)

### Kubernetes Rolling Update Strategy

**Directory:** `k8s/`

**Key Features:**

1. **Rolling Update Configuration:**
```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1          # Max 1 extra pod during update
    maxUnavailable: 0    # Zero pods down = zero downtime
```

2. **Multiple Replicas:**
- 3 replicas per service untuk high availability
- Load balancing otomatis antar pods

3. **Health Checks:**
```yaml
readinessProbe:
  httpGet:
    path: /health
    port: 8081
  initialDelaySeconds: 5
  periodSeconds: 5

livenessProbe:
  httpGet:
    path: /health
    port: 8081
  initialDelaySeconds: 30
  periodSeconds: 10
```

4. **Horizontal Pod Autoscaler:**
```yaml
minReplicas: 2
maxReplicas: 10
targetCPUUtilizationPercentage: 70
```

### Deploy to K3s

**Run:**
```bash
cd k8s/
./deploy-k3s.sh
```

**Process:**
1. Create namespace `bookslib`
2. Deploy PostgreSQL with PVC
3. Deploy all microservices with rolling strategy
4. Wait for all pods to be ready
5. Verify deployment health

**Why K3s?**
- Lightweight Kubernetes (perfect for local/edge)
- Full K8s compatibility
- Easy setup untuk development & testing

---

## 🌿 Git Flow Strategy

### Branching Model

```
main (production)
  │
  ├── develop (integration)
  │     │
  │     ├── feature/devsecops-pipeline
  │     ├── feature/k8s-deployment
  │     └── feature/monitoring
  │
  └── hotfix/security-patch (emergency fixes)
```

**Branches:**

- **main** - Production-ready code, tagged releases
- **develop** - Integration branch, latest development
- **feature/** - New features, merged to develop
- **hotfix/** - Urgent production fixes, merged to main & develop

### Current Implementation

```bash
# Current branch structure
* feature/devsecops-pipeline (current)
  └── develop
      └── main
```

**Commits:**
1. `Add DevSecOps CI/CD pipeline with Jenkins`
2. `Add automated deployment and security issue tracking`
3. `Implement K3s zero-downtime deployment strategy`

---

## 🛠️ Cara Menjalankan

### Prasyarat

- Docker & Docker Compose
- Git
- (Optional) kubectl untuk K8s deployment

### 1. Clone Repository

```bash
git clone https://github.com/yourusername/bookslib.git
cd bookslib
```

### 2. Jalankan Jenkins & SonarQube (DevSecOps Tools)

```bash
docker compose -f docker-compose.jenkins.yml up -d
```

**Access:**
- Jenkins: `http://localhost:8080`
- SonarQube: `http://localhost:9000`

### 3. Setup Jenkins Pipeline

1. Buka Jenkins (`http://localhost:8080`)
2. Create New Pipeline Job
3. Point ke `Jenkinsfile` di repository
4. Configure credentials (Docker Hub, GitHub)
5. Run Pipeline

### 4. Deploy Aplikasi

**Option A: Docker Compose**
```bash
./deploy.sh
```

**Option B: Kubernetes (Zero-Downtime)**
```bash
cd k8s/
./deploy-k3s.sh
```

### 5. Akses Aplikasi

- **Frontend:** `http://localhost:3000`
- **Auth API:** `http://localhost:8081`
- **Books API:** `http://localhost:8082`
- **Reviews API:** `http://localhost:8083`

**Default Login:** `admin` / `password`

---

## ⚖️ Trade-offs & Technical Decisions

### 1. Jenkins vs GitHub Actions

**Pilihan:** Jenkins (self-hosted)

**Reasoning:**
- ✅ Full control atas infrastructure
- ✅ Lebih fleksibel untuk custom security tools
- ✅ Tidak tergantung internet (dapat run offline)
- ❌ Lebih kompleks setup dibanding cloud-based

**Trade-off:** Kompleksitas setup vs Control & flexibility

### 2. SonarQube Community vs Commercial

**Pilihan:** SonarQube Community Edition

**Reasoning:**
- ✅ Free & open source
- ✅ Cukup untuk most security rules
- ✅ Support multiple languages
- ❌ Limited advanced security features

**Trade-off:** Cost vs Advanced features

### 3. Trivy vs Grype/Clair

**Pilihan:** Trivy

**Reasoning:**
- ✅ Comprehensive vulnerability database
- ✅ Fast scanning speed
- ✅ Support OS packages + application dependencies
- ✅ Easy integration dengan CI/CD

### 4. K3s vs K8s Full

**Pilihan:** K3s untuk demo/development

**Reasoning:**
- ✅ Lightweight (~60MB vs ~1GB)
- ✅ Single binary, easy install
- ✅ Production-ready untuk edge cases
- ❌ Beberapa features disabled by default

**Production Note:** Untuk production skala besar, sebaiknya gunakan managed K8s (GKE, EKS, AKS)

### 5. Docker-in-Docker vs Docker Socket Mount

**Pilihan:** Docker socket mount

**Reasoning:**
- ✅ Lebih sederhana
- ✅ Better performance
- ❌ Security concern (Jenkins container dapat akses Docker host)

**Mitigation:** Dalam production, gunakan dedicated builder nodes dengan restricted permissions

---

## 🚧 Challenges & Future Improvements

### Challenges Faced

1. **Secret Management**
   - **Challenge:** Hardcoded secrets di K8s manifests
   - **Current:** Using K8s Secrets (base64 encoded)
   - **Improvement:** Integrate dengan HashiCorp Vault atau Sealed Secrets

2. **SonarQube Initial Setup**
   - **Challenge:** Membutuhkan manual configuration untuk first-time
   - **Solution:** Automated dengan init scripts (belum implemented karena time constraint)

3. **Image Registry**
   - **Challenge:** Belum ada private registry
   - **Current:** Local images only
   - **Improvement:** Setup Harbor atau menggunakan Docker Hub private repos

4. **Health Check Endpoints**
   - **Challenge:** Original code tidak ada `/health` endpoints
   - **Current:** Workaround dengan root path check
   - **Improvement:** Tambahkan proper health check endpoints di semua services

### Future Improvements

#### 1. Infrastructure as Code (IaC)
```
├── terraform/
│   ├── aws/              # AWS infrastructure
│   ├── gcp/              # GCP infrastructure
│   └── modules/          # Reusable modules
```

**Tools:** Terraform untuk provisioning cloud resources

#### 2. Advanced Monitoring & Observability

**Stack:**
- Prometheus (metrics collection)
- Grafana (visualization)
- Loki (log aggregation)
- Jaeger (distributed tracing)

**Implementation:**
```
├── monitoring/
│   ├── prometheus.yml
│   ├── grafana-dashboards/
│   └── alert-rules.yml
```

#### 3. GitOps dengan ArgoCD

**Benefits:**
- Declarative infrastructure
- Automatic sync dari Git repository
- Easy rollback dengan Git history
- Audit trail built-in

#### 4. Policy as Code

**Tools:** Open Policy Agent (OPA)

**Use cases:**
- Enforce security policies di K8s
- Validate Dockerfile best practices
- Automated compliance checks

#### 5. DAST (Dynamic Application Security Testing)

**Tools:** OWASP ZAP atau Burp Suite

**Integration:**
```jenkinsfile
stage('DAST') {
    steps {
        sh 'docker run owasp/zap2docker-stable zap-baseline.py -t http://app'
    }
}
```

#### 6. Container Runtime Security

**Tools:** Falco

**Purpose:**
- Runtime threat detection
- Abnormal behavior monitoring
- Compliance monitoring

#### 7. Service Mesh

**Tool:** Istio atau Linkerd

**Benefits:**
- Mutual TLS antar services
- Advanced traffic management
- Better observability
- Circuit breaking & retry logic

#### 8. Secrets Management

**Tool:** HashiCorp Vault

**Implementation:**
- Dynamic secrets generation
- Secret rotation
- Audit logging
- Fine-grained access control

---

## 📚 References & Documentation

### Security Tools Documentation

- [Gitleaks](https://github.com/gitleaks/gitleaks) - Secret scanning
- [SonarQube](https://docs.sonarqube.org/) - SAST
- [Trivy](https://aquasecurity.github.io/trivy/) - Container scanning
- [OWASP Dependency Check](https://owasp.org/www-project-dependency-check/)

### Deployment & Orchestration

- [Jenkins](https://www.jenkins.io/doc/) - CI/CD
- [K3s](https://docs.k3s.io/) - Lightweight Kubernetes
- [Docker](https://docs.docker.com/) - Containerization

### Best Practices

- [OWASP Top 10](https://owasp.org/www-project-top-ten/)
- [CIS Docker Benchmark](https://www.cisecurity.org/benchmark/docker)
- [Kubernetes Security Best Practices](https://kubernetes.io/docs/concepts/security/)

---

## 👨‍💻 Author

**Submission for:** IT Security DevSecOps Internship 2026
**Company:** PT Sat Nusapersada Tbk
**Track:** Track A - Secure SDLC Implementation

**Implementation Time:** ~3 days
**Focus Areas:** DevSecOps, CI/CD Security, Zero-Downtime Deployment

---

## 📄 License

Educational purposes - Technical Test Submission

---

**Note:** Proyek ini adalah implementasi technical test yang fokus pada demonstrasi kemampuan DevSecOps practices. Dalam production environment, akan diperlukan additional hardening, monitoring, dan security measures yang lebih komprehensif.
