# Исходники игр / Game sources

Чтобы поиграть, выберите [готовую игру](README.md) в таблице. Для редактирования скачайте **Code → Download ZIP** с ветки **main** и распакуйте в короткий путь. Например, в `C:\Games\Dev`. Сохраните структуру каталогов.

To play, use the [game downloads](README.md). To edit the games, choose **Code → Download ZIP** on **main** and extract to a short path such as `C:\Games\Dev`. Keep the folder structure intact.

| Проект / Project | Код и ресурсы / Code and data | Дополнительно / Extras |
|---|---|---|
| [Low](Low/) | [Godot 4.7.2](Low/Source/) | [Blender](Low/Blender/) · [graphics_upgrade](Low/graphics_upgrade/) |
| [Medium](Medium/) | [Godot 4.7.2](Medium/Source/) | [Blender](Medium/Blender/) · [graphics_upgrade](Medium/graphics_upgrade/) |
| [High](High/) | [Godot 4.7.2](High/Source/) | [Blender](High/Blender/) · [graphics_upgrade](High/graphics_upgrade/) |
| [Extra-High](Extra-High/) | [Godot 4.7.2](Extra-High/Source/) | [Blender](Extra-High/Blender/) · [graphics_upgrade](Extra-High/graphics_upgrade/) |
| [Max](Max/) | [Godot 4.7.2](Max/Source/) | [Blender](Max/Blender/) · [graphics_upgrade](Max/graphics_upgrade/) |
| [Ultra](Ultra/) | [Godot 4.7.2](Ultra/Source/) | [Blender](Ultra/Blender/) · [graphics_upgrade](Ultra/graphics_upgrade/) |
| [Persistent](Persistent/) | [Godot 4.7.2](Persistent/Source/) | [Blender](Persistent/Blender/) |

## Как открыть проект

1. В выбранной папке откройте **Source/project.godot** через менеджер проектов Godot 4.7.2 для Windows x64. Дождитесь импорта и нажмите **F5**. У Persistent много текстур, первый импорт может занять несколько минут.
2. Для сборки поставьте шаблоны экспорта Godot 4.7.2. В меню «Проект → Экспорт» выберите Windows и укажите отдельную папку вывода. Переносите весь результат экспорта вместе с PCK и нативными библиотеками, если они созданы.
3. В **Blender** лежат редактируемые сцены. Готовая графика уже включена в **Source**. Код нативных расширений находится в **Ultra/Source/native** и **Persistent/Source/native/press**. В Persistent файл parish.lfb хранится со сжатием Zstandard в формате Godot. Загрузчик читает его автоматически.

## Opening a project

1. Import **Source/project.godot** from your chosen folder in Godot 4.7.2 for Windows x64. Wait for the import to finish and press **F5**. The first import of Persistent can take several minutes.
2. Install the matching export templates. Select the Windows preset in **Project → Export** and pick a separate output folder. Keep the executable together with any exported PCK and native libraries.
3. Editable scenes are in **Blender**. The game assets are already included in **Source**. Native code is in **Ultra/Source/native** and **Persistent/Source/native/press**. Persistent reads parish.lfb directly from the Godot Zstandard format.

## Материалы / Assets

Вспомогательные скрипты генерации могут требовать Python, Blender, исходные наборы сторонних авторов или дополнительные библиотеки. Готовые ресурсы уже лежат в проектах. Личные настройки, кэш и журналы в комплект не входят. [Лицензия](LICENSE) и условия сторонних авторов сохраняются.

Optional generation tools may need Python, Blender, original third-party datasets or additional libraries. The projects include the prepared assets. Personal settings, caches and logs are excluded. See the [license](LICENSE) and the third-party notices.
