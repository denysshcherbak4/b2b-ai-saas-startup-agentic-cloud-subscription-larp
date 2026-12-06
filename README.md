# B2B SaaS: розподіл ліцензій у групі компаній

Фінальний проєкт з курсу «Бази даних», KSE. Тема 12 – SaaS subscriptions: licence allocation.
Компанії купують місця Basic і Pro або пакети, адміністратори розподіляють їх між працівниками,
головна компанія може платити за дочірні, а обсяг спільної закупівлі визначає знижку.

Команда: Федір Санін, Олексій [прізвище], Нікіта Скоростенський, Тарас Шишацький, Денис Щербак.
Практична група: [дописати]. PostgreSQL 18.6 (Docker).

## Запуск

```
docker compose up -d
docker compose exec -T db psql -U student -d b2b_final_project -f /runtime/run.sql
```

`run.sql` створює базу з нуля: таблиці, імпорт CSV, обмеження, функції й тригер. Його можна запускати повторно.

Історії однієї ролі:

```
docker compose exec -T db psql -U student -d b2b_final_project -f /stories/1_corporate_memberships/run.sql
```

Усе разом (база з нуля + історії всіх ролей), вивід у файл:

```
docker compose exec -T db psql -U student -d b2b_final_project -f /runtime/run_all.sql > run_all.log
```

Кожна роль у кінці повертає базу до початкового стану, тому ролі можна запускати в будь-якому порядку.
У виводі є помилки `ERROR` – це очікувані відмови в негативних тестах (порушення обмежень, нестача місць тощо).
Для pgAdmin: сервер `db`, порт 5432, користувач і пароль у `compose.yaml`.

## Структура

```
schema/        01_tables.sql            12 таблиць
               02_constraints.sql       обмеження (CHECK, EXCLUDE)
               03–06                    функції й тригер: членство, ієрархія, вільні місця, prorate
operations/    load.sql                 імпорт CSV
data/          *.csv                    синтетичні дані
runtime/       run.sql, run_all.sql     точки запуску
stories/       N_роль/                  user stories по ролях (див. нижче)
performance/   індекси й EXPLAIN        [в роботі]
docs/          diagram.png, матеріали ролей
```

Кожна роль має `run.sql`, який запускає її історії в правильному порядку, і за потреби `reset.sql`.

## User stories

| Роль | Хто | Проста історія | Глибока історія |
|---|---|---|---|
| 1. Компанії та членство | Федір | `simple_multiple_memberships` – працівник у двох компаніях з різними ролями | `deep_department_transfer` – перенесення відділу з 12 людей: commit, rollback, нестача місць, немає прав |
| 2. Підписки й тарифи | Олексій | `simple_three_month_stats` – статистика сервісу за три місяці | `deep_price_version_renewal` – нова версія Basic, погоджена ціна, коригування рахунку, часткова й повна оплата, активація |
| 3. Ліцензії й конкурентність | Нікіта | `simple_bundle_pro` – видача Pro з пакета | `deep_basic_pro_swap` – обмін Basic і Pro за повних квот, відкат, друга сесія |
| 4. Зміни кількості й тарифів | Тарас | `simple_upgrade_part_of_team` – 3 працівники з Basic на Pro посеред місяця | `deep_stale_downgrade_list` – застарілий список на пониження; `extra/` – зміна прайсу, повторна оплата |
| 5. Рахунки й знижки | Денис | `01_base_case_checks` – спільний рахунок на 100 місць (і 99 без знижки) | `02`–`03` – окремі платники зі спільною знижкою на 110 місць, транзакція з відкатом |

## Конкурентність наживо (роль 3)

`run.sql` ролі 3 виконує сесії по черзі. Щоб побачити очікування блокування:

1. Запустіть `deep_basic_pro_swap/01_prepare.sql`.
2. У вікні A виконайте `03_session_a.sql` до рядка `FOR UPDATE` включно.
3. У вікні B виконайте `04_session_b.sql` – запит чекає.
4. У вікні A виконайте решту файлу (обмін і `COMMIT`). Сесія B продовжує і змінює 0 рядків.
5. `05_results.sql`, потім `reset.sql`.

## Інше

- Звіт: [`REPORT.md`](REPORT.md)
- Презентація: [Google Doc](https://docs.google.com/document/d/1SYmGtIymxp_mmgwlOY0htvNB-1uYTz6yDkUw0ab0V50/edit?tab=t.0)
- Опис моделі й кейсів: [Google Doc](https://docs.google.com/document/d/18NOXdhzzRIUB3_NrI70o44s6pE5FPyTtE4g4uLkYU2c/edit)
- Діаграма моделі: [`docs/diagram.png`](docs/diagram.png)
- Матеріали ролей: [`docs/role1/Role1_Department_Transfer.docx`](docs/role1/Role1_Department_Transfer.docx), [`docs/role4/user_stories.md`](docs/role4/user_stories.md), [`docs/role4/notes.md`](docs/role4/notes.md)
- Експеримент з індексами: [`performance/experiment.sql`](performance/experiment.sql), вивід – [`performance/experiment_output.txt`](performance/experiment_output.txt)
- AI disclosure: [`ai_disclosure.md`](ai_disclosure.md)
