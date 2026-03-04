/*
 * \file            ProgressBar.ctl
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

class pBarObject
{
    private shape  progressbar;//
    private string shapename;//
    private int    idThread;//
    private int    minValueOfProgressBar;//
    private int    maxValueOfProgressBar;//
    private int    currentValueOfProgressBar;//

    /*
     * \brief           @
     * \return          @
     */
    public void setMaxValue(int _maxValueOfProgressBar) {
        maxValueOfProgressBar = _maxValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public int getMaxValue() {
        return maxValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public string getShapeName() {
        return shapename;
    }
    /*
     * \brief           @
     * \return          @
     */
    public void setMinValue(int _minValueOfProgressBar) {
        minValueOfProgressBar = _minValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public int getMinValue() {
        return minValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public void setCurrentValue(int _currentValueOfProgressBar) {
        currentValueOfProgressBar = _currentValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public int getCurrentValue() {
        return currentValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public pBarObject(string sProgressBar) {

        shapename   = sProgressBar;
        progressbar = getShape(sProgressBar);
        idThread    = 0;
    }
    /*
     * \brief           Инициализация прогрессбара
     * \return          @
     */
    public void InitProgressBar() {

        progressbar.minimum        = minValueOfProgressBar;
        progressbar.progress       = currentValueOfProgressBar;
        progressbar.maximum        = maxValueOfProgressBar;
    }
    /*
     * \brief           @
     * \return          @
     */
    public void DisplayLoading() {
        currentValueOfProgressBar += 1;
    }
    /*
     * \brief           @
     * \return          @
     */
    public void StopDisplayLoading() {

        stopThread(idThread);
        idThread = 0;
        currentValueOfProgressBar = 0;
        progressbar.visible(false);
    }
    /*
     * \brief           @
     * \return          @
     */
    public void StartDisplayLoading() {

        if (idThread == 0)
            idThread = startThread("WaitingProgress");
        /*DebugTN(shapename, idThread);*/
        progressbar.visible(true);
    }
    /*
     * \brief           @
     * \return          @
     */
    private void WaitingProgress() {

        for (;;) {

            if (maxValueOfProgressBar < currentValueOfProgressBar)
                progressbar.progress = maxValueOfProgressBar;
            else
                progressbar.progress = currentValueOfProgressBar;
            delay(0,050);
        }
    }
};
