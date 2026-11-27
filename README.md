# stor-lab · Diagnostic stockage Kubernetes

Lab de dépannage en conditions d'astreinte : plusieurs équipes ont déployé leurs applis dans le namespace `stor-lab`, rien ne démarre (Pods et PVC en `Pending`). Contrainte : l'équipe `legacy` tourne en production, on ne touche ni à ses objets ni à ses données.

**Résultat : 5/5 [OK]** (4 tickets + non-régression legacy) — un commit par ticket.

## Environnement

- Cluster **k3d** (k3s) : 1 server + 2 agents
- StorageClass par défaut : **`local-path`** (`rancher.io/local-path`, `WaitForFirstConsumer`, RWO / RWOP uniquement)
- Pas de stockage réseau (`nfs-csi` absente)

## Le modèle

```
Pod ──► PVC ──► StorageClass ──► provisioner fabrique le PV   (dynamique)
             └─► PV écrit à la main par l'admin                (statique)
PV ──► stockage réel (dossier sur un nœud, NFS, disque cloud…)
```

- **PV** : le volume réel (taille, access mode, emplacement des données). Objet cluster.
- **PVC** : la demande (« 500 Mi en RWO, classe X »). Objet namespacé. Son `spec` est **immuable**.
- **StorageClass** : le fournisseur qui fabrique les PV en dynamique.
- Un PV et un PVC forment un **couple exclusif** (pointeurs `pvc.spec.volumeName` ↔ `pv.spec.claimRef`).

## Méthode

Qui est Pending (Pod ou PVC) → que disent ses **Events** → le PVC trouve-t-il une classe ou un PV → le PV est-il libre → l'access mode est-il supporté.

Le Pod en Pending n'est souvent qu'une victime : on remonte jusqu'au PVC.

## Tickets

| # | Symptôme | Preuve | Cause | Correction |
|---|---|---|---|---|
| T1 | Pod `uploader` Pending | `storageclass "fast-ssd" not found` | StorageClass inexistante | PVC recréé avec `local-path` (spec immuable) |
| T2 | PVC `reports-data` Pending — l'équipe demandait de relancer le provisioner | `WaitForFirstConsumer` + `Used By: <none>` | Le Deployment référençait `report-data` (sans s) : aucun Pod ne consommait le PVC | `claimName` corrigé — le provisioner n'était pas en cause |
| T3 | PVC `archive` Pending alors que `archive-pv` existe | `volume "archive-pv" already bound to a different claim` | `archive-pv` est réservé (`claimRef`) et lié à `legacy/archive` | Volume dynamique propre à `stor-lab/archive`, legacy intact |
| T4 | `media` (2 répliques, fichiers partagés) ne démarre pas | `NodePath only supports ReadWriteOnce and ReadWriteOncePod` | PVC en `ReadWriteMany`, non supporté par `local-path` | Passage en `ReadWriteOnce` (décision ci-dessous) |

### Décision T4

`nfs-csi` étant absente, deux options honnêtes :

| | Option | Garantit | Ne garantit pas |
|---|---|---|---|
| **Retenue** | RWO sur `local-path` | Les 2 Pods partagent les mêmes fichiers (la `nodeAffinity` du PV les place sur le même nœud) | La haute disponibilité : si le nœud tombe, les Pods restent Pending et les données sont bloquées sur ce nœud |
| À prévoir | RWX via NFS (`nfs-csi`) | Partage entre Pods sur **n'importe quel** nœud, survit à la perte d'un nœud | Demande d'installer et d'exploiter un serveur NFS |

Écarté : un PV `hostPath` déclaré en RWX. Kubernetes l'accepte, mais le partage serait faux entre deux nœuds.

## Ce que j'en retiens

- **Les Events disent presque toujours pourquoi** un objet est Pending.
- **Access modes = côté nœud** : RWO = un seul nœud (plusieurs Pods possibles dessus), RWX = plusieurs nœuds, **RWOP** = un seul Pod (seule exception côté Pod).
- `storageClassName` choisit le fournisseur (et filtre en statique) ; `volumeName` vise un PV précis ; `""` ≠ ligne absente (classe par défaut).
- `WaitForFirstConsumer` : le volume n'est créé qu'une fois le Pod placé sur un nœud.
- Avec `local-path`, la capacité est une étiquette, pas une limite appliquée.
- Le diagnostic d'une équipe dans un ticket n'est pas une preuve (T2).
- Supprimer un PVC `Bound` avec `reclaimPolicy: Delete` efface les données : en vrai, on sauvegarde, on passe le PV en `Retain`, on arrête l'appli, on copie, on vérifie, puis on nettoie.

## Retrouver les données

```bash
PV=$(kubectl get pvc <pvc> -n <ns> -o jsonpath='{.spec.volumeName}')
kubectl get pv $PV -o jsonpath='{.spec.local.path}'      # dossier sur le nœud
kubectl describe pv $PV | grep -A2 "Node Affinity"        # sur quel nœud
```

## Lancer le lab

```bash
make check   # prérequis
make up      # déploie
make test    # recette
make status  # PV / PVC / Pods
make down    # tout supprimer
```
