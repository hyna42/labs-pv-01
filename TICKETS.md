# stor-lab — Diagnostic stockage

Tu es d'astreinte. Plusieurs équipes ont déployé leurs applis
dans le namespace `stor-lab` ce matin. Rien ne démarre et les
tickets tombent. L'équipe `legacy` (namespace `legacy`) tourne
en production : on ne touche ni à ses objets ni à ses données.

## Démarrer

```bash
make check   # prérequis du cluster
make up      # déploie le lab
make test    # recette : 4 [KO] au départ, legacy [OK]
make status  # vue d'ensemble PV / PVC / Pods
make down    # tout supprimer (pour recommencer)
```

## Règles

1. Pas de `kubectl edit` ni `patch` : corriger les **fichiers**
   de `manifests/`, puis les appliquer.
2. Pas de correction sans **preuve** (la ligne d'Event ou de
   sortie qui montre la cause).
3. Valider chaque correction avec `make test`.
4. Un **commit** par ticket.
5. Ne pas modifier `tests.sh`, le Makefile, ni
   `10-legacy.yaml`.

## Tickets

**T1 · Équipe upload** · « Notre appli uploader reste en
Pending depuis le déploiement. »

**T2 · Équipe reporting** · « Le stockage est en panne : notre
PVC reports-data est Pending depuis des heures. Merci de
relancer le provisioner en urgence. »

**T3 · Équipe archive** · « Notre PVC archive reste Pending
alors que le PV archive-pv existe bien, on le voit dans
`kubectl get pv`. »

**T4 · Équipe media** · « media doit tourner en 2 répliques
qui lisent et écrivent les mêmes fichiers. Ça ne démarre pas. »
Si `nfs-csi` n'existe plus sur ton cluster (`make check`),
la décision argumentée fait partie du ticket.

## Fin du lab

`make test` affiche **5 [OK]**.

## Fiche par ticket (5 lignes)

| Symptôme | Objet en cause | Preuve | Cause | Correction |
|---|---|---|---|---|
| | | | | |

Méthode : **qui est Pending (Pod ou PVC) · que disent ses
Events · le PVC trouve-t-il une classe ou un PV · le PV
est-il libre · l'access mode est-il supporté.**
