#uses "classes/Log.ctl"
#uses "generator/locale.ctl"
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

    // Номер категории одинаков во всех переводах. Адрес и драйвер читаются отдельно.
    int sum = 0;
    bool upload = pBarMain.getShapeName() == "ProgressBarUpload";
    for (int i = 0; i < checkBox.itemCount(); i++) {
        int value = i == 0 ? dpt : (i == 1 ? 2 * dp : dpe);
        if (i == 4 && upload) value *= 2;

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

    for (int i = 1; i <= checkBox.itemCount(); i++) {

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

// Библиотека используется несколькими панелями Vision. У каждой операции
// свой владелец, чтобы нажатие «Остановить» не затронуло другое окно.
mapping genJobs;

string genJobKey() {
    return myModuleName() + "|" + myPanelName();
}

void genJobBegin() {
    genJobs[genJobKey()] = makeMapping("stop",false,"allow",true,"part","","phase","","last","","step","","stamp",getCurrentTime());
    setValue("StopWorkBtn","visible",true,"enabled",true);
}

bool genJobCancelled() {
    string key = genJobKey();
    return mappingHasKey(genJobs,key) && (bool)genJobs[key]["stop"];
}

void genJobRequestStop() {
    string key = genJobKey();
    if (!mappingHasKey(genJobs,key) || !genJobs[key]["allow"] || genJobs[key]["stop"]) return;
    genJobs[key]["stop"] = true;
    setValue("StopWorkBtn","enabled",false);
    setValue("MainScope","text",genText("Stopping after the current operation…","Остановка после текущей операции…"));
}

// После отправки запроса ждём ответ и проверяем результат. В этот момент
// уже нельзя отменить запрос, как и прервать запись открытого файла.
void genJobPhase(string phase, bool allow = true, string part = "") {
    string key = genJobKey();
    if (!mappingHasKey(genJobs,key)) return;
    genJobs[key]["allow"] = allow;
    if (part != "") genJobs[key]["part"] = part + " · ";
    genJobs[key]["phase"] = (string)genJobs[key]["part"] + phase;
    genJobs[key]["step"] = "";
    setValue("StopWorkBtn","enabled",allow && !genJobCancelled());
    if (allow) genJobs[key]["last"] = genJobs[key]["phase"];
    setValue("MainScope","text",(string)genJobs[key]["phase"]);
}

// done — число пройденных объектов этапа, а не число подтверждённых записей.
// Даём обработчику кнопки время между запросами, не замедляя каждую строку.
bool genJobStep(string unit, int done, int total, string tag = "") {
    string key = genJobKey();
    if (!mappingHasKey(genJobs,key)) return true;
    bool allow = genJobs[key]["allow"];
    bool stopping = allow && (bool)genJobs[key]["stop"];
    time now = getCurrentTime();
    time stamp = genJobs[key]["stamp"];
    if (!stopping && unit == genJobs[key]["step"] && done < total && (float)(now - stamp) < 0.10) return true;
    string line = (string)genJobs[key]["phase"] + " · " + unit + " " + (string)done + "/" + (string)total;
    if (tag != "") line += " · " + tag;
    genJobs[key]["step"] = unit;
    genJobs[key]["stamp"] = now;
    if (allow) genJobs[key]["last"] = line;
    // При остановке уточняем число пройденных объектов даже между обновлениями экрана.
    if (stopping) return false;
    setValue("MainScope","text",line);
    delay(0,1);
    return !allow || !genJobCancelled();
}

string genJobEnd() {
    string key = genJobKey(), result;
    if (genJobCancelled()) result = genText("Stopped · ", "Остановлено · ") + (string)genJobs[key]["last"];
    genJobs.remove(key);
    setValue("StopWorkBtn","enabled",false,"visible",false);
    return result;
}
