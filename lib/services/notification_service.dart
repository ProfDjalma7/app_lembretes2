// ignore_for_file: avoid_print

import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../models/reminder_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Inicializar timezone
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));

      if (Platform.isAndroid) {
        // Configurações Android
        const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
        
        const initSettings = InitializationSettings(
          android: androidSettings,
        );

        await _notifications.initialize(initSettings);

        // Criar canal de notificação no Android
        const androidChannel = AndroidNotificationChannel(
          'reminders_channel',
          'Lembretes',
          description: 'Canal para notificações de lembretes',
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        );

        await _notifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(androidChannel);
        
        _isInitialized = true;
      } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        // Para desktop, apenas marcar como inicializado
        // Notificações não são totalmente suportadas no Windows via este plugin
        _isInitialized = true;
        print('Notificações no Windows têm suporte limitado');
      }
    } catch (e) {
      print('Erro ao inicializar notificações: $e');
      // Marcar como inicializado mesmo com erro para evitar crashes
      _isInitialized = true;
    }
  }

  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      try {
        // Verificar versão do Android
        final status = await Permission.notification.status;
        
        if (status.isDenied) {
          final result = await Permission.notification.request();
          if (!result.isGranted) return false;
        }

        // Permissão para alarmes exatos (Android 12+)
        if (await Permission.scheduleExactAlarm.isDenied) {
          await Permission.scheduleExactAlarm.request();
        }

        return true;
      } catch (e) {
        print('Erro ao solicitar permissões: $e');
        return false;
      }
    }
    return true;
  }

  Future<void> scheduleNotification(Reminder reminder) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (reminder.id == null) return;

    final now = DateTime.now();
    
    // Se a data já passou, não agendar
    if (reminder.dateTime.isBefore(now)) {
      print('Lembrete com data no passado, não será agendado');
      return;
    }

    try {
      if (Platform.isAndroid) {
        // Android: agendar notificação
        await _notifications.zonedSchedule(
          reminder.id!,
          reminder.title,
          reminder.description,
          tz.TZDateTime.from(reminder.dateTime, tz.local),
          NotificationDetails(
            android: AndroidNotificationDetails(
              'reminders_channel',
              'Lembretes',
              channelDescription: 'Canal para notificações de lembretes',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
              color: reminder.getColor(),
              category: AndroidNotificationCategory.reminder,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          // uiLocalNotificationDateInterpretation:
          //    UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null, // adicione se quiser repetição programada

        );
        print('Notificação agendada com sucesso para ${reminder.dateTime}');
      } else {
        // Windows/Desktop: apenas log (sem suporte completo)
        print('Lembrete salvo. Notificações agendadas não são suportadas no Windows.');
        print('O lembrete aparecerá na lista, mas não enviará notificação automática.');
      }
    } catch (e) {
      print('Erro ao agendar notificação: $e');
      // Não propagar o erro para não quebrar o fluxo
    }
  }

  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) return;

    try {
      if (Platform.isAndroid) {
        await _notifications.cancel(id);
        print('Notificação $id cancelada');
      }
    } catch (e) {
      print('Erro ao cancelar notificação: $e');
      // Não propagar o erro
    }
  }

  Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;

    try {
      if (Platform.isAndroid) {
        await _notifications.cancelAll();
        print('Todas as notificações canceladas');
      }
    } catch (e) {
      print('Erro ao cancelar todas as notificações: $e');
    }
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_isInitialized || !Platform.isAndroid) {
      return [];
    }

    try {
      return await _notifications.pendingNotificationRequests();
    } catch (e) {
      print('Erro ao obter notificações pendentes: $e');
      return [];
    }
  }
}