-- Demo content: one center and the Beginner book (12 units, 75 words).
-- Run once in the SQL editor of a fresh project, after schema.sql.
-- The two demo accounts are prepared below: creating the users in Authentication
-- (see README) links them automatically.

do $$
declare
  v_center uuid;
  v_course uuid;
  v_unit uuid;
begin
  insert into centers (name) values ('Demo Language Center') returning id into v_center;
  insert into courses (center_id, level, title)
    values (v_center, 'Beginner', 'English for everyday life') returning id into v_course;

  insert into units (course_id, number, title) values (v_course, 1, 'Hello!') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'hello', 'привет', '/həˈləʊ/', 'междометие', 'Hello, I''m Anna.', 'Привет, я Анна.', 0),
    (v_unit, 'name', 'имя', '/neɪm/', 'существительное', 'My name is Tom.', 'Меня зовут Том.', 1),
    (v_unit, 'friend', 'друг', '/frend/', 'существительное', 'She is my friend.', 'Она мой друг.', 2),
    (v_unit, 'teacher', 'учитель', '/ˈtiːtʃə/', 'существительное', 'Our teacher is kind.', 'Наш учитель добрый.', 3),
    (v_unit, 'student', 'студент', '/ˈstjuːdənt/', 'существительное', 'I am a student.', 'Я студент.', 4),
    (v_unit, 'country', 'страна', '/ˈkʌntri/', 'существительное', 'What country are you from?', 'Из какой ты страны?', 5),
    (v_unit, 'city', 'город', '/ˈsɪti/', 'существительное', 'I live in a big city.', 'Я живу в большом городе.', 6),
    (v_unit, 'goodbye', 'до свидания', '/ˌɡʊdˈbaɪ/', 'междометие', 'Goodbye, see you tomorrow.', 'До свидания, увидимся завтра.', 7);
  insert into units (course_id, number, title) values (v_course, 2, 'My family') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'mother', 'мама', '/ˈmʌðə/', 'существительное', 'My mother is a doctor.', 'Моя мама врач.', 0),
    (v_unit, 'father', 'папа', '/ˈfɑːðə/', 'существительное', 'My father likes football.', 'Мой папа любит футбол.', 1),
    (v_unit, 'sister', 'сестра', '/ˈsɪstə/', 'существительное', 'I have one sister.', 'У меня одна сестра.', 2),
    (v_unit, 'brother', 'брат', '/ˈbrʌðə/', 'существительное', 'My brother is ten.', 'Моему брату десять лет.', 3),
    (v_unit, 'parents', 'родители', '/ˈpeərənts/', 'существительное', 'My parents are at home.', 'Мои родители дома.', 4),
    (v_unit, 'grandmother', 'бабушка', '/ˈɡrænmʌðə/', 'существительное', 'My grandmother makes tea.', 'Бабушка заваривает чай.', 5),
    (v_unit, 'son', 'сын', '/sʌn/', 'существительное', 'Their son is a student.', 'Их сын студент.', 6),
    (v_unit, 'daughter', 'дочь', '/ˈdɔːtə/', 'существительное', 'She has a daughter.', 'У неё есть дочь.', 7);
  insert into units (course_id, number, title) values (v_course, 3, 'My home') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'house', 'дом', '/haʊs/', 'существительное', 'This is my house.', 'Это мой дом.', 0),
    (v_unit, 'room', 'комната', '/ruːm/', 'существительное', 'My room is small.', 'Моя комната маленькая.', 1),
    (v_unit, 'kitchen', 'кухня', '/ˈkɪtʃɪn/', 'существительное', 'We eat in the kitchen.', 'Мы едим на кухне.', 2),
    (v_unit, 'window', 'окно', '/ˈwɪndəʊ/', 'существительное', 'Open the window, please.', 'Открой окно, пожалуйста.', 3),
    (v_unit, 'door', 'дверь', '/dɔː/', 'существительное', 'Close the door.', 'Закрой дверь.', 4),
    (v_unit, 'bed', 'кровать', '/bed/', 'существительное', 'The bed is near the window.', 'Кровать стоит у окна.', 5),
    (v_unit, 'table', 'стол', '/ˈteɪbl/', 'существительное', 'The book is on the table.', 'Книга на столе.', 6),
    (v_unit, 'chair', 'стул', '/tʃeə/', 'существительное', 'Sit on the chair.', 'Садись на стул.', 7);
  insert into units (course_id, number, title) values (v_course, 4, 'My day') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'car', 'машина', '/kɑːr/', 'существительное', 'This is a car.', 'Это машина.', 0),
    (v_unit, 'wake up', 'просыпаться', '/weɪk ʌp/', 'глагол', 'I wake up at seven.', 'Я просыпаюсь в семь.', 1),
    (v_unit, 'breakfast', 'завтрак', '/ˈbrekfəst/', 'существительное', 'I have breakfast at home.', 'Я завтракаю дома.', 2),
    (v_unit, 'work', 'работа', '/wɜːk/', 'существительное', 'I go to work by bus.', 'Я езжу на работу на автобусе.', 3),
    (v_unit, 'bus', 'автобус', '/bʌs/', 'существительное', 'The bus is late.', 'Автобус опаздывает.', 4),
    (v_unit, 'lunch', 'обед', '/lʌntʃ/', 'существительное', 'We have lunch at one.', 'Мы обедаем в час.', 5),
    (v_unit, 'evening', 'вечер', '/ˈiːvnɪŋ/', 'существительное', 'In the evening I read.', 'Вечером я читаю.', 6),
    (v_unit, 'sleep', 'спать', '/sliːp/', 'глагол', 'I sleep eight hours.', 'Я сплю восемь часов.', 7);
  insert into units (course_id, number, title) values (v_course, 5, 'Food and drink') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'bread', 'хлеб', '/bred/', 'существительное', 'I buy bread every day.', 'Я покупаю хлеб каждый день.', 0),
    (v_unit, 'water', 'вода', '/ˈwɔːtə/', 'существительное', 'Can I have some water?', 'Можно мне воды?', 1),
    (v_unit, 'apple', 'яблоко', '/ˈæpl/', 'существительное', 'I eat an apple.', 'Я ем яблоко.', 2),
    (v_unit, 'tea', 'чай', '/tiː/', 'существительное', 'Do you like tea?', 'Ты любишь чай?', 3),
    (v_unit, 'milk', 'молоко', '/mɪlk/', 'существительное', 'The milk is cold.', 'Молоко холодное.', 4),
    (v_unit, 'rice', 'рис', '/raɪs/', 'существительное', 'We cook rice for dinner.', 'Мы готовим рис на ужин.', 5),
    (v_unit, 'meat', 'мясо', '/miːt/', 'существительное', 'I don''t eat meat.', 'Я не ем мясо.', 6),
    (v_unit, 'egg', 'яйцо', '/eɡ/', 'существительное', 'I have two eggs for breakfast.', 'На завтрак я ем два яйца.', 7);
  insert into units (course_id, number, title) values (v_course, 6, 'Clothes') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'shirt', 'рубашка', '/ʃɜːt/', 'существительное', 'This shirt is blue.', 'Эта рубашка синяя.', 0),
    (v_unit, 'shoes', 'обувь', '/ʃuːz/', 'существительное', 'My shoes are new.', 'Моя обувь новая.', 1),
    (v_unit, 'dress', 'платье', '/dres/', 'существительное', 'She has a red dress.', 'У неё красное платье.', 2),
    (v_unit, 'jacket', 'куртка', '/ˈdʒækɪt/', 'существительное', 'Take your jacket.', 'Возьми куртку.', 3),
    (v_unit, 'hat', 'шапка', '/hæt/', 'существительное', 'It''s cold, wear a hat.', 'Холодно, надень шапку.', 4);
  insert into units (course_id, number, title) values (v_course, 7, 'Weather') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'sun', 'солнце', '/sʌn/', 'существительное', 'The sun is hot today.', 'Сегодня солнце жаркое.', 0),
    (v_unit, 'rain', 'дождь', '/reɪn/', 'существительное', 'I don''t like rain.', 'Я не люблю дождь.', 1),
    (v_unit, 'snow', 'снег', '/snəʊ/', 'существительное', 'There is snow in winter.', 'Зимой лежит снег.', 2),
    (v_unit, 'wind', 'ветер', '/wɪnd/', 'существительное', 'The wind is strong.', 'Ветер сильный.', 3),
    (v_unit, 'cold', 'холодный', '/kəʊld/', 'прилагательное', 'It is cold outside.', 'На улице холодно.', 4);
  insert into units (course_id, number, title) values (v_course, 8, 'My town') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'street', 'улица', '/striːt/', 'существительное', 'I live on this street.', 'Я живу на этой улице.', 0),
    (v_unit, 'shop', 'магазин', '/ʃɒp/', 'существительное', 'The shop opens at nine.', 'Магазин открывается в девять.', 1),
    (v_unit, 'park', 'парк', '/pɑːk/', 'существительное', 'We walk in the park.', 'Мы гуляем в парке.', 2),
    (v_unit, 'hospital', 'больница', '/ˈhɒspɪtl/', 'существительное', 'The hospital is near.', 'Больница рядом.', 3),
    (v_unit, 'bank', 'банк', '/bæŋk/', 'существительное', 'The bank is closed.', 'Банк закрыт.', 4);
  insert into units (course_id, number, title) values (v_course, 9, 'Free time') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'music', 'музыка', '/ˈmjuːzɪk/', 'существительное', 'I listen to music.', 'Я слушаю музыку.', 0),
    (v_unit, 'film', 'фильм', '/fɪlm/', 'существительное', 'Let''s watch a film.', 'Давай посмотрим фильм.', 1),
    (v_unit, 'book', 'книга', '/bʊk/', 'существительное', 'This book is interesting.', 'Эта книга интересная.', 2),
    (v_unit, 'game', 'игра', '/ɡeɪm/', 'существительное', 'We play a game.', 'Мы играем в игру.', 3),
    (v_unit, 'swim', 'плавать', '/swɪm/', 'глагол', 'I can swim.', 'Я умею плавать.', 4);
  insert into units (course_id, number, title) values (v_course, 10, 'Jobs') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'doctor', 'врач', '/ˈdɒktə/', 'существительное', 'She is a doctor.', 'Она врач.', 0),
    (v_unit, 'driver', 'водитель', '/ˈdraɪvə/', 'существительное', 'The driver is friendly.', 'Водитель дружелюбный.', 1),
    (v_unit, 'cook', 'повар', '/kʊk/', 'существительное', 'My brother is a cook.', 'Мой брат повар.', 2),
    (v_unit, 'engineer', 'инженер', '/ˌendʒɪˈnɪə/', 'существительное', 'He works as an engineer.', 'Он работает инженером.', 3),
    (v_unit, 'office', 'офис', '/ˈɒfɪs/', 'существительное', 'Her office is big.', 'Её офис большой.', 4);
  insert into units (course_id, number, title) values (v_course, 11, 'Travel') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'ticket', 'билет', '/ˈtɪkɪt/', 'существительное', 'I need a ticket.', 'Мне нужен билет.', 0),
    (v_unit, 'train', 'поезд', '/treɪn/', 'существительное', 'The train leaves at six.', 'Поезд отправляется в шесть.', 1),
    (v_unit, 'airport', 'аэропорт', '/ˈeəpɔːt/', 'существительное', 'We are at the airport.', 'Мы в аэропорту.', 2),
    (v_unit, 'hotel', 'гостиница', '/həʊˈtel/', 'существительное', 'The hotel is clean.', 'Гостиница чистая.', 3),
    (v_unit, 'bag', 'сумка', '/bæɡ/', 'существительное', 'My bag is heavy.', 'Моя сумка тяжёлая.', 4);
  insert into units (course_id, number, title) values (v_course, 12, 'Health') returning id into v_unit;
  insert into words (unit_id, term, translation, transcription, part_of_speech, example, example_translation, sort_order) values
    (v_unit, 'head', 'голова', '/hed/', 'существительное', 'My head hurts.', 'У меня болит голова.', 0),
    (v_unit, 'tooth', 'зуб', '/tuːθ/', 'существительное', 'My tooth hurts.', 'У меня болит зуб.', 1),
    (v_unit, 'medicine', 'лекарство', '/ˈmedsn/', 'существительное', 'Take this medicine.', 'Прими это лекарство.', 2),
    (v_unit, 'ill', 'больной', '/ɪl/', 'прилагательное', 'I feel ill today.', 'Сегодня я плохо себя чувствую.', 3),
    (v_unit, 'healthy', 'здоровый', '/ˈhelθi/', 'прилагательное', 'Eat healthy food.', 'Ешь здоровую еду.', 4);
end $$;

-- Demo accounts: profiles appear as soon as these users are created.
insert into private.pending_profiles (email, center_id, role, full_name, course_id, demo_progress)
select 'madina@login.english-app.local', c.id, 'student', 'Мадина Саидова', co.id, true
from centers c join courses co on co.center_id = c.id
where c.name = 'Demo Language Center' and co.level = 'Beginner';

insert into private.pending_profiles (email, center_id, role, full_name)
select 'admin@login.english-app.local', id, 'center_admin', 'Администратор центра'
from centers where name = 'Demo Language Center';