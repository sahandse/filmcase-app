import 'package:filmcase/features/support/domain/repository/support_repository.dart';
import 'package:filmcase/features/support/domain/usecases/create_support_ticket_usecase.dart';
import 'package:filmcase/features/support/presentation/pages/new_ticket/controller/cubit/new_ticket_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSupportRepository extends Mock implements SupportRepository {}

void main() {
  late MockSupportRepository repository;
  late NewTicketCubit cubit;

  setUp(() {
    repository = MockSupportRepository();
    cubit = NewTicketCubit(CreateSupportTicketUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('short subject or message is rejected before calling the API', () async {
    cubit.configure(loggedIn: false);

    expect(await cubit.submit(subject: 'ab', message: 'متن کامل'), isFalse);
    expect(cubit.state.error, 'موضوع را کامل‌تر بنویسید');

    expect(await cubit.submit(subject: 'موضوع کامل', message: 'کم'), isFalse);
    expect(cubit.state.error, 'متن پیام را کامل‌تر بنویسید');
    verifyNever(() => repository.createTicket(
          category: any(named: 'category'),
          subject: any(named: 'subject'),
          message: any(named: 'message'),
          contact: any(named: 'contact'),
        ));
  });

  test('guest contact is sent only when provided and not logged in', () async {
    when(() => repository.createTicket(
          category: any(named: 'category'),
          subject: any(named: 'subject'),
          message: any(named: 'message'),
          contact: any(named: 'contact'),
        )).thenAnswer((_) async {});
    cubit.configure(loggedIn: false);
    cubit.setCategory('payment');

    final ok = await cubit.submit(
      subject: '  پرداخت  ',
      message: '  مشکل پرداخت دارم  ',
      contact: '  user@example.test ',
    );

    expect(ok, isTrue);
    expect(cubit.state.busy, isFalse);
    verify(() => repository.createTicket(
          category: 'payment',
          subject: 'پرداخت',
          message: 'مشکل پرداخت دارم',
          contact: 'user@example.test',
        )).called(1);
  });

  test('logged in user does not send contact and sees API error message', () async {
    when(() => repository.createTicket(
          category: any(named: 'category'),
          subject: any(named: 'subject'),
          message: any(named: 'message'),
          contact: any(named: 'contact'),
        )).thenThrow(Exception('ارسال تیکت ناموفق بود'));
    cubit.configure(loggedIn: true);

    final ok = await cubit.submit(subject: 'موضوع کامل', message: 'متن کامل پیام', contact: 'x@y.z');

    expect(ok, isFalse);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.error, 'ارسال تیکت ناموفق بود');
    verify(() => repository.createTicket(
          category: 'general',
          subject: 'موضوع کامل',
          message: 'متن کامل پیام',
          contact: null,
        )).called(1);
  });
}
