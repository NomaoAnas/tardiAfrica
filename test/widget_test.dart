// Test de fumée du mode démo : l'app démarre et le compte de test se connecte.
import 'package:flutter_test/flutter_test.dart';
import 'package:tardiafrica/core/demo/demo_mode.dart';
import 'package:tardiafrica/core/demo/demo_repositories.dart';
import 'package:tardiafrica/core/demo/demo_store.dart';

void main() {
  test('le compte de démo se connecte et voit des voyages', () async {
    final auth = DemoAuthRepository();
    final signIn = await auth.signIn(email: kDemoEmail, password: kDemoPassword);
    expect(signIn.isRight(), isTrue);

    final trips = await DemoTripRepository().getAvailableTrips();
    final list = trips.getOrElse((_) => []);
    expect(list, isNotEmpty);
    expect(list.every((t) => t.ownerId != DemoStore.instance.currentUserId), isTrue);
  });

  test('un mauvais mot de passe est refusé', () async {
    final result = await DemoAuthRepository().signIn(email: kDemoEmail, password: 'faux');
    expect(result.isLeft(), isTrue);
  });

  test('inscription puis code OTP de démo', () async {
    final auth = DemoAuthRepository();
    final id = (await auth.signUp(fullName: 'Test', email: 'test@exemple.com', password: 'secret12'))
        .getOrElse((_) => '');
    expect(id, isNotEmpty);
    expect((await auth.verifyOtp(userId: id, secret: '000000')).isLeft(), isTrue);
    expect((await auth.verifyOtp(userId: id, secret: kDemoOtp)).isRight(), isTrue);
  });

  test('un message reçoit une réponse automatique', () async {
    final chat = DemoChatRepository();
    final replies = chat.watchMessages('conv-kofi');
    await chat.sendMessage(conversationId: 'conv-kofi', senderId: 'demo-aminata', content: 'Salut');
    final reply = await replies.first.timeout(const Duration(seconds: 3));
    expect(reply.senderId, 'demo-kofi');
  });
}
