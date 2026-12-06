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
	"king_rage": {"ru": "Король в ярости!", "kk": "Патша ашуланды!", "en": "The King is furious!"},
	"king_summon": {"ru": "Ко мне, мои мыши!", "kk": "Маған келіңдер, тышқандарым!", "en": "To me, my mice!"},
	# ---------- mini-games ----------
	"time_up": {"ru": "Время вышло!", "kk": "Уақыт бітті!", "en": "Time's up!"},
	"hint_bowling": {
		"ru": "Снежный боулинг! Зажми правую кнопку и кати ком по снегу — он растёт. Отпусти — и он полетит в мышей-кегли.",
		"kk": "Қар боулингі! Оң батырманы басып, кесекті қармен домалат — ол үлкейеді. Жіберсең — тышқан-кегльдерге ұшады.",
		"en": "Snow bowling! Hold the right mouse button and roll a ball over the snow - it grows. Let go to send it at the mouse pins."},
	"hint_bowling_touch": {
		"ru": "Снежный боулинг! Держи кнопку кома и кати его по снегу — он растёт. Отпусти — и он полетит в мышей-кегли.",
		"kk": "Қар боулингі! Кесек батырмасын ұстап, қармен домалат — ол үлкейеді. Жіберсең — тышқан-кегльдерге ұшады.",
		"en": "Snow bowling! Hold the ball button and roll it over the snow - it grows. Let go to send it at the mouse pins."},
	"bowling_frame": {"ru": "Фрейм %d из %d", "kk": "%d / %d фрейм", "en": "Frame %d of %d"},
	"bowling_ball": {"ru": "бросок %d/%d", "kk": "лақтыру %d/%d", "en": "ball %d/%d"},
	"bowling_strike": {"ru": "Страйк!", "kk": "Страйк!", "en": "Strike!"},
	"bowling_spare": {"ru": "Спэр!", "kk": "Спэр!", "en": "Spare!"},
	"bowling_won": {"ru": "Сбито кеглей: %d!", "kk": "Құлаған кегль: %d!", "en": "%d pins down!"},
	"bowling_lost": {"ru": "Сбито %d из %d — мало…", "kk": "%d / %d — аз…", "en": "%d of %d - not enough…"},
	"hint_crossing": {
		"ru": "Корона на том берегу! Кидай снежки в ручей — вода замёрзнет в льдину. Прыгай по льдинам, пока не растаяли.",
		"kk": "Тәж арғы жағалауда! Бұлаққа қар лақтыр — су мұзға айналады. Мұздар еріп кетпей тұрып, солармен өт.",
		"en": "The crown is on the far bank! Throw snowballs into the brook - the water freezes into floes. Hop across before they thaw."},
	"hint_crossing_thaw": {
		"ru": "Льдина тает за пару секунд — не стой на ней долго! А мыши, что полезут за тобой в воду, утонут.",
		"kk": "Мұз бірер секундта ериді — ұзақ тұрма! Ал суға соңыңнан түскен тышқандар батып кетеді.",
		"en": "A floe melts in a few seconds - don't linger! Mice that follow you into the water will sink."},
	"crossing_go": {"ru": "Переправа!", "kk": "Өткел!", "en": "Cross the brook!"},
	"hint_rink": {
		"ru": "Лимонадная река замёрзла! Снежки тут не ранят — они толкают. Сталкивай мышей в полыньи, сам не упади!",
		"kk": "Лимонад өзені қатып қалды! Мұнда қар жараламайды — итереді. Тышқандарды ойыққа түсір, өзің құлама!",
		"en": "Lemonade River froze over! Snowballs don't hurt here - they shove. Push the mice into the holes, and don't fall in!"},
	"hint_rink_sunk": {
		"ru": "Бульк! Разгонись и врежься в мышь — улетит дальше, чем от снежка.",
		"kk": "Былқ! Екпінмен тышқанға соғылсаң — қардан да алысқа ұшады.",
		"en": "Splash! Ram a mouse at full speed - it flies further than from a snowball."},
	"rink_go": {"ru": "Сумо на льду!", "kk": "Мұздағы сумо!", "en": "Ice sumo!"},
	"rink_won": {"ru": "Все мыши в полынье!", "kk": "Барлық тышқан ойықта!", "en": "All mice in the drink!"},
	"hint_fortress": {
		"ru": "Мыши идут грызть ёлку с подарками! Продержись, пока не кончится время. Пробел — снежная стена у них на пути.",
		"kk": "Тышқандар сыйлықты шыршаны кеміруге келе жатыр! Уақыт біткенше төтеп бер. Бос орын — жолына қар қабырға.",
		"en": "The mice are coming to gnaw the gift tree! Hold out until time runs out. Space puts a snow wall in their way."},
	"hint_fortress_touch": {
		"ru": "Мыши идут грызть ёлку с подарками! Продержись, пока не кончится время. Кнопка стены — снежная стена у них на пути.",
		"kk": "Тышқандар сыйлықты шыршаны кеміруге келе жатыр! Уақыт біткенше төтеп бер. Қабырға батырмасы — жолына қар қабырға.",
		"en": "The mice are coming to gnaw the gift tree! Hold out until time runs out. The wall button blocks their way."},
	"hint_fortress_bite": {
		"ru": "Они грызут ёлку! Отгони их снежками!",
		"kk": "Олар шыршаны кеміріп жатыр! Қармен қуып жібер!",
		"en": "They're gnawing the tree! Drive them off with snowballs!"},
	"fortress_go": {"ru": "Защити ёлку!", "kk": "Шыршаны қорға!", "en": "Guard the tree!"},
	"fortress_won": {"ru": "Ёлка спасена!", "kk": "Шырша аман!", "en": "The tree is saved!"},
	"fortress_lost": {"ru": "Ёлку сгрызли…", "kk": "Шыршаны кеміріп тастады…", "en": "They ate the tree…"},
	"hint_sled": {
		"ru": "На санках с горы! A/D — рулить. Объезжай леденцы и ёлки, собирай снежинки!",
		"kk": "Шанамен таудан! A/D — бұру. Кәмпиттер мен шыршаларды айналып өт, қар ұлпаларын жина!",
		"en": "Sledding downhill! A/D to steer. Dodge the candy and the trees, catch the snowflakes!"},
	"hint_sled_touch": {
		"ru": "На санках с горы! Джойстик — рулить. Объезжай леденцы и ёлки, собирай снежинки!",
		"kk": "Шанамен таудан! Джойстик — бұру. Кәмпиттер мен шыршаларды айналып өт, қар ұлпаларын жина!",
		"en": "Sledding downhill! Steer with the stick. Dodge the candy and the trees, catch the snowflakes!"},
	"hint_sled_mice": {
		"ru": "Мыши на санках! Сбей их снежками, пока не врезались.",
		"kk": "Шанадағы тышқандар! Соғылмай тұрып қармен құлат.",
		"en": "Mice on sleds! Snowball them before they crash into you."},
	"hint_sled_crash": {
		"ru": "Бум! Смотри вперёд — чем дальше, тем быстрее.",
		"kk": "Гүрс! Алға қара — әрі қарай жылдамырақ болады.",
		"en": "Bump! Look ahead - it only gets faster."},
	"sled_go": {"ru": "Поехали!", "kk": "Кеттік!", "en": "Let's go!"},
	"sled_won": {"ru": "Финиш!", "kk": "Мәре!", "en": "Finish!"},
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
	"egg_asyk": {
		"ru": "Сбил! Совсем как в асық ату — казахские ребята так асыки выбивают.",
		"kk": "Құлады! Нағыз асық ату сияқты!",
		"en": "Down it goes! Just like asyk atu, the Kazakh knucklebone game."},
	"egg_medeu": {
		"ru": "Ух, скользко! Почти как на Медеу.",
		"kk": "Уһ, тайғақ! Медеудегідей.",
		"en": "Whoa, slippery! Almost like the Medeu rink."},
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
	"chapter_of": {"ru": "Глава %d из %d", "kk": "%d-тарау, барлығы %d", "en": "Chapter %d of %d"},
	"rotate": {"ru": "Поверните телефон горизонтально", "kk": "Телефонды көлденең бұрыңыз", "en": "Turn your phone sideways"},
	"coop_btn": {"ru": "Играть вместе", "kk": "Бірге ойнау", "en": "Play together"},
	"coop_hint": {
		"ru": "Второй игрок: наведи камеру телефона на QR-код или открой ссылку и введи код. Он увидит твой экран и будет управлять вторым Щелкунчиком.",
		"kk": "Екінші ойыншы: телефон камерасын QR-кодқа бағытта немесе сілтемені ашып, кодты енгіз. Ол сенің экраныңды көріп, екінші Щелкунчикті басқарады.",
		"en": "Second player: point your phone camera at the QR code, or open the link and type the code. They will see your screen and steer a second Nutcracker."},
	"coop_loading": {"ru": "Открываю комнату…", "kk": "Бөлме ашылуда…", "en": "Opening a room…"},
	"coop_waiting": {"ru": "Жду второго игрока…", "kk": "Екінші ойыншыны күтудемін…", "en": "Waiting for the second player…"},
	"coop_connected": {"ru": "Второй игрок с нами!", "kk": "Екінші ойыншы қосылды!", "en": "The second player is in!"},
	"coop_error": {"ru": "Нет связи с сервером комнат. Проверь интернет.", "kk": "Бөлмелер серверімен байланыс жоқ. Интернетті тексер.", "en": "Cannot reach the room server. Check the internet."},
	"coop_code": {"ru": "Код: %s", "kk": "Код: %s", "en": "Code: %s"},
	"back": {"ru": "Назад", "kk": "Артқа", "en": "Back"},
	"chapter_go": {"ru": "В путь!", "kk": "Жолға!", "en": "Onward!"},
	"chapter_1": {
		"ru": "Через рукав старой лисьей шубы Щелкунчик ведёт Мари в Кукольное царство. Но на Леденцовом лугу уже хозяйничают мыши — а семиглавый король носит семь корон.",
		"kk": "Ескі түлкі тонның жеңі арқылы Щелкунчик Мариді Қуыршақ патшалығына бастайды. Бірақ Кәмпит шалғынын тышқандар басып алған — жеті басты патшаның жеті тәжі бар.",
		"en": "Through the sleeve of the old fox-fur coat the Nutcracker leads Marie into the Doll Kingdom. But mice already rule Candy Meadow, and their seven-headed king wears seven crowns."},
	"chapter_2": {
		"ru": "В Рождественском лесу мыши выстроились в ряды, как оловянные солдатики Фрица. Скатай ком побольше — и сбей весь строй разом!",
		"kk": "Рождество орманында тышқандар Фрицтің қалайы сарбаздарындай сап түзеді. Үлкен қар домалат та, бүкіл сапты бірден құлат!",
		"en": "In Christmas Forest the mice stand in ranks like Fritz's tin soldiers. Roll a big snowball and bowl the whole line over!"},
	"chapter_3": {
		"ru": "Мыши несут свечи: растает снег — растает и всё Кукольное царство. Апельсиновый ручей уже разлился, а корона ждёт на том берегу. Здесь всё решает снег.",
		"kk": "Тышқандар шам көтеріп жүр: қар ерісе, бүкіл Қуыршақ патшалығы да ериді. Апельсин бұлағы тасып кетті, ал тәж арғы жағада. Мұнда бәрін қар шешеді.",
		"en": "The mice carry candles: if the snow melts, the whole Doll Kingdom melts with it. Orange Brook has already flooded, and a crown waits on the far bank. Here, snow decides everything."},
	"chapter_4": {
		"ru": "Помнишь, как Мари бросила в короля туфельку и спасла тебя? Теперь твой черёд. Лимонадная река встала льдом — столкни мышей в полыньи!",
		"kk": "Мари патшаға туфлиін лақтырып, сені құтқарғаны есіңде ме? Енді кезек сенікі. Лимонад өзені мұз болып қатты — тышқандарды ойыққа итер!",
		"en": "Remember how Marie threw her slipper at the King and saved you? Now it is your turn. Lemonade River has frozen over: push the mice into the ice holes!"},
	"chapter_5": {
		"ru": "Ночь за ночью король требовал у Мари её сахарных куколок и марципан. В Пряничный город он пришёл за ёлкой с подарками. Не отдавай ни крошки!",
		"kk": "Патша түн сайын Мариден қант қуыршақтары мен марципанын талап етті. Пряник қаласына ол сыйлықтары бар шырша үшін келді. Бір түйір де берме!",
		"en": "Night after night the King demanded Marie's sugar dolls and marzipan. Now he has come to Gingerbread Town for the tree and its presents. Do not give up a crumb!"},
	"chapter_6": {
		"ru": "До Конфетенбурга — с горы на санках! Мыши висят на хвосте, а шестая корона катится впереди. Собирай снежинки и не сбавляй ход.",
		"kk": "Конфетенбургке дейін — таудан шанамен! Тышқандар өкшелеп келеді, алтыншы тәж алда домалап барады. Қар ұшқындарын жина, жылдамдықты бәсеңдетпе.",
		"en": "To Confectionburg, downhill by sled! The mice are on your tail and the sixth crown rolls ahead. Gather snowflakes and do not slow down."},
	"chapter_7": {
		"ru": "Марципановый замок. Последняя голова, последняя корона. Сбей её — и колдовство Мышильды, превратившее юношу в Щелкунчика, потеряет силу.",
		"kk": "Марципан сарайы. Соңғы бас, соңғы тәж. Оны қағып түсір — сонда жас жігітті Щелкунчикке айналдырған Мышильданың сиқыры күшін жояды.",
		"en": "Marzipan Castle. The last head, the last crown. Knock it off, and the spell of Mouserinks that turned a young man into a Nutcracker will lose its power."},
	"finale_1": {
		"ru": "Мышиный король повержен. Щелкунчик сложил к ногам Мари семь его золотых корон.",
		"kk": "Тышқан патша жеңілді. Щелкунчик оның жеті алтын тәжін Маридің аяғына қойды.",
		"en": "The Mouse King is beaten. The Nutcracker laid his seven golden crowns at Marie's feet."},
	"finale_2": {
		"ru": "Мари: «Я не поступила бы, как принцесса Пирлипат. Я люблю тебя таким, какой ты есть, милый Щелкунчик!»",
		"kk": "Мари: «Мен Пирлипат ханшайымдай істемес едім. Мен сені қандай болсаң, сондай күйіңде жақсы көремін, сүйікті Щелкунчик!»",
		"en": "Marie: \"I would not do as Princess Pirlipat did. I love you just as you are, dear Nutcracker!\""},
	"finale_3": {
		"ru": "И чары Мышильды осыпались, как снег с еловой ветки. Перед Мари стоял юный Дроссельмейер — племянник старого часовщика.",
		"kk": "Сол сәтте Мышильданың сиқыры шырша бұтағындағы қардай төгіліп түсті. Маридің алдында жас Дроссельмейер — кәрі сағатшының жиені тұрды.",
		"en": "And the spell of Mouserinks fell away like snow from a fir branch. Before Marie stood young Drosselmeier, the old clockmaker's nephew."},
	"finale_4": {
		"ru": "«Будьте королевой Кукольного царства — там, где сверкают леденцовые луга и марципановые замки!» А утром под ёлкой нашлись семь крошечных корон…",
		"kk": "«Кәмпит шалғындары мен марципан сарайлары жарқыраған Қуыршақ патшалығының ханшайымы болыңыз!» Ал таңертең шырша түбінен жеті кішкентай тәж табылды…",
		"en": "\"Be queen of the Doll Kingdom, where candy meadows and marzipan castles sparkle!\" And in the morning, seven tiny crowns were found under the tree…"},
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
	"game_1": {"ru": "Снежный бой", "kk": "Қар соғысы", "en": "Snowball fight"},
	"game_2": {"ru": "Мышиный боулинг", "kk": "Тышқан боулингі", "en": "Mouse bowling"},
	"game_3": {"ru": "Ледяная переправа", "kk": "Мұз өткелі", "en": "Ice crossing"},
	"game_4": {"ru": "Сумо на катке", "kk": "Мұз айдынында сумо", "en": "Rink sumo"},
	"game_5": {"ru": "Защити ёлку", "kk": "Шыршаны қорға", "en": "Save the tree"},
	"game_6": {"ru": "Санки с горы", "kk": "Шанамен сырғанау", "en": "Sled run"},
	"game_7": {"ru": "Мышиный Король", "kk": "Тышқан Патша", "en": "The Mouse King"},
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
