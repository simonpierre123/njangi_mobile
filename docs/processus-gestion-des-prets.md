# Processus de gestion des prêts

Ce document décrit le parcours mobile et le comportement de l’API après l’ajout des taux dégressifs, du contrôle de caisse et de l’espace de gestion du trésorier.

## 1. Règles du cycle

À la création du cycle, l’administrateur active éventuellement le module de prêt et définit le plafond d’emprunt, le seuil de taux, les deux taux mensuels, la durée maximale, le nombre de prêts simultanés et l’ancienneté minimale.

Le seuil d’intérêt est indépendant du plafond d’emprunt :

- prêt inférieur au seuil : `taux_interet_pret_inferieur` ;
- prêt égal ou supérieur au seuil : `taux_interet_pret_superieur`.

Lors du décaissement, le taux correspondant au montant effectivement décaissé est enregistré sur le prêt (`taux_interet_applique`). Une modification ultérieure des règles concerne les nouveaux prêts et ne recalcule pas le taux des prêts déjà décaissés. Un administrateur/créateur peut proposer des modifications des taux pour un cycle en cours; les propositions suivent le mécanisme d’approbation des règles du cycle.

Une demande exige un cycle en cours, un module de prêt actif, un membre actif du groupe et du cycle, un montant positif ne dépassant pas le plafond, une date souhaitée conforme à la durée autorisée et, si configurée, l’ancienneté minimale. Le backend contrôle aussi le nombre de prêts simultanés.

## 2. Demande, décision et décaissement

Le membre soumet le montant, la date souhaitée et un motif facultatif via :

```text
POST /api/groupes/{groupeId}/cycles/{cycleId}/demande-prets
```

La demande est créée avec le statut `EN_ATTENTE`; elle ne crée pas encore de dette. Le trésorier peut la consulter, voir son détail, puis l’approuver ou la rejeter :

```text
PUT /api/demande-prets/{demandeId}
{ "statut": "APPROUVE" | "REJETE" }
```

Une approbation n’est possible que si la caisse couvre le montant demandé. La capacité de prêt est calculée comme suit :

```text
épargne validée
+ capital remboursé et validé
- capital déjà décaissé
- demandes approuvées mais pas encore décaissées
```

Les épargnes simulées ou non validées, les intérêts, les cotisations de tontine et les autres opérations ne financent pas les prêts. Les demandes approuvées non décaissées réservent les fonds.

Après approbation, le trésorier choisit le montant à décaisser (au plus le montant approuvé) et la durée :

```text
POST /api/cycles/{cycleId}/demande-prets/{demandePretId}/decaisser
```

L’API crée le prêt, son taux fixé, ses échéances mensuelles et une opération de décaissement validée. Le capital est exigible à la dernière échéance; le membre peut effectuer des remboursements anticipés de capital. Les contrôles de caisse sont appliqués à l’approbation et au décaissement.

## 3. Calcul et validation des remboursements

Chaque échéance mensuelle calcule l’intérêt sur le capital restant dû au début de la période :

```text
intérêt du mois = capital restant dû au début du mois × taux mensuel appliqué
```

Ainsi, pour un prêt de 1 000 000 à 10 %, l’intérêt d’une période complète est de 100 000. Si 300 000 de capital sont remboursés, l’intérêt de la période suivante est calculé sur 700 000, soit 70 000. Le taux du prêt ne change pas durant son remboursement.

Une opération de remboursement est soumise avec `type = REMBOURSEMENT_PRET`, le montant et la référence du prêt. L’API ventile le montant : les intérêts échus sont réglés d’abord, puis le reste réduit le capital. Le remboursement apparaît avec le statut `EN_ATTENTE` jusqu’à la décision du trésorier :

```text
POST /api/cycles/{cycleId}/operations/{operationId}/decision
{ "decision": "VALIDE" | "REJETE", "motif_rejet": "..." }
```

Seuls les remboursements validés sont comptés dans la caisse. Les opérations en attente sont prises en compte pour éviter de soumettre plusieurs fois la même part de capital/intérêt. Le backend bloque une validation qui ferait dépasser le capital décaissé. Les remboursements historiques sans ventilation sont traités comme du capital remboursé.

## 4. Espace de gestion financière du trésorier

Depuis l’action de gestion des prêts dans l’espace de la communauté, le trésorier accède à un tableau de bord du cycle. Il présente notamment l’épargne validée, la caisse disponible pour les prêts, le capital prêté et restant, les remboursements et intérêts attendus, les demandes et remboursements en attente, ainsi que les prêts en retard.

Quatre rubriques sont disponibles :

1. **Prêts** : demandes en attente, approuvées ou rejetées; détail de la demande; approbation, rejet et décaissement d’une demande approuvée.
2. **Remboursements** : paiements en attente, validés ou rejetés; détail ventilé entre capital et intérêts; validation ou rejet par le trésorier.
3. **Rapport** : indicateurs financiers, répartition du capital restant/remboursé et des intérêts, et évolution mensuelle sous forme de graphiques.
4. **Rappels** : prêts en cours, capital remboursé/restant, intérêts dus et remboursements attendus; le détail permet d’envoyer un rappel au membre par notification enregistrée et push Firebase si son appareil possède un jeton valide.

Les listes sont paginées à 10 éléments. L’export PDF recharge toutes les pages correspondant au filtre sélectionné : il ne se limite pas aux dix éléments visibles.

## 5. Clôture et précautions

À la clôture, la dette de prêt est calculée sur le capital restant et peut être compensée par l’épargne validée du membre. Les intérêts sont suivis séparément du capital.

La date souhaitée indiquée dans la demande n’est pas la source de l’échéancier réel : les échéances sont générées à partir de la date de décaissement et de la durée choisie. Le tableau de bord calcule le retard à partir des échéances réelles. Un prêt conserve le taux enregistré au décaissement même si les taux du cycle changent ensuite.

Le parcours mobile de gestion présenté ici couvre la décision des demandes, le décaissement, le suivi des remboursements soumis, le rapport et les rappels. La soumission d’un remboursement par le membre reste liée au parcours/API de remboursement existant et doit être vérifiée séparément selon l’écran utilisé par l’application.

## Principaux fichiers

Application mobile : `lib/screens/community/tresorerie/cycle_loan_management_page.dart`, `lib/Controllers_distant/CycleLoanManagementController.dart`, `lib/routes/app_router.dart`, `lib/screens/community/regles/cycle_rules_page.dart`.

Backend Laravel : `app/Http/Controllers/Api/CycleLoanManagementController.php`, `app/Http/Controllers/Api/CycleFinanceController.php`, `app/Http/Controllers/Api/DemandePretController.php`, `app/Services/CycleLoanAccountingService.php`, `database/migrations/2026_12_02_120000_add_interest_rules_to_cycles_and_loans.php`.
