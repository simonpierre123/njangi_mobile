import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../Models/Invitation.dart';
import 'community_model.dart';

/// Type de communauté (Étape 1/5).
enum CommunityType { famille, amis, entreprise, association, autre }

extension CommunityTypeX on CommunityType {
  IconData get icon => switch (this) {
    CommunityType.famille => Icons.home_outlined,
    CommunityType.amis => Icons.people_outline,
    CommunityType.entreprise => Icons.apartment_outlined,
    CommunityType.association => Icons.groups_outlined,
    CommunityType.autre => Icons.more_horiz,
  };

  String get labelKey => switch (this) {
    CommunityType.famille => 'community_type_family',
    CommunityType.amis => 'community_type_friends',
    CommunityType.entreprise => 'community_type_business',
    CommunityType.association => 'community_type_association',
    CommunityType.autre => 'community_type_other',
  };

  String get apiValue => switch (this) {
    CommunityType.famille => 'FAMILLE',
    CommunityType.amis => 'AMIS',
    CommunityType.entreprise => 'ENTREPRISE',
    CommunityType.association => 'ASSOCIATION',
    CommunityType.autre => 'AUTRE',
  };
}

/// Fréquence de cotisation (Étape 2/5).
enum ContributionFrequency {
  hebdomadaire,
  bimensuelle,
  mensuelle,
  personnalisee,
}

extension ContributionFrequencyX on ContributionFrequency {
  String get titleKey => switch (this) {
    ContributionFrequency.hebdomadaire => 'freq_weekly_title',
    ContributionFrequency.bimensuelle => 'freq_biweekly_title',
    ContributionFrequency.mensuelle => 'freq_monthly_title',
    ContributionFrequency.personnalisee => 'freq_custom_title',
  };

  String get subtitleKey => switch (this) {
    ContributionFrequency.hebdomadaire => 'freq_weekly_subtitle',
    ContributionFrequency.bimensuelle => 'freq_biweekly_subtitle',
    ContributionFrequency.mensuelle => 'freq_monthly_subtitle',
    ContributionFrequency.personnalisee => 'freq_custom_subtitle',
  };
}

/// Un membre déjà invité (Étape 4/5).
class InvitedMember {
  const InvitedMember({
    required this.name,
    required this.phone,
    required this.initials,
    required this.avatarBg,
    required this.avatarColor,
    this.invitationId,
    this.status = InvitationStatus.pending,
  });

  factory InvitedMember.fromInvitation(Invitation invitation) {
    final name = invitation.displayName ?? invitation.phone ?? '';
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    final joined = invitation.status == InvitationStatus.joined;
    return InvitedMember(
      name: name,
      phone: invitation.phone ?? '',
      initials: initials.isEmpty ? '?' : initials,
      avatarBg: joined ? AppColors.mintPale : AppColors.warningBg,
      avatarColor: joined ? AppColors.primaryDark : AppColors.warningText,
      invitationId: invitation.id,
      status: invitation.status,
    );
  }

  final String name;
  final String phone;
  final String initials;
  final Color avatarBg;
  final Color avatarColor;
  final String? invitationId;
  final InvitationStatus status;
}

/// Brouillon de communauté porté d'étape en étape via les arguments de route.
class CommunityDraft {
  const CommunityDraft({
    this.photoPath,
    this.groupId,
    this.groupCode,
    this.cycleId,
    this.existingCommunity,
    this.name = '',
    this.description = '',
    this.type,
    this.contributionAmount = '',
    this.frequency,
    this.startDate,
    this.dueDayLabel,
    this.meetingTime = '18:00',
    this.tontineCalendarMode = 'DATE_MOIS',
    this.tontineWeekOrdinal = 2,
    this.tontineWeekday = 7,
    this.expectedMemberCount = '',
    // Étape 3 — Règles de fonctionnement
    this.allowLoans = false,
    this.maxLoanAmount = '',
    this.loanInterestThreshold = '',
    this.loanInterestRateBelow = '0',
    this.loanInterestRateAtOrAbove = '0',
    this.maxLoanDurationMonths = '',
    this.maxSimultaneousLoans = '',
    this.minLoanSeniorityMonths = '0',
    this.adminValidationRequired = true,
    this.penaltiesEnabled = false,
    this.latePenaltyAmount = '',
    this.indisciplinePenaltyAmount = '',
    this.indisciplinePenaltyMode = 'POINTAGE_ADMIN',
    this.maxAdminCount = 3,
    this.collectiveValidation = true,
    this.savingsActive = false,
    this.savingsMode,
    this.savingsFixedAmount = '',
    this.savingsMinAmount = '',
    this.savingsMaxAmount = '',
    this.savingsCalendarMode = 'MEME_QUE_TONTINE',
    this.emergencyFundActive = false,
    this.emergencyIncludeBeneficiary = true,
    this.tontineActive = true,
    this.tontineNextVisible = false,
    // Étape 4 — Inviter des membres
    this.invitedMembers = const [],
  });

  final String? photoPath;
  final String? groupId;
  final String? groupCode;
  final String? cycleId;
  final CommunityModel? existingCommunity;
  final String name;
  final String description;
  final CommunityType? type;
  final String contributionAmount;
  final ContributionFrequency? frequency;
  final DateTime? startDate;
  final String? dueDayLabel;
  final String meetingTime;
  final String tontineCalendarMode;
  final int tontineWeekOrdinal;
  final int tontineWeekday;
  final String expectedMemberCount;

