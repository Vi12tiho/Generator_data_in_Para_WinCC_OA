// Язык окна WinCC OA выбирается при запуске или смене языка проекта.
// Переводим только текст генератора. Имена, значения DPE и переводы из JSON не меняем.
string genText(string english, string russian) {
    int active = getActiveLang();
    if (active >= 0 && strpos(getLocale(active), "ru_") == 0) return russian;
    return english;
}
