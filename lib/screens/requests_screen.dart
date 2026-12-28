import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/talent_request.dart';
import 'package:talents_local/screens/edit_request_screen.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/moderation.dart';
import 'package:talents_local/widgets/publish_gate.dart';
import 'package:talents_local/widgets/report.dart';
import 'package:talents_local/widgets/showcase.dart';

/// « Je cherche… » : les besoins publiés par les clients.
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  late final _service = context.read<ProfileService>();
  late final _auth = context.read<AuthService>();
  late Stream<List<TalentRequest>> _requests;
  String? _country;
  String? _category;
  bool _started = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final country = context.watch<Zone>().country;
    if (_started && country == _country) return;
    _started = true;
    _country = country;
    _load();
  }

  void _load() => _requests = _service.requests(country: _country);

  Future<void> _pickCountry() async {
    final code = await pickCountry(context, world: true);
    if (code == null || !mounted) return;
    context.read<Zone>().chooseCountry(code.isEmpty ? null : code);
  }

  /// Une seule demande par compte : la publier, ou modifier la précédente.
  Future<void> _write() async {
    if (_auth.currentUser == null &&
        !await confirm(
            context,
            context.tr('Publier ma demande'),
            context.tr('Pour éviter les fausses demandes, connectez-vous avec '
                'un compte Google. Votre adresse e-mail ne sera pas affichée.'),
            action: context.tr('Continuer avec Google'))) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      if (_auth.currentUser == null && !await _auth.signInWithGoogle()) return;
      if (!mounted || !await readyToPublish(context)) return;
      final uid = _auth.currentUser!.uid;
      final current = await _service.myRequest(uid);
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => EditRequestScreen(uid, current: current)));
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, context.tr(authErrorMessage(e)));
    } catch (e) {
      debugPrint('Demande impossible : $e');
      if (mounted) {
        showMessage(context, context.tr('Une erreur est survenue. Réessayez.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: const MenuButton(),
          title: Text(context.tr('Je cherche')),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _busy ? null : _write,
          icon: const Icon(Icons.edit_outlined),
          label: Text(context.tr('Publier ma demande')),
        ),
        body: StreamBuilder<List<TalentRequest>>(
          stream: _requests,
          builder: (context, snapshot) => ListView(
            // Le bouton flottant ne cache pas la dernière demande.
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ActionChip(
                    avatar: const Icon(Icons.public),
                    label: Text(_country == null
                        ? context.tr('Monde entier')
                        : context.countryName(_country!)),
                    onPressed: _pickCountry,
                  ),
                ),
              ),
              CategoryBar(
                selected: _category,
                onSelected: (category) => setState(() => _category = category),
              ),
              ..._results(snapshot),
            ],
          ),
        ),
      );

  List<Widget> _results(AsyncSnapshot<List<TalentRequest>> snapshot) {
    if (snapshot.hasError) {
      debugPrint('Demandes illisibles : ${snapshot.error}');
      return [
        EmptyState(
          icon: Icons.cloud_off_outlined,
          text: context.tr('Impossible de charger les demandes.'),
          action: FilledButton(
            onPressed: () => setState(_load),
            child: Text(context.tr('Réessayer')),
          ),
        ),
      ];
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [
        Padding(
          padding: EdgeInsets.all(48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final blocked = context.watch<Blocked>();
    final requests = [
      for (final request in snapshot.data!)
        if (!blocked.contains(request.uid) &&
            (_category == null || request.category == _category))
          request
    ];
    if (requests.isEmpty) {
      return [
        EmptyState(
          icon: Icons.person_search_outlined,
          text: context.tr('Aucune demande pour le moment.\n'
              'Publiez la vôtre : les talents vous contacteront.'),
          action: _country == null
              ? null
              : TextButton(
                  onPressed: () => context.read<Zone>().chooseCountry(null),
                  child: Text(context.tr('Voir dans le monde entier')),
                ),
        ),
      ];
    }
    return [
      for (final request in requests)
        Padding(
          key: ValueKey(request.uid),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: RequestCard(request, onEdit: _busy ? null : _write),
        ),
    ];
  }
}

/// Une demande signalée, vue par l'administrateur.
class RequestScreen extends StatefulWidget {
  const RequestScreen(this.uid, {super.key});
  final String uid;

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  late final _request = context.read<ProfileService>().request(widget.uid);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Demande « Je cherche »'))),
        body: StreamBuilder<TalentRequest?>(
          stream: _request,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return EmptyState(
                icon: Icons.cloud_off_outlined,
                text: context.tr('Impossible de charger les demandes.'),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return snapshot.data == null
                ? EmptyState(
                    icon: Icons.done_all,
                    text: context.tr('Cette demande n\'existe plus.'),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [RequestCard(snapshot.data!)],
                  );
          },
        ),
      );
}

class RequestCard extends StatelessWidget {
  const RequestCard(this.request, {super.key, this.onEdit});
  final TalentRequest request;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.read<AuthService>();
    final mine = auth.currentUser?.uid == request.uid;
    final place = {
      request.city,
      context.regionName(request.country, request.province),
      if (request.country != context.watch<Zone>().country)
        context.countryName(request.country),
    }.join(', ');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(context.tr(request.category),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.primary)),
              ),
              if (auth.isAdmin && !mine)
                _adminMenu(context)
              else if (!mine)
                IconButton(
                  tooltip: context.tr('Signaler cette demande'),
                  icon: const Icon(Icons.flag_outlined, size: 20),
                  onPressed: () =>
                      reportContent(context, request.uid, request: true),
                )
              else
                const SizedBox(height: 48),
            ]),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(request.text,
                      textDirection: directionOf(request.text),
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('${request.name} · $place',
                      style: theme.textTheme.bodyMedium),
                  Text(
                      context.tr(
                          'Publié {}', [shortDate(context, request.createdAt)]),
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 12),
                  if (mine)
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(context.tr('Modifier ma demande')),
                    )
                  else
                    ContactButtons(
                      whatsapp: request.whatsapp,
                      phone: request.phone,
                      message: context.tr(
                          'Bonjour, je réponds à votre demande sur Talents Locaux : « {} »',
                          [request.text]),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _adminMenu(BuildContext context) => PopupMenuButton<VoidCallback>(
        tooltip: context.tr('Plus d\'options'),
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: () => moderate(context,
                title: context.tr('Supprimer cette demande ?'),
                action: (admin) => context
                    .read<ModerationService>()
                    .deleteRequest(admin, request)),
            child: Text(context.tr('Supprimer la demande')),
          ),
          PopupMenuItem(
            value: () => sanctionAccount(
                context, request.uid, request.name, SanctionStatus.banned),
            child: Text(context.tr('Bannir')),
          ),
        ],
      );
}
