# Ściąga – Lab7: Kubernetes

Repo: https://github.com/K0L9/devops-lab07-kubernetes · Sprawozdanie: `Sprawozdania\DEVOPS_Lab7_Koval_Mykola_22887.pdf`

## Co zrobiliśmy (w 30 sekund)
- Klaster **kind** `lab07` (1 węzeł sterujący + 2 robocze), wszystko w Namespace `lab07`.
- Flask (3 repliki) + PostgreSQL na **PV/PVC**, konfiguracja z **ConfigMap** i **Secret**.
- Dostęp: **ClusterIP** (wewnątrz) → **NodePort** (`localhost:8087`) → **Ingress** (`notes.localhost:8088`, `adminer.localhost:8088`).
- **HPA** 3–8 replik: pod obciążeniem 3 → 7 → 8, po jego zdjęciu znów 3.

## Dlaczego tak
- **kind**: kilka węzłów, szybki, bez zmian w Docker Desktop.
- **readiness = /health (z bazą)**, **liveness = /live (bez bazy)**: awaria bazy odcina ruch, ale nie restartuje aplikacji.
- **PV ma nodeAffinity**, bo `hostPath` to katalog jednego węzła. **Retain** = dane zostają po usunięciu PVC.
- **Postgres: strategy Recreate**, żeby dwa procesy nie pisały do tych samych plików.

## Najważniejsze komendy
```powershell
.\scripts\up.ps1                                  # wszystko od zera (PowerShell 7)
kubectl config use-context kind-lab07
kubectl config set-context --current --namespace=lab07
kubectl get pods -A
kubectl get all,ingress,pvc,hpa
kubectl logs -l app=notes-app --prefix --tail=5
kubectl describe pod <nazwa>
kubectl rollout restart deployment/notes-app      # po zmianie ConfigMap
kubectl apply  -f load/load-generator.yaml        # pokaz HPA: kubectl get hpa -w
kubectl delete -f load/load-generator.yaml
kubectl delete -f k8s/                            # sprzątanie aplikacji
```
Klaster jest **zatrzymany** (oszczędność pamięci), aplikacja jest w nim wdrożona. Start trwa ok. 30 s:
```powershell
docker start lab07-control-plane lab07-worker lab07-worker2
docker stop  lab07-control-plane lab07-worker lab07-worker2      # ponowne zatrzymanie
```

## Pytania, które może zadać prowadzący
1. **Czym różni się Pod, ReplicaSet i Deployment?**
   Pod to uruchomiony kontener (lub kilka). ReplicaSet pilnuje liczby podów. Deployment zarządza ReplicaSetami, czyli aktualizacją i cofaniem wersji.
2. **ClusterIP, NodePort, Ingress – kiedy co?**
   ClusterIP: tylko wewnątrz klastra. NodePort: port 30000–32767 na każdym węźle, dobry do testów. Ingress: routing HTTP po nazwie hosta lub ścieżce, jeden port dla wielu usług. Wymaga kontrolera.
3. **Czy Secret jest bezpieczny?**
   To tylko base64, nie szyfrowanie. Chronią go uprawnienia (RBAC) i ewentualne szyfrowanie etcd. Dlatego hasło jest w `secret.env` poza git.
4. **Zmieniłem ConfigMap, a aplikacja tego nie widzi. Dlaczego?**
   Zmienne środowiskowe są ustawiane przy starcie kontenera, trzeba zrobić `rollout restart`. ConfigMap zamontowana jako plik odświeża się sama po chwili.
5. **Skąd HPA wie, ile replik uruchomić?**
   metrics-server podaje zużycie CPU. Wzór: `repliki × zużycie / cel`, zaokrąglone w górę i ograniczone do min–max. Procent liczy się od `requests.cpu`, więc bez `requests` HPA nie zadziała.

## Napotkane problemy (krótko)
- cgroup v1 → `failCgroupV1: false` w konfiguracji kind.
- `kind load` nie wgrywa obrazów wieloplatformowych z Docker Hub → węzły pobierają je same.
- Ingress: 404 przez kilka sekund po utworzeniu → poczekać.
- `Invoke-RestMethod` trzyma jedno połączenie → stale ten sam pod, do pokazu używać `curl.exe`.
