<#
  Uruchamia całość jedną komendą: klaster (jeśli go nie ma), obrazy, dodatki, aplikacja.
  Można uruchamiać wielokrotnie – "apply" zmienia tylko to, co się różni.
    .\scripts\up.ps1
#>
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true
Set-Location "$PSScriptRoot\.."
$k = "--context=kind-lab07"      # zawsze ten klaster, niezależnie od bieżącego kontekstu

if (-not (Test-Path secret.env)) { throw "Brak secret.env – skopiuj secret.env.example i wpisz hasło" }

if ((kind get clusters) -notcontains "lab07") {
    kind create cluster --config kind/kind-config.yaml --wait 120s
}
docker build -q -t lab07-app:1.0.0 .
kind load docker-image lab07-app:1.0.0 --name lab07

kubectl $k apply -k addons/ingress-nginx
kubectl $k apply -k addons/metrics-server
kubectl $k -n ingress-nginx rollout status deployment/ingress-nginx-controller --timeout=180s

kubectl $k apply -f k8s/00-namespace.yaml
# Secret powstaje z lokalnego pliku; "dry-run | apply" działa też, gdy Secret już istnieje
kubectl $k -n lab07 create secret generic db-secret --from-env-file=secret.env --dry-run=client -o yaml |
    kubectl $k apply -f -
kubectl $k apply -f k8s/
kubectl $k -n lab07 rollout status deployment/postgres --timeout=180s
kubectl $k -n lab07 rollout status deployment/notes-app --timeout=180s

Write-Host "Aplikacja: http://localhost:8087 (NodePort), http://notes.localhost:8088 (Ingress)"
Write-Host "Adminer:   http://adminer.localhost:8088"
