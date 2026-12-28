import 'package:filmcase/features/support/domain/entities/support_ticket_thread.dart';
import 'package:filmcase/features/support/domain/entities/ticket_message.dart';
import 'package:filmcase/features/support/domain/repository/support_repository.dart';
import 'package:filmcase/features/support/domain/usecases/load_ticket_thread_usecase.dart';
import 'package:filmcase/features/support/domain/usecases/send_ticket_message_usecase.dart';
import 'package:filmcase/features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSupportRepository extends Mock implements SupportRepository {}

const _openThread = SupportTicketThread(
  id: 7,
  subject: 'پخش',
  categoryLabel: 'مشکل پخش',
  statusLabel: 'باز',
  status: 'open',
  messages: [
    TicketMessage(body: 'سلام', isAdmin: false, createdAt: '2026-12-28T08:00:00Z'),
  ],
);

void main() {
  late MockSupportRepository repository;
  late TicketThreadCubit cubit;

  setUp(() {
    repository = MockSupportRepository();
    cubit = TicketThreadCubit(
      LoadTicketThreadUseCase(repository),
      SendTicketMessageUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('open loads the ticket and its messages', () async {
    when(() => repository.loadTicket(7)).thenAnswer((_) async => _openThread);

    cubit.open(7);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.ticket, _openThread);
    expect(cubit.state.ticket!.messages, hasLength(1));
  });

  test('sending a message updates the thread', () async {
    final updated = SupportTicketThread(
      id: _openThread.id,
      subject: _openThread.subject,
      categoryLabel: _openThread.categoryLabel,
      statusLabel: _openThread.statusLabel,
      status: _openThread.status,
      messages: [
        ..._openThread.messages,
        const TicketMessage(body: 'پاسخ من', isAdmin: false, createdAt: '2026-12-28T08:05:00Z'),
      ],
    );
    when(() => repository.loadTicket(7)).thenAnswer((_) async => _openThread);
    when(() => repository.sendMessage(7, 'پاسخ من')).thenAnswer((_) async => updated);

    cubit.open(7);
    await Future<void>.delayed(Duration.zero);
    final ok = await cubit.send('  پاسخ من  ');

    expect(ok, isTrue);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.ticket!.messages, hasLength(2));
  });

  test('failed send keeps the previous thread and shows an error', () async {
    when(() => repository.loadTicket(7)).thenAnswer((_) async => _openThread);
    when(() => repository.sendMessage(7, 'پاسخ من')).thenThrow(Exception('ارسال پاسخ ناموفق بود'));

    cubit.open(7);
    await Future<void>.delayed(Duration.zero);
    final ok = await cubit.send('پاسخ من');

    expect(ok, isFalse);
    expect(cubit.state.sending, isFalse);
    expect(cubit.state.ticket, _openThread);
    expect(cubit.state.error, 'ارسال پاسخ ناموفق بود');
  });
}
