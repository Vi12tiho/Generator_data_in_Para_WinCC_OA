/*
 * \file            styles.ctl
 */
/*
  Generatordb its mass configurator of data points in Para based on json-file

  This file is part of generatordb

  Copyright (C) 2026  Vlad P.

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see <http://www.gnu.org/licenses/>.

  Contacts:             ba3ing471@gmail.com
 */

/***********************************************************/
/*            A block of styles for buttons                */
/***********************************************************/

/*
 * \note            Ссылка на классы виджетов: https://www.winccoa.com/documentation/WinCCOA/latest/en_US/Native_GEDI/Referenz_Native_GEDI-64.html
 */
/*
 * \note            Стили в этой библиотеке будут распространяться когда панель/и будут/ет запущена/ы а не при открытии для редактирования. Если хотите чтобы стили распространялись при редактировании и запуске то нужен файлик stylesheet.css в /projectpath/config/
 */
/*
 * \note                                Примеры объявления селектора стилей для виджетов:

 * \QPushButton#objName                 Применение стиля к кнопке с именем objName
 * \QPushButton[type = \"typeName\"]    Применение стиля к кнопке/ам с типом typeName
 * \TrendQT QPushButton#objName         Селектор, позволяющий применить стили к кнопке objName исключительно в контексте виджета TrendQT
 * \MultiLabeledParent>QCheckBox
 * \QPushButton:hover:pressed           Применение стиля к кнопке/ам при событии наведения и нажатия одновременно
 * \QPushButton::text
 * \PanelQT#panelName QPushButton       Применение стиля к кнопке/ам которая/ые находи/ятся внутри панели panelName

 */
/*
 * \note            Стиль для кнопки в любой момент времени: активна, неактивна, наведен курсор, не наведен курсор, нажата и тд.
 */
const string PushButtonStyleMain        = "QPushButton {" +
                                              /*Фон и границы*/
                                              "background-color: ;" +                                                                     /*цвет фона*/
                                              "border: 1px solid #B9C5C5;" +                                                              /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                              "border-width: 1px;" +                                                                      /*толщина границы*/
                                              "border-style: ;" +                                                                         /*стиль границы*/
                                              "border-color: ;" +                                                                         /*цвет границы*/
                                              "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                              "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                              /*Текст и шрифт*/
                                              "color: #616969;" +                                                                         /*цвет текста*/
                                              "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                              "font-size: 1px;" +                                                                         /*размер шрифта*/
                                              "font-weight: ;" +                                                                          /*насыщенность*/
                                              "font-style: ;" +                                                                           /*стиль*/
                                              /*"font: bold 1px;" +*/
                                              /*Размеры и позиционирование*/
                                              "width: 1px;" +                                                                             /*ширина*/
                                              "height: 1px;" +                                                                            /*высота*/
                                              "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                              "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                              "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                              "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                              /*Иконки и субэлементы*/
                                              "image: url(:/icons/menu_arrow.png);" +                                                     /*иконка*/
                                              "subcontrol-position: right center;" +                                                      /**/
                                              "icon-size: 1px;" +                                                                         /*размер иконки*/
                                              /*Прочие свойства*/
                                              "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                              "cursor: ;" +                                                                               /*вид курсора при наведении*/
                                              "box-shadow: ;" +                                                                           /*тень*/
                                              "spacing: 1px;" +                                                                           /*расстояние между флажком и текстом (в пикселях)*/
                                          "}";
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях
 */
/*
 * \note            Стиль кнопки когда она активна для взаимодейтсвия
 */
const string PushButtonStyleEnabled     = "QPushButton:enabled {" +
                                          "}";
/*
 * \note            Стиль кнопки когда она неактивна для взаимодейтсвия
 */
const string PushButtonStyleDisabled    = "QPushButton:disabled {" +
                                          "}";
/*
 * \note            Стиль кнопки когда курсор мыши находится над кнопкой
 */
const string PushButtonStyleHover       = "QPushButton:hover {" +
                                          "}";
