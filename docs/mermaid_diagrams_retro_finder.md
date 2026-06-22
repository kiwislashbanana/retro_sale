# Mermaid-диаграммы для приложений к пояснительной записке Retro Finder

Диаграммы оформлены как материалы для приложений. В тексте пояснительной записки их можно указывать как рисунки приложения: «Рисунок А.1», «Рисунок А.2» и далее. Подпись под рисунком в документе рекомендуется писать отдельно, например: «Рисунок А.1 — Общая архитектура программной системы Retro Finder».

## Приложение А. Архитектурные и проектные диаграммы

### Рисунок А.1 — Общая архитектура программной системы Retro Finder

```mermaid
flowchart LR
    user["Пользователь"] --> mobile["Мобильное приложение<br/>Flutter"]
    admin["Администратор"] --> adminApp["Административное приложение<br/>HTML / CSS / JavaScript"]

    mobile --> api["Backend API<br/>FastAPI"]
    adminApp --> api

    api --> postgres[("PostgreSQL<br/>пользователи и сессии")]
    api --> mongo[("MongoDB<br/>товары, поиск, избранное, уведомления")]
    api --> fcm["Firebase Cloud Messaging<br/>push-уведомления"]

    api --> ebay["eBay Browse API"]
    api --> rakuten["Rakuten Ichiba API"]
    api --> retrostock["RetroStock<br/>демонстрационный источник"]

    fcm --> mobile
```

### Рисунок А.2 — Компонентная схема backend-части

```mermaid
flowchart TD
    api["main.py<br/>маршруты FastAPI"] --> auth["auth.py<br/>JWT и проверка пароля"]
    api --> market["marketplace_services.py<br/>адаптеры маркетплейсов"]
    api --> analyzer["ml/product_analyzer.py<br/>проверка предложений"]
    api --> mongoDb["mongo_database.py<br/>операции MongoDB"]
    api --> sqlDb["database.py<br/>операции PostgreSQL"]
    api --> push["firebase_push.py<br/>отправка push"]
    api --> rates["exchange_rates.py<br/>курсы валют"]

    market --> ebay["eBay"]
    market --> rakuten["Rakuten"]
    market --> retro["RetroStock"]
    analyzer --> textModel["Текстовый классификатор"]
    analyzer --> imageModel["Классификатор изображений"]
```

### Рисунок А.3 — Навигационная схема мобильного приложения

```mermaid
flowchart TD
    start["Запуск приложения"] --> session{"Есть активная сессия?"}
    session -->|Нет| login["Вход"]
    session -->|Нет| register["Регистрация<br/>и подтверждение кода"]
    session -->|Да| home["Главный экран поиска"]

    login --> home
    register --> home

    home --> results["Результаты сравнения"]
    results --> details["Карточка товара"]
    details --> store["Страница товара<br/>в магазине"]
    details --> favorites["Добавление в избранное"]
    details --> alert["Создание уведомления"]

    home --> alerts["Уведомления"]
    home --> profile["Профиль"]
    profile --> settings["Настройки"]
```

### Рисунок А.4 — ER-диаграмма основных сущностей системы

```mermaid
erDiagram
    USER ||--o{ FAVORITE : "добавляет"
    USER ||--o{ ALERT : "создает"
    USER ||--o{ PUSH_TOKEN : "имеет"
    USER ||--o{ USER_SETTINGS : "настраивает"
    PRODUCT ||--o{ FAVORITE : "сохраняется"
    PRODUCT ||--o{ ALERT : "может отслеживаться"
    SEARCH_CACHE ||--o{ PRODUCT : "содержит результаты"
    MARKETPLACE_LOG ||--o{ PRODUCT : "фиксирует найденные товары"

    USER {
        int id PK
        string email
        string password_hash
        string country
        string delivery_country
    }

    PRODUCT {
        int id PK
        string title
        float price
        float shipping_price
        float total_price
        string marketplace
        string source_id
        string source_url
        string condition
        string analysis_status
    }

    FAVORITE {
        int user_id FK
        int product_id FK
        datetime created_at
    }

    ALERT {
        int id PK
        int user_id FK
        int product_id FK
        string query
        float target_price
        float last_seen_price
        bool enabled
    }

    PUSH_TOKEN {
        int user_id FK
        string token
        string platform
        bool enabled
    }

    USER_SETTINGS {
        int user_id FK
        string currency
    }

    SEARCH_CACHE {
        string cache_key PK
        string query
        string product_filter
        datetime synced_at
    }

    MARKETPLACE_LOG {
        string query
        string product_filter
        int offer_count
        bool cache_hit
        datetime created_at
    }
```

