import 'lemonslice/lemonslice.dart';

/// Example data: replace these with your own characters. The call uses `id`, `imageUrl` and
/// `suggestions`. `name` is only shown on the placeholder screens.
class Character {
  const Character({required this.id, required this.name, required this.imageUrl, required this.suggestions});

  /// Sent to your backend as `?character=` on the start-call URL. The backend picks the voice
  /// and the personality from it: those are never set in the app.
  final String id;
  final String name;

  /// Public https portrait. Shown in the list and the chat, and her video is made from it.
  final String imageUrl;

  /// Pills over a Roleplay call. See "Suggestion pills" in `lib/lemonslice/README.md`.
  final List<Suggestion> suggestions;
}

const _images = 'https://6ammc3n5zzf5ljnz.public.blob.vercel-storage.com';

/// Each leaves once tapped, or after five visitor messages.
const List<Suggestion> _actions = [
  Suggestion('Hug your pet cat.', turns: 5),
  Suggestion('Give me a flower.', turns: 5),
  Suggestion('Show me a dance move.', turns: 5),
];

const List<Character> characters = [
  Character(
    id: 'ember',
    name: 'Ember',
    imageUrl: '$_images/inf2-image-uploads/image-wxWOZ0saBK2OfVUft6XJ5cn5tz2cAg.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'mina',
    name: 'Mina',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu1.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'damian',
    name: 'Damian',
    imageUrl: '$_images/inf2-image-uploads/image-Gb6KCZu2VBoSgxIAy276wwbzOolUcQ.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'alice',
    name: 'Alice',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu3.png',
    suggestions: _actions,
  ),
  Character(
    id: 'sofia',
    name: 'Sofia',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu4.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'hana',
    name: 'Hana',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu5.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'naomi',
    name: 'Naomi',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu6.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'yuki',
    name: 'Yuki',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu7.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'mei',
    name: 'Mei',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu8.png',
    suggestions: _actions,
  ),
  Character(
    id: 'mira',
    name: 'Mira',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu9.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'ren',
    name: 'Ren',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu11.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'eden',
    name: 'Eden',
    imageUrl: '$_images/inf2-image-uploads/kubu-selected/kubu12_v2.jpg',
    suggestions: _actions,
  ),
  Character(
    id: 'nico',
    name: 'Nico',
    imageUrl: '$_images/inf2-image-uploads/image-z8UsuJOfse2WEr6v6RapN3R4HnLWNd.jpg',
    suggestions: _actions,
  ),
];
