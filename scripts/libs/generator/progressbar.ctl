#uses "classes/Log.ctl"
/**
 * \file            progressbar.ctl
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
/*             Start of the function block                 */
/***********************************************************/

/*
 * Some logic may not work correctly, you will need to make edits.
 */

/*
 * \brief           Функция включения прогресс бара для загрузки одного из выбранных элементов в чекбоксе
 * \note            Функция вызывается внутри любой функции setConfig, например: setCommonConfig
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void onProgressBars(dyn_anytype &pBars, anytype &pBarMain, int numConfig = -1) {

    if(numConfig >= 0) {

        pBars[numConfig + 1].DisplayLoading();
        pBarMain.DisplayLoading();
    }
}
/*
 * \brief           Функция останова потоков для прогресс баров
 * \note            Текущее значение сбрасывается и прогресс бар становится невидимым
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void stopThreadInProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox, bool isalldata, shape circle) {

    for (int i = 0; i < checkBox.itemCount(); i++) {

        if (isalldata || checkBox.state(i))
            pBars[i + 1].StopDisplayLoading();
    }

    pBarMain.StopDisplayLoading();
    circle.stop();
}
/*
 * \brief           Функция запуска потоков для прогресс баров
 * \note            Потоки нужны чтобы был доступен функицонал панели
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void startThreadInProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox, bool isalldata, shape circle) {

    for (uint i = 0; i < checkBox.itemCount(); i++) {

        if (isalldata || checkBox.state(i))
            pBars[i + 1].StartDisplayLoading();
    }

    pBarMain.StartDisplayLoading();
    circle.start();

}
/*
 * \brief           Функция установки максимальных значений для прогресс баров
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setMaxValueToProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox, bool isalldata, int dp = 1, int dpe = 1, int dpt = 1) {

    dyn_string ds;
    int        value, sum;
    string     text;

    for (uint i = checkBox.itemCount() - 1; i >= 0; i--) {

        value  = 0;
        text   = checkBox.text(i);
        ds     = stringToDynString(text, " ");

        switch (ds[ds.count()])
        {
            case "_original":
            case "_common":
            case "_alert_hdl":
            case "_archive":
              value = dpe;
              break;
            case "dpt":
              value = dpt;
              break;
            case "dp":
              value = 2 * dp;
              break;
            case "_address":
              if (ds[1] == "Upload")
                value = 2 * dpe;
              else
                value = dpe;
              break;
        }

        if (isalldata || checkBox.state(i)) {

            pBars[i + 1].setMaxValue(value);
            sum += value;
        }
    }

    pBarMain.setMaxValue(sum);
}
/*
 * \brief           Функция установки минимального и текущего значений для прогресс баров
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setMinValueToProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox, bool isalldata) {

    for (uint i = 0; i < checkBox.itemCount(); i++) {

        if (isalldata || checkBox.state(i)) {

            pBars[i + 1].setCurrentValue(0);
            pBars[i + 1].setMinValue(0);
        }
    }

    pBarMain.setCurrentValue(0);
    pBarMain.setMinValue(0);
}
/*
 * \brief           Функция инициализации свойств у виджетов прогресс баров.
 * \note            Инициализуруется минимальное, максимальное и текущее значение.
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void initProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox, bool isalldata) {

    for (uint i = 0; i < checkBox.itemCount(); i++) {

        if (isalldata || checkBox.state(i))
            pBars[i + 1].InitProgressBar();
    }

    pBarMain.InitProgressBar();
}
/*
 * \brief           Функция сброса параметров прогресс баров
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void resetProgressBars(dyn_anytype &pBars, anytype &pBarMain, shape checkBox) {

    for (int i = 1; i < checkBox.itemCount(); i++) {

        pBars[i].setMaxValue(1);
        pBars[i].setMinValue(0);
        pBars[i].setCurrentValue(0);
    }

    pBarMain.setMaxValue(1);
    pBarMain.setMinValue(0);
    pBarMain.setCurrentValue(0);
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
