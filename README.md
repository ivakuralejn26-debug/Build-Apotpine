# Build-Apotpine

Сборка ApotPine выполняется одним скриптом `build.sh`.

## Требования

- Alpine Linux
- Не менее 4 ГБ свободного места для рабочего каталога и выходных файлов
- Интернет для загрузки Alpine `aports` и пакетов

## 1. Подготовка окружения

Из-под root укажите имя обычного пользователя:

```sh
chmod +x build.sh
./build.sh setup builder
```

Скрипт установит инструменты сборки и добавит пользователя в группу `abuild`.

Затем войдите под этим пользователем и создайте ключ сборщика:

```sh
su - builder
abuild-keygen -a -i
```

## 2. Сборка ISO

Запустите сборку под обычным пользователем из каталога проекта:

```sh
./build.sh build
```

Команда `./build.sh` без аргументов делает то же самое.

Готовые ISO-файлы и контрольные суммы появятся в каталоге `out/`.

Можно переопределить каталоги и зеркала:

```sh
APORTS=/path/to/aports \
WORK=/path/to/work \
OUT=/path/to/output \
MIRROR=https://dl-cdn.alpinelinux.org/alpine \
./build.sh build
```
