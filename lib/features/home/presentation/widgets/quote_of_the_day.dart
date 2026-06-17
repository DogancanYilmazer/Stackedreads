import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../shared/widgets/glass_panel.dart';

class QuoteOfTheDay extends StatelessWidget {
  const QuoteOfTheDay({super.key});

  static const _quotesEn = [
    ('A reader lives a thousand lives before he dies.', 'George R.R. Martin'),
    ('So many books, so little time.', 'Frank Zappa'),
    ('A room without books is like a body without a soul.', 'Marcus Tullius Cicero'),
    ('The person who deserves most pity is a lonesome one on a rainy day who doesn\'t know how to read.', 'Benjamin Franklin'),
    ('Reading is to the mind what exercise is to the body.', 'Joseph Addison'),
    ('Books are a uniquely portable magic.', 'Stephen King'),
    ('There is no friend as loyal as a book.', 'Ernest Hemingway'),
    ('One must always be careful of books, and what is inside them, for words have the power to change us.', 'Cassandra Clare'),
    ('I cannot live without books.', 'Thomas Jefferson'),
    ('A book is a dream that you hold in your hand.', 'Neil Gaiman'),
    ('Reading brings us unknown friends.', 'Honoré de Balzac'),
    ('That is part of the beauty of all literature. You discover that your longings are universal longings, that you\'re not lonely and isolated from anyone. You belong.', 'F. Scott Fitzgerald'),
  ];

  static const _quotesTr = [
    ('Bir okuyucu ölmeden önce binlerce hayat yaşar.', 'George R.R. Martin'),
    ('O kadar çok kitap var ki, o kadar az zaman.', 'Frank Zappa'),
    ('Kitapsız bir oda, ruhsuz bir bedene benzer.', 'Marcus Tullius Cicero'),
    ('Okumayı bilmeyen yağmurlu bir günde yalnız kalan kişi, en çok acınası olandır.', 'Benjamin Franklin'),
    ('Okumak, zihin için egzersizin bedene olduğu şeydir.', 'Joseph Addison'),
    ('Kitaplar eşsiz bir taşınabilir büyüdür.', 'Stephen King'),
    ('Bir kitap kadar sadık bir dost yoktur.', 'Ernest Hemingway'),
    ('Kitaplara ve içindekilere her zaman dikkatli olunmalıdır, çünkü sözlerin bizi değiştirme gücü vardır.', 'Cassandra Clare'),
    ('Kitapsız yaşayamam.', 'Thomas Jefferson'),
    ('Kitap, elinde tuttuğun bir rüyadır.', 'Neil Gaiman'),
    ('Okumak, bize bilmediğimiz dostları getirir.', 'Honoré de Balzac'),
    ('Edebiyatın güzelliğinin bir parçası da budur. Özlemlerinin evrensel özlemler olduğunu, yalnız ve izole olmadığını keşfedersin. Bir yere aitsindir.', 'F. Scott Fitzgerald'),
  ];

  (String, String) _quoteForToday(String locale) {
    final quotes = locale == 'tr' ? _quotesTr : _quotesEn;
    final now = DateTime.now();
    final dayIndex = now.year * 366 + now.month * 31 + now.day;
    return quotes[dayIndex % quotes.length];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (quote, author) = _quoteForToday(s.localeCode);

    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote_rounded, color: scheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                s.t('quoteOfTheDay'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"$quote"',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '— $author',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
