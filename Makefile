# stor-lab — NE PAS MODIFIER
NODE := k3d-app-cluster-server-0

.PHONY: check up test status down

check: ## Prérequis du lab
	@kubectl get node $(NODE) >/dev/null \
	  && echo "[OK] nœud $(NODE)" \
	  || echo "[KO] nœud $(NODE) absent"
	@kubectl get storageclass local-path >/dev/null \
	  && echo "[OK] StorageClass local-path" \
	  || echo "[KO] StorageClass local-path absente"
	@kubectl get storageclass nfs-csi >/dev/null 2>&1 \
	  && echo "[OK] StorageClass nfs-csi" \
	  || echo "[--] nfs-csi absente (voir ticket T4)"

up: ## Déploie le lab
	kubectl apply -f manifests/00-namespaces.yaml
	kubectl apply -f manifests/

test: ## Tests de recette
	@bash tests.sh

status: ## Vue d'ensemble
	@kubectl get pv
	@echo
	@kubectl get pvc,pod -n stor-lab
	@echo
	@kubectl get pvc,pod -n legacy

down: ## Tout supprimer (pour recommencer)
	kubectl delete ns stor-lab legacy --ignore-not-found
	kubectl delete pv archive-pv --ignore-not-found
	docker exec $(NODE) rm -rf /tmp/stor-lab
