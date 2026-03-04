/*
 * \file            conversation.ctl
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
/*         Start of the conversation function block        */
/***********************************************************/

/*
 * \brief           Conversation mapping в anytype
 * \param[in]       m: mapping value
 * \return          anytype value
 */
anytype mappingToAnytype(mapping m, string separator = "|") {

    anytype a, value;
    string  key;

    for (uint i = 1; i <= mappinglen(m); i++) {

        key   = mappingGetKey(m,i);
        value = mappingGetValue(m,i);

        if (i == mappinglen(m))
            a += key + ":" + value;
        else
            a += key + ":" + value + separator;
    }

    return a;
}
/*
 * \brief           Conversation anytype в mapping
 * \param[in]       a: mapping value
 * \param[in]       separator: separator value or wiil accept the default value ","
 * \return          mapping value
 */
mapping anytypeToMapping(anytype a, string separator = "|") {

    mapping    m;
    dyn_string splitstring, subsplitstring;

    splitstring = strsplit(a,separator);

    for (uint i = 1; i <= dynlen(splitstring); i++) {

        subsplitstring = strsplit(splitstring[i],":");
        m.insert(subsplit[1], subsplit[2]);
    }

    return m;
}
/*
 * \brief           Conversation anytype в dynAnytype
 * \param[in]       a: anytype value
 * \param[in]       separator: separator value or wiil accept the default value ","
 * \return          dynAnytype value
 */
dyn_anytype anytypeToDynAnytype(anytype a, string separator = ",") {

    dyn_anytype da;
    dyn_string  splitstring;

    splitstring = strsplit(a,separator);

    for (uint i = 1; i <= dynlen(splitstring); i++)
        da.append(splitstring[i]);

    return da;
}
/*
 * \brief           Conversation dynAnytype в dyndynAnytype
 * \param[in]       da: dynAnytype value
 * \return          dyndynAnytype value
 */
dyn_dyn_int dynAnytypeToDynDynInt(dyn_anytype _da) {

    dyn_dyn_int ddi;
    dyn_anytype da;

    for (uint i = 1; i <= dynlen(_da); i++) {

        if (getType(_da[i]) == DYN_ANYTYPE_VAR) {

            da = _da[i];

            for (uint j = 1; j <= dynlen(da); j++)
                ddi[i][j] = (int)da[j];
        } else if (getType(_da[i]) == ANYTYPE_VAR) {
            ddi[i][1] = (int)_da[i];
        }
    }

    return ddi;
}
/*
 * \brief           Conversation dynAnytype в dyndynString
 * \param[in]       da: dynAnytype value
 * \return          dyndynString value
 */
dyn_dyn_string dynAnytypeToDynDynString(dyn_anytype _da) {

    dyn_dyn_string  dds;
    dyn_anytype     da;

    for (uint i = 1; i <= dynlen(_da); i++) {

        if (getType(_da[i]) == DYN_ANYTYPE_VAR) {

            da = _da[i];

            for (uint j = 1; j <= dynlen(da); j++)
                dds[i][j] = (string)da[j];
        } else if (getType(_da[i]) == ANYTYPE_VAR) {
            dds[i][1] = (string)_da[i];
        }
    }

    return dds;
}
/*
 * \brief           Conversation dynInt в dyndynInt
 * \param[in]       di: dynInt value
 * \return          dyndynInt value
 */
dyn_dyn_int dynIntToDynDynInt(dyn_int _di) {

    dyn_dyn_int ddi;
    dyn_int     _di;

    for (uint i = 1; i <= dynlen(_di); i++) {

        if (getType(_di[i]) == DYN_INT_VAR) {

            di = _di[i];

            for (uint j = 1; j <= dynlen(di); j++)
                ddi[i][j] = (int)di[j];
        } else if (getType(_di[i]) == INT_VAR) {
            ddi[i][1] = (int)_di[i];
        }
    }

    return ddi;
}
/*
 * \brief           Conversation dynInt в dyndynInt
 * \param[in]       di: dynInt value
 * \return          dyndynInt value
 */
dyn_dyn_string dynStringToDynDynString(dyn_string _ds) {

    dyn_dyn_string  dds;
    dyn_string      ds;

    for (uint i = 1; i <= dynlen(_ds); i++) {

        if (getType(_ds[i]) == DYN_STRING_VAR) {

            ds = _ds[i];

            for (uint j = 1; j <= dynlen(ds); j++)
                dds[i][j] = (int)ds[j];
        } else if (getType(_ds[i]) == STRING_VAR) {
            dds[i][1] = (int)_ds[i];
        }
    }
    return dds;
}
/***********************************************************/
/*        End of the conversation function block           */
/***********************************************************/