/*
 * \note            Стиль кнопки когда курсор мыши находится не над кнопкой(можно не использовать, поскольку есть стиль на активную кнопку)
 */
const string QPushButtonStyleNonHover   = "QPushButton:!hover {" +
                                          "}";
/*
 * \note            Стиль кнопки когда кнопка нажата
 */
const string QPushButtonStylePressed    = "QPushButton:pressed {" +
                                          "}";
/*
 * \note            Стиль кнопки когда кнопка в активированном (включённом) состоянии. Актуально только для переключаемых кнопок. То есть вы нажали на кнопку и она сохранила свое нажатое состояние (не отжимается обратно)
 */
const string QPushButtonStyleOn         = "QPushButton:on {" +
                                          "}";
/*
 * \note            Стиль кнопки когда кнопка в неактивированном (включённом) состоянии. Актуально только для переключаемых кнопок. То есть вы нажали на кнопку и она вернула свое отжатое(обычное) состояние
 */
const string QPushButtonStyleOff        = "QPushButton:off {" +
                                          "}";
/*
 * \note            @@@
 */
const string QPushButtonStyleFocus      = "QPushButton:focus {" +
                                          "}";

/***********************************************************/
/*            A block of styles for combo box              */
/***********************************************************/

/*
 * \note            Стиль для поля с выпадающим списком
 */

/*
 * \note            @@@
 */
const string ComboBoxStyleMain          = "QComboBox {" +
                                              /*Фон и границы*/
                                              "background-color: ;" +                                                                     /*цвет фона*/
                                              /*"border: 1px solid #B9C5C5;" +*/                                                          /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                              "border-width: 1px;" +                                                                      /*толщина границы*/
                                              "border-style: ;" +                                                                         /*стиль границы*/
                                              "border-color: ;" +                                                                         /*цвет границы*/
                                              "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                              "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                              /*Текст и шрифт*/
                                              "color: #616969;" +                                                                         /*цвет текста*/
                                              "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                              "font-size: 1px;" +                                                                         /*размер шрифта*/
                                              "font-weight: ;" +                                                                          /*насыщенность*/
                                              "font-style: ;" +                                                                           /*стиль*/
                                              "text-align: ;" +                                                                           /*выравнивание текста*/
                                              "text-decoration: ;" +                                                                      /*оформление текста*/
                                              /*"font: bold 1px;" +*/
                                              /*Размеры и позиционирование*/
                                              "width: 1px;" +                                                                             /*ширина*/
                                              "height: 1px;" +                                                                            /*высота*/
                                              "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                              "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                              "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                              "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                              /*Иконки и субэлементы*/
                                              "image: url(:/icons/menu_arrow.png);" +                                                     /*иконка*/
                                              "subcontrol-position: right center;" +                                                      /*положение внутри виджета*/
                                              "icon-size: 1px;" +                                                                         /*размер иконки*/
                                              /*Прочие свойства*/
                                              "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                              "cursor: ;" +                                                                               /*вид курсора при наведении*/
                                              "box-shadow: ;" +                                                                           /*тень*/
                                              "transition: ;" +                                                                           /*плавные переходы*/
                                          "}";
/*
 * \note            Субконтролы (синтаксис ::). Используется для тонкой настройки субэлементов
 */
/*
 * \note            Ниже представлены субэлементы с примерами и их свойства. Все свойства приведены в примере, но вы можете найти больше чем я и свойства не ограничиваются одним словом, можно задать по типу border-left-width и тд.
 */
/*
 * \note            QComboBox::drop-down. Кнопка раскрытия списка (правая часть виджета
 */
/*
                                          QComboBox::drop-down {
                                              subcontrol-origin: padding;                                                                 //откуда отсчитывать позицию (padding, margin, content, border);
                                              subcontrol-position: top right;                                                             //положение внутри виджета (top right, center и т. п.);
                                              width: 20px;
                                              height: 20px;
                                              border-radius: 20px;
                                              border: 1px, solid, #cccccc;
                                              background-color: #f0f0f0;
                                              background-image: url(path/to/arrow.png);
                                              padding: 5px 10px;
                                          }
*/
/*
 * \note            QComboBox::down-arrow. Стрелка внутри кнопки раскрытия.
 */
