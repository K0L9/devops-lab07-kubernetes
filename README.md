# Lab07 – Orkiestracja aplikacji w Kubernetesie

Aplikacja Flask (3 repliki) i PostgreSQL w lokalnym klastrze **kind** (1 węzeł sterujący + 2 robocze).

```
Windows :8087 ── NodePort 30070 ──────────────┐
                                              ├─> Service notes-app ─> 3–8 podów (HPA) ─> Service postgres ─> pod ─> PVC ─> PV
Windows :8088 ── Ingress ── notes.localhost ──┘
                        └── adminer.localhost ──> Service adminer
```

## Uruchomienie

Wymagane: Docker Desktop, `kind`, `kubectl`, PowerShell 7.

```powershell
Copy-Item secret.env.example secret.env   # i wpisz własne hasło
.\scripts\up.ps1
```

## Pliki

| Plik | Zawartość |
|---|---|
| `kind/kind-config.yaml` | klaster: węzły i porty wystawione na Windows |
| `addons/` | Ingress Controller i metrics-server (przypięte wersje) |
| `k8s/00-namespace.yaml` | Namespace `lab07` |
| `k8s/10-configmap.yaml` | jawna konfiguracja aplikacji |
| `k8s/20-…`, `21-…` | PersistentVolume, PersistentVolumeClaim, PostgreSQL |
| `k8s/30-…`, `31-…` | Deployment i Service aplikacji |
| `k8s/40-…`, `41-…` | Adminer i reguły Ingress |
| `k8s/50-hpa.yaml` | autoskalowanie 3–8 replik |
| `load/load-generator.yaml` | generator ruchu do testu HPA |

Secret `db-secret` powstaje z lokalnego pliku `secret.env`, którego nie ma w repozytorium.

## Sprawdzenie

```powershell
curl.exe http://localhost:8087/health     # stan aplikacji i bazy
curl.exe http://localhost:8087/config     # wartości odczytane z ConfigMap i Secret
kubectl get all,ingress,pvc,hpa -n lab07
```

Testy jednostkowe: `pip install -r requirements-dev.txt`, potem `python -m pytest`.

## Sprzątanie

```powershell
kubectl delete -f k8s/                    # zasoby aplikacji (dane w PV zostają na węźle)
kind delete cluster --name lab07          # cały klaster razem z danymi
```
