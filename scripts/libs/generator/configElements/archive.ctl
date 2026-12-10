#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "generator/helper.ctl"
#uses "classes/Log.ctl"
/*
 * \file            archive.ctl
 */
/*
 * \note            You can rewrite functions if they arn't working correctly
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
DPATTR_VALUE_SMOOTH                 0      Value-dependent smoothing or Off
DPATTR_TIME_SMOOTH	                 1      Time-dependent smoothing
DPATTR_TIME_AND_VALUE_SMOOTH	       2      Combined smoothing - AND
DPATTR_TIME_OR_VALUE_SMOOTH         3      Combined smoothing - OR
DPATTR_COMPARE_OLD_NEW              4      Old/new comparison
DPATTR_OLD_NEW_AND_TIME_SMOOTH      5      Old/new comparison AND time
DPATTR_OLD_NEW_OR_TIME_SMOOTH       6      Old/new comparison OR time
DPATTR_VALUE_REL_SMOOTH             7      Smoothing with relative deadband values
DPATTR_TIME_AND_VALUE_REL_SMOOTH    8      Smoothing time-dependent AND with relative deadband values
DPATTR_TIME_OR_VALUE_REL_SMOOTH     9      Smoothing time-dependent OR with relative deadband values
*/

/*
ddaAttrArray[i][1] = archiveType
ddaAttrArray[i][2] = archiveClass
ddaAttrArray[i][3] = archiveInterv
ddaAttrArray[i][4] = archiveIntervtype
ddaAttrArray[i][5] = archiveStdType
ddaAttrArray[i][6] = archiveStdTol
ddaAttrArray[i][7] = archiveStdTime
ddaAttrArray[i][8] = archiveRoundVal
ddaAttrArray[i][9] = archiveRoundInv
*/
bool getNgaGroups(dyn_string &dpNga) {

    string      dpPattern, dpTypeNga;
    bool        ignoreCase;

    dpPattern     = "*";
    dpTypeNga     = "_NGA_Group";
    ignoreCase    = false;
    dpNga         = dpNames(dpPattern, dpTypeNga, ignoreCase);

    for (int i = 1; i <= dynlen(dpNga); i++)
        dpNga[i] = dpSubStr(dpNga[i], DPSUB_DP);

    return true;
}

/*
 * \brief           Заменяет настройки архива NGA для одного DPE.
 * \note            Проверяем все диапазоны до снятия _archive. Ошибка даже в последнем диапазоне должна сохранить прежний архив.
 */
