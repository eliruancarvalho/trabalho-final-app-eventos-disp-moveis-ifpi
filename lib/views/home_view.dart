import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/evento_controller.dart';
import '../controllers/map_controller.dart';
import '../models/evento_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'evento_form_view.dart';
import 'map_view.dart';

/// Tela principal após autenticação, com navegação limpa entre:
/// - Lista de eventos (Firestore em tempo real + busca + CRUD)
/// - Mapa interativo (Google Maps + busca de endereços + rotas)
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _abaAtual = 0;

  Future<void> _confirmarLogout() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text('Deseja encerrar sua sessão neste dispositivo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await context.read<AuthController>().sair();
    }
  }

  void _abrirEventoNoMapa(EventoModel evento) {
    context.read<MapController>().selecionarEvento(evento);
    setState(() => _abaAtual = 1);
  }

  Future<void> _confirmarExclusao(EventoModel evento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir evento'),
        content: Text('Deseja realmente excluir "${evento.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      final eventoController = context.read<EventoController>();
      final sucesso = await eventoController.excluirEvento(evento.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sucesso
                ? 'Evento excluído.'
                : (eventoController.mensagemErro ?? 'Erro ao excluir evento.'),
          ),
          backgroundColor: sucesso
              ? AppTheme.secondaryColor
              : AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthController>().usuarioLogado;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_abaAtual == 0 ? 'Eventos' : 'Mapa de Eventos'),
            if (usuario != null)
              Text(
                'Olá, ${usuario.nome}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                  color: AppTheme.textSecondary,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sair da conta',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _confirmarLogout,
          ),
        ],
      ),
      body: IndexedStack(
        index: _abaAtual,
        children: [
          _EventosListTab(
            uidUsuario: usuario?.uid,
            onAbrirNoMapa: _abrirEventoNoMapa,
            onEditar: (evento) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EventoFormView(eventoParaEditar: evento),
                ),
              );
            },
            onExcluir: _confirmarExclusao,
          ),
          const MapView(),
        ],
      ),
      floatingActionButton: _abaAtual == 0
          ? FloatingActionButton.extended(
              heroTag: 'btn_novo_evento',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EventoFormView(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Novo evento'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _abaAtual,
        onDestinationSelected: (indice) => setState(() => _abaAtual = indice),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event_rounded),
            label: 'Eventos',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Mapa',
          ),
        ],
      ),
    );
  }
}

class _EventosListTab extends StatelessWidget {
  final String? uidUsuario;
  final ValueChanged<EventoModel> onAbrirNoMapa;
  final ValueChanged<EventoModel> onEditar;
  final ValueChanged<EventoModel> onExcluir;

  const _EventosListTab({
    required this.uidUsuario,
    required this.onAbrirNoMapa,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final eventoController = context.watch<EventoController>();
    final eventos = eventoController.eventosFiltrados;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            key: const Key('events_search_field'),
            onChanged: eventoController.atualizarBusca,
            decoration: const InputDecoration(
              hintText: 'Filtrar eventos por nome ou endereço...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              if (eventoController.carregando) {
                return const Center(child: CircularProgressIndicator());
              }

              if (eventoController.mensagemErro != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      eventoController.mensagemErro!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.errorColor),
                    ),
                  ),
                );
              }

              if (eventos.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_busy_outlined,
                          size: 56,
                          color: AppTheme.textSecondary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Nenhum evento encontrado',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Toque em "Novo evento" para cadastrar o primeiro.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: eventos.length,
                itemBuilder: (context, index) {
                  final evento = eventos[index];
                  final podeEditar = eventoController.podeGerenciarEvento(
                    evento,
                    uidUsuario,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EventoCard(
                      evento: evento,
                      podeEditar: podeEditar,
                      onAbrirNoMapa: () => onAbrirNoMapa(evento),
                      onEditar: () => onEditar(evento),
                      onExcluir: () => onExcluir(evento),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EventoCard extends StatelessWidget {
  final EventoModel evento;
  final bool podeEditar;
  final VoidCallback onAbrirNoMapa;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const _EventoCard({
    required this.evento,
    required this.podeEditar,
    required this.onAbrirNoMapa,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evento.titulo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: AppTheme.primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            Formatters.formatarDataHora(evento.dataHora),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (podeEditar) ...[
                  IconButton(
                    tooltip: 'Editar evento',
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: onEditar,
                  ),
                  IconButton(
                    tooltip: 'Excluir evento',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppTheme.errorColor,
                    ),
                    onPressed: onExcluir,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              evento.descricao,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    evento.endereco,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Por ${evento.criadorNome}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onAbrirNoMapa,
                  icon: const Icon(Icons.directions_outlined, size: 18),
                  label: const Text('Ver no mapa'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
