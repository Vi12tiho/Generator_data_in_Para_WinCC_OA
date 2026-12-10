/*
 * \file            Log.ctl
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

/*
 *
 */
enum MessageType
{
  info = 1,

  warning = 2,

  error = 3,

  fatal = 4
};
/*
 *
 */
class Message {

  private string       text;
  private MessageType  type;

  public Message(string _text = "", MessageType _type = MessageType::info) {

      setText(_text);
      setType(_type);
  }
  /*
   * \brief           The function returns .
   * \return          string filePath Full native path to the json file.
   */
  public string getText() {
    return text;
  }
  /*
   * \brief           The function returns .
   * \return          string filePath Full native path to the json file.
   */
  public MessageType getType() {
      return type;
  }
  /*
   * \brief           The function set
   * \param[in]       string Current selected file encoding.
   */
  private void setText(string _text) {
      text = _text;
  }
  /*
   * \brief           The function set .
   * \param[in]       string filePath Full native path to the json file.
   */
  private void setType(MessageType _type) {
      type = _type;
  }

  ~Message() {}
};
/*
 *
 */
class IObserver {

  protected static int nextId = 1;
  public           int id;

  public void Update(const Message _message) {}
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public IObserver() {
    id = nextId;
    nextId++;
  }
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public bool Equal(IObserver &other) {
     return id == other.id;
  }

  ~IObserver(){}
};
/*
 *
 */
class MessageListIntoLogView : public IObserver {

  public MessageListIntoLogView() : IObserver() {}
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public void Update(const Message _message) {

    dyn_string dsmsg;
    uint       count;

    dsmsg = stringToDynString(_message.getText());
    count = dsmsg.count();

    switch (_message.getType())
    {
        case MessageType::info:
          break;
        case MessageType::warning:
        case MessageType::error:
        case MessageType::fatal:

          for (uint i = 1; i <= count; i++) {

              if (i == count)
                  DebugN(dsmsg[i]);
              else
                  Debug(dsmsg[i]);
          }
          break;
    }
  }

  ~MessageListIntoLogView(){}
};
/**/
class MessageListIntoFile : public IObserver {

  private string logFilePath;
  private string logFileName;

  public MessageListIntoFile() : IObserver() {

      setLogFileName("logGeneratorDB.txt");
      setLogFilePath();
      create();
  }
  /*
   * \brief           The function set .
   * \param[in]       string filePath Full native path to the json file.
   */
  protected void setLogFileName(string _logFileName){
    logFileName = _logFileName;
  }
  /*
   * \brief           The function returns .
   * \return          string filePath Full native path to the json file.
   */
  public string getFileName() {
    return logFileName;
  }
  /*
   * \brief           The function set .
   * \param[in]       string filePath Full native path to the json file.
   */
  protected void setLogFilePath(){

      string projPath = PROJ_PATH;

      if ( _WIN32 ) {

          projPath.replace("/", "\\");
          logFilePath = projPath + "data\\";
      } else if ( _UNIX ) {
          logFilePath = projPath + "data/";
      }

      logFilePath += logFileName;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public bool fileExists() {

      if (logFilePath != "")
          return isfile(logFilePath);//access(filePath, F_OK); //You also can use this
      else
          return false;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public int create() {

    if (!fileExists(logFilePath)) {

        file f;

        f = fopen(logFilePath, "wb+"); /*create file*/

        if (ferror(f) != 0) {
            DebugTN(__FUNCTION__, " could not create it ", logFilePath);
            return -2;
        }

        fclose(f);
    }

    return 0;
  }

  public void Update(const Message _message) {

    dyn_string dsmsg;
    uint       count;
    string     msg;

    dsmsg = stringToDynString(_message.getText());
    count = dsmsg.count();

    switch (_message.getType())
    {
        case MessageType::info:
          break;
        case MessageType::warning:
        case MessageType::error:
        case MessageType::fatal:

          for (int i = 1; i <= dynlen(dsmsg); i++)
              msg += "[" + dsmsg[i] + "]";

          // Имена и причины из JSON записываем как текст, включая кавычки и спецсимволы.
          file logFile = fopen(logFilePath, "a");
          if (logFile != 0) {
              fputs(msg + "\n", logFile);
              fclose(logFile);
          }
          break;
    }
  }

  ~MessageListIntoFile(){}
};
/*
 *
 */
class MessageListIntoPanelLog : public IObserver {

  public MessageListIntoPanelLog() : IObserver() {}
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public void Update(const Message _message) {

      dyn_string dsmsg;
      string msg;

      msg = "";
      dsmsg = stringToDynString(_message.getText());

      for (int i = 1; i <= dynlen(dsmsg); i++)
          msg += "[" + dsmsg[i] + "]";

      addLogEntry(msg);
  }

  ~MessageListIntoPanelLog(){}
};
/*
 *
 */
class MessageList{

  private   vector<IObserver> list_observer;
  private   vector<Message>   messages;      /*Информационные сообщения*//*Сообщения о необычных или потенциально опасных ситуациях*//*Сообщения о, ошибках*//*Сообщения о критических ошибках*/

  /*
   * \brief           Default constructor.
   * \param[in]
   * \param[in]
   */
  public MessageList() {}
  /*
   * \brief           The function returns .
   * \return          string filePath Full native path to the json file.
   */
  public int messageCount() { return messages.count(); }

  // Для краткого итога берём причину именно этой операции и этой точки.
  public string issueSince(int start, string objectName) {
      for (int i = messages.count() - 1; i >= start; i--) {
          if (messages[i].getType() == MessageType::info) continue;
          string msg = messages[i].getText();
          int offset = strpos(msg, "|" + objectName + "|");
          if (offset >= 0) return substr(msg, offset + objectName.length() + 2);
          if (strpos(msg, "|" + objectName + ":") >= 0) return msg;
      }
      return (strpos(getLocale(getActiveLang()), "ru_") == 0 ? "Обработка прервана. Подробности в журнале." : "Operation stopped. See the log for details.");
  }

  public vector<Message> getMessage() {
      return messages;
  }
  /*
   * \brief           The function set .
   * \param[in]       string filePath Full native path to the json file.
   */
  protected void setMessage(vector<Message>  _messages){
      messages = _messages;
  }
  /*
   * \brief           The function set
   * \param[in]       string Current selected file encoding.
   */
  public void addMessage(Message _message) {

      messages.append(_message);
      Notify(_message);
  }
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public void Attach(IObserver &observer) {
      list_observer.append(observer);
  }
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  public void Detach(IObserver &observer) {

      for (int i = 0; i < list_observer.count(); i++) {

          if (list_observer[i].Equal(observer)) {

              list_observer.removeAt(i);
              break;
          }
      }
  }
  /*
   * \brief           @@@
   * \param[in]       @@@
   * \param[in]       @@@
   */
  protected void Notify(const Message _message) {

      for (int i = 0; i < list_observer.count(); i++)
          list_observer[i].Update(_message);
  }

  ~MessageList() {}
};