### Рисунок А.5 — Диаграмма состояний предложения

```mermaid
stateDiagram-v2
    [*] --> Получено
    Получено --> Нормализовано: приведение полей к общему формату
    Нормализовано --> ПровереноПоЗапросу: сравнение с запросом пользователя

    ПровереноПоЗапросу --> Отклонено: не соответствует запросу
    ПровереноПоЗапросу --> Проанализировано: подходит по ключевым признакам

    Проанализировано --> РабочаяКонсоль: статус working_console
    Проанализировано --> Аксессуар: статус shell_only
    Проанализировано --> НаЗапчасти: статус damaged
    Проанализировано --> Рискованное: статус suspicious

    РабочаяКонсоль --> ПоказаноВВыдаче
    Аксессуар --> СкрытоВРежимеКонсоли
    НаЗапчасти --> ПоказаноВРежимеЗапчастей
    Рискованное --> СкрытоВРежимеКонсоли

    ПоказаноВВыдаче --> [*]
    СкрытоВРежимеКонсоли --> [*]
    ПоказаноВРежимеЗапчастей --> [*]
```

## Приложение Б. Диаграммы процессов и сценариев работы

### Рисунок Б.1 — Бизнес-процесс поиска и сравнения предложений

```mermaid
flowchart TD
    start([Начало]) --> input["Пользователь вводит модель консоли"]
    input --> request["Мобильное приложение отправляет запрос на backend"]
    request --> cache{"Есть актуальный кэш?"}

    cache -->|Да| cached["Получить сохраненные результаты"]
    cache -->|Нет| sources["Запросить подключенные источники"]

    sources --> ebay["Получить данные eBay"]
    sources --> rakuten["Получить данные Rakuten"]
    sources --> retro["Получить данные RetroStock"]

    ebay --> normalize["Нормализовать предложения"]
    rakuten --> normalize
    retro --> normalize
    cached --> filter["Отфильтровать по запросу и режиму"]
    normalize --> filter

    filter --> price["Рассчитать итоговую цену"]
    price --> rank["Отсортировать предложения"]
    rank --> result["Показать лучшие варианты"]
    result --> finish([Конец])
```

### Рисунок Б.2 — Sequence-диаграмма сравнения товаров

```mermaid
sequenceDiagram
    actor User as Пользователь
    participant App as Мобильное приложение
    participant API as Backend FastAPI
    participant Cache as Кэш поиска
    participant Sources as Маркетплейсы
    participant DB as MongoDB

    User->>App: Вводит название консоли
    App->>API: POST /products/compare
    API->>Cache: Проверить актуальность кэша

    alt Кэш найден
        Cache-->>API: Сохраненные результаты
    else Кэш отсутствует
        API->>Sources: Запросить предложения
        Sources-->>API: Сырые данные товаров
        API->>API: Нормализация и анализ
        API->>DB: Сохранить результаты
        API->>Cache: Обновить кэш
    end

    API->>API: Фильтрация и сортировка
    API-->>App: Список предложений
    App-->>User: Экран сравнения
```

### Рисунок Б.3 — Алгоритм фильтрации нерелевантных объявлений

```mermaid
flowchart TD
    start([Начало проверки]) --> offer["Получено предложение"]
    offer --> query{"Название и описание<br/>соответствуют запросу?"}

    query -->|Нет| reject["Исключить из выдачи"]
    query -->|Да| analyze["Определить тип предложения"]

    analyze --> status{"Статус предложения"}
    status -->|working_console| working["Рабочая консоль"]
    status -->|shell_only| accessory["Аксессуар или отдельная деталь"]
    status -->|damaged| damaged["Товар на запчасти"]
    status -->|suspicious| risk["Рискованное объявление"]

    working --> mode{"Выбранный фильтр"}
    accessory --> mode
    damaged --> mode
    risk --> mode

    mode -->|Только рабочие консоли| onlyWorking{"Статус working_console?"}
    onlyWorking -->|Да| show["Показать товар"]
    onlyWorking -->|Нет| hide["Скрыть товар"]

    mode -->|Все предложения| show
    mode -->|На запчасти| parts{"Статус damaged / shell_only / suspicious?"}
    parts -->|Да| show
    parts -->|Нет| hide

    show --> finish([Конец])
    hide --> finish
    reject --> finish
```

