class Cycle {
  const Cycle({
    this.id,
    this.groupId,
    this.groupName,
    this.groupDescription,
    this.groupType,
    this.groupCode,
    this.number,
    this.cycleName,
    this.memberCount,
    this.adminCount,
    this.contributionAmount,
    this.currency = 'XAF',
    this.maxLoanAmount,
    this.loanInterestThreshold,
    this.loanInterestRateBelow = 0,
    this.loanInterestRateAtOrAbove = 0,
    this.maxLoanDuration,
    this.maxSimultaneousLoans,
    this.minLoanSeniorityMonths = 0,
    this.frequency,
    this.dueDay,
    this.meetingTime,
    this.tontineCalendarMode = 'DATE_MOIS',
    this.tontineWeekOrdinal,
    this.tontineWeekday,
    this.startDate,
    this.endDate,
    this.status,
    this.loanModuleActive = '0',
    this.collectiveLoanValidation = '1',
    this.penaltiesEnabled = '1',
    this.latePenaltyAmount,
    this.indisciplinePenaltyAmount,
    this.indisciplinePenaltyMode = 'POINTAGE_ADMIN',
    this.savingsActive = false,
    this.savingsMode,
    this.savingsFixedAmount,
    this.savingsMinAmount,
    this.savingsMaxAmount,
    this.savingsCalendarMode = 'MEME_QUE_TONTINE',
    this.savingsFrequency,
    this.savingsDueDay,
    this.emergencyFundActive = false,
    this.emergencyIncludeBeneficiary = true,
    this.tontineActive = true,
    this.tontineNextVisible = false,
    this.deleted = '0',
  });

  final String? id;
  final String? groupId;
  final String? groupName;
  final String? groupDescription;
  final String? groupType;
  final String? groupCode;
  final int? number;
  final String? cycleName;
  final int? memberCount;
  final int? adminCount;
  final int? contributionAmount;
  final String? currency;
  final int? maxLoanAmount;
  final int? loanInterestThreshold;
  final double loanInterestRateBelow;
  final double loanInterestRateAtOrAbove;
  final int? maxLoanDuration;
  final int? maxSimultaneousLoans;
  final int minLoanSeniorityMonths;
  final String? frequency;
  final String? dueDay;
  final String? meetingTime;
  final String tontineCalendarMode;
  final int? tontineWeekOrdinal;
  final int? tontineWeekday;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? status;
  final String loanModuleActive;
  final String collectiveLoanValidation;
  final String penaltiesEnabled;
  final int? latePenaltyAmount;
  final int? indisciplinePenaltyAmount;
  final String indisciplinePenaltyMode;
  final bool savingsActive;
  final String? savingsMode;
  final int? savingsFixedAmount;
  final int? savingsMinAmount;
  final int? savingsMaxAmount;
  final String savingsCalendarMode;
  final String? savingsFrequency;
  final String? savingsDueDay;
  final bool emergencyFundActive;
  final bool emergencyIncludeBeneficiary;
  final bool tontineActive;
  final bool tontineNextVisible;
  final String deleted;

