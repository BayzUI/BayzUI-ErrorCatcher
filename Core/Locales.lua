local _, ns = ...
local type, ipairs = type, ipairs

ns.LANGUAGE_OPTIONS = {
    { "auto", "Auto" },
    { "koKR", "한국어" },
    { "enUS", "English" },
    { "deDE", "Deutsch" },
    { "frFR", "Français" },
    { "esES", "Español" },
    { "ruRU", "Русский" },
    { "zhCN", "简体中文" },
    { "zhTW", "繁體中文" },
}

local UI_STRINGS = {
    koKR = {
        subtitle = "이번 접속 오류 %d개 · 저장된 오류 %d개",
        empty = "오류가 없습니다.",
        stack = "호출 순서", locals = "변수 값", context = "당시 상황",
        kind_error = "Lua 오류", kind_blocked = "동작 차단", kind_warning = "경고",
        selectAll = "전체 선택 (복사)", remove = "이 오류 지우기",
        opt_onlyBayzUI = "BayzUI 애드온만", opt_showOlder = "이전 접속 포함",
        opt_chatNotice = "채팅창 알림", opt_showIcon = "아이콘 표시",
        clearAll = "모두 지우기", test = "시험 오류 만들기",
        language = "언어", donate = "후원 · 링크 복사", copy = "후원 링크 · Ctrl + C로 복사",
        iconCount = "이번 접속 오류 %d개 · 새 오류 %d개", iconHint = "클릭: 오류 창 · 끌기: 이동",
        panelDesc = "Lua 오류, 애드온 동작 차단, 경고를 모아 보여 주고 복사할 수 있게 합니다.",
        panelOpen = "오류 창 열기 (/bzerr)",
        cleared = "저장된 오류를 모두 지웠습니다.",
        notice = "오류 [%s] %s  (/bzerr 로 보기)", noticeMore = " · 그 사이 %d개 더",
        testError = "BayzUI - Error Catcher 시험 오류입니다.",
    },
    enUS = {
        subtitle = "%d errors this session · %d saved",
        empty = "No errors.",
        stack = "Stack", locals = "Locals", context = "Situation",
        kind_error = "Lua error", kind_blocked = "Blocked action", kind_warning = "Warning",
        selectAll = "Select all (copy)", remove = "Remove",
        opt_onlyBayzUI = "BayzUI addons only", opt_showOlder = "Older sessions",
        opt_chatNotice = "Chat notice", opt_showIcon = "Show icon",
        clearAll = "Clear all", test = "Make a test error",
        language = "Language", donate = "Donate · Copy link", copy = "Donate link · Ctrl + C to copy",
        iconCount = "%d errors this session · %d new", iconHint = "Click: error window · Drag: move",
        panelDesc = "Collects Lua errors, blocked addon actions and warnings, ready to copy.",
        panelOpen = "Open the error window (/bzerr)",
        cleared = "All saved errors were cleared.",
        notice = "Error [%s] %s  (type /bzerr to view)", noticeMore = " · %d more meanwhile",
        testError = "BayzUI - Error Catcher test error.",
    },
    deDE = {
        subtitle = "%d Fehler in dieser Sitzung · %d gespeichert",
        empty = "Keine Fehler.",
        stack = "Aufrufliste", locals = "Variablen", context = "Situation",
        kind_error = "Lua-Fehler", kind_blocked = "Aktion blockiert", kind_warning = "Warnung",
        selectAll = "Alles markieren (kopieren)", remove = "Entfernen",
        opt_onlyBayzUI = "Nur BayzUI-Addons", opt_showOlder = "Frühere Sitzungen",
        opt_chatNotice = "Chathinweis", opt_showIcon = "Symbol zeigen",
        clearAll = "Alles löschen", test = "Testfehler erzeugen",
        language = "Sprache", donate = "Spenden · Link kopieren", copy = "Spendenlink · Strg + C zum Kopieren",
        iconCount = "%d Fehler in dieser Sitzung · %d neu", iconHint = "Klick: Fehlerfenster · Ziehen: bewegen",
        panelDesc = "Sammelt Lua-Fehler, blockierte Addon-Aktionen und Warnungen zum Kopieren.",
        panelOpen = "Fehlerfenster öffnen (/bzerr)",
        cleared = "Alle gespeicherten Fehler wurden gelöscht.",
        notice = "Fehler [%s] %s  (/bzerr zum Anzeigen)", noticeMore = " · %d weitere",
        testError = "Testfehler von BayzUI - Error Catcher.",
    },
    frFR = {
        subtitle = "%d erreurs cette session · %d enregistrées",
        empty = "Aucune erreur.",
        stack = "Pile d'appels", locals = "Variables", context = "Contexte",
        kind_error = "Erreur Lua", kind_blocked = "Action bloquée", kind_warning = "Avertissement",
        selectAll = "Tout sélectionner (copier)", remove = "Supprimer",
        opt_onlyBayzUI = "Addons BayzUI seulement", opt_showOlder = "Sessions précédentes",
        opt_chatNotice = "Avis dans le chat", opt_showIcon = "Afficher l'icône",
        clearAll = "Tout effacer", test = "Créer une erreur test",
        language = "Langue", donate = "Faire un don · Copier", copy = "Lien de don · Ctrl + C pour copier",
        iconCount = "%d erreurs cette session · %d nouvelles", iconHint = "Clic : fenêtre · Glisser : déplacer",
        panelDesc = "Rassemble les erreurs Lua, actions bloquées et avertissements, prêts à copier.",
        panelOpen = "Ouvrir la fenêtre des erreurs (/bzerr)",
        cleared = "Toutes les erreurs enregistrées ont été effacées.",
        notice = "Erreur [%s] %s  (/bzerr pour voir)", noticeMore = " · %d de plus",
        testError = "Erreur de test d'BayzUI - Error Catcher.",
    },
    esES = {
        subtitle = "%d errores en esta sesión · %d guardados",
        empty = "No hay errores.",
        stack = "Pila de llamadas", locals = "Variables", context = "Contexto",
        kind_error = "Error de Lua", kind_blocked = "Acción bloqueada", kind_warning = "Aviso",
        selectAll = "Seleccionar todo (copiar)", remove = "Quitar",
        opt_onlyBayzUI = "Solo addons BayzUI", opt_showOlder = "Sesiones anteriores",
        opt_chatNotice = "Aviso en el chat", opt_showIcon = "Mostrar icono",
        clearAll = "Borrar todo", test = "Crear error de prueba",
        language = "Idioma", donate = "Donar · Copiar enlace", copy = "Enlace de donación · Ctrl + C para copiar",
        iconCount = "%d errores en esta sesión · %d nuevos", iconHint = "Clic: ventana · Arrastrar: mover",
        panelDesc = "Reúne errores de Lua, acciones bloqueadas y avisos, listos para copiar.",
        panelOpen = "Abrir la ventana de errores (/bzerr)",
        cleared = "Se borraron todos los errores guardados.",
        notice = "Error [%s] %s  (escribe /bzerr para verlo)", noticeMore = " · %d más",
        testError = "Error de prueba de BayzUI - Error Catcher.",
    },
    ruRU = {
        subtitle = "Ошибок за сеанс: %d · сохранено: %d",
        empty = "Ошибок нет.",
        stack = "Стек вызовов", locals = "Переменные", context = "Обстановка",
        kind_error = "Ошибка Lua", kind_blocked = "Действие заблокировано", kind_warning = "Предупреждение",
        selectAll = "Выделить всё (копировать)", remove = "Удалить",
        opt_onlyBayzUI = "Только аддоны BayzUI", opt_showOlder = "Прошлые сеансы",
        opt_chatNotice = "Сообщение в чат", opt_showIcon = "Показывать значок",
        clearAll = "Очистить всё", test = "Создать тестовую ошибку",
        language = "Язык", donate = "Поддержать · Ссылка", copy = "Ссылка · Ctrl + C для копирования",
        iconCount = "Ошибок за сеанс: %d · новых: %d", iconHint = "Клик: окно ошибок · Перетаскивание: переместить",
        panelDesc = "Собирает ошибки Lua, заблокированные действия и предупреждения для копирования.",
        panelOpen = "Открыть окно ошибок (/bzerr)",
        cleared = "Все сохранённые ошибки удалены.",
        notice = "Ошибка [%s] %s  (/bzerr — посмотреть)", noticeMore = " · ещё %d",
        testError = "Тестовая ошибка BayzUI - Error Catcher.",
    },
    zhCN = {
        subtitle = "本次登录 %d 个错误 · 已保存 %d 个",
        empty = "没有错误。",
        stack = "调用堆栈", locals = "变量值", context = "当时情况",
        kind_error = "Lua 错误", kind_blocked = "动作被阻止", kind_warning = "警告",
        selectAll = "全选（复制）", remove = "删除此错误",
        opt_onlyBayzUI = "只看 BayzUI 插件", opt_showOlder = "包括以前的登录",
        opt_chatNotice = "聊天框提示", opt_showIcon = "显示图标",
        clearAll = "全部清除", test = "生成测试错误",
        language = "语言", donate = "赞助 · 复制链接", copy = "赞助链接 · Ctrl + C 复制",
        iconCount = "本次登录 %d 个错误 · 新错误 %d 个", iconHint = "点击：错误窗口 · 拖动：移动",
        panelDesc = "收集 Lua 错误、被阻止的插件动作和警告，方便复制。",
        panelOpen = "打开错误窗口 (/bzerr)",
        cleared = "已清除所有保存的错误。",
        notice = "错误 [%s] %s（输入 /bzerr 查看）", noticeMore = " · 期间另有 %d 个",
        testError = "BayzUI - Error Catcher 测试错误。",
    },
    zhTW = {
        subtitle = "本次登入 %d 個錯誤 · 已儲存 %d 個",
        empty = "沒有錯誤。",
        stack = "呼叫堆疊", locals = "變數值", context = "當時情況",
        kind_error = "Lua 錯誤", kind_blocked = "動作被阻止", kind_warning = "警告",
        selectAll = "全選（複製）", remove = "刪除此錯誤",
        opt_onlyBayzUI = "只看 BayzUI 插件", opt_showOlder = "包括以前的登入",
        opt_chatNotice = "聊天框提示", opt_showIcon = "顯示圖示",
        clearAll = "全部清除", test = "產生測試錯誤",
        language = "語言", donate = "贊助 · 複製連結", copy = "贊助連結 · Ctrl + C 複製",
        iconCount = "本次登入 %d 個錯誤 · 新錯誤 %d 個", iconHint = "點擊：錯誤視窗 · 拖曳：移動",
        panelDesc = "收集 Lua 錯誤、被阻止的插件動作和警告，方便複製。",
        panelOpen = "開啟錯誤視窗 (/bzerr)",
        cleared = "已清除所有儲存的錯誤。",
        notice = "錯誤 [%s] %s（輸入 /bzerr 查看）", noticeMore = " · 期間另有 %d 個",
        testError = "BayzUI - Error Catcher 測試錯誤。",
    },
}

