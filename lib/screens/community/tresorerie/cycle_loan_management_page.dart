import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:njangi/Controllers_distant/CycleController.dart';
import 'package:njangi/Controllers_distant/CycleLoanManagementController.dart';
import 'package:njangi/Models/Cycle.dart';
import 'package:njangi/ModeView/community_model.dart';

enum _FinanceSection { home, loans, repayments, report, reminders }

class CycleLoanManagementPage extends StatefulWidget {
  const CycleLoanManagementPage({super.key, required this.community});

  final CommunityModel community;

  @override
  State<CycleLoanManagementPage> createState() =>
      _CycleLoanManagementPageState();
}

class _CycleLoanManagementPageState extends State<CycleLoanManagementPage> {
  _FinanceSection _section = _FinanceSection.home;
  String? _cycleId;
  String _currency = 'XAF';
  int _maxDuration = 1;
  Map<String, dynamic> _overview = {};
  Map<String, dynamic> _report = {};
  List<Map<String, dynamic>> _rows = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  String _status = 'EN_ATTENTE';
  bool _loading = true;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      var cycleId = widget.community.cycleId;
      if (cycleId == null || cycleId.isEmpty) {
        final cycles = await CycleController.getForGroup(widget.community.id);
        final availableCycles = cycles ?? const <Cycle>[];
        Cycle? selected;
        for (final cycle in availableCycles) {
          if (cycle.status == 'EN_COURS') {
            selected = cycle;
            break;
          }
        }
        selected ??= availableCycles.isEmpty ? null : availableCycles.first;
        cycleId = selected?.id;
      }
      if (cycleId == null || cycleId.isEmpty) {
        throw StateError('Aucun cycle disponible pour cette communauté.');
      }
      final cycle = await CycleController.getById(cycleId);
      if (cycle == null) {
        throw StateError('Impossible de charger les règles du cycle.');
      }
      _cycleId = cycleId;
      _maxDuration = cycle.maxLoanDuration ?? 1;
      _currency = cycle.currency ?? 'XAF';
      final overview = await CycleLoanManagementController.overview(cycleId);
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _currency = overview['devise']?.toString() ?? _currency;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _refreshOverview() async {
    final id = _cycleId;
    if (id == null) return;
    try {
      final data = await CycleLoanManagementController.overview(id);
      if (!mounted) return;
      setState(() {
        _overview = data;
        _error = null;
      });
    } catch (error) {
      if (mounted) _showMessage(_errorMessage(error));
    }
  }

  Future<void> _openSection(_FinanceSection section) async {
    setState(() {
      _section = section;
      _error = null;
      _rows = [];
      _report = {};
      _page = 1;
      _status =
          section == _FinanceSection.reminders ? 'EN_COURS' : 'EN_ATTENTE';
      _loading = section != _FinanceSection.home;
    });
    if (section == _FinanceSection.home) return;
    if (section == _FinanceSection.report) {
      await _loadReport();
    } else {
      await _loadList();
    }
  }

