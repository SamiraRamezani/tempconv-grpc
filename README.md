# Temperature Converter (TempConv)

A minimal full-stack app: **Go** backend (Celsius ↔ Fahrenheit) and **Flutter web** frontend, containerized with **Docker** and orchestrated on **Google Kubernetes Engine (GKE)**. GKE nodes are **amd64**.

---

## What’s in this repo

| Part | Tech | Purpose |
|------|------|--------|
| **Backend** | Go | **gRPC** (Protocol Buffers) on `:50051` + HTTP REST on `:8080` for the web frontend. No database. |
| **Frontend** | Flutter (web) | UI to convert °C ↔ °F, calls backend. |
| **Containers** | Docker | Images built for **linux/amd64** (GKE). |
| **Orchestration** | Kubernetes | Deployments + Services for backend and frontend on GKE. |
| **Load test** | k6 | Simulates many “frontends” hitting the backend. |

---

## Prerequisites (you said these are set up)

- **Go** (1.21+)
- **Flutter** (web)
- **Docker**
- **kubectl**
- **Google Cloud SDK** (`gcloud`)
- **gke-gcloud-auth-plugin**
- **k6**

---

## Step 1: Run and test locally

### Backend

```powershell
cd backend
go build -o tempconv.exe .
.\tempconv.exe
```

- **gRPC** (Protocol Buffers): `localhost:50051` — `TempConvService.CelsiusToFahrenheit` / `FahrenheitToCelsius`
- **HTTP** (REST): <http://localhost:8080>
- Health: <http://localhost:8080/health>
- C→F: <http://localhost:8080/convert/c-to-f?c=100>
- F→C: <http://localhost:8080/convert/f-to-c?f=212>