for lang, texts in pairs({
    koKR = { "이슈 리포터·F6 문구 숨김", "화면에 떠 있는 이슈 리포터 창과 툴팁 아래의 'F6 버그 제보' 안내 문구를 숨깁니다." },
    enUS = { "Hide F6 bug report", "Hides the floating issue reporter frame and the 'Press F6 to submit a bug' line on tooltips." },
    deDE = { "Fehlermelder & F6 ausblenden", "Blendet das schwebende Fehlermelder-Fenster und die Zeile 'F6 zum Melden eines Fehlers' in Tooltips aus." },
    frFR = { "Masquer rapport & ligne F6", "Masque la fenêtre flottante de rapport de bug et la ligne « F6 pour signaler un bug » des infobulles." },
    esES = { "Ocultar informes y línea F6", "Oculta la ventana flotante de informes de errores y la línea «F6 para informar de un error» en las descripciones." },
    ruRU = { "Скрыть отчёт об ошибке и F6", "Скрывает плавающее окно отчёта об ошибке и строку «F6 — сообщить об ошибке» в подсказках." },
    zhCN = { "隐藏问题报告与 F6 提示", "隐藏浮动的问题报告窗口和鼠标提示中的“按 F6 报告错误”一行。" },
    zhTW = { "隱藏問題回報與 F6 提示", "隱藏浮動的問題回報視窗和滑鼠提示中的「按 F6 回報錯誤」一行。" },
}) do
    if UI_STRINGS[lang] then
        UI_STRINGS[lang].opt_hideIssueReport = texts[1]
        UI_STRINGS[lang].tip_hideIssueReport = texts[2]
    end
end

function ns:GetActiveLang()
    local lang = (self.db and self.db.language) or "auto"
    if lang == "auto" then
        lang = (type(GetLocale) == "function" and GetLocale()) or "enUS"
    end
    if lang == "esMX" then lang = "esES" end
    if lang == "enGB" then lang = "enUS" end
    return UI_STRINGS[lang] and lang or "enUS"
end

function ns:L(key)
    local tbl = UI_STRINGS[self:GetActiveLang()] or UI_STRINGS.enUS
    return tbl[key] or UI_STRINGS.enUS[key] or key
end

function ns:GetLanguageDisplayLabel()
    local pref = (self.db and self.db.language) or "auto"
    for _, item in ipairs(self.LANGUAGE_OPTIONS) do
        if item[1] == pref then return item[2] end
    end
    return "Auto"
end
