#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "generator/helper.ctl"
#uses "classes/Log.ctl"

/*
 * \file            alerthdl.ctl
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
dyn_string      alerthdlPanelParam, dsConfigs, alerthdlSumAlerts, alerthdlDpList;

dyn_atime       alerthdlAlerts;

dyn_anytype     alerthdlAddValues, alerthdlSet;

anytype         alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit, alerthdlValue;

bit64           alerthdlStatus64Pattern, alerthdlValueStatus64;

bit32           alerthdlState;

time            alerthdlAckTime, alerthdlCameTime, alerthdlGoneTime, alerthdlDelDate, alerthdlPartner, alerthdlSystemTime;

langString      alerthdlAbbr, alerthdlActStateText, alerthdlActText, alerthdlDestText, alerthdlHang, alerthdlHelp, alerthdlText, alerthdlText0, alerthdlText1, alerthdlWentText;

uint            alerthdlAckUser;

unsigned        alerthdlNumRanges;

int             alerthdlAck, alerthdlAckState, alerthdlAckType, alerthdlActRange, alerthdlActState, alerthdlActStateRange, alerthdlCameTimeIdx, alerthdlGoneTimeIdx,
                alerthdlDest, alerthdlEvent, alerthdlFilterThreshold, alerthdlMinPrio, alerthdlOrder, alerthdlOrigHdl, alerthdlPartnIdx, alerthdlType,
                elementType, err; // maybe alerthdlHystType

string          alerthdlAbbrPattern, alerthdlActStateColor, alerthdlActStateForeColor, alerthdlActStateFontStyle, alerthdlAddText, alerthdlAlertColor, alerthdlAlertForeColor,
                alerthdlAlertFontStyle, alerthdlAlertId, alerthdlClass, alerthdlComment, alerthdlDpPattern, alerthdlEscalationClass, alerthdlMappedText, alerthdlMatch, alerthdlPanel,
                alerthdlPartnerAlertId, alerthdlPrioPattern, alerthdlStatus64Match, dpe;

char            alerthdlActPrior; // maybe alerthdlMinPrio

bool            alerthdlAckDeletes, alerthdlAckHasPrio, alerthdlAckOblig, alerthdlAckPssible, alerthdlAckable, alerthdlActive, alerthdlArchive, alerthdlCameAck, alerthdlDelete,
                alerthdlDirection, alerthdlDiscreteStates, alerthdlHystType, alerthdlFiltered, alerthdlForceFiltered, alerthdlFilterActive, alerthdlForceFilterActive,
                alerthdlImpulse, alerthdlInactAck, alerthdlLowerIncl, alerthdlLast, alerthdlLastOfAll, alerthdlMultiInstance, alerthdlNeg,
                alerthdlNonAck, alerthdlObcolete, alerthdlOkRange, alerthdlOldestAck, alerthdlOrigHdl, alerthdlParam, alerthdlSingleAck,
                alerthdlSum, alerthdlUpperIncl, alerthdlVisible, isGood; // maybe alerthdlOrigHdl
 */
// Обработчик вызывает эту функцию после проверки класса или диапазонов аларма.
// Только теперь можно снять действующий _alert_hdl и записать новый тип.
bool createImportAlert(string dpe, mapping attributes, int expectedType) {
    if (attributes[ALERT_HDL_TYPE] != expectedType) {
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("The _alert_hdl type is incompatible with this element", "Тип _alert_hdl не подходит для этого элемента"), MessageType::warning));
        return false;
    }
    if (!clearImportConfig(dpe, CONFIG_ALERT_HDL_NAME, ALERT_HDL_ACTIVE))
        return false;
    return writeImportConfigAttribute(dpe + ":_alert_hdl.._type", expectedType);
}