bool nga(string dpe, int elementType, int archiveSettingExist, bool archiveArchive, dyn_dyn_anytype ddaAttrArray, dyn_string dpNga) {

    if (elementType != DPEL_UINT &&
        elementType != DPEL_INT &&
        elementType != DPEL_FLOAT &&
        elementType != DPEL_ULONG &&
        elementType != DPEL_LONG &&
        elementType != DPEL_BOOL &&
        elementType != DPEL_STRING &&
        elementType != DPEL_CHAR &&
        elementType != DPEL_BLOB &&
        elementType != DPEL_DPID &&
        elementType != DPEL_LANGSTRING  &&
        elementType != DPEL_STRUCT &&
        elementType != DPEL_BIT32 &&
        elementType != DPEL_BIT64 &&
        elementType != DPEL_TIME) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("This DPE type does not support archiving", "Тип DPE не поддерживает архивирование"), MessageType::error));
        return false;
    }

    if (archiveSettingExist != DPCONFIG_DB_ARCHIVEINFO || dynlen(ddaAttrArray) == 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Skipped invalid archiveSettingExist: ", "Заполнять не будем. Некорректное значение у переменной archiveSettingExist: ") + archiveSettingExist;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return false;
    }

    for (int i = 1; i <= dynlen(ddaAttrArray); i++) {

        if (ddaAttrArray[i][1] != DPATTR_ARCH_PROC_VALARCH && ddaAttrArray[i][1] != DPATTR_ARCH_PROC_SIMPLESM) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Skipped invalid archiveType: ", "Заполнять не будем. Некорректное значение у переменной archiveType: ") + ddaAttrArray[i][1];
            messagelist.addMessage(Message(smsg, MessageType::error));
            return false;
        }

        if (ddaAttrArray[i][2] == "") {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Skipped invalid archiveClass: ", "Заполнять не будем. Некорректное значение у переменной archiveClass: ") + ddaAttrArray[i][2];
            messagelist.addMessage(Message(smsg, MessageType::error));
            return false;
        }

        if (!dpNga.contains(ddaAttrArray[i][2])) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Skipped missing NGA archive group: ", "Заполнять не будем. Нет архивной группы у NGA: ") + ddaAttrArray[i][2];
            messagelist.addMessage(Message(smsg, MessageType::error));
            return false;
        }

        if (ddaAttrArray[i][5] < 0 || ddaAttrArray[i][5] > 9) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Skipped invalid archiveStdType: ", "Заполнять не будем. Некорректное значение у переменной archiveStdType: ") + ddaAttrArray[i][5];
            messagelist.addMessage(Message(smsg, MessageType::error));
            return false;
        }

    }

    if (!clearImportConfig(dpe, CONFIG_ARCHIVE_NAME, ARCHIVE_ARCHIVE))
        return false;
    if (!writeImportConfigAttribute(dpe + ":_archive.._type", archiveSettingExist))
        return false;

    for (int i = 1; i <= dynlen(ddaAttrArray); i++) {
        if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_type", ddaAttrArray[i][1]))) return false;
        if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_class", ddaAttrArray[i][2]))) return false;

        /*dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_interv", ddaAttrArray[i][3],
                  dpe + ":" + "_archive" + "." + (string)i + "." + "_interv_type", ddaAttrArray[i][4]);*/

        if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_std_type", ddaAttrArray[i][5]))) return false;

        time t;
        float e;

        e = 0.000001;
        /*If you need verify value of variable then add this check*/
        switch (ddaAttrArray[i][5])
        {
          case DPATTR_VALUE_SMOOTH:
          case DPATTR_VALUE_REL_SMOOTH:

            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_std_tol", ddaAttrArray[i][6]))) return false;
            break;
          case DPATTR_TIME_AND_VALUE_SMOOTH:
          case DPATTR_TIME_OR_VALUE_SMOOTH:
          case DPATTR_TIME_AND_VALUE_REL_SMOOTH:
          case DPATTR_TIME_OR_VALUE_REL_SMOOTH:

            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_std_tol", ddaAttrArray[i][6]))) return false;

            t = (time)((float)t + ddaAttrArray[i][7]);
            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_std_time", t))) return false;
            break;
          case DPATTR_TIME_SMOOTH:
          case DPATTR_OLD_NEW_AND_TIME_SMOOTH:
          case DPATTR_OLD_NEW_OR_TIME_SMOOTH:

            t = (time)((float)t + ddaAttrArray[i][7]);
            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_std_time", t))) return false;
            break;
          case DPATTR_COMPARE_OLD_NEW:
            break;
          default:
            break;
        }

        /*dpSetWait(dpe + ":" + "_archive" + "." + (string)i + "." + "_round_val", ddaAttrArray[i][8],
                  dpe + ":" + "_archive" + "." + (string)i + "." + "_round_inv", ddaAttrArray[i][9]);*/
    }

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_archive" + ".." + "_archive", archiveArchive))) return false;
    return true;
}
/*
 * \Need Test
 */
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void rdb(string dpe, int elementType, int archiveSettingExist, bool archiveArchive, dyn_dyn_anytype ddaAttrArray) {

    messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "rdb function need to edit", MessageType::error));
}
/*
 * \Need Test
 */
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void hdb(string dpe, int elementType, int archiveSettingExist, bool archiveArchive, dyn_dyn_anytype ddaAttrArray) {

    messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "hdb function need to edit", MessageType::error));
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
