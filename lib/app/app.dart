import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lifi/app/theme.dart';
import 'package:lifi/blocs/connection/connection_bloc.dart';
import 'package:lifi/blocs/chat/chat_bloc.dart';
import 'package:lifi/core/services/communication_service.dart';
import 'package:lifi/services/serial_service.dart';
import 'package:lifi/screens/home/home_shell.dart';

class LifiApp extends StatefulWidget {
  final CommunicationService? communicationService;

  const LifiApp({super.key, this.communicationService});

  @override
  State<LifiApp> createState() => _LifiAppState();
}

class _LifiAppState extends State<LifiApp> {
  late final SerialService _serialService;

  @override
  void initState() {
    super.initState();
    _serialService = SerialService();
  }

  @override
  void dispose() {
    _serialService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ConnectionBloc>(
          create: (_) => ConnectionBloc(serialService: _serialService),
        ),
        BlocProvider<ChatBloc>(
          create: (_) => ChatBloc(serialService: _serialService),
        ),
      ],
      child: MaterialApp(
        title: 'LiFi Smart Link',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const HomeShell(),
      ),
    );
  }
}