  Future<void> _loadReport() async {
    try {
      final id = _cycleId;
      if (id == null) return;
      final data = await CycleLoanManagementController.report(id);
      if (!mounted) return;
      setState(() {
        _report = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _loadList({int? page}) async {
    final id = _cycleId;
    if (id == null) return;
    final requestedPage = page ?? _page;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = switch (_section) {
        _FinanceSection.loans => await CycleLoanManagementController.requests(
          id,
          page: requestedPage,
          status: _status,
        ),
        _FinanceSection.repayments =>
          await CycleLoanManagementController.repayments(
            id,
            page: requestedPage,
            status: _status,
          ),
        _FinanceSection.reminders => await CycleLoanManagementController.loans(
          id,
          page: requestedPage,
          status: 'EN_COURS',
        ),
        _ => <String, dynamic>{},
      };
      final rows = (data['data'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _page = _toInt(data['current_page'], requestedPage);
        _lastPage = _toInt(data['last_page'], 1);
        _total = _toInt(data['total'], rows.length);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _errorMessage(error);
        _loading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _loadAllForExport() async {
    final id = _cycleId;
    if (id == null) throw StateError('Le cycle est indisponible.');
    final all = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;
    do {
      final data = switch (_section) {
        _FinanceSection.loans => await CycleLoanManagementController.requests(
          id,
          page: page,
          status: _status,
          perPage: 50,
        ),
        _FinanceSection.repayments =>
          await CycleLoanManagementController.repayments(
            id,
            page: page,
            status: _status,
            perPage: 50,
          ),
        _FinanceSection.reminders => await CycleLoanManagementController.loans(
          id,
          page: page,
          status: 'EN_COURS',
          perPage: 50,
        ),
        _ => <String, dynamic>{},
      };
      all.addAll(
        (data['data'] as List? ?? const []).whereType<Map>().map(
          (row) => Map<String, dynamic>.from(row),
        ),
      );
      lastPage = _toInt(data['last_page'], page);
      page++;
    } while (page <= lastPage);
    return all;
  }

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      final rows = await _loadAllForExport();
      final pdf = pw.Document();
      final title = _sectionTitle(_section);
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          build:
              (context) => [
                pw.Text(
                  '$title · ${widget.community.name}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Filtre : ${_statusLabel(_status)} · ${rows.length} résultat(s)',
                ),
                pw.SizedBox(height: 14),
                pw.TableHelper.fromTextArray(
                  headers: _exportHeaders(),
                  data: rows.map(_exportRow).toList(growable: false),
                  headerStyle: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF176B58),
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  cellPadding: const pw.EdgeInsets.all(6),
                ),
              ],
        ),
      );
      await Printing.layoutPdf(onLayout: (_) async => pdf.save());
    } catch (error) {
      _showMessage('Échec de l’export PDF : ${_errorMessage(error)}');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  List<String> _exportHeaders() => switch (_section) {
    _FinanceSection.loans => [
      'Membre',
      'Montant demandé',
      'Statut',
      'Date',
      'Motif',
    ],
    _FinanceSection.repayments => [
      'Membre',
      'Montant',
      'Capital',
      'Intérêt',
      'Statut',
      'Date',
    ],
    _ => [
      'Membre',
      'Capital prêté',
      'Capital restant',
      'Intérêt dû',
      'Statut',
      'Échéance',
    ],
  };

  List<String> _exportRow(Map<String, dynamic> row) => switch (_section) {
    _FinanceSection.loans => [
      _memberName(row),
      '${_amount(row['montant_demande'])} $_currency',
      _statusLabel(row['statut']?.toString() ?? ''),
      _date(row['created_at']),
      row['motif']?.toString() ?? '—',
    ],
    _FinanceSection.repayments => [
      _memberName(row),
      '${_amount(row['montant'])} $_currency',
      '${_amount(row['montant_capital'])} $_currency',
      '${_amount(row['montant_interet'])} $_currency',
      _statusLabel(row['statut']?.toString() ?? ''),
      _date(row['date_operation']),
    ],
    _ => [
      _memberName(row),
      '${_amount(row['montant_decaisse'])} $_currency',
      '${_amount(row['capital_restant'])} $_currency',
      '${_amount(row['interet_du'])} $_currency',
      _statusLabel(row['statut']?.toString() ?? ''),
      _date(row['prochaine_echeance']),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            _section == _FinanceSection.home
                ? Icons.arrow_back
                : Icons.arrow_back,
          ),
          onPressed: () {
            if (_section != _FinanceSection.home) {
              _openSection(_FinanceSection.home);
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(_sectionTitle(_section)),
        actions: [
          if (_section == _FinanceSection.loans ||
              _section == _FinanceSection.repayments ||
              _section == _FinanceSection.reminders)
            IconButton(
              tooltip: 'Exporter tous les résultats',
              onPressed: _exporting ? null : _exportPdf,
              icon:
                  _exporting
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.picture_as_pdf_outlined),
            ),
        ],
      ),
      body:
          _loading && _cycleId == null
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _cycleId == null
              ? _errorView()
              : _section == _FinanceSection.home
              ? _overviewView()
              : _loading && _rows.isEmpty && _report.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _rows.isEmpty && _report.isEmpty
              ? _errorView()
              : switch (_section) {
                _FinanceSection.loans => _listView(),
                _FinanceSection.repayments => _listView(),
                _FinanceSection.reminders => _listView(),
                _FinanceSection.report => _reportView(),
                _FinanceSection.home => _overviewView(),
              },
    );
  }

  Widget _overviewView() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final available = _toInt(_overview['caisse_disponible_prets'], 0);
    return RefreshIndicator(
      onRefresh: _refreshOverview,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.community.name,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text('Situation financière du cycle'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _metric(
                'Épargne validée',
                _overview['epargnes_validees'],
                Icons.savings_outlined,
              ),
              _metric(
                'Caisse disponible',
                available,
                Icons.account_balance_wallet_outlined,
              ),
              _metric(
                'Capital prêté',
                _overview['capital_prete'],
                Icons.payments_outlined,
              ),
              _metric(
                'Capital restant',
                _overview['capital_restant'],
                Icons.trending_up,
              ),
              _metric(
                'Remboursement attendu',
                _overview['remboursement_attendu'],
                Icons.event_repeat,
              ),
              _metric(
                'Intérêts attendus',
                _overview['interets_attendus'],
                Icons.percent,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Gestion financière',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.65,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _sectionCard(
                'Prêts',
                Icons.request_quote_outlined,
                _FinanceSection.loans,
                _toInt(_overview['demandes_en_attente'], 0),
              ),
              _sectionCard(
                'Remboursements',
                Icons.receipt_long_outlined,
                _FinanceSection.repayments,
                _toInt(_overview['remboursements_en_attente'], 0),
              ),
              _sectionCard(
                'Rapport',
                Icons.pie_chart_outline,
                _FinanceSection.report,
                null,
              ),
              _sectionCard(
                'Rappels',
                Icons.notifications_active_outlined,
                _FinanceSection.reminders,
                _toInt(_overview['prets_en_retard'], 0),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, dynamic rawValue, IconData icon) {
    final value = _toInt(rawValue, 0);
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 42) / 2,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 10),
              Text(
                _money(value),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(
    String title,
    IconData icon,
    _FinanceSection section,
    int? badge,
  ) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openSection(section),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (badge != null && badge > 0)
              CircleAvatar(
                radius: 13,
                child: Text('$badge', style: const TextStyle(fontSize: 12)),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _listView() {
    final statuses = switch (_section) {
      _FinanceSection.loans => const ['EN_ATTENTE', 'APPROUVE', 'REJETE'],
      _FinanceSection.repayments => const ['EN_ATTENTE', 'VALIDE', 'REJETE'],
      _ => const <String>[],
    };
    return Column(
      children: [
        if (statuses.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final status in statuses)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_statusLabel(status)),
                      selected: _status == status,
                      onSelected: (_) {
                        setState(() {
                          _status = status;
                          _page = 1;
                        });
                        _loadList(page: 1);
                      },
                    ),
                  ),
              ],
            ),
          ),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child:
              _rows.isEmpty
                  ? Center(
                    child: Text(_error ?? 'Aucune opération à afficher.'),
                  )
                  : RefreshIndicator(
                    onRefresh: _loadList,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      itemCount: _rows.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder:
                          (context, index) => _recordCard(_rows[index]),
                    ),
                  ),
        ),
        if (_lastPage > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$_total résultat(s) · page $_page/$_lastPage'),
                Row(
                  children: [
                    IconButton(
                      onPressed:
                          _page > 1 ? () => _loadList(page: _page - 1) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      onPressed:
                          _page < _lastPage
                              ? () => _loadList(page: _page + 1)
                              : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _recordCard(Map<String, dynamic> row) {
    final isLoanRequest = _section == _FinanceSection.loans;
    final isRepayment = _section == _FinanceSection.repayments;
    final amount =
        isLoanRequest
            ? row['montant_demande']
            : row['montant_decaisse'] ?? row['montant'];
    final status = row['statut']?.toString() ?? '';
    final subtitle =
        isRepayment
            ? 'Capital ${_money(_toInt(row['montant_capital'], 0))} · Intérêt ${_money(_toInt(row['montant_interet'], 0))}'
            : isLoanRequest
            ? row['motif']?.toString() ?? _date(row['created_at'])
            : 'Reste ${_money(_toInt(row['capital_restant'], 0))} · Intérêt dû ${_money(_toInt(row['interet_du'], 0))}';
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: () {
          if (isLoanRequest) {
            _showRequestDetail(row);
          } else if (isRepayment) {
            _showRepaymentDetail(row);
          } else {
            _showLoanDetail(row);
          }
        },
        leading: CircleAvatar(
          child: Icon(isRepayment ? Icons.receipt_long : Icons.person_outline),
        ),
        title: Text(_memberName(row)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _money(_toInt(amount, 0)),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              _statusLabel(status),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRequestDetail(Map<String, dynamic> row) async {
    final approvedLoan =
        row['pret'] is Map
            ? Map<String, dynamic>.from(row['pret'] as Map)
            : null;
    final status = row['statut']?.toString() ?? '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => _detailSheet(
            title: 'Demande de prêt',
            children: [
              _detailLine('Membre', _memberName(row)),
              _detailLine(
                'Montant demandé',
                '${_money(_toInt(row['montant_demande'], 0))} $_currency',
              ),
              _detailLine(
                'Remboursement souhaité',
                _date(row['date_remboursement_souhaitee']),
              ),
              _detailLine('Statut', _statusLabel(status)),
              _detailLine('Motif', row['motif']?.toString() ?? '—'),
              if (approvedLoan != null)
                _detailLine(
                  'Taux appliqué',
                  '${approvedLoan['taux_interet'] ?? 0}%',
                ),
              if (status == 'EN_ATTENTE') ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _decideRequest(row, 'REJETE'),
                        child: const Text('Rejeter'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _decideRequest(row, 'APPROUVE'),
                        child: const Text('Valider'),
                      ),
                    ),
                  ],
                ),
              ],
              if (status == 'APPROUVE' && approvedLoan == null)
                FilledButton.icon(
                  onPressed: () => _showDisbursementDialog(row),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Décaisser le prêt'),
                ),
            ],
          ),
    );
  }

  Future<void> _decideRequest(Map<String, dynamic> row, String status) async {
    try {
      await CycleLoanManagementController.decideRequest(
        row['id'].toString(),
        status: status,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage(
        status == 'APPROUVE' ? 'Demande approuvée.' : 'Demande rejetée.',
      );
      await _loadList();
      await _refreshOverview();
    } catch (error) {
      _showMessage(_errorMessage(error));
    }
  }

  Future<void> _showDisbursementDialog(Map<String, dynamic> row) async {
    final amountController = TextEditingController(
      text: _toInt(row['montant_demande'], 0).toString(),
    );
    final durationController = TextEditingController(
      text: math.max(1, _maxDuration).toString(),
    );
    await showDialog<void>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Décaisser le prêt'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Montant ($_currency)',
                  ),
                ),
                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Durée (mois)'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () async {
                  final amount = int.tryParse(amountController.text);
                  final duration = int.tryParse(durationController.text);
                  if (amount == null ||
                      amount < 1 ||
                      duration == null ||
                      duration < 1) {
                    _showMessage('Saisissez un montant et une durée valides.');
                    return;
                  }
                  try {
                    await CycleLoanManagementController.disburse(
                      _cycleId!,
                      row['id'].toString(),
                      amount: amount,
                      durationMonths: duration,
                    );
                    if (!mounted) return;
                    Navigator.of(this.context).pop();
                    Navigator.of(this.context).pop();
                    _showMessage('Prêt décaissé.');
                    await _loadList();
                    await _refreshOverview();
                  } catch (error) {
                    _showMessage(_errorMessage(error));
                  }
                },
                child: const Text('Confirmer'),
              ),
            ],
          ),
    );
    amountController.dispose();
    durationController.dispose();
  }

  Future<void> _showRepaymentDetail(Map<String, dynamic> row) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => _detailSheet(
            title: 'Détail du remboursement',
            children: [
              _detailLine('Membre', _memberName(row)),
              _detailLine(
                'Montant',
                '${_money(_toInt(row['montant'], 0))} $_currency',
              ),
              _detailLine(
                'Capital',
                '${_money(_toInt(row['montant_capital'], 0))} $_currency',
              ),
              _detailLine(
                'Intérêt',
                '${_money(_toInt(row['montant_interet'], 0))} $_currency',
              ),
              _detailLine('Taux du prêt', '${row['taux_interet'] ?? 0}%'),
              _detailLine('Date', _date(row['date_operation'])),
              _detailLine(
                'Statut',
                _statusLabel(row['statut']?.toString() ?? ''),
              ),
              if (row['statut'] == 'EN_ATTENTE')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _decideRepayment(row, 'REJETE'),
                        child: const Text('Rejeter'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _decideRepayment(row, 'VALIDE'),
                        child: const Text('Valider'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
    );
  }

  Future<void> _decideRepayment(
    Map<String, dynamic> row,
    String decision,
  ) async {
    try {
      await CycleLoanManagementController.decideRepayment(
        _cycleId!,
        row['id'].toString(),
        decision: decision,
        rejectionReason:
            decision == 'REJETE' ? 'Paiement rejeté par le trésorier' : null,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage(
        decision == 'VALIDE'
            ? 'Remboursement validé.'
            : 'Remboursement rejeté.',
      );
      await _loadList();
      await _refreshOverview();
    } catch (error) {
      _showMessage(_errorMessage(error));
    }
  }

  Future<void> _showLoanDetail(Map<String, dynamic> row) async {
    try {
      final detail = await CycleLoanManagementController.loanDetail(
        _cycleId!,
        row['id'].toString(),
      );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder:
            (context) => _detailSheet(
              title: 'Détail du prêt',
              children: [
                _detailLine(
                  'Membre',
                  detail['membre_groupe_name']?.toString() ?? _memberName(row),
                ),
                _detailLine(
                  'Montant prêté',
                  '${_money(_toInt(detail['montant_decaisse'], 0))} $_currency',
                ),
                _detailLine(
                  'Taux d’intérêt',
                  '${detail['taux_interet'] ?? 0}% / mois',
                ),
                _detailLine(
                  'Capital remboursé',
                  '${_money(_toInt(detail['capital_rembourse'], 0))} $_currency',
                ),
                _detailLine(
                  'Capital restant',
                  '${_money(_toInt(detail['capital_restant'], 0))} $_currency',
                ),
                _detailLine(
                  'Intérêt dû',
                  '${_money(_toInt(detail['interet_du'], 0))} $_currency',
                ),
                _detailLine(
                  'Remboursement attendu',
                  '${_money(_toInt(detail['remboursement_attendu'], 0))} $_currency',
                ),
                _detailLine(
                  'Prochaine échéance',
                  _date(detail['prochaine_echeance']),
                ),
                const Divider(),
                Text(
                  'Historique des remboursements',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                for (final repayment
                    in (detail['remboursements'] as List? ?? const [])
                        .whereType<Map>())
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${_money(_toInt(repayment['montant'], 0))} $_currency · ${_statusLabel(repayment['statut']?.toString() ?? '')}',
                    ),
                    subtitle: Text(
                      'Capital ${_money(_toInt(repayment['montant_capital'], 0))} · Intérêt ${_money(_toInt(repayment['montant_interet'], 0))}',
                    ),
                  ),
                FilledButton.icon(
                  onPressed: () => _sendReminder(row['id'].toString()),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Envoyer un rappel'),
                ),
              ],
            ),
      );
    } catch (error) {
      _showMessage(_errorMessage(error));
    }
  }

  Future<void> _sendReminder(String loanId) async {
    try {
      await CycleLoanManagementController.remind(_cycleId!, loanId);
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage('Rappel envoyé au membre.');
      await _loadList();
      await _refreshOverview();
    } catch (error) {
      _showMessage(_errorMessage(error));
    }
  }

  Widget _detailSheet({
    required String title,
    required List<Widget> children,
  }) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    ),
  );

  Widget _detailLine(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 145,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _reportView() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final overview = _asMap(_report['overview']);
    final distribution = _asMap(_report['repartition']);
    final monthly = (_report['evolution_mensuelle'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
    final slices = [
      _toInt(distribution['capital_restant'], 0).toDouble(),
      _toInt(distribution['capital_rembourse'], 0).toDouble(),
      _toInt(distribution['interets_rembourses'], 0).toDouble(),
    ];
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Indicateurs de la caisse prêt',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _metric(
                'Épargne validée',
                overview['epargnes_validees'],
                Icons.savings_outlined,
              ),
              _metric(
                'Caisse disponible',
                overview['caisse_disponible_prets'],
                Icons.account_balance_wallet_outlined,
              ),
              _metric(
                'Capital prêté',
                overview['capital_prete'],
                Icons.payments_outlined,
              ),
              _metric(
                'Capital remboursé',
                overview['capital_rembourse'],
                Icons.check_circle_outline,
              ),
              _metric(
                'Intérêts remboursés',
                overview['interets_rembourses'],
                Icons.percent,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Répartition', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 190,
            child: Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: _PieChartPainter(slices),
                    child: const SizedBox.expand(),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legend(Colors.blue, 'Capital restant'),
                      _legend(Colors.green, 'Capital remboursé'),
                      _legend(Colors.orange, 'Intérêts remboursés'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Évolution mensuelle',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 210,
            child: CustomPaint(
              painter: _MonthlyChartPainter(monthly),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 8),
        Flexible(child: Text(label)),
      ],
    ),
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error ?? 'Une erreur est survenue.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (_cycleId == null) {
                _initialize();
              } else if (_section == _FinanceSection.home) {
                _refreshOverview();
              } else {
                _openSection(_section);
              }
            },
            child: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _sectionTitle(_FinanceSection section) => switch (section) {
    _FinanceSection.home => 'Gestion des prêts',
    _FinanceSection.loans => 'Prêts',
    _FinanceSection.repayments => 'Remboursements',
    _FinanceSection.report => 'Rapport financier',
    _FinanceSection.reminders => 'Rappels',
  };

  String _statusLabel(String status) => switch (status) {
    'EN_ATTENTE' => 'En attente',
    'APPROUVE' => 'Approuvé',
    'VALIDE' => 'Validé',
    'REJETE' => 'Rejeté',
    'EN_COURS' => 'En cours',
    'REMBOURSE' => 'Remboursé',
    _ => status.isEmpty ? '—' : status,
  };

  String _memberName(Map<String, dynamic> row) =>
      row['membre_groupe_name']?.toString() ??
      row['membre_groupe_nom']?.toString() ??
      'Membre';

  String _money(int amount) => '${_amount(amount)} $_currency';

  String _amount(dynamic value) => _toInt(value).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]} ',
  );

  String _date(dynamic value) {
    if (value == null || value.toString().isEmpty) return '—';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _errorMessage(Object error) =>
      error is StateError ? error.message.toString() : error.toString();

  static int _toInt(dynamic value, [int fallback = 0]) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;

  static Map<String, dynamic> _asMap(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
}

class _PieChartPainter extends CustomPainter {
  const _PieChartPainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: math.min(size.width, size.height) * 0.78,
      height: math.min(size.width, size.height) * 0.78,
    );
    if (total <= 0) {
      canvas.drawCircle(
        rect.center,
        rect.width / 2,
        Paint()..color = Colors.black12,
      );
      return;
    }
    final colors = [Colors.blue, Colors.green, Colors.orange];
    var start = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final sweep = values[index] / total * math.pi * 2;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = colors[index]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _MonthlyChartPainter extends CustomPainter {
  const _MonthlyChartPainter(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const bottom = 28.0;
    const top = 12.0;
    const right = 8.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    final axis =
        Paint()
          ..color = Colors.black26
          ..strokeWidth = 1;
    canvas.drawLine(
      Offset(chart.left, chart.bottom),
      Offset(chart.right, chart.bottom),
      axis,
    );
    canvas.drawLine(
      Offset(chart.left, chart.top),
      Offset(chart.left, chart.bottom),
      axis,
    );
    if (rows.isEmpty) return;
    final maxValue = rows.fold<double>(1, (current, row) {
      final loaned =
          _CycleLoanManagementPageState._toInt(row['capital_prete']).toDouble();
      final repaid =
          _CycleLoanManagementPageState._toInt(
            row['remboursements'],
          ).toDouble();
      return math.max(current, math.max(loaned, repaid));
    });
    final step = chart.width / rows.length;
    final barWidth = math.min(18.0, step * 0.28);
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final loaned =
          _CycleLoanManagementPageState._toInt(row['capital_prete']).toDouble();
      final repaid =
          _CycleLoanManagementPageState._toInt(
            row['remboursements'],
          ).toDouble();
      final centerX = chart.left + step * (index + 0.5);
      final loanHeight = loaned / maxValue * (chart.height - 4);
      final repaidHeight = repaid / maxValue * (chart.height - 4);
      canvas.drawRect(
        Rect.fromLTWH(
          centerX - barWidth - 1,
          chart.bottom - loanHeight,
          barWidth,
          loanHeight,
        ),
        Paint()..color = Colors.blue,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          centerX + 1,
          chart.bottom - repaidHeight,
          barWidth,
          repaidHeight,
        ),
        Paint()..color = Colors.green,
      );
      final month = row['mois']?.toString() ?? '';
      final text = TextPainter(
        text: TextSpan(
          text: month.length >= 7 ? month.substring(5) : month,
          style: const TextStyle(fontSize: 10, color: Colors.black54),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(centerX - text.width / 2, chart.bottom + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyChartPainter oldDelegate) =>
      oldDelegate.rows != rows;
}
