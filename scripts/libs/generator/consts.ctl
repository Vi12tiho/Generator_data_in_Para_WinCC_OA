/*
 * \file            consts.ctl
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

/*File types*/
const string FILE_FORMAT_JSON                    = ".json";
const string FILE_FORMAT_XLSX                    = ".xlsx";
/*Main Keys in Json file*/
const string KEY_FORMAT_VERSION                  = "formatVersion";
const string PARA_JSON_VERSION                   = "1.0";
const string KEY_DP                              = "DP";
const string KEY_DPT                             = "DPT";
const string KEY_CNS                             = "CNS";
/*Keys in Dpt*/
const string DPT_ELEMENTS                        = "elements";
const string DPT_TYPES                           = "types";
/*Keys in Dp*/
const string DP                                  = "dp";
const string DP_DPTYPE                           = "dpType";
const string DP_NUMBER                           = "dpNo";
/*Keys in Dpe*/
const string DPE                                 = "dpe";
const string DPE_ELEMENTTYPE                     = "dpElementType";
/*Keys in _original*/
const string ORIG_VALUE                          = "value";
/*Keys in _common*/
const string COMMON_UNIT                         = "Unit";
const string COMMON_FORMAT                       = "Format";
const string COMMON_ALIAS                        = "Alias";
const string COMMON_DESCRIPTION                  = "Description";
/*Attributes in _distrib*/
const string DISTRIB_TYPE                        = "_type";
const string DISTRIB_DRIVER                      = "_driver";
/*Attributes in _address*/
const string ADDRESS_TYPE                        = "_type";
const string ADDRESS_IDENT                       = "_drv_ident";
const string ADDRESS_REFERENCE                   = "_reference";
const string ADDRESS_POLL_GROUP                  = "_poll_group";
const string ADDRESS_DIRECTION                   = "_direction";
const string ADDRESS_DATATYPE                    = "_datatype";
const string ADDRESS_LOWLEVEL                    = "_lowlevel";
const string ADDRESS_OFFSET                      = "_offset";
const string ADDRESS_INTERNAL                    = "_internal";
const string ADDRESS_CONNECTION                  = "_connection";
const string ADDRESS_SUBINDEX                    = "_subindex";
const string ADDRESS_ACTIVE                      = "_active";
/*Attributes in _archive*/
const string ARCHIVE_TYPE                        = "_type";
const string ARCHIVE_ARCHIVE                     = "_archive";
const string ARCHIVE_CLASS                       = "_class";
const string ARCHIVE_INTERV                      = "_interv";
const string ARCHIVE_INTERV_TYPE                 = "_interv_type";
const string ARCHIVE_ROUND_INV                   = "_round_inv";
const string ARCHIVE_ROUND_VAL                   = "_round_val";
const string ARCHIVE_STD_TYPE                    = "_std_type";
const string ARCHIVE_STD_TOL                     = "_std_tol";
const string ARCHIVE_STD_TIME                    = "_std_time";
/*Attributes in _alert_hdl*/
const string ALERT_HDL_ABBR                      = "abbr";
const string ALERT_HDL_ABBR_PATTERN              = "_abbr_pattern";
const string ALERT_HDL_ACK                       = "_ack";
const string ALERT_HDL_ACK_DELETES               = "_ack_deletes";
const string ALERT_HDL_ACK_HAS_PRIO              = "_ack_has_prio";
const string ALERT_HDL_ACK_OBLIG                 = "_ack_oblig";
const string ALERT_HDL_ACK_POSSIBLE              = "_ack_possible";
const string ALERT_HDL_ACK_STATE                 = "_ack_state";
const string ALERT_HDL_ACK_TIME                  = "_ack_time";
const string ALERT_HDL_ACK_TYPE                  = "_ack_type";
const string ALERT_HDL_ACK_USER                  = "_ack_user";
const string ALERT_HDL_ACKABLE                   = "_ackable";
const string ALERT_HDL_ACT_PRIOR                 = "_act_prior";
const string ALERT_HDL_ACT_RANGE                 = "_act_range";
const string ALERT_HDL_ACT_STATE                 = "_act_state";
const string ALERT_HDL_ACT_STATE_COLOR           = "_act_state_color";
const string ALERT_HDL_ACT_STATE_FORE_COLOR      = "_act_state_fore_color";
const string ALERT_HDL_ACT_STATE_FONT_COLOR      = "_act_state_font_style";
const string ALERT_HDL_ACT_STATE_PRIOR           = "_act_state_prior";
const string ALERT_HDL_ACT_STATE_RANGE           = "_act_state_range";
const string ALERT_HDL_ACT_STATE_TEXT            = "_act_state_text";
const string ALERT_HDL_ACT_TEXT                  = "_act_text";
const string ALERT_HDL_ACTIVE                    = "_active";
const string ALERT_HDL_ADD_TEXT                  = "_add_text";
const string ALERT_HDL_ADD_VALUES                = "_add_values";
const string ALERT_HDL_ALERT_COLOR               = "_alert_color";
const string ALERT_HDL_ALERT_FORE_COLOR          = "_alert_fore_color";
const string ALERT_HDL_ALERT_FONT_STYLE          = "_alert_font_style";
const string ALERT_HDL_ALERT_ID                  = "_alert_id";
const string ALERT_HDL_ALERTS                    = "_alerts";
const string ALERT_HDL_ARCHIVE                   = "_archive";
const string ALERT_HDL_BOTH_ACK                  = "_both_ack";
const string ALERT_HDL_CAME_TIME                 = "_came_time";
const string ALERT_HDL_CAME_TIME_IDX             = "_came_time_idx";
const string ALERT_HDL_GONE_TIME                 = "_gone_time";
const string ALERT_HDL_GONE_TIME_IDX             = "_gone_time_idx";
const string ALERT_HDL_CAME_ACK                  = "_came_ack";
const string ALERT_HDL_CLASS                     = "_class";
const string ALERT_HDL_COMMENT                   = "_comment";
const string ALERT_HDL_DEL_DATE                  = "_del_date";
const string ALERT_HDL_DELETE                    = "_delete";
const string ALERT_HDL_DEST                      = "_dest";
const string ALERT_HDL_DEST_TEXT                 = "_dest_text";
const string ALERT_HDL_DIRECTION                 = "_direction";
const string ALERT_HDL_DISCRETE_STATES           = "_discrete_states";
const string ALERT_HDL_DP_LIST                   = "_dp_list";
const string ALERT_HDL_DP_PATTERN                = "_dp_pattern";
const string ALERT_HDL_ESCALATION_CLASS          = "_escalation_class";
const string ALERT_HDL_EVENT                     = "_event";
const string ALERT_HDL_FILTERED                  = "_filtered";
const string ALERT_HDL_FORCE_FILTERED            = "_force_filtered";
const string ALERT_HDL_FILTER_THRESHOLD          = "_filter_threshold";
const string ALERT_HDL_FILTER_ACTIVE             = "_filter_active";
const string ALERT_HDL_FORCE_FILTER_ACTIVE       = "_force_filter_active";
const string ALERT_HDL_HELP                      = "_help";
const string ALERT_HDL_HYST_TIME                 = "_hyst_time";
const string ALERT_HDL_HYST_TYPE                 = "_hyst_type";
const string ALERT_HDL_IMPULSE                   = "_impulse";
const string ALERT_HDL_INACT_ACK                 = "_inact_ack";
const string ALERT_HDL_INACTIVE                  = "_inactive";
const string ALERT_HDL_L_HYST_LIMIT              = "_l_hyst_limit";
const string ALERT_HDL_L_INCL                    = "_l_incl";
const string ALERT_HDL_L_LIMIT                   = "_l_limit";
const string ALERT_HDL_LAST                      = "_last";
const string ALERT_HDL_LAST_OF_ALL               = "_last_of_all";
const string ALERT_HDL_MAPPED_TEXT               = "_mapped_text";
const string ALERT_HDL_MATCH                     = "_match";
const string ALERT_HDL_MIN_PRIO                  = "_min_prio";
const string ALERT_HDL_MULTI_INSTANCE            = "_multi_instance";
const string ALERT_HDL_NEG                       = "_neg";
const string ALERT_HDL_NON_ACK                   = "_non_ack";
const string ALERT_HDL_NUM_RANGES                = "_num_ranges";
const string ALERT_HDL_OBSOLETE                  = "_obsolete";
const string ALERT_HDL_OK_RANGE                  = "_ok_range";
const string ALERT_HDL_OLDEST_ACK                = "_oldest_ack";
const string ALERT_HDL_ORDER                     = "_order";
const string ALERT_HDL_ORIG_HDL                  = "_orig_hdl";
const string ALERT_HDL_PAIR_ACK                  = "_pair_ack";
const string ALERT_HDL_PANEL                     = "_panel";
const string ALERT_HDL_PANEL_PARAM               = "_panel_param";
const string ALERT_HDL_PARAM                     = "_param";
const string ALERT_HDL_PARTN_IDX                 = "_partn_idx";
const string ALERT_HDL_PARTNER                   = "_partner";
const string ALERT_HDL_PARTNER_ALERT_ID          = "_partner_alert_id";
const string ALERT_HDL_PRIO_PATTERN              = "_prio_pattern";
const string ALERT_HDL_PRIOR                     = "_prior";
const string ALERT_HDL_SET                       = "_set";
const string ALERT_HDL_SINGLE_ACK                = "_single_ack";
const string ALERT_HDL_STATE                     = "_state";
const string ALERT_HDL_STATUS64_PATTERN          = "_status64_pattern";
const string ALERT_HDL_STATUS64_MATCH            = "_status64_match";
const string ALERT_HDL_SUM                       = "_sum";
const string ALERT_HDL_SUM_ALERTS                = "_sumalerts";
const string ALERT_HDL_SYSTEM_TIME               = "_system_time";
const string ALERT_HDL_TEXT                      = "_text";
const string ALERT_HDL_TEXT0                     = "_text0";
const string ALERT_HDL_TEXT1                     = "_text1";
const string ALERT_HDL_TYPE                      = "_type";
const string ALERT_HDL_U_HYST_LIMIT              = "_u_hyst_limit";
const string ALERT_HDL_U_INCL                    = "_u_incl";
const string ALERT_HDL_U_LIMIT                   = "_u_limit";
const string ALERT_HDL_VALUE                     = "_value";
const string ALERT_HDL_VALUE_STATUS64            = "_value_status64";
const string ALERT_HDL_VISIBLE                   = "_visible";
const string ALERT_HDL_WENT_TEXT                 = "_went_text";
/*Attributes in _alert_class*/
const string ALERT_CLASS_ABBR                    = "_abbr";
const string ALERT_CLASS_ACK_TYPE                = "_archive";
const string ALERT_CLASS_ARCHIVE                 = "_archive";
const string ALERT_CLASS_ARG_LIST                = "_arg_list";
const string ALERT_CLASS_COLOR_C_ACK             = "_color_c_ack";
const string ALERT_CLASS_FORE_COLOR_C_ACK        = "_fore_color_c_ack";
const string ALERT_CLASS_FONT_STYLE_C_ACK        = "_font_style_c_ack";
const string ALERT_CLASS_COLOR_C_NACK            = "_color_c_nack";
const string ALERT_CLASS_FORE_COLOR_C_NACK       = "_fore_color_c_nack";
const string ALERT_CLASS_FONT_STYLE_C_NACK       = "_font_style_c_nack";
const string ALERT_CLASS_COLOR_G_NACK            = "_color_g_nack";
const string ALERT_CLASS_FORE_COLOR_G_NACK       = "_fore_color_g_nack";
const string ALERT_CLASS_FONT_STYLE_G_NACK       = "_font_style_g_nack";
const string ALERT_CLASS_COLOR_C_G_NACK          = "_color_c_g_nack";
const string ALERT_CLASS_FORE_COLOR_C_G_NACK     = "_fore_color_c_g_nack";
const string ALERT_CLASS_FONT_STYLE_C_G_NACK     = "_font_style_c_g_nack";
const string ALERT_CLASS_COLOR_NONE              = "_color_none";
const string ALERT_CLASS_FORE_COLOR_NONE         = "_fore_color_none";
const string ALERT_CLASS_FONT_STYLE_NONE         = "_font_style_none";
const string ALERT_CLASS_CTRL_C_ACK              = "_ctrl_c_ack";
const string ALERT_CLASS_CTRL_C_G_NACK           = "_ctrl_c_g_nack";
const string ALERT_CLASS_CTRL_C_NACK             = "_ctrl_c_nack";
const string ALERT_CLASS_CTRL_G_NACK             = "_ctrl_g_nack";
const string ALERT_CLASS_CTRL_G_NONE             = "_ctrl_none";
const string ALERT_CLASS_DELETE                  = "_delete";
const string ALERT_CLASS_INACT_ACK               = "_inact_ack";
const string ALERT_CLASS_PERM                    = "_perm";
const string ALERT_CLASS_PRIOR                   = "_prior";
const string ALERT_CLASS_SINGLE_ACK              = "_single_ack";
const string ALERT_CLASS_TYPE                    = "_type";
/*DPE configs*/
const string CONFIG_ARCHIVE_NAME                 = "_archive";
const string CONFIG_ALERT_HDL_NAME               = "_alert_hdl";
const string CONFIG_ALERT_CLASS_NAME             = "_alert_class";
const string CONFIG_ADDRESS_NAME                 = "_address";
const string CONFIG_DISTRIB_NAME                 = "_distrib";
const string CONFIG_CMD_CONV_NAME                = "_cmd_conv";
const string CONFIG_MSG_CONV_NAME                = "_msg_conv";
const string CONFIG_DEFAULT_NAME                 = "_default";
const string CONFIG_DP_FCT_NAME                  = "_dp_fct";
const string CONFIG_PV_RANGE_NAME                = "_pv_range";
const string CONFIG_SMOOTH_NAME                  = "_smooth";
const string CONFIG_U_RANGE_NAME                 = "_u_range";
const string CONFIG_AUTH_NAME                    = "_auth";
const string CONFIG_GENERAL_NAME                 = "_general";
const string CONFIG_COMMON_NAME                  = "_common";
const string CONFIG_ORIGINAL_NAME                = "_original";
/*Default value of configs exist*/
const int CONFIG_ARCHIVE_VALUE                   = DPATTR_ARCH_PROC_VALARCH;
const int CONFIG_ALERT_HDL_VALUE                 = DPCONFIG_ALERT_NONBINARYSIGNAL;
const int CONFIG_ALERT_CLASS_VALUE               = DPCONFIG_ALERT_CLASS;
const int CONFIG_ADDRESS_VALUE                   = DPCONFIG_PERIPH_ADDR_MAIN;
const int CONFIG_DISTRIB_VALUE                   = DPCONFIG_DISTRIBUTION_INFO;
const int CONFIG_CMD_CONV_VALUE                  = DPCONFIG_CONVERSION_ING_TO_RAW_MAIN;
const int CONFIG_MSG_CONV_VALUE                  = DPCONFIG_CONVERSION_RAW_TO_ING_MAIN;
const int CONFIG_DEFAULT_VALUE                   = DPCONFIG_DEFAULTVALUE;
const int CONFIG_DP_FCT_VALUE                    = DPCONFIG_DP_FUNCTION;
const int CONFIG_PV_RANGE_VALUE                  = DPCONFIG_MINMAX_PVSS_RANGECHECK;
const int CONFIG_SMOOTH_VALUE                    = DPCONFIG_SMOOTH_SIMPLE_MAIN;
const int CONFIG_U_RANGE_VALUE                   = DPCONFIG_USER_RANGECHECK;
const int CONFIG_AUTH_VALUE                      = DPCONFIG_AUTH;
const int CONFIG_GENERAL_VALUE                   = DPCONFIG_GENERAL;
/**/
const dyn_string NAMES_DRIVER_MANAGER = makeDynString("WCCOAbacnet", "WCCOAdnp3", "WCCOAeip", "WCCOAiec", "WCCOAiec61850", "WCCOAmod", "WCCOAopc", "WCCILsim",
                                                      "WCCOAopcAE", "WCCOAopchda", "WCCOAopcua", "WCCOAprosafe", "WCCOAs7", "WCCOAs7plus", "WCCOAsnmp");
