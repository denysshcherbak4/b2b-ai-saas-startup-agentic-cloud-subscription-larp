# AI disclosure

Кожен учасник дописує свій блок: інструмент, дата, промпт (дослівно), які файли зачепило, як перевіряли й що змінили.
Якщо AI не використовували, так і пишемо.

## Роль 1 – Федір

Використовував ChatGPT для структурування тексту та оформлення документації, допомоги з написанням і налагодженням SQL-коду, зокрема транзакції перенесення відділу в другій user story, а також допоміжних функцій та тестів.

- Дата: [дописати]
- Промпти: [дописати]
- Файли: `schema/02_constraints.sql` – `schema/05_function_available_seats.sql`, `stories/1_corporate_memberships/` [уточнити]
- Як перевіряли: [дописати]

## Роль 2 – Олексій

[дописати]

## Роль 3 – Нікіта

Tool used: ChatGPT
Dates of use covered below: 5–6 December 2026

I used ChatGPT to help develop, explain and check my licence allocation cases.

Prompts:

“Check the project files in my folder and help me understand the database structure for my licence allocation cases.”

“Do the Pro bundle and Basic–Pro swap cases use the existing tables and relationships correctly?”

“Is the allocation logic in 02_assign_pro.sql correct, or does it need additional checks?”

“Does reset.sql properly restore the test data, or have I missed anything?”

“Can you review 03_session_a.sql? Does the swap logic cover the necessary conditions, or does it need more work?”

“Does 05_results.sql show the results of the swap correctly, or should I change anything?”

“Do the case files cover the expected results for both successful allocation and rejection when the quota is full?”

“Do the rollback and two-session tests work as intended, or are there cases I should check again?”

Files affected:

stories/3_licence_allocation/simple_bundle_pro/01_prepare.sql
stories/3_licence_allocation/simple_bundle_pro/02_assign_pro.sql
stories/3_licence_allocation/simple_bundle_pro/03_check_full.sql
stories/3_licence_allocation/simple_bundle_pro/04_finish.sql
stories/3_licence_allocation/deep_basic_pro_swap/01_prepare.sql
stories/3_licence_allocation/deep_basic_pro_swap/02_test_rollback.sql
stories/3_licence_allocation/deep_basic_pro_swap/03_session_a.sql
stories/3_licence_allocation/deep_basic_pro_swap/04_session_b.sql
stories/3_licence_allocation/deep_basic_pro_swap/05_results.sql
stories/3_licence_allocation/reset.sql


## Роль 4 – Тарас
**05.12.2026, Claude (Anthropic).** Допомога з виконанням моєї частини завдання.

-Промпт: "В прикріплених доках і посиланнях весь контекст. В нас 5 людей в команді, тому нам треба зробити трошки більше ніж сказано по факту і щось цікавіше. Подивись спочатку що в нас вже є, зарев'ювь це все та давай складемо план того, що мені треба зробити. Не роби за мене завдання, лише допомагай струткруувати роботу, відповісти на мої питання та перевірити зроблене"
-Що зроблено: Виконано мою частину завдання у форматі взаємодії з чат ботом. Без виконання роботи агентом, а лише в ролі помічника та т'ютора
-Як перевіряли: Всі відповіді агента були сприйняті критично, з урахуванням того, що агент може помилятись. Були задані уточнюючі питання та перевірки логіки на запитах з порівнянням очікуваного та реального результату

**06.12.2026, Claude (Anthropic).** Зведення репозиторію в одну структуру.

- Промпт: "Давай одну структуру робимо. Зроби напевно так, як вважаєш кращим."
- Що зроблено: файли перенесено в `schema/` і `stories/` через `git mv` (вміст не переписувався), створено `runtime/run.sql`, `runtime/run_all.sql`, `stories/*/run.sql`, `README.md`.
- Правки в чужих файлах, лише щоб скрипти запускались:
  - незакриті лапки в `1_corporate_memberships/simple_multiple_memberships/01_permissions_tests.sql`;
  - відсутній `--` у першому рядку `1_corporate_memberships/deep_department_transfer/06_verify_commit.sql`;
  - підвищення користувача 103 до адміна в `3_licence_allocation/deep_basic_pro_swap/01_prepare.sql` і повернення в `reset.sql` (друге членство перетиналось з першим і порушувало `check_no_overlapping_memberships`);
  - обмеження ролі 4 перенесено з тесту в `schema/02_constraints.sql`;
  - закоментовано три `select *` у `5_billing/01_base_case_checks.sql`.
- Як перевіряли: повний прогін `runtime/run_all.sql` на чистому PostgreSQL; ключові числа кожної історії звірено з очікуваними; відбиток даних після прогону збігається з початковим (усі історії повертають базу до вихідного стану); сесії A і B ролі 3 запущено паралельно – B чекає на блокування і змінює 0 рядків.

**06.12.2026, Claude (Anthropic).** Структурування всієї виконаної роботи у один репорт файл.

-Промп: З коротких репортів написаних всіма учасниками команди зроби один загальний структурований репорт виконаної роботи для проекту з баз даним.
-Що зроблено: Агент написав першу версію структурованого репорту
-Як перевіряли: Весь репорт був перечитаний, дописаний та виправлений

## Роль 5 – Денис

**28.11.2026, Codex.** Генерування синтетичних даних для таблиць на основі створеної нами моделі та назв колонок.

- Промпт: «згенерувати дату, яку я потім внесу у схему. CSV файл на кожну таблицю, щоб було достатньо дати, кожен файл мав всі колонки зазначені в нашій моделі.»
- Файли: organisations.csv, users.csv, memberships.csv, plan_versions.csv, subscriptions.csv, subscription_periods.csv, subscription_items.csv, seat_allocations.csv, quantity_changes.csv, change_members.csv, invoices.csv, invoice_items.csv.
- Як перевіряли: глянув наявність всіх таблиць, +чи відповідає всім колонкам та чи достатньо нам даних для подальшого аналізу. 

**29.11.2026, Codex.** Як підготувати такий самий файл з підключенням до Docker, як в асайнменті. Згенеровано код файлу.

- Файли: `compose.yaml`.
- Як перевіряли: чи файл працює загалом, порівняв його з тими, що були в попередніх роботах, розібрався з ідеєю.

-**06.12.2026, Codex.** Допомога з ідеєю захисту від дублювання рахунку та перевіркою індексів.

- Промпт: «А як нам тоді зробити захист від дублювання покупки? порівняно з існуючим рішенням»
- Промпт: «де було б релевантно залишити індекс, який я протестував і вирішив не використовувати»
- Файли: `schema/01_tables.sql`, `stories/5_billing/`, `performance/indexes.sql`, `performance/experiment.sql`, `REPORT.md`.
- Перевірка: запустив кейси ще раз, повторний рахунок для того самого платника і ключа отримав помилку
- Загалом, використав codex для перевірки запитів та транзакцій, для верифікації (чи у мене немає кейсів, коли мій код заважає коду тімейтів)
