#!/usr/bin/env bash
set -Eeuo pipefail
REPO_URL="https://github.com/webdotpulse/GRID-OS-KDE6-Theme.git"
WORK_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/kde-material-setup"

if [[ $EUID -eq 0 ]]; then echo "Запустите от обычного пользователя, не через sudo." >&2; exit 1; fi
if [[ ! -r /etc/arch-release ]]; then echo "Нужен Arch Linux или его производная." >&2; exit 1; fi
choose() {
  local prompt="$1"; shift; local opt i=1
  printf '\n%s\n' "$prompt"
  for opt in "$@"; do printf '  %d) %s\n' "$i" "$opt"; ((i+=1)); done
  while :; do read -r -p 'Номер: ' REPLY; [[ $REPLY =~ ^[0-9]+$ ]] && ((REPLY>=1 && REPLY<=$#)) && return; echo "Введите номер от 1 до $#"; done
}
confirm() { [[ ${1,,} == да || ${1,,} == д || ${1,,} == y || ${1,,} == yes ]]; }

echo "=== KDE Material Setup для Arch Linux ==="
echo "Анкета не устанавливает пакеты. В конце будет показан план и запрошено подтверждение."
choose "1. Сеанс KDE" "Plasma 6, Wayland" "Plasma 6, X11" "Plasma 5" "Не знаю"; desktop=$REPLY
choose "2. Менеджер пакетов" "pacman" "pamac" "Ничего не устанавливать автоматически"; pkg=$REPLY
choose "3. Предпочтительный AUR-помощник" "yay" "paru" "pamac" "Без AUR" "Не знаю"; aur=$REPLY
choose "4. Вариант темы" "Тёмная GRID OS Material с синим акцентом"; theme=$REPLY
choose "5. Панель и меню приложений" "Сохранить существующую раскладку, применить тему" "Показать инструкцию для GRID OS Launcher" "Не менять ничего кроме темы"; layout=$REPLY
choose "6. Скриншоты" "Установить Spectacle и показать настройку клавиши Print" "Оставить как есть"; screenshots=$REPLY
choose "7. Мониторы" "Оставить без изменений" "Открыть настройки экранов после установки"; monitors=$REPLY
choose "8. Плотность меню и кнопок" "Компактные меню и умеренные отступы" "Стандартные размеры темы"; density=$REPLY

printf '\n=== План установки ===\nСеанс: %s\nМенеджер пакетов: %s\nAUR предпочтение: %s\nТема: %s\nПанель: %s\nСкриншоты: %s\nМониторы: %s\nПлотность: %s\n' "$desktop" "$pkg" "$aur" "$theme" "$layout" "$screenshots" "$monitors" "$density"
read -r -p 'Продолжить? Введите «да»: ' approval
confirm "$approval" || { echo "Отменено, система не изменена."; exit 0; }
[[ $desktop != 3 ]] || { echo "Plasma 5 не поддерживается этим набором." >&2; exit 1; }
[[ $desktop != 4 ]] || { echo "Уточните версию Plasma и запустите снова." >&2; exit 1; }

packages=(git kvantum-qt6)
[[ $screenshots != 1 ]] || packages+=(spectacle)
case $pkg in
  1) sudo pacman -S --needed "${packages[@]}" ;;
  2) command -v pamac >/dev/null || { echo "pamac не найден." >&2; exit 1; }; pamac install "${packages[@]}" ;;
  3) for p in "${packages[@]}"; do pacman -Q "$p" >/dev/null 2>&1 || { echo "Не установлен обязательный пакет $p." >&2; exit 1; }; done ;;
esac
mkdir -p "$WORK_DIR"
if [[ -d "$WORK_DIR/theme/.git" ]]; then git -C "$WORK_DIR/theme" pull --ff-only; else git clone --depth 1 "$REPO_URL" "$WORK_DIR/theme"; fi
installer=$(find "$WORK_DIR/theme" -maxdepth 3 -type f \( -name install.sh -o -name install-theme.sh \) -print -quit)
[[ -n $installer ]] || { echo "Не найден установщик темы. Файлы доступны в $WORK_DIR/theme." >&2; exit 1; }
if grep -q -- '--apply-dark' "$installer"; then bash "$installer" --apply-dark --ux; else bash "$installer"; fi
[[ $layout != 2 ]] || echo "Для GRID OS Launcher включите режим редактирования панели KDE и добавьте апплет GRID OS Launcher."
[[ $screenshots != 1 ]] || echo "Spectacle установлен. Настройте Print для действия «Открыть Spectacle без снимка» в Настройки системы → Клавиатура → Комбинации клавиш."
if [[ $monitors == 2 ]]; then (systemsettings kcm_kscreen 2>/dev/null || systemsettings) & fi
echo "Готово. Перезайдите в KDE, чтобы тема полностью применилась."