/**/
const dyn_string FORMAT_SPECIFIER = makeDynString("f", "d", "e", "s", "S", "t");
/*International System of Units*/ //Надо бы заполнить но я пока не нашел конспекта или чего нибудь подобного где все величины и единицы измерения есть по каждому разделу физики
const mapping UNIT = makeMapping("ru", makeMapping("Механика",                                                    makeMapping(),
                                                   "Термодинамика",                                               makeMapping(),
                                                   "Электромагнитизм и фотоника",                                 makeMapping(),
                                                   "Теория относительности",                                      makeMapping(),
                                                   "Физика элементарных частиц высоких энергий и ядерная физика", makeMapping(),
                                                   "Квантовая механика",                                          makeMapping(),
                                                   "Оптика и акустика",                                           makeMapping(),
                                                   "Астрофизика и космология",                                    makeMapping()),
                                 "en", makeMapping("Mechanics",                                                   makeMapping(),
                                                   "Thermodynamics",                                              makeMapping(),
                                                   "Electromagnetism and photonics",                              makeMapping(),
                                                   "Relativity",                                                  makeMapping(),
                                                   "High-energy particle physics and nuclear physics",            makeMapping(),
                                                   "Quantum mechanics",                                           makeMapping(),
                                                   "Optics and acoustics",                                        makeMapping(),
                                                   "Cosmology",                                                   makeMapping()));
