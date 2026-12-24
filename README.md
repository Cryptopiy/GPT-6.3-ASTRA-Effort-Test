# GPT 6.3 Astra · Effort Test

**[Исходники и сборка / Source and build instructions](SOURCES.md)**

**7 гоночных игр для Windows x64** · **7 racing games for Windows x64**

[Русский](#ru) · [English](#en) · [Cryptopiy на YouTube / YouTube channel](https://www.youtube.com/@cryptopiy_)

Нажмите имя EXE в таблице, чтобы скачать ZIP нужной игры. Для главной игры ролика выберите **Persistent → Linefall.exe**.

Click an EXE name in the table to download that game's ZIP. For the featured game, choose **Persistent → Linefall.exe**.

| Режим / Effort | Игра / Game | Скачать ZIP и запустить / Download ZIP and run | Размер / Size |
|---|---|---|---:|
| [Low](Low/) | Sierra Afterglow | [Sierra.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Low-Sierra-Win64.zip) | 69 MB |
| [Medium](Medium/) | Vela Coast | [VelaCoast.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Medium-VelaCoast-Win64.zip) | 96 MB |
| [High](High/) | Daybreak · Costa Alba | [Daybreak.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/High-Daybreak-Win64.zip) | 192 MB |
| [Extra High](Extra-High/) | Solara · Grand Tour | [Solara.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Extra-High-Solara-Win64.zip) | 204 MB |
| [Max](Max/) | Skylane | [Skylane.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Max-Skylane-Win64.zip) | 154 MB |
| [Ultra](Ultra/) | Ridgeway | [Ridgeway.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Ultra-Ridgeway-Win64.zip) | 167 MB |
| [Persistent](Persistent/) | Linefall | [Linefall.exe](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/download/v1.0/Persistent-Linefall-Win64.zip) | 787 MB |

<a id="ru"></a>

## Как запустить игру

1. Выберите строку в таблице и нажмите на имя файла в третьем столбце. Архив появится в папке «Загрузки». Игры скачиваются по отдельности.
2. Нажмите правой кнопкой на ZIP, выберите **«Извлечь все…»** и затем **«Извлечь»**. Откройте появившуюся папку.
3. Дважды щёлкните по файлу игры с типом **«Приложение»**. Windows может скрывать окончание `.exe`. В каждой папке одно приложение. Для Ultra и Persistent оставьте DLL рядом с ним.
4. Дождитесь загрузки. Удерживайте **W** для разгона, поворачивайте **A / D**. Клавиша **S** тормозит, затем включает задний ход. **Пробел** — ручник. Сменить камеру можно клавишей **C**, открыть гараж — **Tab**, карту — **M**.

Для краш-теста в **Linefall** нажмите **F2 → Полигон удара → Enter**, зажмите **W** и нажмите **T**, чтобы повторить попытку.

**Если не запускается.** Проверьте, что у вас 64-разрядная Windows и что вы открыли распакованную папку. Если не хватает DLL, заново извлеките весь архив. Не скачивайте библиотеки с посторонних сайтов. При первом запуске подготовка графики может занять время.

<a id="en"></a>

## How to start playing

1. Pick a game in the table and click the filename in the third column. Look in **Downloads** for the ZIP. Each download contains one game.
2. Right-click the ZIP, select **Extract All…**, then **Extract**. Open the extracted folder.
3. Double-click the game file marked **Application**. Windows may hide the `.exe` extension. Each game has one application. Keep the included DLL next to the executable for Ultra and Persistent.
4. Wait for the road to load. Hold **W** to accelerate, steer with **A / D** and hold **S** to brake and reverse. **Space** is the handbrake. Press **C** for the camera, **Tab** for the garage and **M** for the map.

To try the **Linefall** crash test press **F2**, select **Полигон удара** (Crash test), press **Enter** and hold **W**. Press **T** to repeat.

**If it won't start.** Check that you have 64-bit Windows and opened the extracted folder. If a DLL is missing, extract the complete ZIP again. Avoid third-party DLL sites. The first launch may take time to prepare graphics.

## Скачали весь репозиторий? · Downloaded the repository?

**RU** Если вы выбрали **Code → Download ZIP**, распакуйте папку, откройте нужный режим и дважды нажмите **Play.cmd**. Для первого запуска нужны Windows 10/11 x64 и интернет. Скрипт скачивает с GitHub только выбранную игру, проверяет контрольные суммы и помещает архив и игру в подпапку Windows. Храните папку в месте, куда разрешено записывать файлы. Дальше можно запускать без сети. Если скрипты отключены, используйте прямые ссылки в таблице.

**EN** If you used **Code → Download ZIP**, extract the folder, open an effort folder and double-click **Play.cmd**. The first run needs Windows 10/11 x64 and internet access. This launcher downloads only the selected game from GitHub, checks its hashes and puts the archive and game in the Windows subfolder. Keep the folder in a writable location. Later launches work offline. If scripts are disabled, use the direct links in the table.

## Версии и языки · Builds and languages

Игры работают без установки Godot и Blender. Инструкции на двух языках есть и в каждом архиве в файле **START-RU-EN.txt**. Интерфейсы сохранены как в ролике. Low и Medium в основном на английском, остальные пять — преимущественно на русском.

No Godot or Blender installation is required. Each ZIP includes a bilingual **START-RU-EN.txt**. In-game interfaces match the video. Low and Medium use mostly English, the other five mainly Russian.

| Русский | English | Русский | English |
|---|---|---|---|
| Гараж | Garage | Испытания | Challenges |
| Карта | Map | Кольцо | Circuit |
| Гонка | Race | Настройки | Settings |
| Старт | Start | Параметры | Options |
| Назад | Back | Выход | Exit |

## Кадры из игр · In-game screenshots

| [Low](Low/) | [Medium](Medium/) | [High](High/) |
|---|---|---|
| ![Sierra](Low/screenshot.jpg) | ![Vela Coast](Medium/screenshot.jpg) | ![Daybreak](High/screenshot.jpg) |
| [Extra High](Extra-High/) | [Max](Max/) | [Ultra](Ultra/) |
| ![Solara](Extra-High/screenshot.jpg) | ![Skylane](Max/screenshot.jpg) | ![Ridgeway](Ultra/screenshot.jpg) |

**[Persistent · Linefall](Persistent/)**

[![Linefall](Persistent/screenshot.jpg)](Persistent/)

## Использование и авторство · Use and credit

Разрешены модификации, распространение, видео и коммерческое использование. При публикации или распространении укажите канал автора.

Modifications, redistribution, videos and commercial use are permitted. When sharing or using publicly, credit the author's channel.

> Cryptopiy — https://www.youtube.com/@cryptopiy_

[Лицензия · License](LICENSE) · [Сторонние материалы · Third-party notices](NOTICE.md) · [SHA-256](SHA256SUMS.txt) · [Все сборки · All builds](https://github.com/Cryptopiy/GPT-6.3-ASTRA-Effort-Test/releases/tag/v1.0)
