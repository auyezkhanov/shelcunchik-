extends Node
## Tiny localization table: RU / KK / EN.

const LANGS := ["ru", "kk", "en"]
const LANG_NAMES := {"ru": "Русский", "kk": "Қазақша", "en": "English"}

const S := {
	"title": {"ru": "Щелкунчик", "kk": "Щелкунчик", "en": "The Nutcracker"},
	"subtitle": {"ru": "Снежная битва", "kk": "Қар шайқасы", "en": "Snow Battle"},
	"play": {"ru": "Играть", "kk": "Ойнау", "en": "Play"},
	"lang": {"ru": "Язык", "kk": "Тіл", "en": "Language"},
	"levels": {"ru": "Уровни", "kk": "Деңгейлер", "en": "Levels"},
	"best": {"ru": "Рекорд", "kk": "Рекорд", "en": "Best"},
	"controls": {
		"ru": "WASD — ходить  ·  ЛКМ — снежок  ·  ПКМ — катать ком  ·  Пробел — стена  ·  Esc — пауза",
		"kk": "WASD — жүру  ·  Сол батырма — қар лақтыру  ·  Оң батырма — кесек  ·  Бос орын — қабырға  ·  Esc — үзіліс",
		"en": "WASD — move  ·  LMB — snowball  ·  RMB — roll a big ball  ·  Space — snow wall  ·  Esc — pause"},
	"mentor": {"ru": "Механик Дроссельмейер", "kk": "Механик Дроссельмейер", "en": "Drosselmeier the Mechanic"},
	"hint_move": {
		"ru": "Щелкунчик, мыши наступают! Ходи по сугробам (WASD) — так набирается снег.",
		"kk": "Щелкунчик, тышқандар келе жатыр! Қар үйінділерімен жүр (WASD) — солай қар жинайсың.",
		"en": "Nutcracker, the mice are coming! Walk over the snowdrifts (WASD) to gather snow."},
	"hint_throw": {
		"ru": "Левая кнопка мыши — снежок туда, где курсор. Снег под ногами — твои патроны!",
		"kk": "Тінтуірдің сол батырмасы — курсор жаққа қар лақтыру. Аяқ астындағы қар — сенің оғың!",
		"en": "Left mouse button throws a snowball at the cursor. The snow underfoot is your ammo!"},
	"hint_roll": {
		"ru": "Зажми правую кнопку и иди по снегу — скатаешь ком! Отпусти — он полетит к курсору и снесёт мышей.",
		"kk": "Оң батырманы басып тұрып қармен жүр — үлкен кесек домалайды! Жіберсең — курсорға қарай ұшып, тышқандарды құлатады.",
		"en": "Hold the right mouse button and walk over snow to roll a snowball! Release to send it at the cursor."},
	"hint_melt": {
		"ru": "Осторожно, мыши со свечами! Где они прошли, снег тает в лужи — там снега не набрать.",
		"kk": "Абай бол, шам ұстаған тышқандар! Олар өткен жерде қар еріп, шалшыққа айналады.",
		"en": "Careful, candle mice! Snow melts into puddles wherever they walk."},
	"hint_ice": {
		"ru": "Лужи замерзают в лёд. На льду скользят все — и ты, и мыши!",
		"kk": "Шалшықтар мұзға айналады. Мұзда бәрі тайғанайды — сен де, тышқандар да!",
		"en": "Puddles freeze into ice. Everyone slides on ice — you and the mice!"},
	"hint_empty": {
		"ru": "Снег кончился! Пройдись по белым сугробам.",
		"kk": "Қар бітті! Ақ қар үстімен жүріп өт.",
		"en": "Out of snow! Walk over the white drifts."},
	"hint_king": {
		"ru": "Это сам Мышиный король! Сбей с него корону!",
		"kk": "Бұл — Тышқан патшаның өзі! Тәжін құлат!",
		"en": "It's the Mouse King himself! Knock off his crown!"},
	"hint_charge": {
		"ru": "Он разгоняется — отскочи в сторону!",
		"kk": "Ол екпіндеп келеді — шетке секір!",
		"en": "He's about to charge — dodge sideways!"},
	"hint_crown": {
		"ru": "Корона упала! Забери её, мой мальчик!",
		"kk": "Тәж құлады! Алып ал, балам!",
		"en": "The crown has fallen! Grab it, my boy!"},
	"king_intro": {"ru": "За матушку Мышильду!", "kk": "Анам Мышильда үшін!", "en": "For Mother Mouserinks!"},
	"king_half": {"ru": "Ты ещё пожалеешь, деревяшка!", "kk": "Әлі өкінесің, ағаш бас!", "en": "You'll regret this, blockhead!"},
	"king_flee": {"ru": "Корон ещё %d! Я вернусь!", "kk": "Әлі %d тәж менде! Мен қайтамын!", "en": "I still have %d crowns! I'll be back!"},
	"king_flee_last": {"ru": "Нет... моя последняя корона!", "kk": "Жоқ... соңғы тәжім!", "en": "No... my last crown!"},
	"nut_shout": {"ru": "За Мари!", "kk": "Мари үшін!", "en": "For Marie!"},
	"chapter": {"ru": "Корона %d из %d", "kk": "%d / %d тәж", "en": "Crown %d of %d"},
	"wave": {"ru": "Волна %d", "kk": "%d-толқын", "en": "Wave %d"},
	"king": {"ru": "Мышиный король", "kk": "Тышқан патша", "en": "The Mouse King"},
	"victory": {"ru": "Корона добыта!", "kk": "Тәж алынды!", "en": "Crown won!"},
	"defeat": {"ru": "Мыши победили...", "kk": "Тышқандар жеңді...", "en": "The mice won..."},
	"hint_wall": {
		"ru": "Пробел — построй снежную стену перед собой! Мыши упрутся и будут её грызть, а ты бей их снежками.",
		"kk": "Бос орын — алдыңа қар қабырғасын тұрғыз! Тышқандар оған тіреліп кеміреді, ал сен оларды қармен ат.",
		"en": "Space builds a snow wall in front of you! Mice get stuck chewing it while you pelt them."},
	"hint_combo": {
		"ru": "В Конфетенбурге всё вместе: стена задержит, лёд закрутит, а большой ком снесёт целую стаю.",
		"kk": "Конфетенбургте бәрі бірге: қабырға ұстайды, мұз тайғанатады, ал үлкен кесек бүкіл топты құлатады.",
		"en": "In Confectionburg use it all: walls hold them, ice spins them, a big ball bowls a whole pack."},
	"hint_final": {
		"ru": "Последняя корона, Щелкунчик! Король в ярости — держи снег про запас и уходи от его рывков.",
		"kk": "Соңғы тәж, Щелкунчик! Патша ашулы — қарды қорға жина да, оның шабуылынан қаш.",
		"en": "The last crown, Nutcracker! The King is furious: keep snow in reserve and dodge his charges."},
	"hint_wall_snow": {
		"ru": "Для стены нужно больше снега — набери в сугробах.",
		"kk": "Қабырғаға көбірек қар керек — үйінділерден жина.",
		"en": "A wall needs more snow: gather some from the drifts."},
	"egg_karaganda": {
		"ru": "Ну и сугробы! Прямо как зимой в Караганде.",
		"kk": "Мына үйінділер-ай! Қарағандының қысы сияқты.",
		"en": "What drifts! Just like winter in Karaganda."},
	"story_1": {
		"ru": "Рождественская ночь. Мари получила в подарок Щелкунчика — деревянного солдатика, который колет орехи.",
		"kk": "Рождество түні. Мари сыйлыққа Щелкунчикті алды — жаңғақ шағатын ағаш солдатты.",
		"en": "Christmas Eve. Marie got a Nutcracker as a gift: a wooden soldier who cracks nuts."},
	"story_2": {
		"ru": "В полночь из-под пола вылезло мышиное войско. Мышиный король о семи коронах мстит за свою матушку Мышильду.",
		"kk": "Түн ортасында еден астынан тышқан әскері шықты. Жеті тәжді Тышқан патша анасы Мышильда үшін кек алмақ.",
		"en": "At midnight a mouse army crawled out from under the floor. The Mouse King of the seven crowns wants revenge for his mother, Dame Mouserinks."},
	"story_3": {
		"ru": "Механик Дроссельмейер оживил Щелкунчика. Сбей с короля все 7 корон в 7 краях Кукольного царства — и чары спадут! Снег — твоё оружие.",
		"kk": "Механик Дроссельмейер Щелкунчикті тірілтті. Қуыршақ патшалығының 7 өлкесінде патшадан 7 тәжді түгел қағып түсір — сиқыр бұзылады! Қар — сенің қаруың.",
		"en": "Drosselmeier the Mechanic brought the Nutcracker to life. Knock all 7 crowns off the King in the 7 lands of the Doll Kingdom to break the spell! Snow is your weapon."},
	"king_coming": {"ru": "Земля дрожит... идёт Мышиный король!", "kk": "Жер сілкінеді... Тышқан патша келе жатыр!", "en": "The ground trembles... the Mouse King is coming!"},
	"story_next": {"ru": "Далее", "kk": "Әрі қарай", "en": "Next"},
	"story_skip": {"ru": "Пропустить", "kk": "Өткізу", "en": "Skip"},
	"story_go": {"ru": "В бой!", "kk": "Шайқасқа!", "en": "To battle!"},
	"finale_marie": {
		"ru": "Мари: «Мой Щелкунчик — настоящий принц!»",
		"kk": "Мари: «Менің Щелкунчигім — нағыз ханзада!»",
		"en": "Marie: \"My Nutcracker is a real prince!\""},
	"finale_thanks": {
		"ru": "Спасибо, что играли! С Рождеством и Новым годом!",
		"kk": "Ойнағаныңызға рахмет! Жаңа жылыңызбен!",
		"en": "Thanks for playing! Merry Christmas and a Happy New Year!"},
	"final": {
		"ru": "Все семь корон! Чары разрушены — Щелкунчик снова принц.",
		"kk": "Барлық жеті тәж! Сиқыр бұзылды — Щелкунчик қайтадан ханзада.",
		"en": "All seven crowns! The spell is broken — the Nutcracker is a prince again."},
	"score": {"ru": "Очки", "kk": "Ұпай", "en": "Score"},
	"time": {"ru": "Время", "kk": "Уақыт", "en": "Time"},
	"mice": {"ru": "Мышей сбито", "kk": "Құлатылған тышқан", "en": "Mice defeated"},
	"next": {"ru": "Дальше", "kk": "Келесі", "en": "Next"},
	"retry": {"ru": "Ещё раз", "kk": "Қайта", "en": "Retry"},
	"menu": {"ru": "В меню", "kk": "Мәзір", "en": "Menu"},
	"paused": {"ru": "Пауза", "kk": "Үзіліс", "en": "Paused"},
	"resume": {"ru": "Продолжить", "kk": "Жалғастыру", "en": "Resume"},
	"level_1": {"ru": "Леденцовый луг", "kk": "Кәмпит шалғыны", "en": "Candy Meadow"},
	"level_2": {"ru": "Рождественский лес", "kk": "Рождество орманы", "en": "Christmas Forest"},
	"level_3": {"ru": "Апельсиновый ручей", "kk": "Апельсин бұлағы", "en": "Orange Brook"},
	"level_4": {"ru": "Лимонадная река", "kk": "Лимонад өзені", "en": "Lemonade River"},
	"level_5": {"ru": "Пряничный город", "kk": "Пряник қаласы", "en": "Gingerbread Town"},
	"level_6": {"ru": "Конфетенбург", "kk": "Конфетенбург", "en": "Confectionburg"},
	"level_7": {"ru": "Марципановый замок", "kk": "Марципан сарайы", "en": "Marzipan Castle"},
	# touch versions: Loc.t() picks "<key>_touch" automatically while playing with a touchscreen
	"controls_touch": {
		"ru": "Слева — джойстик  ·  Справа: снежок, ком, стена  ·  Цель выбирается сама",
		"kk": "Сол жақта — джойстик  ·  Оң жақта: қар, кесек, қабырға  ·  Нысана өзі таңдалады",
		"en": "Left: joystick  ·  Right: snowball, big ball, wall  ·  Aim is automatic"},
	"hint_move_touch": {
		"ru": "Щелкунчик, мыши наступают! Веди пальцем слева и ходи по сугробам — так набирается снег.",
		"kk": "Щелкунчик, тышқандар келе жатыр! Сол жақта саусақпен жүргіз, үйінділермен жүр — солай қар жинайсың.",
		"en": "Nutcracker, the mice are coming! Drag on the left to walk over snowdrifts and gather snow."},
	"hint_throw_touch": {
		"ru": "Большая кнопка справа — снежок в ближайшую мышь. Снег под ногами — твои патроны!",
		"kk": "Оң жақтағы үлкен батырма — ең жақын тышқанға қар. Аяқ астындағы қар — сенің оғың!",
		"en": "The big button on the right throws at the nearest mouse. The snow underfoot is your ammo!"},
	"hint_roll_touch": {
		"ru": "Держи кнопку кома и иди по снегу — ком растёт! Отпусти — он полетит в мышей.",
		"kk": "Кесек батырмасын басып тұрып қармен жүр — кесек өседі! Жіберсең — тышқандарға ұшады.",
		"en": "Hold the ball button and walk over snow to grow it! Let go to send it at the mice."},
	"hint_wall_touch": {
		"ru": "Кнопка со стеной — построй снежную стену перед собой! Мыши упрутся и будут её грызть.",
		"kk": "Қабырға батырмасы — алдыңа қар қабырғасын тұрғыз! Тышқандар оған тіреліп кеміреді.",
		"en": "The wall button builds a snow wall in front of you! Mice get stuck chewing it."},
	"new_record": {"ru": "Новый рекорд!", "kk": "Жаңа рекорд!", "en": "New record!"},
	"level_best": {"ru": "Рекорд уровня", "kk": "Деңгей рекорды", "en": "Level best"},
	"sound_on": {"ru": "Звук: вкл", "kk": "Дыбыс: қосулы", "en": "Sound: on"},
	"sound_off": {"ru": "Звук: выкл", "kk": "Дыбыс: өшірулі", "en": "Sound: off"},
	"fullscreen": {"ru": "На весь экран", "kk": "Толық экран", "en": "Fullscreen"},
}


func t(key: String) -> String:
	if Game.touch_mode and S.has(key + "_touch"):
		key += "_touch"
	var entry: Dictionary = S.get(key, {})
	if entry.is_empty():
		push_warning("Missing string: " + key)
		return key
	return str(entry.get(Game.lang, entry.get("ru", key)))


func next_lang() -> void:
	var i := LANGS.find(Game.lang)
	Game.lang = LANGS[(i + 1) % LANGS.size()]
	Game.save()