/**/
const mapping ELEMENT_TYPE = makeMapping(1,  "struct",
                                         19, "char",
                                         20, "uint",
                                         21, "int",
                                         22, "float",
                                         23, "bool",
                                         24, "bit32",
                                         25, "string",
                                         26, "time",
                                         27, "dpid",
                                         41, "typeref",
                                         42, "langstring",
                                         46, "blob",
                                         50, "bit64",
                                         54, "long",
                                         54, "ulong");
/**/
const mapping PROTOCOL_DRIVER = makeMapping("BACnet",    "WCCOAbacnet",
                                            "DNP3",      "WCCOAdnp3",
                                            "EIP",       "WCCOAeip",
                                            "IEC",       "WCCOAiec",
                                            "IEC61850",  "WCCOAiec61850",
                                            "MODBUS",    "WCCOAmod",
                                            "OPC",       "WCCOAopc",
                                            "OPCUA",     "WCCOAopcua",
                                            "PROFIsafe", "WCCOAprosafe",
                                            "S7",        "WCCOAs7",
                                            "S7PLUS",    "WCCOAs7plus",
                                            "SNMP",      "WCCOAsnmp",
                                            "SIM",       "WCCILsim",
                                            "SBUS",      "WCCILsim",
                                            "SINAUT",    "WCCILsim");