/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
bool setAlerthdlBoolDataType(string dpe, mapping attributes, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive, bool alerthdlMultiInstance, bool alerthdlDiscreteStates) {

    bit64           alerthdlStatus64Pattern;
    langString      alerthdlText, alerthdlText0, alerthdlText1, alerthdlWentText;
    uint            alerthdlAckUser;
    int             alerthdlType, alerthdlOrigHdl; // maybe alerthdlHystType
    string          alerthdlAddText, alerthdlClass, alerthdlMatch, alerthdlStatus64Match;
    bool            alerthdlImpulse, alerthdlOkRange, isGood;

    /*def value*/
    alerthdlOrigHdl         = 0;
    alerthdlImpulse         = false;

    if (mappingHasKey(attributes, ALERT_HDL_ORIG_HDL))
        alerthdlOrigHdl           = (int)attributes[ALERT_HDL_ORIG_HDL];

    if (mappingHasKey(attributes, ALERT_HDL_IMPULSE))
        alerthdlImpulse           = (bool)attributes[ALERT_HDL_IMPULSE];

    // Выбираем обработчик по типу из JSON, пока в Para ещё действует прежний _alert_hdl.
    alerthdlType = (int)attributes[ALERT_HDL_TYPE];

    if (alerthdlType == DPCONFIG_ALERT_BINARYSIGNAL) { // DPCONFIG_ALERT_BINARYSIGNAL == 12

        /*def value*/
        alerthdlText0         = "";
        alerthdlText1         = "";
        alerthdlClass         = "";
        alerthdlOkRange       = false;

        if (mappingHasKey(attributes, ALERT_HDL_TEXT0))
            alerthdlText0     = (langString)((dyn_string)attributes[ALERT_HDL_TEXT0]);

        if (mappingHasKey(attributes, ALERT_HDL_TEXT1))
            alerthdlText1     = (langString)((dyn_string)attributes[ALERT_HDL_TEXT1]);

        if (mappingHasKey(attributes, ALERT_HDL_CLASS))
            alerthdlClass     = (string)attributes[ALERT_HDL_CLASS];

        if (mappingHasKey(attributes, ALERT_HDL_OK_RANGE))
            alerthdlOkRange   = (bool)attributes[ALERT_HDL_OK_RANGE];

        if (!importReferenceExists(alerthdlClass, "_AlertClass")) {

            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Alert class not found: ", "Не существует Алерт-класс: ") + alerthdlClass, MessageType::error));
            return false;
        }

        if (!alerthdlClass.contains("."))
            alerthdlClass += ".";

        if (!createImportAlert(dpe, attributes, DPCONFIG_ALERT_BINARYSIGNAL))
            return false;

        if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_multi_instance",    alerthdlMultiInstance,
                  dpe + ":" + "_alert_hdl" + ".." + "_text0",             alerthdlText0,
                  dpe + ":" + "_alert_hdl" + ".." + "_text1",             alerthdlText1,
                  dpe + ":" + "_alert_hdl" + ".." + "_class",             alerthdlClass))) return false;

        if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_min_prio",          alerthdlMinPrio,
                  dpe + ":" + "_alert_hdl" + ".." + "_panel",             alerthdlPanel,
                  dpe + ":" + "_alert_hdl" + ".." + "_panel_param",       alerthdlPanelParam,
                  dpe + ":" + "_alert_hdl" + ".." + "_help",              alerthdlHelp))) return false;

        if (!alerthdlMultiInstance) { // alarmmode == PARA_ALARM_MODE_CONTINUOUS

            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",       alerthdlOrigHdl,
                      dpe + ":" + "_alert_hdl" + ".." + "_ok_range",       alerthdlOkRange,
                      dpe + ":" + "_alert_hdl" + ".." + "_impulse",        alerthdlImpulse,
                      dpe + ":" + "_alert_hdl" + ".." + "_active",         alerthdlActive))) return false;

        } else if (alerthdlMultiInstance) { // alarmmode == PARA_ALARM_MODE_MULTIINSTANCE

            if (alerthdlOkRange)
               alerthdlOkRange = false;

            if ((bool)alerthdlOrigHdl)
               alerthdlOrigHdl = 0;

            if (alerthdlImpulse)
               alerthdlImpulse = false;

            if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",       alerthdlOrigHdl,
                      dpe + ":" + "_alert_hdl" + ".." + "_ok_range",       alerthdlOkRange,
                      dpe + ":" + "_alert_hdl" + ".." + "_impulse",        alerthdlImpulse,
                      dpe + ":" + "_alert_hdl" + ".." + "_active",         alerthdlActive))) return false;

        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Incompatible alert parameters", "Параметры аларма несовместимы"), MessageType::error));
            return false;
        }
    } else if (alerthdlType == DPCONFIG_ALERT_NONBINARYSIGNAL){ // DPCONFIG_ALERT_NONBINARYSIGNAL == 13

        if (alerthdlDiscreteStates) { // alarmmode == PARA_ALARM_MODE_DISCRET

            /*Это работает именно так и никак иначе, не пытайтесь что то изменить или понять, просто доверьтесь этому куску кода*/
            dyn_string  dsDpeWithConfigAndAtrr;
            dyn_anytype daAttrValues;

            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":_alert_hdl.._discrete_states");
            dynAppend(daAttrValues, 1);

            if (alerthdlMultiInstance)
                alerthdlMultiInstance = false;

            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":_alert_hdl.._multi_instance");
            dynAppend(daAttrValues, alerthdlMultiInstance);

            dyn_dyn_anytype ddaAttrArray;

            ddaAttrArray[1][1] = ALERT_HDL_TYPE;
            ddaAttrArray[2][1] = ALERT_HDL_CLASS;
            ddaAttrArray[3][1] = ALERT_HDL_MATCH;
            ddaAttrArray[4][1] = ALERT_HDL_TEXT;
            ddaAttrArray[5][1] = ALERT_HDL_WENT_TEXT;
            ddaAttrArray[6][1] = ALERT_HDL_STATUS64_PATTERN;
            ddaAttrArray[7][1] = ALERT_HDL_ADD_TEXT;
            ddaAttrArray[8][1] = ALERT_HDL_STATUS64_MATCH;

            for (int i = 1; i <= 2; i++) { // А больше двух и не надо для типа bool

                alerthdlStatus64Pattern   = 0;
                alerthdlType              = 0;
                alerthdlText              = "";
                alerthdlWentText          = "";
                alerthdlAddText           = "";
                alerthdlClass             = "";
                alerthdlMatch             = "";
                alerthdlStatus64Match     = "";

                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_TYPE)) {
                    alerthdlType              = (int)attributes["." + (string)i + "." + ALERT_HDL_TYPE];
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_CLASS)) {
                    alerthdlClass             = (string)attributes["." + (string)i + "." + ALERT_HDL_CLASS];
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_MATCH)) {
                    alerthdlMatch             = (string)attributes["." + (string)i + "." + ALERT_HDL_MATCH];
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_TEXT)) {
                    alerthdlText              = (langString)((dyn_string)attributes["." + (string)i + "." + ALERT_HDL_TEXT]);
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_WENT_TEXT)) {
                    alerthdlWentText          = (langString)((dyn_string)attributes["." + (string)i + "." + ALERT_HDL_WENT_TEXT]);
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_ADD_TEXT)) {
                    alerthdlAddText           = (string)attributes["." + (string)i + "." + ALERT_HDL_ADD_TEXT];
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_STATUS64_PATTERN)) {
                    alerthdlStatus64Pattern   = (bit64)((int)attributes["." + (string)i + "." + ALERT_HDL_STATUS64_PATTERN]);
                }
                if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_STATUS64_MATCH)) {
                    alerthdlStatus64Match     = (string)attributes["." + (string)i + "." + ALERT_HDL_STATUS64_MATCH];
                }

                if (alerthdlType != DPDETAIL_RANGETYPE_MATCH) {

                    smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid value for ", "Некорректное значение у ") + "." + (string)i + "." + ALERT_HDL_TYPE + ": " + alerthdlType;
                    messagelist.addMessage(Message(smsg, MessageType::warning));
                    alerthdlType = DPDETAIL_RANGETYPE_MATCH;
                }

                if (i == 1) {

                    if (alerthdlClass != "") {

                        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid value for ", "Некорректное значение у ") + "." + (string)i + "." + ARCHIVE_CLASS + ": " + alerthdlClass;
                        messagelist.addMessage(Message(smsg, MessageType::warning));
                        alerthdlClass = "";
                    }
                    if (alerthdlMatch != "*") {

                        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid value for ", "Некорректное значение у ") + "." + (string)i + "." + ALERT_HDL_MATCH + ": " + alerthdlMatch;
                        messagelist.addMessage(Message(smsg, MessageType::warning));
                        alerthdlMatch = "*";
                    }
                }

                if (i == 2) {

                    if (alerthdlClass == "") {

                        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Alert class not found", "Не найден Аларм-класс!");
                        messagelist.addMessage(Message(smsg, MessageType::error));
                        alerthdlActive = false;
                    }
                    if (!importReferenceExists(alerthdlClass, "_AlertClass")) {

                        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "DP " + alerthdlClass + genText(" does not exist", " не существует");
                        messagelist.addMessage(Message(smsg, MessageType::error));
                        return false;
                    }

                    if (!(alerthdlMatch != "1" ^ alerthdlMatch != "0")) {

                        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid range. Using the default value of 1", "Ошибка допустимого диапазона! Сделаем значение по умолчанию: 1");
                        messagelist.addMessage(Message(smsg, MessageType::warning));
                        alerthdlMatch = "1";
                    }


                }

                ddaAttrArray[1][i + 1] = alerthdlType;
                ddaAttrArray[2][i + 1] = alerthdlClass;
                ddaAttrArray[3][i + 1] = alerthdlMatch;
                ddaAttrArray[4][i + 1] = alerthdlText;
                ddaAttrArray[5][i + 1] = alerthdlWentText;
                ddaAttrArray[6][i + 1] = alerthdlStatus64Pattern;
                ddaAttrArray[7][i + 1] = alerthdlAddText;
                ddaAttrArray[8][i + 1] = alerthdlStatus64Match;

            }

            /*Да начнется ужас. Доверьтесь это коду, если хотите можете попробовать его понять*/

            for (int i = 1; i <= dynlen(ddaAttrArray); i++) {

                if (dynlen(ddaAttrArray[i]) < 3)
                    break;

                for (int j = 2; j <= dynlen(ddaAttrArray[i]); j++) {

                    if (i == 6) {

                        if (j == 2) {

                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL);
                            dynAppend(daAttrValues, alerthdlPanel);
                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_HELP);
                            dynAppend(daAttrValues, alerthdlHelp);
                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL_PARAM);

                            if (dynlen(alerthdlPanelParam) == 0)
                                daAttrValues[dynlen(daAttrValues) + 1] = makeDynString("");
                            else
                                daAttrValues[dynlen(daAttrValues) + 1] = alerthdlPanelParam;

                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MIN_PRIO);
                            dynAppend(daAttrValues, alerthdlMinPrio);
                        }
                    }

                    if (ddaAttrArray[i][1] != ALERT_HDL_STATUS64_MATCH) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                        dynAppend(daAttrValues, ddaAttrArray[i][j]);
                    } else {

                        if (j == 3) {

                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                            dynAppend(daAttrValues, ddaAttrArray[i][j]);
                        }
                    }
                }
            }

            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_ORIG_HDL);
            dynAppend(daAttrValues, (int)alerthdlOrigHdl);
            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_IMPULSE);
            dynAppend(daAttrValues, alerthdlImpulse);

            if (dynlen(dsDpeWithConfigAndAtrr) < 2)
                return false;

            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_ACTIVE);
            dynAppend(daAttrValues, (bool)alerthdlActive);

            if (!createImportAlert(dpe, attributes, DPCONFIG_ALERT_NONBINARYSIGNAL))
                return false;
            if (!importWriteOk(dpe, dpSetWait(dsDpeWithConfigAndAtrr, daAttrValues))) return false;

        } else {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("No discrete mode set for the binary DPE", "Не задан дискретный режим для двоичного DPE");
            messagelist.addMessage(Message(smsg, MessageType::error));
            return false;
        }
    } else {
        messagelist.addMessage(Message((string)getCurrentTime() + "|_alert_hdl|" + dpe + genText("|Incompatible alert type ", "|Несовместимый тип аларма ") + (string)alerthdlType, MessageType::error));
        return false;
    }
    return true;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