/*
                                          QComboBox::down-arrow {
                                              image: url(:/icons/down_arrow.png);
                                              subcontrol-position: relative;
                                              width: 12px;
                                              height: 12px;
                                          }
                                          QComboBox::down-arrow:pressed {
                                              position: relative;
                                              top: 1px;
                                              left: 1px;
                                          }
*/
/*
 * \note            QComboBox::item. Элементы в выпадающем списке (каждая строка).
 */
/*
                                          QComboBox::item {
                                              background-color: white;
                                              color: #333333;
                                              padding: 4px 10px;
                                              height: 24px;
                                              border: 1px, solid, #cccccc;
                                          }
                                          QComboBox::item:selected {
                                              background-color: #0078d4;
                                              color: white;
                                          }
*/
/*
 * \note            QComboBox QAbstractItemView. Сам выпадающий список (контейнер для элементов).
 */
/*
                                          QComboBox QAbstractItemView {
                                              background-color: white;
                                              border: 1px solid #cccccc;
                                              border-radius: 4px;
                                              selection-background-color: #0078d4;                                                        //цвет выделения активного элемента;
                                              selection-color: white;                                                                     //цвет текста выделенного элемента.
                                          }
*/
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях. Свойста можно брать с выше приведенного основного QComboBox
 */
/*
 * \note            @@@
 */
