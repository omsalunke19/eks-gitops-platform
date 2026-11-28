# One command per environment:  make up ENV=dev   |   make destroy ENV=dev
ENV         ?= dev
REGION      ?= us-east-1
STATE_BUCKET?= $(shell cat .state-bucket 2>/dev/null)
TF_DIR      := terraform/envs/$(ENV)
CLUSTER     := gitops-$(ENV)
ARGOCD_CHART_VERSION := 10.20.0

.PHONY: help state up infra kubeconfig bootstrap sync-outputs destroy lint test fmt

help:
	@echo "make state STATE_BUCKET=<name>   create the Terraform state bucket (once per account)"
	@echo "make up ENV=dev|prod              Terraform apply + Argo CD bootstrap"
	@echo "make sync-outputs ENV=dev         write Terraform outputs into the GitOps manifests"
	@echo "make destroy ENV=dev              tear everything down"
	@echo "make lint test                    local checks (same as CI)"

state:
	terraform -chdir=terraform/bootstrap init -input=false
	terraform -chdir=terraform/bootstrap apply -input=false -var="state_bucket_name=$(STATE_BUCKET)"
	@echo "$(STATE_BUCKET)" > .state-bucket

up: infra kubeconfig bootstrap
	@echo "Done. Argo CD UI: kubectl -n argocd port-forward svc/argocd-server 8080:80"

infra:
	@test -n "$(STATE_BUCKET)" || (echo "run 'make state STATE_BUCKET=<name>' first" && exit 1)
	terraform -chdir=$(TF_DIR) init -input=false -backend-config="bucket=$(STATE_BUCKET)"
	terraform -chdir=$(TF_DIR) apply -input=false

kubeconfig:
	aws eks update-kubeconfig --region $(REGION) --name $(CLUSTER)

bootstrap:
	helm repo add argo https://argoproj.github.io/argo-helm --force-update
	helm upgrade --install argocd argo/argo-cd --version $(ARGOCD_CHART_VERSION) \
	  --namespace argocd --create-namespace -f gitops/bootstrap/argocd-values.yaml --wait
	kubectl apply -f gitops/bootstrap/root-$(ENV).yaml

sync-outputs:
	./scripts/sync-tf-outputs.sh $(ENV)

destroy:
	-kubectl delete -f gitops/bootstrap/root-$(ENV).yaml --wait=true
	-kubectl -n gateway delete gateway --all --wait=true   # let the controller remove the ALB first
	terraform -chdir=$(TF_DIR) destroy -input=false

fmt:
	terraform fmt -recursive terraform

lint:
	terraform fmt -check -recursive terraform
	yamllint -c .yamllint gitops .github
	checkov --config-file .checkov.yaml -d .
	helm lint charts/demo-api

test:
	cd app && python -m pytest -q
