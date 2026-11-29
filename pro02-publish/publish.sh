#!/usr/bin/env bash
# publish.sh — упаковка и публикация артефакта с проверкой результата
# Использование: ./publish.sh <версия>
set -euo pipefail

VERSION="${1:?Использование: ./publish.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
REPO="myapp-local"
ART_URL="http://localhost:8081/artifactory"
ART_NAME="myapp-$VERSION.tar.gz"

# 1. Проверяем, существует ли директория (-d)
if [ ! -d "../task06-build-app/myapp/" ]; then
  echo "ПРОВАЛ: Директория ../task06-build-app/myapp/ не найдена!" >&2
  exit 1
fi

# 2. Проверяем, существует ли файл VERSION (-f)
if [ ! -f "../task06-build-app/myapp/VERSION" ]; then
  echo "ПРОВАЛ: Файл VERSION не найден!" >&2
  exit 1
fi

ACTUAL=$(cat ../task06-build-app/myapp/VERSION)
if [ "$ACTUAL" == "$VERSION" ]; then
  echo "OK: версии совпадают"  
else
  echo "ПРОВАЛ: $VERSION версии нет " >&2
  exit 1
fi

# 1. ВПИШИТЕ команду упаковки каталога myapp в архив $ART_NAME
#    (вы делали это в задании 6):
tar -czf $ART_NAME -C ../task06-build-app/myapp .

# 2. Загружаем и запоминаем HTTP-код ответа
CODE=$(curl -s -u "admin:$PASSWORD" -o /dev/null -w "%{http_code}" \
  -T "$ART_NAME" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME")

# 3. ВПИШИТЕ код успешной загрузки:
if [[ "$CODE" == "201" ]]; then
  echo "Опубликовано: $REPO/myapp/$VERSION/$ART_NAME"
else
  echo "Ошибка публикации: HTTP $CODE" >&2
  exit 1
fi

# БОНУС
echo "Контрольная проверка!"

# Скачиваем файл
DOWNLOADED_FILE="downloaded-$ART_NAME"

curl -s -u "admin:$PASSWORD" -o "$DOWNLOADED_FILE" \
  "$ART_URL/$REPO/myapp/$VERSION/$ART_NAME"

LOCAL_SHA=$(shasum -a 256 "$DOWNLOADED_FILE" | awk '{print $1}')

# Удаляем скачанный файл
rm -f "$DOWNLOADED_FILE"

# Получаем контрольный хэш
REMOTE_SHA=$(curl -s -u "admin:$PASSWORD" \
  "$ART_URL/api/storage/$REPO/myapp/$VERSION/$ART_NAME" \
  | grep sha256 | cut -d'"' -f4 | sort -u)

echo "Локальный хеш: $LOCAL_SHA"
echo "Удаленный хеш: $REMOTE_SHA"

if [[ "$LOCAL_SHA" == "$REMOTE_SHA" ]]; then
  echo "УСПЕХ: Артефакт целый."
else
  echo "ОШИБКА: Артефакт поврежден." >&2
  exit 1
fi

