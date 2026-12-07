import 'models.dart';

/// Demo content until the backend exists: one Beginner book with 12 units.
/// Each row: term, translation, transcription, part of speech, example,
/// example translation — the same columns a center will import from Excel.
const _n = 'существительное';
const _v = 'глагол';
const _adj = 'прилагательное';
const _int = 'междометие';

Unit _unit(int number, String title, List<List<String>> rows) {
  return Unit(
    number: number,
    title: title,
    words: [
      for (final r in rows)
        Word(
          id: 'u$number-${r[0]}',
          term: r[0],
          translation: r[1],
          transcription: r[2],
          partOfSpeech: r[3],
          example: r[4],
          exampleTranslation: r[5],
        ),
    ],
  );
}

const demoStudent = Student(firstName: 'Мадина', lastName: 'Саидова');

final demoCourse = Course(
  level: 'Beginner',
  title: 'English for everyday life',
  units: [
    _unit(1, 'Hello!', [
      ['hello', 'привет', '/həˈləʊ/', _int, "Hello, I'm Anna.", 'Привет, я Анна.'],
      ['name', 'имя', '/neɪm/', _n, 'My name is Tom.', 'Меня зовут Том.'],
      ['friend', 'друг', '/frend/', _n, 'She is my friend.', 'Она мой друг.'],
      ['teacher', 'учитель', '/ˈtiːtʃə/', _n, 'Our teacher is kind.', 'Наш учитель добрый.'],
      ['student', 'студент', '/ˈstjuːdənt/', _n, 'I am a student.', 'Я студент.'],
      ['country', 'страна', '/ˈkʌntri/', _n, 'What country are you from?', 'Из какой ты страны?'],
      ['city', 'город', '/ˈsɪti/', _n, 'I live in a big city.', 'Я живу в большом городе.'],
      ['goodbye', 'до свидания', '/ˌɡʊdˈbaɪ/', _int, 'Goodbye, see you tomorrow.', 'До свидания, увидимся завтра.'],
    ]),
    _unit(2, 'My family', [
      ['mother', 'мама', '/ˈmʌðə/', _n, 'My mother is a doctor.', 'Моя мама врач.'],
      ['father', 'папа', '/ˈfɑːðə/', _n, 'My father likes football.', 'Мой папа любит футбол.'],
      ['sister', 'сестра', '/ˈsɪstə/', _n, 'I have one sister.', 'У меня одна сестра.'],
      ['brother', 'брат', '/ˈbrʌðə/', _n, 'My brother is ten.', 'Моему брату десять лет.'],
      ['parents', 'родители', '/ˈpeərənts/', _n, 'My parents are at home.', 'Мои родители дома.'],
      ['grandmother', 'бабушка', '/ˈɡrænmʌðə/', _n, 'My grandmother makes tea.', 'Бабушка заваривает чай.'],
      ['son', 'сын', '/sʌn/', _n, 'Their son is a student.', 'Их сын студент.'],
      ['daughter', 'дочь', '/ˈdɔːtə/', _n, 'She has a daughter.', 'У неё есть дочь.'],
    ]),
    _unit(3, 'My home', [
      ['house', 'дом', '/haʊs/', _n, 'This is my house.', 'Это мой дом.'],
      ['room', 'комната', '/ruːm/', _n, 'My room is small.', 'Моя комната маленькая.'],
      ['kitchen', 'кухня', '/ˈkɪtʃɪn/', _n, 'We eat in the kitchen.', 'Мы едим на кухне.'],
      ['window', 'окно', '/ˈwɪndəʊ/', _n, 'Open the window, please.', 'Открой окно, пожалуйста.'],
      ['door', 'дверь', '/dɔː/', _n, 'Close the door.', 'Закрой дверь.'],
      ['bed', 'кровать', '/bed/', _n, 'The bed is near the window.', 'Кровать стоит у окна.'],
      ['table', 'стол', '/ˈteɪbl/', _n, 'The book is on the table.', 'Книга на столе.'],
      ['chair', 'стул', '/tʃeə/', _n, 'Sit on the chair.', 'Садись на стул.'],
    ]),
    _unit(4, 'My day', [
      ['car', 'машина', '/kɑːr/', _n, 'This is a car.', 'Это машина.'],
      ['wake up', 'просыпаться', '/weɪk ʌp/', _v, 'I wake up at seven.', 'Я просыпаюсь в семь.'],
      ['breakfast', 'завтрак', '/ˈbrekfəst/', _n, 'I have breakfast at home.', 'Я завтракаю дома.'],
      ['work', 'работа', '/wɜːk/', _n, 'I go to work by bus.', 'Я езжу на работу на автобусе.'],
      ['bus', 'автобус', '/bʌs/', _n, 'The bus is late.', 'Автобус опаздывает.'],
      ['lunch', 'обед', '/lʌntʃ/', _n, 'We have lunch at one.', 'Мы обедаем в час.'],
      ['evening', 'вечер', '/ˈiːvnɪŋ/', _n, 'In the evening I read.', 'Вечером я читаю.'],
      ['sleep', 'спать', '/sliːp/', _v, 'I sleep eight hours.', 'Я сплю восемь часов.'],
    ]),
    _unit(5, 'Food and drink', [
      ['bread', 'хлеб', '/bred/', _n, 'I buy bread every day.', 'Я покупаю хлеб каждый день.'],
      ['water', 'вода', '/ˈwɔːtə/', _n, 'Can I have some water?', 'Можно мне воды?'],
      ['apple', 'яблоко', '/ˈæpl/', _n, 'I eat an apple.', 'Я ем яблоко.'],
      ['tea', 'чай', '/tiː/', _n, 'Do you like tea?', 'Ты любишь чай?'],
      ['milk', 'молоко', '/mɪlk/', _n, 'The milk is cold.', 'Молоко холодное.'],
      ['rice', 'рис', '/raɪs/', _n, 'We cook rice for dinner.', 'Мы готовим рис на ужин.'],
      ['meat', 'мясо', '/miːt/', _n, "I don't eat meat.", 'Я не ем мясо.'],
      ['egg', 'яйцо', '/eɡ/', _n, 'I have two eggs for breakfast.', 'На завтрак я ем два яйца.'],
    ]),
    _unit(6, 'Clothes', [
      ['shirt', 'рубашка', '/ʃɜːt/', _n, 'This shirt is blue.', 'Эта рубашка синяя.'],
      ['shoes', 'обувь', '/ʃuːz/', _n, 'My shoes are new.', 'Моя обувь новая.'],
      ['dress', 'платье', '/dres/', _n, 'She has a red dress.', 'У неё красное платье.'],
      ['jacket', 'куртка', '/ˈdʒækɪt/', _n, 'Take your jacket.', 'Возьми куртку.'],
      ['hat', 'шапка', '/hæt/', _n, "It's cold, wear a hat.", 'Холодно, надень шапку.'],
    ]),
    _unit(7, 'Weather', [
      ['sun', 'солнце', '/sʌn/', _n, 'The sun is hot today.', 'Сегодня солнце жаркое.'],
      ['rain', 'дождь', '/reɪn/', _n, "I don't like rain.", 'Я не люблю дождь.'],
      ['snow', 'снег', '/snəʊ/', _n, 'There is snow in winter.', 'Зимой лежит снег.'],
      ['wind', 'ветер', '/wɪnd/', _n, 'The wind is strong.', 'Ветер сильный.'],
      ['cold', 'холодный', '/kəʊld/', _adj, 'It is cold outside.', 'На улице холодно.'],
    ]),
    _unit(8, 'My town', [
      ['street', 'улица', '/striːt/', _n, 'I live on this street.', 'Я живу на этой улице.'],
      ['shop', 'магазин', '/ʃɒp/', _n, 'The shop opens at nine.', 'Магазин открывается в девять.'],
      ['park', 'парк', '/pɑːk/', _n, 'We walk in the park.', 'Мы гуляем в парке.'],
      ['hospital', 'больница', '/ˈhɒspɪtl/', _n, 'The hospital is near.', 'Больница рядом.'],
      ['bank', 'банк', '/bæŋk/', _n, 'The bank is closed.', 'Банк закрыт.'],
    ]),
    _unit(9, 'Free time', [
      ['music', 'музыка', '/ˈmjuːzɪk/', _n, 'I listen to music.', 'Я слушаю музыку.'],
      ['film', 'фильм', '/fɪlm/', _n, "Let's watch a film.", 'Давай посмотрим фильм.'],
      ['book', 'книга', '/bʊk/', _n, 'This book is interesting.', 'Эта книга интересная.'],
      ['game', 'игра', '/ɡeɪm/', _n, 'We play a game.', 'Мы играем в игру.'],
      ['swim', 'плавать', '/swɪm/', _v, 'I can swim.', 'Я умею плавать.'],
    ]),
    _unit(10, 'Jobs', [
      ['doctor', 'врач', '/ˈdɒktə/', _n, 'She is a doctor.', 'Она врач.'],
      ['driver', 'водитель', '/ˈdraɪvə/', _n, 'The driver is friendly.', 'Водитель дружелюбный.'],
      ['cook', 'повар', '/kʊk/', _n, 'My brother is a cook.', 'Мой брат повар.'],
      ['engineer', 'инженер', '/ˌendʒɪˈnɪə/', _n, 'He works as an engineer.', 'Он работает инженером.'],
      ['office', 'офис', '/ˈɒfɪs/', _n, 'Her office is big.', 'Её офис большой.'],
    ]),
    _unit(11, 'Travel', [
      ['ticket', 'билет', '/ˈtɪkɪt/', _n, 'I need a ticket.', 'Мне нужен билет.'],
      ['train', 'поезд', '/treɪn/', _n, 'The train leaves at six.', 'Поезд отправляется в шесть.'],
      ['airport', 'аэропорт', '/ˈeəpɔːt/', _n, 'We are at the airport.', 'Мы в аэропорту.'],
      ['hotel', 'гостиница', '/həʊˈtel/', _n, 'The hotel is clean.', 'Гостиница чистая.'],
      ['bag', 'сумка', '/bæɡ/', _n, 'My bag is heavy.', 'Моя сумка тяжёлая.'],
    ]),
    _unit(12, 'Health', [
      ['head', 'голова', '/hed/', _n, 'My head hurts.', 'У меня болит голова.'],
      ['tooth', 'зуб', '/tuːθ/', _n, 'My tooth hurts.', 'У меня болит зуб.'],
      ['medicine', 'лекарство', '/ˈmedsn/', _n, 'Take this medicine.', 'Прими это лекарство.'],
      ['ill', 'больной', '/ɪl/', _adj, 'I feel ill today.', 'Сегодня я плохо себя чувствую.'],
      ['healthy', 'здоровый', '/ˈhelθi/', _adj, 'Eat healthy food.', 'Ешь здоровую еду.'],
    ]),
  ],
);