bool setAlerthdlGroupDataType(string dpe, mapping attributes, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive) {

    dyn_string      dsAlerthdlHelp, dsAlerthdlText0, dsAlerthdlText1, alerthdlDpList;
    langString      alerthdlText0, alerthdlText1;
    uint            alerthdlAckHasPrio;
    int             alerthdlFilterThreshold, alerthdlOrder, err; // maybe alerthdlHystType
    string          alerthdlAbbrPattern, alerthdlClass, alerthdlDpPattern, alerthdlPrioPattern;
    bool            alerthdlAckDeletes, alerthdlBothAck, alerthdlCameAck, alerthdlForceFilterActive, alerthdlNonAck, alerthdlOrigHdl, alerthdlPairAck; // maybe alerthdlOrigHdl

    /*def value*/
    alerthdlDpList.clear();
    alerthdlAckHasPrio          = 0;
    alerthdlFilterThreshold     = 0;
    alerthdlOrder               = 0;
    alerthdlText0               = "";
    alerthdlText1               = "";
    alerthdlClass               = "";
    alerthdlPrioPattern         = "";
    alerthdlAbbrPattern         = "";
    alerthdlDpPattern           = "";
    alerthdlAckDeletes          = false;
    alerthdlBothAck             = false;
    alerthdlCameAck             = false;
    alerthdlNonAck              = false;
    alerthdlPairAck             = false;
    alerthdlForceFilterActive   = false;

    if (mappingHasKey(attributes, ALERT_HDL_DP_LIST)) {
      alerthdlDpList            = (dyn_string)attributes[ALERT_HDL_DP_LIST];
    }
    if (mappingHasKey(attributes, ALERT_HDL_ACK_HAS_PRIO)) {
      alerthdlAckHasPrio        = (uint)attributes[ALERT_HDL_ACK_HAS_PRIO];
    }
    if (mappingHasKey(attributes, ALERT_HDL_FILTER_THRESHOLD)) {
      alerthdlFilterThreshold   = (int)attributes[ALERT_HDL_FILTER_THRESHOLD];
    }
    if (mappingHasKey(attributes, ALERT_HDL_ORDER)) {
      alerthdlOrder             = (int)attributes[ALERT_HDL_ORDER];
    }
    if (mappingHasKey(attributes, ALERT_HDL_TEXT0)) {
      alerthdlText0             = (langString)((dyn_string)attributes[ALERT_HDL_TEXT0]);
    }
    if (mappingHasKey(attributes, ALERT_HDL_TEXT1)) {
      alerthdlText1             = (langString)((dyn_string)attributes[ALERT_HDL_TEXT1]);
    }
    if (mappingHasKey(attributes, ALERT_HDL_CLASS)) {
      alerthdlClass             = (string)attributes[ALERT_HDL_CLASS];
    }
    if (mappingHasKey(attributes, ALERT_HDL_PRIO_PATTERN)) {
      alerthdlPrioPattern       = (string)attributes[ALERT_HDL_PRIO_PATTERN];
    }
    if (mappingHasKey(attributes, ALERT_HDL_ABBR_PATTERN)) {
      alerthdlAbbrPattern       = (string)attributes[ALERT_HDL_ABBR_PATTERN];
    }
    if (mappingHasKey(attributes, ALERT_HDL_DP_PATTERN)) {
      alerthdlDpPattern         = (string)attributes[ALERT_HDL_DP_PATTERN];
    }
    if (mappingHasKey(attributes, ALERT_HDL_ACK_DELETES)) {
      alerthdlAckDeletes        = (bool)attributes[ALERT_HDL_ACK_DELETES];
    }
    if (mappingHasKey(attributes, ALERT_HDL_BOTH_ACK)) {
      alerthdlBothAck           = (bool)attributes[ALERT_HDL_BOTH_ACK];
    }
    if (mappingHasKey(attributes, ALERT_HDL_CAME_ACK)) {
      alerthdlCameAck           = (bool)attributes[ALERT_HDL_CAME_ACK];
    }
    if (mappingHasKey(attributes, ALERT_HDL_PAIR_ACK)) {
      alerthdlPairAck           = (bool)attributes[ALERT_HDL_PAIR_ACK];
    }
    if (mappingHasKey(attributes, ALERT_HDL_FORCE_FILTER_ACTIVE)) {
      alerthdlForceFilterActive = (bool)attributes[ALERT_HDL_FORCE_FILTER_ACTIVE];
    }
    if (mappingHasKey(attributes, ALERT_HDL_NON_ACK)) {
      alerthdlNonAck            = (bool)attributes[ALERT_HDL_NON_ACK];
    }

    if (!importReferenceExists(alerthdlClass, "_AlertClass")) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Alert class not found: ", "Не существует Алерт-класс: ") + alerthdlClass;
        messagelist.addMessage(Message(smsg, MessageType::info));
        return false;
    }

    if (!alerthdlClass.contains("."))
        alerthdlClass += ".";

    if (!createImportAlert(dpe, attributes, DPCONFIG_SUM_ALERT))
        return false;

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_text0",             alerthdlText0,
              dpe + ":" + "_alert_hdl" + ".." + "_text1",             alerthdlText1,
              dpe + ":" + "_alert_hdl" + ".." + "_class",             alerthdlClass))) return false;

    if (alerthdlAckHasPrio > 1 || alerthdlAckHasPrio < 0 )
        alerthdlAckHasPrio = 0;

    if (alerthdlOrder > 3 || alerthdlOrder < 0 )
        alerthdlOrder = 0;

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_ack_has_prio",      alerthdlAckHasPrio,
              dpe + ":" + "_alert_hdl" + ".." + "_order",             alerthdlOrder,
              dpe + ":" + "_alert_hdl" + ".." + "_prio_pattern",      alerthdlPrioPattern,
              dpe + ":" + "_alert_hdl" + ".." + "_abbr_pattern",      alerthdlAbbrPattern,
              dpe + ":" + "_alert_hdl" + ".." + "_ack_deletes",       alerthdlAckDeletes,
              dpe + ":" + "_alert_hdl" + ".." + "_non_ack",           alerthdlNonAck,
              dpe + ":" + "_alert_hdl" + ".." + "_came_ack",          alerthdlCameAck,
              dpe + ":" + "_alert_hdl" + ".." + "_pair_ack",          alerthdlPairAck,
              dpe + ":" + "_alert_hdl" + ".." + "_both_ack",          alerthdlBothAck))) return false;

    if (alerthdlDpPattern != "" && dynlen(alerthdlDpList) != 0) {

        bool isDpExist = true;

        for (int i = 1; i <= dynlen(alerthdlDpList); i++) {

            alerthdlDpList[i] = dpSubStr(alerthdlDpList[i], DPSUB_DP);

            if (!alerthdlDpList[i].contains("."))
                alerthdlDpList[i] += ".";

            if (!dpExists(alerthdlDpList[i])) {
                isDpExist = false;
                break;
            }
        }

        if (isDpExist)
            alerthdlDpPattern = "";
        else
            alerthdlDpList = makeDynString("");
    }

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_dp_list",           alerthdlDpList,
              dpe + ":" + "_alert_hdl" + ".." + "_dp_pattern",        alerthdlDpPattern))) return false;

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_panel",             alerthdlPanel,
              dpe + ":" + "_alert_hdl" + ".." + "_panel_param",       alerthdlPanelParam,
              /*dpe + ":" + "_alert_hdl" + ".." + "_min_prio",          (string)alerthdlMinPrio,*/
              dpe + ":" + "_alert_hdl" + ".." + "_help",              alerthdlHelp))) return false;

    if (alerthdlFilterThreshold == -1) {
        alerthdlFilterThreshold = 1;
    }

    if (!importWriteOk(dpe, dpSetWait(dpe + ":" + "_alert_hdl" + ".." + "_filter_threshold",      alerthdlFilterThreshold,
              dpe + ":" + "_alert_hdl" + ".." + "_force_filter_active",   alerthdlForceFilterActive,
              dpe + ":" + "_alert_hdl" + ".." + "_active",                alerthdlActive))) return false;
    return true;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setAlerthdlUintLimits(string dpe, dyn_dyn_anytype &ddaAttrArray, mapping &attributes, int i, int alerthdlHystType) {

    uint alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_LIMIT))
        alerthdlUpperLimit = (uint)attributes["." + (string)i + "." + ALERT_HDL_U_LIMIT];

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_LIMIT))
        alerthdlLowerLimit = (uint)attributes["." + (string)i + "." + ALERT_HDL_L_LIMIT];

    ddaAttrArray[5][i + 1] = alerthdlUpperLimit;
    ddaAttrArray[6][i + 1] = alerthdlLowerLimit;

    if ((bool)alerthdlHystType){

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT))
            alerthdlUpperHystLimit = (uint)attributes["." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT];

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT))
            alerthdlLowerHystLimit = (uint)attributes["." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT];

        ddaAttrArray[10][i + 1] = alerthdlUpperHystLimit;
        ddaAttrArray[11][i + 1] = alerthdlLowerHystLimit;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setAlerthdlIntLimits(string dpe, dyn_dyn_anytype &ddaAttrArray, mapping &attributes, int i, int alerthdlHystType) {

    int alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_LIMIT))
        alerthdlUpperLimit = (int)attributes["." + (string)i + "." + ALERT_HDL_U_LIMIT];

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_LIMIT))
        alerthdlLowerLimit = (int)attributes["." + (string)i + "." + ALERT_HDL_L_LIMIT];

    ddaAttrArray[5][i + 1] = alerthdlUpperLimit;
    ddaAttrArray[6][i + 1] = alerthdlLowerLimit;

    if ((bool)alerthdlHystType){

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT))
            alerthdlUpperHystLimit = (int)attributes["." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT];

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT))
            alerthdlLowerHystLimit = (int)attributes["." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT];

        ddaAttrArray[10][i + 1] = alerthdlUpperHystLimit;
        ddaAttrArray[11][i + 1] = alerthdlLowerHystLimit;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setAlerthdlUlongLimits(string dpe, dyn_dyn_anytype &ddaAttrArray, mapping &attributes, int i, int alerthdlHystType) {

    ulong alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_LIMIT))
        alerthdlUpperLimit = (ulong)attributes["." + (string)i + "." + ALERT_HDL_U_LIMIT];

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_LIMIT))
        alerthdlLowerLimit = (ulong)attributes["." + (string)i + "." + ALERT_HDL_L_LIMIT];

    ddaAttrArray[5][i + 1] = alerthdlUpperLimit;
    ddaAttrArray[6][i + 1] = alerthdlLowerLimit;

    if ((bool)alerthdlHystType){

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT))
            alerthdlUpperHystLimit = (ulong)attributes["." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT];

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT))
            alerthdlLowerHystLimit = (ulong)attributes["." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT];

        ddaAttrArray[10][i + 1] = alerthdlUpperHystLimit;
        ddaAttrArray[11][i + 1] = alerthdlLowerHystLimit;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setAlerthdlLongLimits(string dpe, dyn_dyn_anytype &ddaAttrArray, mapping &attributes, int i, int alerthdlHystType) {

    long alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_LIMIT))
        alerthdlUpperLimit = (long)attributes["." + (string)i + "." + ALERT_HDL_U_LIMIT];

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_LIMIT))
        alerthdlLowerLimit = (long)attributes["." + (string)i + "." + ALERT_HDL_L_LIMIT];

    ddaAttrArray[5][i + 1] = alerthdlUpperLimit;
    ddaAttrArray[6][i + 1] = alerthdlLowerLimit;

    if ((bool)alerthdlHystType){

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT))
            alerthdlUpperHystLimit = (long)attributes["." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT];

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT))
            alerthdlLowerHystLimit = (long)attributes["." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT];

        ddaAttrArray[10][i + 1] = alerthdlUpperHystLimit;
        ddaAttrArray[11][i + 1] = alerthdlLowerHystLimit;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void setAlerthdlFloatLimits(string dpe, dyn_dyn_anytype &ddaAttrArray, mapping &attributes, int i, int alerthdlHystType) {

    float alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0.0;
    alerthdlLowerLimit = 0.0;

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_LIMIT))
        alerthdlUpperLimit = (float)attributes["." + (string)i + "." + ALERT_HDL_U_LIMIT];

    if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_LIMIT))
        alerthdlLowerLimit = (float)attributes["." + (string)i + "." + ALERT_HDL_L_LIMIT];

    ddaAttrArray[5][i + 1] = alerthdlUpperLimit;
    ddaAttrArray[6][i + 1] = alerthdlLowerLimit;

    if ((bool)alerthdlHystType){

        alerthdlUpperHystLimit = 0.0;
        alerthdlLowerHystLimit = 0.0;

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT))
            alerthdlUpperHystLimit = (float)attributes["." + (string)i + "." + ALERT_HDL_U_HYST_LIMIT];

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT))
            alerthdlLowerHystLimit = (float)attributes["." + (string)i + "." + ALERT_HDL_L_HYST_LIMIT];

        ddaAttrArray[10][i + 1] = alerthdlUpperHystLimit;
        ddaAttrArray[11][i + 1] = alerthdlLowerHystLimit;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