const string ComboBoxStyleEnabled       = "QComboBox:enabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleDisabled      = "QComboBox:disabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleHover         = "QComboBox:hover {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleNonHover      = "QComboBox:!hover {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStylePressed       = "QComboBox:pressed {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleOn            = "QComboBox:on {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleOff           = "QComboBox:off {" +
                                          "}";
/*
 * \note            @@@
 */
const string ComboBoxStyleFocus         = "QComboBox:focus {" +
                                          "}";

/***********************************************************/
/*            A block of styles for check box              */
/***********************************************************/

/*
 * \note            Стиль для поля со списком
 */

/*
 * \note            @@@
 */
const string CheckBoxStyleMain          = "QCheckBox {" +
                                              /*Фон и границы*/
                                              "background-color: ;" +                                                                     /*цвет фона*/
                                              /*"border: 1px solid #B9C5C5;" +*/                                                          /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                              "border-width: 1px;" +                                                                      /*толщина границы*/
                                              "border-style: ;" +                                                                         /*стиль границы*/
                                              "border-color: ;" +                                                                         /*цвет границы*/
                                              "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                              "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                              /*Текст и шрифт*/
                                              "color: #616969;" +                                                                         /*цвет текста*/
                                              "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                              "font-size: 1px;" +                                                                         /*размер шрифта*/
                                              "font-weight: ;" +                                                                          /*насыщенность*/
                                              "font-style: ;" +                                                                           /*стиль*/
                                              "text-align: ;" +                                                                           /*выравнивание текста*/
                                              "text-decoration: ;" +                                                                      /*оформление текста*/
                                              /*"font: bold 1px;" +*/
                                              /*Размеры и позиционирование*/
                                              "width: 1px;" +                                                                             /*ширина*/
                                              "height: 1px;" +                                                                            /*высота*/
                                              "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                              "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                              "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                              "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                              /*Иконки и субэлементы*/
                                              "image: url(:/icons/menu_arrow.png);" +                                                     /*иконка*/
                                              "subcontrol-position: right center;" +                                                      /*положение внутри виджета*/
                                              "icon-size: 1px;" +                                                                         /*размер иконки*/
                                              /*Прочие свойства*/
                                              "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                              "cursor: ;" +                                                                               /*вид курсора при наведении*/
                                              "box-shadow: ;" +                                                                           /*тень*/
                                              "transition: ;" +                                                                           /*плавные переходы*/
                                          "}";
/*
 * \note            Субконтролы (синтаксис ::). Используется для тонкой настройки субэлементов
 */
/*
 * \note            Ниже представлены субэлементы с примерами и их свойства. Все свойства приведены в примере, но вы можете найти больше чем я и свойства не ограничиваются одним словом, можно задать по типу border-left-width и тд.
 */
/*
 * \note            QComboBox::indicator. Сам флажок (квадратик, в котором появляется галочка).
 */
/*
                                          QCheckBox::indicator {
                                              width: 16px;
                                              height: 16px;
                                              subcontrol-position: top left;
                                              subcontrol-origin: padding;
                                              border: 1px solid #999999;
                                              border-radius: 3px;
                                              background-color: white;
                                              image: url(:/icons/menu_arrow.png);
                                          }
*/
/*
 * \note            QCheckBox::indicator:checked. Стиль флажка, когда он отмечен (стоит галочка).
 */
/*
                                          QCheckBox::indicator:checked {
                                              background-color: #0078d4;
                                              border-color: #005a9e;
                                          }
*/
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях. Свойста можно брать с выше приведенного основного QCheckBox
 */
/*
 * \note            @@@
 */
const string CheckBoxStyleEnabled       = "QCheckBox:enabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStyleDisabled      = "QCheckBox:disabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStyleHover         = "QCheckBox:hover {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStyleNonHover      = "QCheckBox:!hover {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStylePressed       = "QCheckBox:pressed {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStyleFocused       = "QCheckBox:focused {" +
                                          "}";
/*
 * \note            @@@
 */
const string CheckBoxStyleChecked       = "QCheckBox:checked {" +
                                          "}";

/***********************************************************/
/*           A block of styles for ProgressBar             */
/***********************************************************/

/*
 * \note            Стиль для прогресс бара
 */

/*
 * \note            @@@
 */
const string ProgressBarStyleMain       = "QProgressBar {" +
                                              /*Фон и границы*/
                                              "background-color: ;" +                                                                     /*цвет фона*/
                                              /*"border: 1px solid #B9C5C5;" +*/                                                          /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                              "border-width: 1px;" +                                                                      /*толщина границы*/
                                              "border-style: ;" +                                                                         /*стиль границы*/
                                              "border-color: ;" +                                                                         /*цвет границы*/
                                              "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                              "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                              /*Текст и шрифт*/
                                              "color: #616969;" +                                                                         /*цвет текста*/
                                              "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                              "font-size: 1px;" +                                                                         /*размер шрифта*/
                                              "font-weight: ;" +                                                                          /*насыщенность*/
                                              "font-style: ;" +                                                                           /*стиль*/
                                              "text-align: ;" +                                                                           /*выравнивание текста*/
                                              "text-decoration: ;" +                                                                      /*оформление текста*/
                                              /*"font: bold 1px;" +*/
                                              /*Размеры и позиционирование*/
                                              "width: 1px;" +                                                                             /*ширина*/
                                              "height: 1px;" +                                                                            /*высота*/
                                              "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                              "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                              "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                              "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                              /*Иконки и субэлементы*/
                                              "image: url(:/icons/menu_arrow.png);" +                                                     /*иконка*/
                                              "subcontrol-position: right center;" +                                                      /*положение внутри виджета*/
                                              "icon-size: 1px;" +                                                                         /*размер иконки*/
                                              /*Прочие свойства*/
                                              "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                              "cursor: ;" +                                                                               /*вид курсора при наведении*/
                                              "box-shadow: ;" +                                                                           /*тень*/
                                              "transition: ;" +                                                                           /*плавные переходы*/
                                          "}";
/*
 * \note            Субконтролы (синтаксис ::). Используется для тонкой настройки субэлементов
 */
/*
 * \note            Ниже представлены субэлементы с примерами и их свойства. Все свойства приведены в примере, но вы можете найти больше чем я и свойства не ограничиваются одним словом, можно задать по типу border-left-width и тд.
 */
/*
 * \note            QComboBox::chunk. Отвечают за заполненную часть полосы прогресса. Псевдо‑состояния ::chunk:horizontal
 */
/*
                                          QProgressBar::chunk {
                                              background-color: #0078d4;
                                              border-radius: 6px;
                                          }
 */
/* Градиентное заполнение */
/*
                                          QProgressBar::chunk {
                                              background: qlineargradient(x1: 0, y1: 0, x2: 1, y2: 0,
                                                                        stop: 0 #005a9e, stop: 1 #0078d4);
                                              border-radius: 6px;
                                          }
 */
/* С отступом от краёв */
/*
                                          QProgressBar::chunk {
                                              background-color: #ff0000;
                                              margin: 2px;
                                          }
*/
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях. Свойста можно брать с выше приведенного основного QProgressBar
 */
/*
 * \note            @@@
 */
const string ProgressBarStyleEnabled    = "QProgressBar:enabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ProgressBarStyleDisabled   = "QProgressBar:disabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ProgressBarStyleHover      = "QProgressBar:hover {" +
                                          "}";
/*
 * \note            @@@
 */
const string ProgressBarStyleNonHover   = "QProgressBar:!hover {" +
                                          "}";

/***********************************************************/
/*          A block of styles for Selection list           */
/***********************************************************/

/*
 * \note            Стиль для листа
 */

/*
 * \note            @@@
 */
const string SelectionListStyleMain     = "QListWidget {" +
                                                /*Фон и границы*/
                                                "background-color: ;" +                                                                     /*цвет фона*/
                                                /*"border: 1px solid #B9C5C5;" +*/                                                          /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                                "border-width: 1px;" +                                                                      /*толщина границы*/
                                                "border-style: ;" +                                                                         /*стиль границы*/
                                                "border-color: ;" +                                                                         /*цвет границы*/
                                                "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                                "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                                /*Текст и шрифт*/
                                                "color: #616969;" +                                                                         /*цвет текста*/
                                                "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                                "font-size: 1px;" +                                                                         /*размер шрифта*/
                                                "font-weight: ;" +                                                                          /*насыщенность*/
                                                "font-style: ;" +                                                                           /*стиль*/
                                                "text-align: ;" +                                                                           /*выравнивание текста*/
                                                "text-decoration: ;" +                                                                      /*оформление текста*/
                                                /*"font: bold 1px;" +*/
                                                /*Размеры и позиционирование*/
                                                "width: 1px;" +                                                                             /*ширина*/
                                                "height: 1px;" +                                                                            /*высота*/
                                                "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                                "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                                "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                                "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                                /*Иконки и субэлементы*/
                                                "image: url(:/icons/menu_arrow.png);" +                                                     /*иконка*/
                                                "subcontrol-position: right center;" +                                                      /*положение внутри виджета*/
                                                "icon-size: 1px;" +                                                                         /*размер иконки*/
                                                /*Прочие свойства*/
                                                "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                                "cursor: ;" +                                                                               /*вид курсора при наведении*/
                                                "box-shadow: ;" +                                                                           /*тень*/
                                                "outline: ;" +                                                                              /*тень*/
                                                "show-decoration-selected: ;" +                                                             /*управляет выделением (булево значение)*/
                                            "}";
/*
 * \note            Субконтролы (синтаксис ::). Используется для тонкой настройки субэлементов
 */
/*
 * \note            Ниже представлены субэлементы с примерами и их свойства. Все свойства приведены в примере, но вы можете найти больше чем я и свойства не ограничиваются одним словом, можно задать по типу border-left-width и тд.
 */
/*
 * \note            QListWidget::item. Базовый стиль для каждого элемента списка.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              padding: 4px 8px;
                                              margin: 1px 0;
                                              height: 24px;
                                              border: 1px solid #999999;
                                              border-radius: 3px;
                                              text-align: ;
                                              padding: ;
                                          }
*/
/*
 * \note            QListWidget::item:selected. Стиль для выделенного элемента.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              border-radius: 3px;
                                          }
*/
/*
 * \note            QListWidget::item:hover. Стиль при наведении курсора на элемент.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              border-radius: 3px;
                                          }
*/
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях. Свойста можно брать с выше приведенного основного QProgressBar
 */
/*
 * \note            @@@
 */
const string SelectionListStyleEnabled  = "QListWidget:enabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string SelectionListStyleDisabled = "QListWidget:disabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string SelectionListStyleFocus    = "QListWidget:focus {" +
                                          "}";


/***********************************************************/
/*                A block of styles for Tab                */
/***********************************************************/

/*
 * \note            Стиль для таб
 */

/*
 * \note            @@@
 */
const string TabStyleMain               = "QTabWidget {" +
                                                /*Фон и границы*/
                                                "background-color: ;" +                                                                     /*цвет фона*/
                                                /*"border: 1px solid #B9C5C5;" +*/                                                          /*общая граница (сокращённая запись: ширина, стиль, цвет)*/
                                                "border-width: 1px;" +                                                                      /*толщина границы*/
                                                "border-style: ;" +                                                                         /*стиль границы*/
                                                "border-color: ;" +                                                                         /*цвет границы*/
                                                "border-radius: 1px;" +                                                                     /*радиус скругления углов*/
                                                "padding: ;" +                                                                              /*внутренние отступы (от текста до края кнопки)*/
                                                /*Текст и шрифт*/
                                                "color: #616969;" +                                                                         /*цвет текста*/
                                                "font-family: Arial, Helvetica;" +                                                          /*гарнитура шрифта*/
                                                "font-size: 1px;" +                                                                         /*размер шрифта*/
                                                "font-weight: ;" +                                                                          /*насыщенность*/
                                                "font-style: ;" +                                                                           /*стиль*/
                                                /*"font: bold 1px;" +*/
                                                /*Размеры и позиционирование*/
                                                "width: 1px;" +                                                                             /*ширина*/
                                                "height: 1px;" +                                                                            /*высота*/
                                                "min-width: 1px;" +                                                                         /*минимальные размеры*/
                                                "min-height: 1px;" +                                                                        /*минимальные размеры*/
                                                "max-width: 1px;" +                                                                         /*максимальные размеры*/
                                                "max-height: 1px;" +                                                                        /*максимальные размеры*/
                                                /*Прочие свойства*/
                                                "opacity: ;" +                                                                              /*прозрачность, 0.0-1.0*/
                                            "}";
/*
 * \note            Субконтролы (синтаксис ::). Используется для тонкой настройки субэлементов
 */
/*
 * \note            Ниже представлены субэлементы с примерами и их свойства. Все свойства приведены в примере, но вы можете найти больше чем я и свойства не ограничиваются одним словом, можно задать по типу border-left-width и тд.
 */
/*
 * \note            QListWidget::item. Базовый стиль для каждого элемента списка.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              padding: 4px 8px;
                                              margin: 1px 0;
                                              height: 24px;
                                              border: 1px solid #999999;
                                              border-radius: 3px;
                                              text-align: ;
                                              padding: ;
                                          }
*/
/*
 * \note            QListWidget::item:selected. Стиль для выделенного элемента.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              border-radius: 3px;
                                          }
*/
/*
 * \note            QListWidget::item:hover. Стиль при наведении курсора на элемент.
 */
/*
                                          QListWidget::item {
                                              background-color: transparent;
                                              color: #333333;
                                              border-radius: 3px;
                                          }
*/
/*
 * \note            Ниже представлены Состояния (псевдо‑классы). Применяются к кнопке в определённых состояниях. Свойста можно брать с выше приведенного основного QProgressBar
 */
/*
 * \note            @@@
 */
const string ListWidgetStyleEnabled     = "QListWidget:enabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ListWidgetStyleDisabled    = "QListWidget:disabled {" +
                                          "}";
/*
 * \note            @@@
 */
const string ListWidgetStyleFocus       = "QListWidget:focus {" +
                                          "}";

// QLineEdit - Text Field QTableView