  factory Cycle.fromJson(Map<String, dynamic> json) {
    final group = json['groupe'];
    final groupData = group is Map ? Map<String, dynamic>.from(group) : null;
    return Cycle(
      id: json['id']?.toString(),
      groupId: json['groupe_id']?.toString(),
      groupName: json['groupe_nom']?.toString(),
      groupDescription: groupData?['description']?.toString(),
      groupType: groupData?['type']?.toString(),
      groupCode: groupData?['code_groupe']?.toString(),
      number: _toInt(json['numero']),
      cycleName: json['nom']?.toString(),
      memberCount: _toInt(json['nombre_membres']),
      adminCount: _toInt(json['nombre_admin']),
      contributionAmount: _toInt(json['montant_cotisation']),
      currency: json['devise']?.toString() ?? 'XAF',
      maxLoanAmount: _toInt(json['montant_max_pret']),
      loanInterestThreshold: _toInt(json['seuil_interet_pret']),
      loanInterestRateBelow: _toDouble(json['taux_interet_pret_inferieur']),
      loanInterestRateAtOrAbove: _toDouble(
        json['taux_interet_pret_superieur'],
      ),
      maxLoanDuration: _toInt(json['duree_max_pret']),
      maxSimultaneousLoans: _toInt(json['nombre_max_pret_simultane']),
      minLoanSeniorityMonths:
          _toInt(json['anciennete_min_pret_mois']) ?? 0,
      frequency: json['frequence_cycle']?.toString(),
      dueDay: json['jour_echeance']?.toString(),
      meetingTime: json['heure_reunion']?.toString(),
      tontineCalendarMode:
          json['tontine_calendrier_mode']?.toString() ?? 'DATE_MOIS',
      tontineWeekOrdinal: _toInt(json['tontine_ordinal_semaine']),
      tontineWeekday: _toInt(json['tontine_jour_semaine']),
      startDate: _toDate(json['date_debut']),
      endDate: _toDate(json['date_fin']),
      status: json['statut']?.toString(),
      loanModuleActive:
          (_toBool(json['module_pret_actif']) ?? false) ? '1' : '0',
      collectiveLoanValidation:
          json['validation_pret_colectif']?.toString() ?? '1',
      penaltiesEnabled: json['appliquer_penalites']?.toString() ?? '1',
      latePenaltyAmount: _toInt(json['montant_penalite_retard']),
      indisciplinePenaltyAmount: _toInt(
        json['montant_penalite_indiscipline'],
      ),
      indisciplinePenaltyMode:
          json['mode_penalite_indiscipline']?.toString() ?? 'POINTAGE_ADMIN',
      savingsActive: _toBool(json['epargne_active']) ?? false,
      savingsMode: json['epargne_mode']?.toString(),
      savingsFixedAmount: _toInt(json['epargne_montant_fixe']),
      savingsMinAmount: _toInt(json['epargne_montant_min']),
      savingsMaxAmount: _toInt(json['epargne_montant_max']),
      savingsCalendarMode:
          json['epargne_calendrier_mode']?.toString() ?? 'MEME_QUE_TONTINE',
      savingsFrequency: json['epargne_frequence']?.toString(),
      savingsDueDay: json['epargne_jour_echeance']?.toString(),
      emergencyFundActive: _toBool(json['caisse_secours_active']) ?? false,
      emergencyIncludeBeneficiary:
          _toBool(json['secours_inclure_beneficiaire']) ?? true,
      tontineActive: _toBool(json['tontine_active']) ?? true,
      tontineNextVisible: _toBool(json['tontine_prochain_visible']) ?? false,
      deleted: json['delete']?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toCreateJson() => {
    'numero': number ?? 1,
    'nom': cycleName ?? 'Cycle 1',
    'nombre_membres': memberCount,
    'nombre_admin': adminCount,
    'montant_cotisation': contributionAmount,
    'devise': currency,
    'montant_max_pret': maxLoanAmount,
    'seuil_interet_pret': loanInterestThreshold,
    'taux_interet_pret_inferieur': loanInterestRateBelow,
    'taux_interet_pret_superieur': loanInterestRateAtOrAbove,
    'duree_max_pret': maxLoanDuration,
    'nombre_max_pret_simultane': maxSimultaneousLoans,
    'anciennete_min_pret_mois': minLoanSeniorityMonths,
    'frequence_cycle': frequency,
    'jour_echeance': dueDay,
    'heure_reunion': meetingTime,
    'tontine_calendrier_mode': tontineCalendarMode,
    'tontine_ordinal_semaine':
        tontineCalendarMode == 'NIEME_JOUR_SEMAINE' ? tontineWeekOrdinal : null,
    'tontine_jour_semaine':
        tontineCalendarMode == 'NIEME_JOUR_SEMAINE' ||
                frequency == 'HEBDO' ||
                frequency == 'BIHEBDO'
            ? tontineWeekday
            : null,
    'date_debut': _formatDate(startDate),
    'date_fin': _formatDate(endDate),
    'statut': status ?? 'EN_ATTENTE',
    'module_pret_actif': loanModuleActive,
    'validation_pret_colectif': collectiveLoanValidation,
    'appliquer_penalites': penaltiesEnabled,
    'montant_penalite_retard': latePenaltyAmount ?? 0,
    'montant_penalite_indiscipline': indisciplinePenaltyAmount ?? 0,
    'mode_penalite_indiscipline': indisciplinePenaltyMode,
    'epargne_active': savingsActive,
    'epargne_mode': savingsMode,
    'epargne_montant_fixe': savingsFixedAmount,
    'epargne_montant_min': savingsMinAmount,
    'epargne_montant_max': savingsMaxAmount,
    'epargne_calendrier_mode': savingsCalendarMode,
    'epargne_frequence': savingsFrequency,
    'epargne_jour_echeance': savingsDueDay,
    'caisse_secours_active': emergencyFundActive,
    'secours_inclure_beneficiaire': emergencyIncludeBeneficiary,
    'tontine_active': tontineActive,
    'tontine_prochain_visible': tontineNextVisible,
  };
}

double _toDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '') ?? 0;

int? _toInt(dynamic value) =>
    value is int ? value : int.tryParse(value?.toString() ?? '');

bool? _toBool(dynamic value) => switch (value) {
  bool value => value,
  num value => value != 0,
  String value => switch (value.toLowerCase()) {
    '1' || 'true' => true,
    '0' || 'false' => false,
    _ => null,
  },
  _ => null,
};

DateTime? _toDate(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

String? _formatDate(DateTime? value) {
  if (value == null) return null;
  return '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