### Рисунок Б.4 — Sequence-диаграмма создания уведомления о снижении цены

```mermaid
sequenceDiagram
    actor User as Пользователь
    participant App as Мобильное приложение
    participant API as Backend FastAPI
    participant DB as MongoDB
    participant FCM as Firebase Cloud Messaging

    User->>App: Вводит название консоли для отслеживания
    App->>API: POST /alerts
    API->>DB: Сохранить запрос уведомления
    API-->>App: Уведомление создано

    API->>API: Периодическая проверка цен
    API->>DB: Получить сохраненные уведомления
    API->>API: Обновить предложения по запросу
    API->>API: Сравнить текущую и прошлую цену

    alt Цена снизилась
        API->>FCM: Отправить push-сообщение
        FCM-->>App: Показать уведомление
    else Цена не снизилась
        API->>DB: Обновить дату проверки
    end
```

### Рисунок Б.5 — Sequence-диаграмма регистрации пользователя

```mermaid
sequenceDiagram
    actor User as Пользователь
    participant App as Мобильное приложение
    participant API as Backend FastAPI
    participant Mail as Почтовый сервис
    participant DB as PostgreSQL

    User->>App: Вводит email, пароль и страну
    App->>API: POST /register
    API->>API: Сформировать код подтверждения
    API->>Mail: Отправить код на email
    API-->>App: Запрос кода подтверждения

    User->>App: Вводит код из письма
    App->>API: POST /register/verify
    API->>API: Проверить код
    API->>DB: Создать пользователя
    API->>API: Выпустить JWT
    API-->>App: Данные пользователя и токен
```

### Рисунок Б.6 — Сценарий добавления товара через административное приложение

```mermaid
sequenceDiagram
    actor Admin as Администратор
    participant AdminApp as Админ-приложение
    participant API as Backend FastAPI
    participant Storage as Хранилище изображений
    participant DB as MongoDB
    participant Mobile as Мобильное приложение

    Admin->>AdminApp: Заполняет карточку товара
    AdminApp->>API: POST /admin/products/analyze
    API->>Storage: Сохранить изображение
    API->>API: Проверить описание и фото
    API->>DB: Сохранить товар
    API-->>AdminApp: Товар добавлен
    Mobile->>API: Запросить список товаров
    API-->>Mobile: Новый товар в выдаче
```

### Рисунок Б.7 — Схема тестирования основных сценариев проекта

```mermaid
flowchart LR
    tests["Проверка проекта"] --> auth["Регистрация<br/>и вход"]
    tests --> search["Поиск<br/>и сравнение"]
    tests --> details["Карточка<br/>товара"]
    tests --> favorite["Избранное"]
    tests --> alerts["Уведомления<br/>о цене"]
    tests --> admin["Админ-добавление<br/>товара"]
    tests --> build["Flutter analyze<br/>и сборка APK"]

    auth --> result["Готовность к демонстрации"]
    search --> result
    details --> result
    favorite --> result
    alerts --> result
    admin --> result
    build --> result
```

## Приложение В. Диаграммы развертывания и интеграций

### Рисунок В.1 — Схема развертывания учебной версии

```mermaid
flowchart TD
    pc["Компьютер разработчика"] --> backend["Локальный backend<br/>FastAPI / Uvicorn"]
    pc --> emulator["Android-эмулятор<br/>или смартфон"]
    pc --> admin["Админ-приложение<br/>в браузере"]

    emulator --> backend
    admin --> backend

    backend --> mongo["MongoDB"]
    backend --> postgres["PostgreSQL"]
    backend --> internet["Внешние API<br/>eBay, Rakuten, курсы валют"]
    backend --> firebase["Firebase Cloud Messaging"]
    firebase --> emulator
```

### Рисунок В.2 — Схема интеграции с маркетплейсами

```mermaid
flowchart LR
    query["Запрос пользователя"] --> adapter["Слой адаптеров маркетплейсов"]

    adapter --> ebay["eBay Adapter"]
    adapter --> rakuten["Rakuten Adapter"]
    adapter --> retrostock["RetroStock Adapter"]

    ebay --> raw["Сырые данные"]
    rakuten --> raw
    retrostock --> raw

    raw --> normalize["Единая модель товара"]
    normalize --> analyze["Анализ соответствия"]
    analyze --> save["Сохранение и кэширование"]
    save --> response["Ответ мобильному приложению"]
```