bool setAlerthdlRealNumbers(string dpe, mapping attributes, int elementType, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive, bool alerthdlMultiInstance, bool alerthdlDiscreteStates) {

    dyn_dyn_anytype ddaAttrArray;
    dyn_anytype     daAttrValues;
    dyn_string      dsDpeWithConfigAndAtrr, dsAlerthdlText, dsAlerthdlWentText;
    bit64           alerthdlStatus64Pattern;
    langString      alerthdlText, alerthdlWentText;
    unsigned        alerthdlNumRanges;
    int             alerthdlOrigHdl, alerthdlType, alerthdlHystType; // maybe alerthdlHystType
    string          alerthdlAddText, alerthdlClass, alerthdlMatch, alerthdlStatus64Match;
    bool            alerthdlImpulse, alerthdlLowerIncl, alerthdlUpperIncl, alerthdlNeg, isGood; // maybe alerthdlOrigHdl

    /*def value*/
    alerthdlOrigHdl         = 0;
    alerthdlNumRanges       = 0;
    alerthdlImpulse         = false;

    if (mappingHasKey(attributes, ALERT_HDL_NUM_RANGES)) {
        alerthdlNumRanges        = (unsigned)attributes[ALERT_HDL_NUM_RANGES];
    }
    if (mappingHasKey(attributes, ALERT_HDL_ORIG_HDL)) {
        alerthdlOrigHdl           = (int)attributes[ALERT_HDL_ORIG_HDL];
    }
    if (mappingHasKey(attributes, ALERT_HDL_IMPULSE)) {
        alerthdlImpulse           = (bool)attributes[ALERT_HDL_IMPULSE];
    }

    if (alerthdlNumRanges == 0) {
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("No alert ranges specified", "У аларма не указаны диапазоны"), MessageType::warning));
        return false;
    }

    ddaAttrArray[1][1]  = ALERT_HDL_TYPE;
    ddaAttrArray[2][1]  = ALERT_HDL_CLASS;
    ddaAttrArray[3][1]  = ALERT_HDL_TEXT;
    ddaAttrArray[4][1]  = ALERT_HDL_WENT_TEXT;

    for (int i = 1; i <= alerthdlNumRanges; i++) {

        alerthdlType              = 0;
        alerthdlText              = "";
        alerthdlWentText          = "";
        alerthdlClass             = "";

        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_TYPE)) {
            alerthdlType              = (int)attributes["." + (string)i + "." + ALERT_HDL_TYPE];
        }
        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_TEXT)) {
            alerthdlText              = (langString)((dyn_string)attributes["." + (string)i + "." + ALERT_HDL_TEXT]);
        }
        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_WENT_TEXT)) {
            alerthdlWentText          = (langString)((dyn_string)attributes["." + (string)i + "." + ALERT_HDL_WENT_TEXT]);
        }
        if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_CLASS)) {
            alerthdlClass             = (string)attributes["." + (string)i + "." + ALERT_HDL_CLASS];
        }

        if (alerthdlClass != "") {

            if (!importReferenceExists(alerthdlClass, "_AlertClass")) {
                smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Alert class not found: ", "Не существует Алерт-класс: ") + alerthdlClass;
                messagelist.addMessage(Message(smsg, MessageType::error));
                return false;
            }

            if (!alerthdlClass.contains("."))
                alerthdlClass += ".";
        }
        if (alerthdlMultiInstance || alerthdlDiscreteStates) {

            if (alerthdlType != DPDETAIL_RANGETYPE_MATCH) {

                smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid value for ", "Некорректное значение у ") + "." + (string)i + "." + ALERT_HDL_TYPE + ": " + alerthdlType;
                messagelist.addMessage(Message(smsg, MessageType::warning));
                alerthdlType = DPDETAIL_RANGETYPE_MATCH;
            }
        } else {

            if (alerthdlType != DPDETAIL_RANGETYPE_MINMAX) {

                smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid value for ", "Некорректное значение у ") + "." + (string)i + "." + ALERT_HDL_TYPE + ": " + alerthdlType;
                messagelist.addMessage(Message(smsg, MessageType::warning));
                alerthdlType = DPDETAIL_RANGETYPE_MINMAX;
            }
        }

        ddaAttrArray[1][i + 1] = alerthdlType;
        ddaAttrArray[2][i + 1] = alerthdlClass;
        ddaAttrArray[3][i + 1] = alerthdlText;
        ddaAttrArray[4][i + 1] = alerthdlWentText;
    }

    if (alerthdlMultiInstance) { // alarmmode == PARA_ALARM_MODE_MULTIINSTANCE

        /*Это работает именно так и никак иначе, не пытайтесь что то изменить или понять, просто доверьтесь этому куску кода*/

        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MULTI_INSTANCE);
        dynAppend(daAttrValues, alerthdlMultiInstance);

        ddaAttrArray[5][1]  = ALERT_HDL_MATCH;

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlMatch = "";

            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_MATCH))
                alerthdlMatch = (string)attributes["." + (string)i + "." + ALERT_HDL_MATCH];

            ddaAttrArray[5][i + 1] = alerthdlMatch;
        }

        /*Да начнется ужас. Доверьтесь это коду, если хотите можете попробовать его понять*/

        for (int i = 1; i <= dynlen(ddaAttrArray); i++) {

            for (int j = 2; j <= dynlen(ddaAttrArray[i]); j++) {

                dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                dynAppend(daAttrValues, ddaAttrArray[i][j]);

                if (i == 1) {

                    if (j == alerthdlNumRanges + 1) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL);
                        dynAppend(daAttrValues, alerthdlPanel);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL_PARAM);

                        if (dynlen(alerthdlPanelParam) == 0)
                            daAttrValues[dynlen(daAttrValues) + 1] = makeDynString("");
                        else
                            daAttrValues[dynlen(daAttrValues) + 1] = alerthdlPanelParam;

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_HELP);
                        dynAppend(daAttrValues, alerthdlHelp);
                        /*dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MIN_PRIO);
                        dynAppend(daAttrValues, alerthdlMinPrio);*/
                    }
                }

            }
        }

        /*dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_IMPULSE);
        dynAppend(daAttrValues, (bool)alerthdlImpulse);*/

    } else if (alerthdlDiscreteStates) { // alarmmode == PARA_ALARM_MODE_DISCRET

        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_DISCRETE_STATES);
        dynAppend(daAttrValues, alerthdlDiscreteStates);
        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MULTI_INSTANCE);
        dynAppend(daAttrValues, alerthdlMultiInstance);

        ddaAttrArray[5][1]  = ALERT_HDL_MATCH;
        ddaAttrArray[6][1]  = ALERT_HDL_STATUS64_PATTERN;
        ddaAttrArray[7][1]  = ALERT_HDL_ADD_TEXT;
        ddaAttrArray[8][1]  = ALERT_HDL_NEG;
        ddaAttrArray[9][1]  = ALERT_HDL_STATUS64_MATCH;

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlStatus64Pattern   = 0;
            alerthdlMatch             = "";
            alerthdlStatus64Match     = "";
            alerthdlAddText           = "";
            alerthdlNeg               = false;

            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_MATCH)) {
                alerthdlMatch             = (string)attributes["." + (string)i + "." + ALERT_HDL_MATCH];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_STATUS64_PATTERN)) {
                alerthdlStatus64Pattern   = (bit64)attributes["." + (string)i + "." + ALERT_HDL_STATUS64_PATTERN];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_ADD_TEXT)) {
                alerthdlAddText           = (string)attributes["." + (string)i + "." + ALERT_HDL_ADD_TEXT];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_NEG)) {
                alerthdlNeg               = (bool)attributes["." + (string)i + "." + ALERT_HDL_NEG];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_STATUS64_MATCH)) {
                alerthdlStatus64Match     = (string)attributes["." + (string)i + "." + ALERT_HDL_STATUS64_MATCH];
            }

            ddaAttrArray[5][i + 1] = alerthdlMatch;
            ddaAttrArray[6][i + 1] = alerthdlStatus64Pattern;
            ddaAttrArray[7][i + 1] = alerthdlAddText;
            ddaAttrArray[8][i + 1] = alerthdlNeg;
            ddaAttrArray[9][i + 1] = alerthdlStatus64Match;

        }

        /*Да начнется ужас. Доверьтесь это коду, если хотите можете попробовать его понять*/

        for (int i = 1; i <= dynlen(ddaAttrArray); i++) {

            for (int j = 2; j <= dynlen(ddaAttrArray[i]); j++) {

                dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                dynAppend(daAttrValues, ddaAttrArray[i][j]);

                if (i == 1) {

                    if (j == alerthdlNumRanges + 1) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL);
                        dynAppend(daAttrValues, alerthdlPanel);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL_PARAM);

                        if (dynlen(alerthdlPanelParam) == 0)
                            daAttrValues[dynlen(daAttrValues) + 1] = makeDynString("");
                        else
                            daAttrValues[dynlen(daAttrValues) + 1] = alerthdlPanelParam;

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_HELP);
                        dynAppend(daAttrValues, alerthdlHelp);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MIN_PRIO);
                        dynAppend(daAttrValues, alerthdlMinPrio);
                    }
                }

            }
        }

    } else { // alarmmode == PARA_ALARM_MODE_CONTINUOUS

        /*Это работает именно так и никак иначе, не пытайтесь что то изменить или понять, просто доверьтесь этому куску кода*/

        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_DISCRETE_STATES);
        dynAppend(daAttrValues, alerthdlDiscreteStates);
        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MULTI_INSTANCE);
        dynAppend(daAttrValues, alerthdlMultiInstance);

        ddaAttrArray[5][1]  = ALERT_HDL_U_LIMIT;
        ddaAttrArray[6][1]  = ALERT_HDL_L_LIMIT;
        ddaAttrArray[7][1]  = ALERT_HDL_U_INCL;
        ddaAttrArray[8][1]  = ALERT_HDL_L_INCL;
        ddaAttrArray[9][1]  = ALERT_HDL_HYST_TYPE;
        ddaAttrArray[10][1] = ALERT_HDL_U_HYST_LIMIT;
        ddaAttrArray[11][1] = ALERT_HDL_L_HYST_LIMIT;

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlHystType          = 0;
            alerthdlUpperIncl         = false;
            alerthdlLowerIncl         = false;

            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_HYST_TYPE)) {
                alerthdlHystType          = (bool)attributes["." + (string)i + "." + ALERT_HDL_HYST_TYPE];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_U_INCL)) {
                alerthdlUpperIncl         = (bool)attributes["." + (string)i + "." + ALERT_HDL_U_INCL];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ALERT_HDL_L_INCL)) {
                alerthdlLowerIncl         = (bool)attributes["." + (string)i + "." + ALERT_HDL_L_INCL];
            }

            switch (elementType)
            {
              case DPEL_INT:
                setAlerthdlIntLimits(dpe, ddaAttrArray, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_LONG:
                setAlerthdlLongLimits(dpe, ddaAttrArray, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_UINT:
                setAlerthdlUintLimits(dpe, ddaAttrArray, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_ULONG:
                setAlerthdlUlongLimits(dpe, ddaAttrArray, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_FLOAT:
                setAlerthdlFloatLimits(dpe, ddaAttrArray, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
            }

            ddaAttrArray[7][i + 1] = alerthdlUpperIncl;
            ddaAttrArray[8][i + 1] = alerthdlLowerIncl;
            ddaAttrArray[9][i + 1] = (bool)alerthdlHystType;

        }

        /*Да начнется вакханалия, больше похоже на какую то бдсм-оргию чем на логически построенный кусочек кода*/

         for (int i = 1; i <= dynlen(ddaAttrArray); i++) {

            if (i == 6 || i == 8 || i == 11)
                continue;

            for (int j = 2; j <= dynlen(ddaAttrArray[i]); j++) {

                if (ddaAttrArray[i][1] == ALERT_HDL_U_LIMIT) {

                    dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                    dynAppend(daAttrValues, ddaAttrArray[i][j]);
                    dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i + 1][1]);
                    dynAppend(daAttrValues, ddaAttrArray[i + 1][j]);

                } else if (ddaAttrArray[i][1] == ALERT_HDL_U_INCL) {

                    if (j == alerthdlNumRanges + 1) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i + 1][1]);
                        dynAppend(daAttrValues, ddaAttrArray[i + 1][j]);
                    } else if (j == 2) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                        dynAppend(daAttrValues, ddaAttrArray[i][j]);
                    } else {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                        dynAppend(daAttrValues, ddaAttrArray[i][j]);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i + 1][1]);
                        dynAppend(daAttrValues, ddaAttrArray[i + 1][j]);
                    }

                } else if (ddaAttrArray[i][1] == ALERT_HDL_U_HYST_LIMIT) {

                    if (j == alerthdlNumRanges + 1) {

                        if (ddaAttrArray[9][j]) { // ".alerthdlNumRanges._hyst_type"

                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i + 1][1]);
                            /*если вдруг ты накосячил с пределами гистерезиса*/
                            if (ddaAttrArray[i + 1][j] == 0)
                                dynAppend(daAttrValues, ddaAttrArray[6][j]);
                            else
                                dynAppend(daAttrValues, ddaAttrArray[i + 1][j]);
                        }
                    } else if (j == 2) {

                        if (ddaAttrArray[9][j]) { // ".1._hyst_type"

                            dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                            /*если вдруг ты накосячил с пределами гистерезиса*/
                            if ((ddaAttrArray[5][j] - ddaAttrArray[i][j]) < 0 && (elementType == DPEL_UINT || elementType == DPEL_ULONG))
                                dynAppend(daAttrValues, 0);
                            else
                                dynAppend(daAttrValues, ddaAttrArray[i][j]);
                        }
                    } else {

                        if (ddaAttrArray[9][j]) {

                          dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);

                          if (ddaAttrArray[i][j] == 0)
                              dynAppend(daAttrValues, ddaAttrArray[5][j]);
                          else
                              dynAppend(daAttrValues, ddaAttrArray[i][j]);

                          dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i + 1][1]);

                          if (ddaAttrArray[i + 1][j] == 0)
                              dynAppend(daAttrValues, ddaAttrArray[6][j]);
                          else
                              dynAppend(daAttrValues, ddaAttrArray[i + 1][j]);
                        }
                    }

                } else {

                    dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + "." + (string)(j - 1) + "." + ddaAttrArray[i][1]);
                    dynAppend(daAttrValues, ddaAttrArray[i][j]);
                }

                if (i == 1) {

                    if (j == alerthdlNumRanges + 1) {

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL);
                        dynAppend(daAttrValues, alerthdlPanel);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_PANEL_PARAM);

                        if (dynlen(alerthdlPanelParam) == 0)
                            daAttrValues[dynlen(daAttrValues) + 1] = makeDynString("");
                        else
                            daAttrValues[dynlen(daAttrValues) + 1] = alerthdlPanelParam;

                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_HELP);
                        dynAppend(daAttrValues, alerthdlHelp);
                        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_MIN_PRIO);
                        dynAppend(daAttrValues, alerthdlMinPrio);
                    }
                }

            }
        }

        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_ORIG_HDL);
        dynAppend(daAttrValues, (int)alerthdlOrigHdl);
        dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_IMPULSE);
        dynAppend(daAttrValues, (bool)alerthdlImpulse);
    }

    if (dynlen(dsDpeWithConfigAndAtrr) < 2)
        return false;

    dynAppend(dsDpeWithConfigAndAtrr, dpe + ":" + "_alert_hdl" + ".." + ALERT_HDL_ACTIVE);
    dynAppend(daAttrValues, (bool)alerthdlActive);

    if (!createImportAlert(dpe, attributes, DPCONFIG_ALERT_NONBINARYSIGNAL))
        return false;

    if (!importWriteOk(dpe, dpSetWait(dsDpeWithConfigAndAtrr, daAttrValues))) return false;
    return true;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlBoolDataType(string dpe, mapping &attributes, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive, bool alerthdlMultiInstance, bool alerthdlDiscreteStates) {

    dyn_string      dsAlerthdlHelp;
    bit64           alerthdlStatus64Pattern;
    langString      alerthdlText, alerthdlText0, alerthdlText1, alerthdlWentText;
    uint            alerthdlAckUser;
    int             alerthdlType, alerthdlOrigHdl; // maybe alerthdlHystType
    string          alerthdlAddText, alerthdlClass, alerthdlMatch, alerthdlStatus64Match;
    bool            alerthdlImpulse, alerthdlOkRange, alerthdlOrigHdl, isGood; // maybe alerthdlOrigHdl

    /*def value*/
    alerthdlImpulse = false;
    alerthdlOrigHdl = false;

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_multi_instance",   alerthdlMultiInstance,
          dpe + ":" + "_alert_hdl" + ".." + "_active",           alerthdlActive);

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_panel",            alerthdlPanel,
          dpe + ":" + "_alert_hdl" + ".." + "_help",             alerthdlHelp,
          dpe + ":" + "_alert_hdl" + ".." + "_panel_param",      alerthdlPanelParam,
          dpe + ":" + "_alert_hdl" + ".." + "_min_prio",         alerthdlMinPrio);

    dsAlerthdlHelp  = (dyn_string)alerthdlHelp;

    if (dynlen(alerthdlPanelParam) == 0)
        alerthdlPanelParam = makeDynString("");

    attributes.insert("_panel",             alerthdlPanel);
    attributes.insert("_help",              dsAlerthdlHelp);
    attributes.insert("_panel_param",       alerthdlPanelParam);
    attributes.insert("_min_prio",          alerthdlMinPrio);
    attributes.insert("_multi_instance",    (uint)alerthdlMultiInstance);
    attributes.insert("_active",            (uint)alerthdlActive);

    dsAlerthdlHelp.clear();

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_type", alerthdlType);

    if (alerthdlType == DPCONFIG_ALERT_BINARYSIGNAL) { // DPCONFIG_ALERT_BINARYSIGNAL == 12

        dyn_string dsAlerthdlText0, dsAlerthdlText1;

        /*def value*/
        alerthdlText0         = "";
        alerthdlText1         = "";
        alerthdlClass         = "";
        alerthdlOkRange       = false;

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_text0",          alerthdlText0,
              dpe + ":" + "_alert_hdl" + ".." + "_text1",          alerthdlText1,
              dpe + ":" + "_alert_hdl" + ".." + "_class",          alerthdlClass,
              dpe + ":" + "_alert_hdl" + ".." + "_ok_range",       alerthdlOkRange,
              dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",       alerthdlOrigHdl,
              dpe + ":" + "_alert_hdl" + ".." + "_impulse",        alerthdlImpulse);

        alerthdlClass = dpSubStr(alerthdlClass, DPSUB_DP);

        if (!alerthdlClass.contains(".")) {
            alerthdlClass += ".";
        }

        dsAlerthdlText0 = (dyn_string)alerthdlText0;
        dsAlerthdlText1 = (dyn_string)alerthdlText1;

        attributes.insert("_text0",             dsAlerthdlText0);
        attributes.insert("_text1",             dsAlerthdlText1);
        attributes.insert("_class",             alerthdlClass);

        dsAlerthdlText0.clear();
        dsAlerthdlText1.clear();

        if (!alerthdlMultiInstance) { // alarmmode == PARA_ALARM_MODE_CONTINUOUS

            attributes.insert("_impulse",           (uint)alerthdlImpulse);
            attributes.insert("_orig_hdl",          (uint)alerthdlOrigHdl);
            attributes.insert("_ok_range",          (uint)alerthdlOkRange);

        } else if (alerthdlMultiInstance) { // alarmmode == PARA_ALARM_MODE_MULTIINSTANCE

            if (alerthdlOkRange) {
               alerthdlOkRange = false;
            }
            if ((bool)alerthdlOrigHdl) {
               alerthdlOrigHdl = 0;
            }
            if (alerthdlImpulse) {
               alerthdlImpulse = false;
            }

            attributes.insert("_impulse",           (uint)alerthdlImpulse);
            attributes.insert("_orig_hdl",          (uint)alerthdlOrigHdl);
            attributes.insert("_ok_range",          (uint)alerthdlOkRange);

        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "None correct alert_hdl settings", MessageType::warning));
        }
    } else if (alerthdlType == DPCONFIG_ALERT_NONBINARYSIGNAL){ // DPCONFIG_ALERT_NONBINARYSIGNAL == 13

        dyn_string dsAlerthdlText, dsAlerthdlWentText;

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_discrete_states",  alerthdlDiscreteStates);

        if (alerthdlDiscreteStates) { // alarmmode == PARA_ALARM_MODE_DISCRET

            dpGet(dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",         alerthdlOrigHdl,
                  dpe + ":" + "_alert_hdl" + ".." + "_impulse",          alerthdlImpulse);

            if (alerthdlMultiInstance)
                alerthdlMultiInstance = false;

            attributes.insert("_discrete_states",   (uint)alerthdlDiscreteStates);
            attributes.insert("_orig_hdl",          (uint)alerthdlOrigHdl);
            attributes.insert("_impulse",           (uint)alerthdlImpulse);

            for (int i = 1; i <= 2; i++) {

                alerthdlStatus64Pattern   = 0;
                alerthdlType              = 0;
                alerthdlText              = "";
                alerthdlWentText          = "";
                alerthdlAddText           = "";
                alerthdlClass             = "";
                alerthdlMatch             = "";
                alerthdlStatus64Match     = "";


                dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_type",                alerthdlType,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_class",               alerthdlClass,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_add_text",            alerthdlAddText,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_match",               alerthdlMatch,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_text",                alerthdlText,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_went_text",           alerthdlWentText,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_status64_pattern",    alerthdlStatus64Pattern);

                dsAlerthdlText      = (dyn_string)alerthdlText;
                dsAlerthdlWentText  = (dyn_string)alerthdlWentText;

                if (i == 1) {

                    if (alerthdlClass != "")
                        alerthdlClass = "";

                    if (alerthdlMatch != "*")
                        alerthdlMatch = "*";
                }

                if (i == 2) {

                    if (alerthdlClass == "")
                        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Alert class not found", "Не найден Аларм-класс!"), MessageType::warning));

                    alerthdlClass = dpSubStr(alerthdlClass, DPSUB_DP);

                    if (!alerthdlClass.contains("."))
                        alerthdlClass += ".";

                    if (!(alerthdlMatch != "1" ^ alerthdlMatch != "0"))
                        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid alerthdlMatch range: ", "Ошибка допустимого диапазона alerthdlMatch: ") + alerthdlMatch, MessageType::warning));

                    dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_status64_match",  alerthdlStatus64Match);

                    attributes.insert("." + (string)i + "." + "_status64_match",     alerthdlStatus64Match);
                }

                attributes.insert("." + (string)i + "." + "_type",                alerthdlType);
                attributes.insert("." + (string)i + "." + "_class",               alerthdlClass);
                attributes.insert("." + (string)i + "." + "_add_text",            alerthdlAddText);
                attributes.insert("." + (string)i + "." + "_match",               alerthdlMatch);
                attributes.insert("." + (string)i + "." + "_text",                dsAlerthdlText);
                attributes.insert("." + (string)i + "." + "_went_text",           dsAlerthdlWentText);
                attributes.insert("." + (string)i + "." + "_status64_pattern",    (ulong)alerthdlStatus64Pattern);
            }

        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "None correct alert_hdl settings", MessageType::warning));
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlGroupDataType(string dpe, mapping &attributes, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive) {

    dyn_string      dsAlerthdlHelp, dsAlerthdlText0, dsAlerthdlText1, alerthdlDpList;
    langString      alerthdlText0, alerthdlText1;
    uint            alerthdlAckHasPrio;
    int             alerthdlFilterThreshold, alerthdlOrder; // maybe alerthdlHystType
    string          alerthdlAbbrPattern, alerthdlClass, alerthdlDpPattern, alerthdlPrioPattern;
    bool            alerthdlAckDeletes, alerthdlBothAck, alerthdlCameAck, alerthdlForceFilterActive, alerthdlNonAck, alerthdlOrigHdl, alerthdlPairAck; // maybe alerthdlOrigHdl

    /*def value*/
    alerthdlDpList.clear();
    alerthdlAckHasPrio          = 0;
    alerthdlFilterThreshold     = 0;
    alerthdlOrder               = 0;
    alerthdlText0               = "";
    alerthdlText1               = "";
    alerthdlClass               = "";
    alerthdlPrioPattern         = "";
    alerthdlAbbrPattern         = "";
    alerthdlDpPattern           = "";
    alerthdlAckDeletes          = false;
    alerthdlBothAck             = false;
    alerthdlCameAck             = false;
    alerthdlNonAck              = false;
    alerthdlPairAck             = false;
    alerthdlForceFilterActive   = false;

    /*Вы наверное спросите зачем тут 3 dpGet и я вам не отвечу ибо только с таким количеством это все работает*/
    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_panel",                 alerthdlPanel,
          dpe + ":" + "_alert_hdl" + ".." + "_help",                  alerthdlHelp,
          /*dpe + ":" + "_alert_hdl" + ".." + "_min_prio",              alerthdlMinPrio,*/
          dpe + ":" + "_alert_hdl" + ".." + "_panel_param",           alerthdlPanelParam);

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_text0",                 alerthdlText0,
          dpe + ":" + "_alert_hdl" + ".." + "_text1",                 alerthdlText1,
          dpe + ":" + "_alert_hdl" + ".." + "_class",                 alerthdlClass,
          dpe + ":" + "_alert_hdl" + ".." + "_active",                alerthdlActive);

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_ack_has_prio",          alerthdlAckHasPrio,
          dpe + ":" + "_alert_hdl" + ".." + "_order",                 alerthdlOrder,
          dpe + ":" + "_alert_hdl" + ".." + "_dp_list",               alerthdlDpList,
          dpe + ":" + "_alert_hdl" + ".." + "_dp_pattern",            alerthdlDpPattern,
          dpe + ":" + "_alert_hdl" + ".." + "_prio_pattern",          alerthdlPrioPattern,
          dpe + ":" + "_alert_hdl" + ".." + "_abbr_pattern",          alerthdlAbbrPattern,
          dpe + ":" + "_alert_hdl" + ".." + "_ack_deletes",           alerthdlAckDeletes,
          dpe + ":" + "_alert_hdl" + ".." + "_non_ack",               alerthdlNonAck,
          dpe + ":" + "_alert_hdl" + ".." + "_came_ack",              alerthdlCameAck,
          dpe + ":" + "_alert_hdl" + ".." + "_pair_ack",              alerthdlPairAck,
          dpe + ":" + "_alert_hdl" + ".." + "_both_ack",              alerthdlBothAck,
          dpe + ":" + "_alert_hdl" + ".." + "_filter_threshold",      alerthdlFilterThreshold,
          dpe + ":" + "_alert_hdl" + ".." + "_force_filter_active",   alerthdlForceFilterActive);

    if (dynlen(alerthdlPanelParam) == 0)
        alerthdlPanelParam = makeDynString("");

    if (alerthdlClass == "") {

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_class",   alerthdlClass);
        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_active",  alerthdlActive);
    }

    alerthdlClass = dpSubStr(alerthdlClass, DPSUB_DP);

    if (!alerthdlClass.contains("."))
        alerthdlClass += ".";

    if (dynlen(alerthdlDpList) != 0) {

        for (int i = 1; i <= dynlen(alerthdlDpList); i++) {

            alerthdlDpList[i] = dpSubStr(alerthdlDpList[i], DPSUB_DP);

            if (!alerthdlDpList[i].contains("."))
                alerthdlDpList[i] += ".";
        }
    }

    dsAlerthdlHelp  = (dyn_string)alerthdlHelp;
    dsAlerthdlText0 = (dyn_string)alerthdlText0;
    dsAlerthdlText1 = (dyn_string)alerthdlText1;

    attributes.insert("_panel",                 alerthdlPanel);
    attributes.insert("_help",                  dsAlerthdlHelp);
    attributes.insert("_panel_param",           alerthdlPanelParam);
    /*attributes.insert("_min_prio",              alerthdlMinPrio);*/
    attributes.insert("_text0",                 dsAlerthdlText0);
    attributes.insert("_text1",                 dsAlerthdlText1);
    attributes.insert("_ack_has_prio",          alerthdlAckHasPrio);
    attributes.insert("_order",                 alerthdlOrder);
    attributes.insert("_dp_list",               alerthdlDpList);
    attributes.insert("_dp_pattern",            alerthdlDpPattern);
    attributes.insert("_prio_pattern",          alerthdlPrioPattern);
    attributes.insert("_abbr_pattern",          alerthdlAbbrPattern);
    attributes.insert("_ack_deletes",           (unsigned)alerthdlAckDeletes);
    attributes.insert("_non_ack",               (unsigned)alerthdlNonAck);
    attributes.insert("_came_ack",              (unsigned)alerthdlCameAck);
    attributes.insert("_pair_ack",              (unsigned)alerthdlPairAck);
    attributes.insert("_both_ack",              (unsigned)alerthdlBothAck);
    attributes.insert("_filter_threshold",      alerthdlFilterThreshold);
    attributes.insert("_force_filter_active",   (unsigned)alerthdlForceFilterActive);
    attributes.insert("_active",                (unsigned)alerthdlActive);
    attributes.insert("_class",                 alerthdlClass);

    dsAlerthdlHelp.clear();
    dsAlerthdlText0.clear();
    dsAlerthdlText1.clear();
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlUintLimits(string dpe, mapping &attributes, int i, int alerthdlHystType, unsigned alerthdlNumRanges) {

    uint alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (i == 1) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (uint)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", minUINT());
    } else if (i == alerthdlNumRanges) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", maxUINT());
        attributes.insert("." + (string)i + "." + "_l_limit", (uint)alerthdlLowerLimit);
    } else {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (uint)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", (uint)alerthdlLowerLimit);
    }

    if (alerthdlHystType) {

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (i == 1) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (uint)alerthdlUpperHystLimit);
        } else if (i == alerthdlNumRanges) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (uint)alerthdlLowerHystLimit);
        } else {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (uint)alerthdlUpperHystLimit);
            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (uint)alerthdlLowerHystLimit);
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlIntLimits(string dpe, mapping &attributes, int i, int alerthdlHystType, unsigned alerthdlNumRanges) {

    int alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (i == 1) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (int)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", minINT());
    } else if (i == alerthdlNumRanges) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", maxINT());
        attributes.insert("." + (string)i + "." + "_l_limit", (int)alerthdlLowerLimit);
    } else {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (int)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", (int)alerthdlLowerLimit);
    }

    if (alerthdlHystType) {

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (i == 1) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (int)alerthdlUpperHystLimit);
        } else if (i == alerthdlNumRanges) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (int)alerthdlLowerHystLimit);
        } else {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (int)alerthdlUpperHystLimit);
            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (int)alerthdlLowerHystLimit);
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlUlongLimits(string dpe, mapping &attributes, int i, int alerthdlHystType, unsigned alerthdlNumRanges) {

    ulong alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (i == 1) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (ulong)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", minULONG());
    } else if (i == alerthdlNumRanges) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", maxULONG());
        attributes.insert("." + (string)i + "." + "_l_limit", (ulong)alerthdlLowerLimit);
    } else {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (ulong)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", (ulong)alerthdlLowerLimit);
    }

    if (alerthdlHystType) {

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (i == 1) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (ulong)alerthdlUpperHystLimit);
        } else if (i == alerthdlNumRanges) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (ulong)alerthdlLowerHystLimit);
        } else {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (ulong)alerthdlUpperHystLimit);
            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (ulong)alerthdlLowerHystLimit);
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlLongLimits(string dpe, mapping &attributes, int i, int alerthdlHystType, unsigned alerthdlNumRanges) {

    long alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0;
    alerthdlLowerLimit = 0;

    if (i == 1) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (long)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", minLONG());
    } else if (i == alerthdlNumRanges) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", maxLONG());
        attributes.insert("." + (string)i + "." + "_l_limit", (long)alerthdlLowerLimit);
    } else {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (long)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", (long)alerthdlLowerLimit);
    }

    if (alerthdlHystType) {

        alerthdlUpperHystLimit = 0;
        alerthdlLowerHystLimit = 0;

        if (i == 1) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (long)alerthdlUpperHystLimit);
        } else if (i == alerthdlNumRanges) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (long)alerthdlLowerHystLimit);
        } else {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (long)alerthdlUpperHystLimit);
            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (long)alerthdlLowerHystLimit);
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlFloatLimits(string dpe, mapping &attributes, int i, int alerthdlHystType, unsigned alerthdlNumRanges) {

    float alerthdlLowerHystLimit, alerthdlLowerLimit, alerthdlUpperHystLimit, alerthdlUpperLimit;

    alerthdlUpperLimit = 0.0;
    alerthdlLowerLimit = 0.0;

    if (i == 1) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (float)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", minFLOAT());
    } else if (i == alerthdlNumRanges) {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", maxFLOAT());
        attributes.insert("." + (string)i + "." + "_l_limit", (float)alerthdlLowerLimit);
    } else {

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_limit", alerthdlUpperLimit,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_limit", alerthdlLowerLimit);

        attributes.insert("." + (string)i + "." + "_u_limit", (float)alerthdlUpperLimit);
        attributes.insert("." + (string)i + "." + "_l_limit", (float)alerthdlLowerLimit);
    }

    if (alerthdlHystType) {

        alerthdlUpperHystLimit = 0.0;
        alerthdlLowerHystLimit = 0.0;

        if (i == 1) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (float)alerthdlUpperHystLimit);
        } else if (i == alerthdlNumRanges) {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (float)alerthdlLowerHystLimit);
        } else {

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_hyst_limit",  alerthdlUpperHystLimit,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_hyst_limit",  alerthdlLowerHystLimit);

            attributes.insert("." + (string)i + "." + "_u_hyst_limit", (float)alerthdlUpperHystLimit);
            attributes.insert("." + (string)i + "." + "_l_hyst_limit", (float)alerthdlLowerHystLimit);
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void getAlerthdlRealNumbers(string dpe, mapping &attributes, int elementType, int alerthdlMinPrio, langString alerthdlHelp, string alerthdlPanel, dyn_string alerthdlPanelParam, bool alerthdlActive, bool alerthdlMultiInstance, bool alerthdlDiscreteStates) {

    dyn_string      dsAlerthdlHelp, dsAlerthdlText, dsAlerthdlWentText;
    bit64           alerthdlStatus64Pattern;
    langString      alerthdlText, alerthdlWentText;
    unsigned        alerthdlNumRanges;
    int             alerthdlOrigHdl, alerthdlType, alerthdlHystType; // maybe alerthdlHystType
    string          alerthdlAddText, alerthdlClass, alerthdlMatch, alerthdlStatus64Match;
    bool            alerthdlImpulse, alerthdlLowerIncl, alerthdlOrigHdl, alerthdlUpperIncl, alerthdlNeg; // maybe alerthdlOrigHdl

    /*def value*/
    alerthdlOrigHdl         = 0;
    alerthdlNumRanges       = 0;
    alerthdlImpulse         = false;

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_multi_instance",   alerthdlMultiInstance,
          dpe + ":" + "_alert_hdl" + ".." + "_num_ranges",       alerthdlNumRanges,
          dpe + ":" + "_alert_hdl" + ".." + "_discrete_states",  alerthdlDiscreteStates,
          dpe + ":" + "_alert_hdl" + ".." + "_active",           alerthdlActive);

    dpGet(dpe + ":" + "_alert_hdl" + ".." + "_panel",            alerthdlPanel,
          dpe + ":" + "_alert_hdl" + ".." + "_help",             alerthdlHelp,
          dpe + ":" + "_alert_hdl" + ".." + "_panel_param",      alerthdlPanelParam,
          dpe + ":" + "_alert_hdl" + ".." + "_min_prio",         alerthdlMinPrio);

    dsAlerthdlHelp  = (dyn_string)alerthdlHelp;

    attributes.insert("_panel",             alerthdlPanel);
    attributes.insert("_help",              dsAlerthdlHelp);
    attributes.insert("_panel_param",       alerthdlPanelParam);
    attributes.insert("_min_prio",          alerthdlMinPrio);
    attributes.insert("_num_ranges",        alerthdlNumRanges);
    attributes.insert("_multi_instance",    (uint)alerthdlMultiInstance);
    attributes.insert("_active",            (uint)alerthdlActive);

    dsAlerthdlHelp.clear();

    for (int i = 1; i <= alerthdlNumRanges; i++) {

        alerthdlType              = 0;
        alerthdlText              = "";
        alerthdlWentText          = "";
        alerthdlClass             = "";

        dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_type",                alerthdlType,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_class",               alerthdlClass,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_text",                alerthdlText,
              dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_went_text",           alerthdlWentText);

        dsAlerthdlText      = (dyn_string)alerthdlText;
        dsAlerthdlWentText  = (dyn_string)alerthdlWentText;

        if (alerthdlClass != "") {

            alerthdlClass = dpSubStr(alerthdlClass, DPSUB_DP);

            if (!alerthdlClass.contains("."))
                alerthdlClass += ".";
        }

        attributes.insert("." + (string)i + "." + "_type",                alerthdlType);
        attributes.insert("." + (string)i + "." + "_class",               alerthdlClass);
        attributes.insert("." + (string)i + "." + "_text",                dsAlerthdlText);
        attributes.insert("." + (string)i + "." + "_went_text",           dsAlerthdlWentText);
    }

    if (alerthdlMultiInstance) {// alarmmode == PARA_ALARM_MODE_MULTIINSTANCE

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_impulse", alerthdlImpulse);

        attributes.insert("_impulse", (int)alerthdlImpulse);

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlMatch = "";

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_match", alerthdlMatch);

            attributes.insert("." + (string)i + "." + "_match", alerthdlMatch);
        }
    } else if (alerthdlDiscreteStates) { // alarmmode == PARA_ALARM_MODE_DISCRET

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",         alerthdlOrigHdl,
              dpe + ":" + "_alert_hdl" + ".." + "_impulse",          alerthdlImpulse);

        attributes.insert("_discrete_states",   (int)alerthdlDiscreteStates);
        attributes.insert("_impulse",           (int)alerthdlImpulse);
        attributes.insert("_orig_hdl",          (int)alerthdlOrigHdl);

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlStatus64Pattern   = 0;
            alerthdlMatch             = "";
            alerthdlStatus64Match     = "";
            alerthdlAddText           = "";
            alerthdlNeg               = false;

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_match",               alerthdlMatch,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_status64_pattern",    alerthdlStatus64Pattern,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_status64_match",      alerthdlStatus64Match,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_add_text",            alerthdlAddText,
                  dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_neg",                 alerthdlNeg);

            attributes.insert("." + (string)i + "." + "_match",               alerthdlMatch);
            attributes.insert("." + (string)i + "." + "_status64_pattern",    (ulong)alerthdlStatus64Pattern);
            attributes.insert("." + (string)i + "." + "_status64_match",      alerthdlStatus64Match);
            attributes.insert("." + (string)i + "." + "_add_text",            alerthdlAddText);
            attributes.insert("." + (string)i + "." + "_neg",                 (uint)alerthdlNeg);
        }

    } else {// alarmmode == PARA_ALARM_MODE_CONTINUOUS

        dpGet(dpe + ":" + "_alert_hdl" + ".." + "_orig_hdl",         alerthdlOrigHdl,
              dpe + ":" + "_alert_hdl" + ".." + "_impulse",          alerthdlImpulse);

        attributes.insert("_discrete_states",   (int)alerthdlDiscreteStates);
        attributes.insert("_impulse",           (uint)alerthdlImpulse);
        attributes.insert("_orig_hdl",          (uint)alerthdlOrigHdl);

        for (int i = 1; i <= alerthdlNumRanges; i++) {

            alerthdlHystType          = 0;
            alerthdlUpperIncl         = false;
            alerthdlLowerIncl         = false;

            dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_hyst_type", alerthdlHystType);

            if (i == 1) {

                dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_incl", alerthdlUpperIncl);

                attributes.insert("." + (string)i + "." + "_u_incl", (uint)alerthdlUpperIncl);
            } else if (i == alerthdlNumRanges) {

                dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_incl", alerthdlLowerIncl);

                attributes.insert("." + (string)i + "." + "_l_incl", (uint)alerthdlLowerIncl);
            } else {

                dpGet(dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_l_incl", alerthdlLowerIncl,
                      dpe + ":" + "_alert_hdl" + "." + (string)i + "." + "_u_incl", alerthdlUpperIncl);

                attributes.insert("." + (string)i + "." + "_u_incl", (uint)alerthdlUpperIncl);
                attributes.insert("." + (string)i + "." + "_l_incl", (uint)alerthdlLowerIncl);
            }

            switch (elementType)
            {
              case DPEL_INT:
                getAlerthdlIntLimits(dpe, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_LONG:
                getAlerthdlLongLimits(dpe, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_UINT:
                getAlerthdlUintLimits(dpe, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_ULONG:
                getAlerthdlUlongLimits(dpe, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
              case DPEL_FLOAT:
                getAlerthdlFloatLimits(dpe, attributes, i, alerthdlHystType, alerthdlNumRanges);
                break;
            }

            attributes.insert("." + (string)i + "." + "_hyst_type", (uint)alerthdlHystType);
        }
    }
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