**Call gRPC with grpcurl** (install from https://github.com/fullstorydev/grpcurl):

```powershell
# List services (reflection enabled)
grpcurl -plaintext localhost:50051 list

# Celsius → Fahrenheit (e.g. 100 °C)
grpcurl -plaintext -d "{\"value\": 100}" localhost:50051 tempconv.TempConvService/CelsiusToFahrenheit

# Fahrenheit → Celsius (e.g. 212 °F)
grpcurl -plaintext -d "{\"value\": 212}" localhost:50051 tempconv.TempConvService/FahrenheitToCelsius
```

Run tests:

```powershell
go test ./...
```

### Frontend

```powershell
cd frontend
flutter pub get
flutter run -d chrome
```

- Open the app and use **?api=http://localhost:8080** in the URL so the web app calls your local backend (e.g. `http://localhost:xxxxx/?api=http://localhost:8080`).

---

## Step 2: Build Docker images (linux/amd64 for GKE)

Images are built for **linux/amd64** so they run on GKE nodes.

### Backend

```powershell
cd backend
docker build --platform linux/amd64 -t tempconv-backend:latest .
```

### Frontend

```powershell
cd frontend
docker build --platform linux/amd64 -t tempconv-frontend:latest .
```

### Run locally with Docker

Backend:

```powershell
docker run --rm -p 8080:8080 tempconv-backend:latest
```

Frontend (needs backend for API; use host networking or a backend URL):

- Easiest: run backend as above, then run frontend and open with `?api=http://host.docker.internal:8080` (Windows/Mac) or your host IP.
- Or use Docker Compose (see optional section below).

---

## Step 3: Google Cloud and GKE

### 3.1 Project and region

```powershell
gcloud config set project YOUR_PROJECT_ID
gcloud config set compute/region europe-west1
```

### 3.2 Create a GKE cluster (amd64)

```powershell
gcloud container clusters create tempconv-cluster `
  --region europe-west1 `
  --num-nodes 2 `
  --machine-type e2-small `
  --enable-autoscaling --min-nodes 1 --max-nodes 4
```

Get credentials:

```powershell
gcloud container clusters get-credentials tempconv-cluster --region europe-west1
kubectl get nodes   # should show linux/amd64
```

### 3.3 Push images so GKE can pull them

Use **Artifact Registry** (recommended) or **Container Registry (gcr.io)**.

**Option A – Artifact Registry**

```powershell
gcloud artifacts repositories create tempconv --repository-format=docker --location=europe-west1
gcloud auth configure-docker europe-west1-docker.pkg.dev
docker tag tempconv-backend:latest europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/tempconv/tempconv-backend:latest
docker tag tempconv-frontend:latest europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/tempconv/tempconv-frontend:latest
docker push europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/tempconv/tempconv-backend:latest
docker push europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/tempconv/tempconv-frontend:latest
```

**Option B – Container Registry (gcr.io)**

```powershell
gcloud auth configure-docker
docker tag tempconv-backend:latest gcr.io/YOUR_PROJECT_ID/tempconv-backend:latest
docker tag tempconv-frontend:latest gcr.io/YOUR_PROJECT_ID/tempconv-frontend:latest
docker push gcr.io/YOUR_PROJECT_ID/tempconv-backend:latest
docker push gcr.io/YOUR_PROJECT_ID/tempconv-frontend:latest
```

---

## Step 4: Deploy to Kubernetes (GKE)

### 4.1 Set image names in manifests

Edit `k8s/backend-deployment.yaml` and `k8s/frontend-deployment.yaml` and replace the `image:` value with your pushed image, e.g.:

- Artifact Registry: `europe-west1-docker.pkg.dev/YOUR_PROJECT_ID/tempconv/tempconv-backend:latest`
- GCR: `gcr.io/YOUR_PROJECT_ID/tempconv-backend:latest`

Same for the frontend image.

### 4.2 Apply manifests

```powershell
kubectl apply -k k8s/
```

Or apply files one by one:

```powershell
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/backend-deployment.yaml
kubectl apply -f k8s/backend-service.yaml
kubectl apply -f k8s/frontend-deployment.yaml
kubectl apply -f k8s/frontend-service.yaml
```

### 4.3 Get the frontend URL

Frontend Service is `LoadBalancer`. Wait for the external IP:

```powershell
kubectl -n tempconv get svc frontend
```

Open the **EXTERNAL-IP** in the browser (e.g. `http://<EXTERNAL-IP>`). The Flutter app is served there; nginx in the frontend pod proxies `/convert/` and `/health` to the backend service, so the same URL works for UI and API.

---

## Step 5: Load test with k6

Simulates many “frontends” (virtual users) calling the backend.

### Against local backend

```powershell
cd tests/load
k6 run k6-load.js
```

Default base URL is `http://localhost:8080`. Override:

```powershell
$env:BASE_URL="http://localhost:8080"; k6 run k6-load.js
```

### Against backend on GKE

**Option A – Port-forward backend**

```powershell
kubectl -n tempconv port-forward svc/backend 8080:8080
```

Then in another terminal:

```powershell
cd tests/load
k6 run k6-load.js
```

**Option B – Use frontend external IP**

If your frontend is at `http://<EXTERNAL-IP>`, nginx proxies `/convert/` to the backend, so:

```powershell
$env:BASE_URL="http://<EXTERNAL-IP>"; k6 run k6-load.js
```

k6 will hit `/convert/c-to-f` and `/convert/f-to-c` on that host; nginx forwards to the backend.

---

## Summary of what we did

1. **Backend (Go)** – Two endpoints (C→F, F→C), `/health`, CORS, no DB.  
2. **Frontend (Flutter web)** – Simple UI, optional `?api=...` for backend URL.  
3. **Docker** – Dockerfiles for backend and frontend, **linux/amd64** for GKE.  
4. **Kubernetes** – Namespace, backend Deployment + ClusterIP Service, frontend Deployment + LoadBalancer Service; frontend nginx proxies API to `backend:8080`.  
5. **GKE** – Create cluster (amd64), push images to Artifact Registry or GCR, apply k8s manifests, use frontend LoadBalancer IP.  
6. **Load test** – k6 script in `tests/load/k6-load.js` to stress the backend (or frontend URL that proxies to it).

---

## Optional: Docker Compose for local full stack

Create `docker-compose.yaml` in the project root:

```yaml
services:
  backend:
    build: ./backend
    ports: ["8080:8080"]
  frontend:
    build: ./frontend
    ports: ["80:80"]
    depends_on: [backend]
```

Run: `docker compose up --build`. Open <http://localhost>; nginx in the frontend container will proxy API calls to the backend.

---

## Optional: Ingress (single hostname + TLS)

For one hostname and TLS, use an Ingress that routes `/` to the frontend and (if needed) `/convert/` and `/health` to the backend, or keep the current design where only the frontend is exposed and nginx proxies to the backend.

---

## File layout

```
TempConv/
├── backend/           # Go API
│   ├── converter/     # C↔F logic + tests
│   ├── main.go
│   ├── go.mod
│   └── Dockerfile
├── frontend/          # Flutter web
│   ├── lib/
│   ├── web/
│   │   ├── index.html
│   │   └── nginx.conf # used in container; proxies /convert/ to backend
│   ├── pubspec.yaml
│   └── Dockerfile
├── k8s/               # Kubernetes manifests for GKE
│   ├── namespace.yaml
│   ├── backend-deployment.yaml
│   ├── backend-service.yaml
│   ├── frontend-deployment.yaml
│   ├── frontend-service.yaml
│   └── kustomization.yaml
├── tests/
│   └── load/
│       └── k6-load.js # k6 load test
└── README.md
```
