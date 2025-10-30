// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/reminder_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import 'add_edit_screen.dart';

// Enum para filtro de lembretes
enum ReminderFilter { todos, ativos, inativos }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _dbService = DatabaseService();
  final NotificationService _notificationService = NotificationService();
  List<Reminder> _reminders = [];
  bool _isLoading = true;

  // Variável para filtro atual
  ReminderFilter _currentFilter = ReminderFilter.todos;

  List<Reminder> get _filteredReminders {
    final now = DateTime.now();
    
    switch (_currentFilter) {
      case ReminderFilter.todos:
        return _reminders;
      case ReminderFilter.ativos:
        return _reminders.where((r) => r.dateTime.isAfter(now)).toList();
      case ReminderFilter.inativos:
        return _reminders.where((r) => r.dateTime.isBefore(now)).toList();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  Future<void> _loadReminders() async {
    try {
      setState(() => _isLoading = true);
      final reminders = await _dbService.getReminders();
      if (mounted) {
        setState(() {
          _reminders = reminders;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar lembretes: $e')),
        );
      }
    }
  }

  Future<void> _deleteReminder(Reminder reminder) async {
    if (reminder.id == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro: ID do lembrete inválido'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      // Primeiro cancela a notificação (se houver)
      try {
        await _notificationService.cancelNotification(reminder.id!);
      } catch (e) {
        print('Aviso ao cancelar notificação: $e');
        // Continua mesmo se falhar ao cancelar notificação
      }

      // Depois deleta do banco de dados
      await _dbService.deleteReminder(reminder.id!);
      
      // Recarrega a lista
      await _loadReminders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lembrete excluído com sucesso'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Erro ao excluir lembrete: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao excluir lembrete: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _showDeleteDialog(Reminder reminder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar exclusão'),
        content: Text('Deseja realmente excluir o lembrete "${reminder.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteReminder(reminder);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToAddEdit([Reminder? reminder]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditScreen(reminder: reminder),
      ),
    );

    if (result == true) {
      await _loadReminders();
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final reminderDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String dateStr;
    if (reminderDate == today) {
      dateStr = 'Hoje';
    } else if (reminderDate == tomorrow) {
      dateStr = 'Amanhã';
    } else {
      dateStr = DateFormat('dd/MM/yyyy', 'pt_BR').format(dateTime);
    }

    final timeStr = DateFormat('HH:mm', 'pt_BR').format(dateTime);
    return '$dateStr às $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Lembretes'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          // Botão de filtro
          PopupMenuButton<ReminderFilter>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filtrar lembretes',
            onSelected: (ReminderFilter filter) {
              setState(() {
                _currentFilter = filter;
              });
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: ReminderFilter.todos,
                child: Row(
                  children: [
                    Icon(
                      Icons.all_inclusive,
                      color: _currentFilter == ReminderFilter.todos 
                          ? Colors.teal 
                          : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Todos',
                      style: TextStyle(
                        fontWeight: _currentFilter == ReminderFilter.todos
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _currentFilter == ReminderFilter.todos
                            ? Colors.teal
                            : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: ReminderFilter.ativos,
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active,
                      color: _currentFilter == ReminderFilter.ativos 
                          ? Colors.green 
                          : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Ativos',
                      style: TextStyle(
                        fontWeight: _currentFilter == ReminderFilter.ativos
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _currentFilter == ReminderFilter.ativos
                            ? Colors.green
                            : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: ReminderFilter.inativos,
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_off,
                      color: _currentFilter == ReminderFilter.inativos 
                          ? Colors.orange 
                          : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Inativos',
                      style: TextStyle(
                        fontWeight: _currentFilter == ReminderFilter.inativos
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _currentFilter == ReminderFilter.inativos
                            ? Colors.orange
                            : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Chip indicador do filtro atual
          if (_currentFilter != ReminderFilter.todos)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.teal.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Icon(
                    _currentFilter == ReminderFilter.ativos
                        ? Icons.notifications_active
                        : Icons.notifications_off,
                    size: 18,
                    color: _currentFilter == ReminderFilter.ativos
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Mostrando apenas lembretes ${_currentFilter == ReminderFilter.ativos ? "ativos" : "inativos"}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _currentFilter = ReminderFilter.todos;
                      });
                    },
                    icon: const Icon(Icons.clear, size: 16),
                    label: const Text('Limpar'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ],
              ),
            ),
          // Conteúdo principal
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _reminders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.notifications_none,
                              size: 80,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Nenhum lembrete cadastrado',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Toque no + para adicionar',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filteredReminders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _currentFilter == ReminderFilter.ativos
                                      ? Icons.notifications_active
                                      : Icons.notifications_off,
                                  size: 80,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _currentFilter == ReminderFilter.ativos
                                      ? 'Nenhum lembrete ativo'
                                      : 'Nenhum lembrete inativo',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Altere o filtro para ver outros lembretes',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _filteredReminders.length,
                            itemBuilder: (context, index) {
                              final reminder = _filteredReminders[index];
                              final isPast = reminder.dateTime.isBefore(DateTime.now());

                              return Dismissible(
                                key: Key(reminder.id.toString()),
                                background: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  child: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                direction: DismissDirection.endToStart,
                                confirmDismiss: (direction) async {
                                  _showDeleteDialog(reminder);
                                  return false;
                                },
                                child: Card(
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: InkWell(
                                    onTap: () => _navigateToAddEdit(reminder),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border(
                                          left: BorderSide(
                                            color: reminder.getColor(),
                                            width: 6,
                                          ),
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    reminder.title,
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.bold,
                                                      decoration: isPast
                                                          ? TextDecoration.lineThrough
                                                          : null,
                                                      color: isPast
                                                          ? Colors.grey
                                                          : Colors.black87,
                                                    ),
                                                  ),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.delete_outline),
                                                  color: Colors.red,
                                                  onPressed: () =>
                                                      _showDeleteDialog(reminder),
                                                ),
                                              ],
                                            ),
                                            if (reminder.description.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                reminder.description,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: isPast
                                                      ? Colors.grey
                                                      : Colors.black54,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.access_time,
                                                  size: 16,
                                                  color: isPast
                                                      ? Colors.grey
                                                      : Colors.teal,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  _formatDateTime(reminder.dateTime),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: isPast
                                                        ? Colors.grey
                                                        : Colors.teal,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: reminder
                                                        .getColor()
                                                        .withValues(alpha:0.2),
                                                    borderRadius:
                                                        BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    reminder.category,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: reminder.getColor(),
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEdit(),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}