# Установка на iPhone через внутренний TestFlight

Mac для этого сценария не требуется. Нужны активная Apple Developer Program, доступ к App Store Connect и права на настройку репозитория. До первой успешной отправки облачная подпись остаётся экспериментальной.

## 1. Зарегистрируйте идентификаторы

В [Identifiers](https://developer.apple.com/account/resources/identifiers/list) создайте App Group `group.io.github.maxryabov.voicetype`. Затем через плюс → App IDs → App создайте три Explicit ID.

| Цель | Bundle ID | App Groups |
| --- | --- | --- |
| Приложение | io.github.maxryabov.voicetype | Выбрать созданную группу |
| Клавиатура | io.github.maxryabov.voicetype.keyboard | Выбрать ту же группу |
| Виджет | io.github.maxryabov.voicetype.widgets | Выключено |

Для первых двух ID откройте Edit → App Groups → Configure, отметьте группу и сохраните. Если идентификатор занят, сначала синхронно замените префикс в проекте и проверках CI.

В [Apps](https://appstoreconnect.apple.com/apps) создайте одно приложение iOS с основным Bundle ID, свободным названием и уникальным SKU, например voicetype-ios-02. Проверьте договоры Apple. Отдельные карточки расширений не нужны.

## 2. Защитите окружение

В [GitHub Environments](https://github.com/MaxRyabov/VoiceType/settings/environments) создайте окружение `testflight`. В Deployment branches and tags выберите Selected branches and tags, добавьте только ветку `main`. Включите Required reviewers, укажите себя. Если вы единственный проверяющий и сами запускаете сборку, оставьте Prevent self-review выключенным. Сохраните правила до добавления ключа. Проверяйте изменения workflow перед одобрением.

## 3. Настройте доступ к Apple

В [App Store Connect → Integrations](https://appstoreconnect.apple.com/access/integrations/api) при необходимости запросите доступ к API от Account Holder. Создайте отдельный Team Key с правами на загрузку, provisioning и облачную подпись Apple Distribution. Проверьте доступ у администратора команды. Team Key может затрагивать все приложения команды. Если это неприемлемо, остановитесь до добавления ключа. Скачайте .p8 один раз и сохраните в защищённом месте.

Внутри окружения testflight задайте следующие значения.

| Раздел | Имя | Значение |
| --- | --- | --- |
| Environment variables | APPLE_TEAM_ID | Team ID из [Membership details](https://developer.apple.com/account) |
| Environment variables | ASC_ISSUER_ID | Issuer ID на странице Team Keys |
| Environment variables | ASC_KEY_ID | Key ID созданного ключа |
| Environment secrets | ASC_PRIVATE_KEY | Весь текст файла .p8 с обеими строками BEGIN и END и исходными переносами |

Не помещайте ключ в чат, Git, переменные или общие секреты репозитория. В случае раскрытия сразу отзовите его в Apple.

## 4. Проверьте и отправьте

Когда workflow попадёт в main, откройте [VoiceType TestFlight](https://github.com/MaxRyabov/VoiceType/actions/workflows/testflight.yml) → Run workflow → main. По умолчанию тесты и проверка архива выполняются без доступа к Apple. В PR при изменении сценария работает только эта проверка.

Для отправки запустите заново с Upload to internal TestFlight. Проверьте коммит и одобрите задание distribute. В публичных артефактах на сутки появится архив с локальной технической подписью до экспорта. Ключ, профили и журнал экспорта туда не включаются. На отдельной машине Xcode запросит облачную подпись и отправит сборку только для внутреннего тестирования. При ошибке запускайте весь workflow заново, чтобы создать новый архив и номер сборки.

После обработки откройте App Store Connect → приложение → TestFlight → Internal Testing, добавьте группу, свой аккаунт и сборку. Примите приглашение в [TestFlight](https://apps.apple.com/app/testflight/id899247664). Инструкция по включению клавиатуры есть в README. Проверьте в авиарежиме две последовательные диктовки и отключение индикатора микрофона после остановки.

Если экспорт завершился ошибкой, проверьте три ID, обе привязки группы, действующие договоры и права на облачную подпись. В публичном логе остаются только коды ITMS и HTTP при их наличии. Успешная отправка ещё не означает, что Apple завершила обработку.