  final bool allowLoans;
  final String maxLoanAmount;
  final String loanInterestThreshold;
  final String loanInterestRateBelow;
  final String loanInterestRateAtOrAbove;
  final String maxLoanDurationMonths;
  final String maxSimultaneousLoans;
  final String minLoanSeniorityMonths;
  final bool adminValidationRequired;
  final bool penaltiesEnabled;
  final String latePenaltyAmount;
  final String indisciplinePenaltyAmount;
  final String indisciplinePenaltyMode;
  final int maxAdminCount;
  final bool collectiveValidation;
  final bool savingsActive;
  final String? savingsMode;
  final String savingsFixedAmount;
  final String savingsMinAmount;
  final String savingsMaxAmount;
  final String savingsCalendarMode;
  final bool emergencyFundActive;
  final bool emergencyIncludeBeneficiary;
  final bool tontineActive;
  final bool tontineNextVisible;

  final List<InvitedMember> invitedMembers;

  CommunityDraft copyWith({
    String? photoPath,
    String? groupId,
    String? groupCode,
    String? cycleId,
    CommunityModel? existingCommunity,
    String? name,
    String? description,
    CommunityType? type,
    String? contributionAmount,
    ContributionFrequency? frequency,
    DateTime? startDate,
    String? dueDayLabel,
    String? meetingTime,
    String? tontineCalendarMode,
    int? tontineWeekOrdinal,
    int? tontineWeekday,
    String? expectedMemberCount,
    bool? allowLoans,
    String? maxLoanAmount,
    String? loanInterestThreshold,
    String? loanInterestRateBelow,
    String? loanInterestRateAtOrAbove,
    String? maxLoanDurationMonths,
    String? maxSimultaneousLoans,
    String? minLoanSeniorityMonths,
    bool? adminValidationRequired,
    bool? penaltiesEnabled,
    String? latePenaltyAmount,
    String? indisciplinePenaltyAmount,
    String? indisciplinePenaltyMode,
    int? maxAdminCount,
    bool? collectiveValidation,
    bool? savingsActive,
    String? savingsMode,
    String? savingsFixedAmount,
    String? savingsMinAmount,
    String? savingsMaxAmount,
    String? savingsCalendarMode,
    bool? emergencyFundActive,
    bool? emergencyIncludeBeneficiary,
    bool? tontineActive,
    bool? tontineNextVisible,
    List<InvitedMember>? invitedMembers,
  }) {
    return CommunityDraft(
      photoPath: photoPath ?? this.photoPath,
      groupId: groupId ?? this.groupId,
      groupCode: groupCode ?? this.groupCode,
      cycleId: cycleId ?? this.cycleId,
      existingCommunity: existingCommunity ?? this.existingCommunity,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      dueDayLabel: dueDayLabel ?? this.dueDayLabel,
      meetingTime: meetingTime ?? this.meetingTime,
      tontineCalendarMode: tontineCalendarMode ?? this.tontineCalendarMode,
      tontineWeekOrdinal: tontineWeekOrdinal ?? this.tontineWeekOrdinal,
      tontineWeekday: tontineWeekday ?? this.tontineWeekday,
      expectedMemberCount: expectedMemberCount ?? this.expectedMemberCount,
      allowLoans: allowLoans ?? this.allowLoans,
      maxLoanAmount: maxLoanAmount ?? this.maxLoanAmount,
      loanInterestThreshold:
          loanInterestThreshold ?? this.loanInterestThreshold,
      loanInterestRateBelow:
          loanInterestRateBelow ?? this.loanInterestRateBelow,
      loanInterestRateAtOrAbove:
          loanInterestRateAtOrAbove ?? this.loanInterestRateAtOrAbove,
      maxLoanDurationMonths:
          maxLoanDurationMonths ?? this.maxLoanDurationMonths,
      maxSimultaneousLoans: maxSimultaneousLoans ?? this.maxSimultaneousLoans,
      minLoanSeniorityMonths:
          minLoanSeniorityMonths ?? this.minLoanSeniorityMonths,
      adminValidationRequired:
          adminValidationRequired ?? this.adminValidationRequired,
      penaltiesEnabled: penaltiesEnabled ?? this.penaltiesEnabled,
      latePenaltyAmount: latePenaltyAmount ?? this.latePenaltyAmount,
      indisciplinePenaltyAmount:
          indisciplinePenaltyAmount ?? this.indisciplinePenaltyAmount,
      indisciplinePenaltyMode:
          indisciplinePenaltyMode ?? this.indisciplinePenaltyMode,
      maxAdminCount: maxAdminCount ?? this.maxAdminCount,
      collectiveValidation: collectiveValidation ?? this.collectiveValidation,
      savingsActive: savingsActive ?? this.savingsActive,
      savingsMode: savingsMode ?? this.savingsMode,
      savingsFixedAmount: savingsFixedAmount ?? this.savingsFixedAmount,
      savingsMinAmount: savingsMinAmount ?? this.savingsMinAmount,
      savingsMaxAmount: savingsMaxAmount ?? this.savingsMaxAmount,
      savingsCalendarMode: savingsCalendarMode ?? this.savingsCalendarMode,
      emergencyFundActive: emergencyFundActive ?? this.emergencyFundActive,
      emergencyIncludeBeneficiary:
          emergencyIncludeBeneficiary ?? this.emergencyIncludeBeneficiary,
      tontineActive: tontineActive ?? this.tontineActive,
      tontineNextVisible: tontineNextVisible ?? this.tontineNextVisible,
      invitedMembers: invitedMembers ?? this.invitedMembers,
    );
  }
}
