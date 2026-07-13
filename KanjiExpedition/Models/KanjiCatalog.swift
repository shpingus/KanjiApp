import Foundation

nonisolated enum KanjiCatalog {
    static let stationDistrict: [KanjiLesson] = [
        day,
        person,
        entrance,
        exit,
        book,
        mountain,
        river,
        go,
        opening,
        station,
        vehicle,
        electric,
        east,
        west,
        yen,
        time,
    ]

    static let day = KanjiLesson(
        id: "day-nichi-hi",
        kanji: "日",
        meaning: "day · sun",
        primaryReading: "にち · ひ",
        missionTitle: "The first morning train",
        missionPrompt: "Read the country name before the platform sign changes.",
        audioWord: "日本",
        audioReading: "にほん",
        audioHint: "Listen for two even beats: に・ほん.",
        compoundNote: "日本 means Japan: 日 (sun) + 本 (origin).",
        context: "日本へ行く。",
        contextTranslation: "I am going to Japan.",
        meaningQuestion: "Which idea does 日 contribute to 日本?",
        successExplanation: "日本 evokes the origin of the sun.",
        correctionExplanation: "本 means origin or book; 日 carries the sun and day idea.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 1.0, manga: 0.72, travel: 0.96),
        strokes: [
            stroke(1, [(0.30, 0.20), (0.30, 0.80)], "Draw the left side downward."),
            stroke(2, [(0.30, 0.20), (0.72, 0.20), (0.72, 0.80)], "Across the top, then turn down."),
            stroke(3, [(0.30, 0.50), (0.72, 0.50)], "Place the middle line from left to right."),
            stroke(4, [(0.30, 0.80), (0.72, 0.80)], "Close the sun along the bottom."),
        ],
        audioChoices: ["にほん", "にちよう", "ひがし"],
        meaningChoices: ["day · sun", "book · origin", "east · direction"]
    )

    static let person = KanjiLesson(
        id: "person-hito-jin",
        kanji: "人",
        meaning: "person",
        primaryReading: "ひと · じん",
        missionTitle: "Rush-hour faces",
        missionPrompt: "Understand the crowd announcement without translation.",
        audioWord: "人",
        audioReading: "ひと",
        audioHint: "Listen for the soft ひ followed by と.",
        compoundNote: "人 is the everyday word for a person and appears in nationality words.",
        context: "人が多い。",
        contextTranslation: "There are many people.",
        meaningQuestion: "What is there a lot of in this sentence?",
        successExplanation: "人 names the people filling the station.",
        correctionExplanation: "多い means many; 人 tells you who or what is numerous.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 1.0, manga: 0.96, travel: 0.82),
        strokes: [
            stroke(1, [(0.54, 0.18), (0.48, 0.43), (0.28, 0.80)], "Sweep down toward the left."),
            stroke(2, [(0.53, 0.39), (0.62, 0.58), (0.78, 0.80)], "Open the second leg toward the right."),
        ],
        audioChoices: ["ひと", "やま", "ほん"],
        meaningChoices: ["person", "many", "station"]
    )

    static let entrance = KanjiLesson(
        id: "enter-hairu-nyuu",
        kanji: "入",
        meaning: "enter",
        primaryReading: "はい・る · にゅう",
        missionTitle: "Find the entrance",
        missionPrompt: "Follow the 入 sign into the correct station gate.",
        audioWord: "入口",
        audioReading: "いりぐち",
        audioHint: "Listen for いり before ぐち.",
        compoundNote: "入口 combines enter + mouth/opening: an entrance.",
        context: "入口はどこですか。",
        contextTranslation: "Where is the entrance?",
        meaningQuestion: "What does 入 signal in 入口?",
        successExplanation: "入 adds the idea of going in.",
        correctionExplanation: "口 is an opening; 入 tells you that this opening leads inward.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.94, manga: 0.58, travel: 1.0),
        strokes: [
            stroke(1, [(0.52, 0.48), (0.43, 0.62), (0.25, 0.80)], "Begin at the crossing and sweep left."),
            stroke(2, [(0.37, 0.20), (0.46, 0.42), (0.61, 0.64), (0.78, 0.80)], "Cross the first stroke and sweep right."),
        ],
        audioChoices: ["いりぐち", "でぐち", "かわぐち"],
        meaningChoices: ["enter", "exit", "mouth · opening"]
    )

    static let exit = KanjiLesson(
        id: "exit-deru-shutsu",
        kanji: "出",
        meaning: "exit · leave",
        primaryReading: "で・る · しゅつ",
        missionTitle: "The last exit",
        missionPrompt: "Choose the correct way out before the transfer closes.",
        audioWord: "出口",
        audioReading: "でぐち",
        audioHint: "The first sound is で, not い.",
        compoundNote: "出口 combines exit + opening: the way out.",
        context: "出口は右です。",
        contextTranslation: "The exit is on the right.",
        meaningQuestion: "What does 出 tell you about this opening?",
        successExplanation: "出 marks the opening that leads out.",
        correctionExplanation: "右 means right; 出 supplies the exit or leaving idea.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.96, manga: 0.76, travel: 1.0),
        strokes: [
            stroke(1, [(0.50, 0.17), (0.50, 0.67)], "Draw the center line downward."),
            stroke(2, [(0.29, 0.33), (0.28, 0.56), (0.74, 0.51)], "Drop the upper left, then carry the line across."),
            stroke(3, [(0.76, 0.30), (0.74, 0.52)], "Close the upper mountain downward."),
            stroke(4, [(0.26, 0.55), (0.24, 0.80), (0.75, 0.75)], "Drop the lower left, then carry the base across."),
            stroke(5, [(0.77, 0.52), (0.75, 0.78)], "Close the lower mountain downward."),
        ],
        audioChoices: ["でぐち", "いりぐち", "ひがしぐち"],
        meaningChoices: ["exit · leave", "enter", "right"]
    )

    static let book = KanjiLesson(
        id: "book-hon-moto",
        kanji: "本",
        meaning: "book · origin",
        primaryReading: "ほん · もと",
        missionTitle: "Read between stops",
        missionPrompt: "Recognize the word for book before your train arrives.",
        audioWord: "本",
        audioReading: "ほん",
        audioHint: "It is one compact beat: ほん.",
        compoundNote: "本 means a book and can also mean origin or base.",
        context: "本を読む。",
        contextTranslation: "I read a book.",
        meaningQuestion: "What is being read in this sentence?",
        successExplanation: "本 is the object being read.",
        correctionExplanation: "読む means to read; 本 names the book.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 1.0, manga: 1.0, travel: 0.64),
        strokes: [
            stroke(1, [(0.23, 0.31), (0.78, 0.31)], "Draw the top line left to right."),
            stroke(2, [(0.50, 0.16), (0.50, 0.84)], "Cut through the center downward."),
            stroke(3, [(0.48, 0.42), (0.39, 0.58), (0.22, 0.77)], "Sweep from the center to the left."),
            stroke(4, [(0.52, 0.42), (0.62, 0.58), (0.80, 0.76)], "Open the matching sweep to the right."),
            stroke(5, [(0.35, 0.68), (0.66, 0.68)], "Mark the origin with a short line."),
        ],
        audioChoices: ["ほん", "ひと", "かわ"],
        meaningChoices: ["book · origin", "person", "go"]
    )

    static let mountain = KanjiLesson(
        id: "mountain-yama-san",
        kanji: "山",
        meaning: "mountain",
        primaryReading: "やま · さん",
        missionTitle: "Fuji from the window",
        missionPrompt: "Catch the landmark in a conductor’s announcement.",
        audioWord: "富士山",
        audioReading: "ふじさん",
        audioHint: "Listen for ふじ followed by さん.",
        compoundNote: "山 becomes さん in many mountain names, including 富士山.",
        context: "山が見えます。",
        contextTranslation: "You can see the mountain.",
        meaningQuestion: "What can be seen from the train?",
        successExplanation: "山 is the mountain visible outside.",
        correctionExplanation: "見えます means can be seen; 山 is what appears.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.96, manga: 0.78, travel: 0.90),
        strokes: [
            stroke(1, [(0.50, 0.18), (0.50, 0.80)], "Raise the central peak downward."),
            stroke(2, [(0.27, 0.37), (0.27, 0.79), (0.73, 0.79)], "Draw the left side, then the base."),
            stroke(3, [(0.73, 0.37), (0.73, 0.79)], "Finish the right peak downward."),
        ],
        audioChoices: ["ふじさん", "かわさき", "にほん"],
        meaningChoices: ["mountain", "river", "visible"]
    )

    static let river = KanjiLesson(
        id: "river-kawa-sen",
        kanji: "川",
        meaning: "river",
        primaryReading: "かわ · せん",
        missionTitle: "Across the river",
        missionPrompt: "Recognize the landmark used in your directions.",
        audioWord: "川",
        audioReading: "かわ",
        audioHint: "Listen for the two open sounds か・わ.",
        compoundNote: "川 appears in place and family names throughout Japan.",
        context: "川の近くです。",
        contextTranslation: "It is near the river.",
        meaningQuestion: "Which landmark is the place near?",
        successExplanation: "川 is the river used as the landmark.",
        correctionExplanation: "近く means nearby; 川 identifies what is nearby.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.94, manga: 0.72, travel: 0.86),
        strokes: [
            stroke(1, [(0.31, 0.22), (0.30, 0.60), (0.24, 0.78)], "Flow down the left channel."),
            stroke(2, [(0.51, 0.18), (0.51, 0.78)], "Draw the center current straight down."),
            stroke(3, [(0.71, 0.18), (0.72, 0.80)], "Finish with the long right current."),
        ],
        audioChoices: ["かわ", "やま", "ひと"],
        meaningChoices: ["river", "mountain", "near"]
    )

    static let go = KanjiLesson(
        id: "go-iku-kou",
        kanji: "行",
        meaning: "go",
        primaryReading: "い・く · こう",
        missionTitle: "Make the connection",
        missionPrompt: "Read the action that gets you onto the next route.",
        audioWord: "行く",
        audioReading: "いく",
        audioHint: "Two short beats: い・く.",
        compoundNote: "行く is one of the most useful movement verbs in Japanese.",
        context: "東京へ行きます。",
        contextTranslation: "I am going to Tokyo.",
        meaningQuestion: "What action is happening toward Tokyo?",
        successExplanation: "行 supplies the action of going.",
        correctionExplanation: "東京 is Tokyo; 行きます tells you the movement toward it.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 1.0, manga: 0.92, travel: 1.0),
        strokes: [
            stroke(1, [(0.30, 0.20), (0.22, 0.34)], "Begin with a short left sweep."),
            stroke(2, [(0.37, 0.30), (0.27, 0.43), (0.20, 0.48)], "Add the longer second sweep."),
            stroke(3, [(0.28, 0.46), (0.28, 0.80)], "Carry the left path downward."),
            stroke(4, [(0.46, 0.27), (0.78, 0.27)], "Draw the upper right line."),
            stroke(5, [(0.42, 0.48), (0.80, 0.48)], "Place the lower right line."),
            stroke(6, [(0.65, 0.49), (0.65, 0.78), (0.56, 0.80)], "Drop the final hook and turn left."),
        ],
        audioChoices: ["いく", "でる", "はいる"],
        meaningChoices: ["go", "Tokyo", "train"]
    )

    static let opening = KanjiLesson(
        id: "opening-kuchi-kou",
        kanji: "口",
        meaning: "mouth · opening",
        primaryReading: "くち · こう",
        missionTitle: "Read the right exit sign",
        missionPrompt: "Notice the shared opening inside the station signs around you.",
        audioWord: "出口",
        audioReading: "でぐち",
        audioHint: "Listen for で followed by the voiced ぐち.",
        compoundNote: "口 means mouth, and in station compounds it names an opening or gate.",
        context: "出口はあちらです。",
        contextTranslation: "The exit is over there.",
        meaningQuestion: "What idea does 口 contribute inside 出口?",
        successExplanation: "出 means out and 口 is the opening: together they point to the exit.",
        correctionExplanation: "入口 is the entrance. 出口 is the opening that leads out.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.90, manga: 0.88, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 3),
        audioChoices: ["でぐち", "いりぐち", "にしぐち"],
        meaningChoices: ["mouth · opening", "entrance", "ticket office"]
    )

    static let station = KanjiLesson(
        id: "station-eki",
        kanji: "駅",
        meaning: "station",
        primaryReading: "えき",
        missionTitle: "Find the meeting point",
        missionPrompt: "Pick out the place your friend is pointing to before the crowd moves.",
        audioWord: "駅",
        audioReading: "えき",
        audioHint: "Hear the short え, then a clean き.",
        compoundNote: "駅 is the everyday sign for a train station and the anchor of countless travel directions.",
        context: "駅はあちらです。",
        contextTranslation: "The station is over there.",
        meaningQuestion: "What place does 駅 identify?",
        successExplanation: "駅 identifies the station, the place being indicated.",
        correctionExplanation: "The sentence is pointing toward a place; 駅 tells you that place is the station.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.84, manga: 0.62, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 14),
        audioChoices: ["えき", "いき", "ゆき"],
        meaningChoices: ["station", "airport", "hotel"]
    )

    static let vehicle = KanjiLesson(
        id: "vehicle-kuruma-sha",
        kanji: "車",
        meaning: "car · vehicle",
        primaryReading: "くるま · しゃ",
        missionTitle: "Choose the ride",
        missionPrompt: "Understand how your companion plans to reach the station.",
        audioWord: "車",
        audioReading: "くるま",
        audioHint: "The rhythm is three open beats: く・る・ま.",
        compoundNote: "車 names a car and becomes しゃ in words such as 電車, train.",
        context: "車で駅へ行きます。",
        contextTranslation: "I go to the station by car.",
        meaningQuestion: "Which vehicle is named in the sentence?",
        successExplanation: "車 is the vehicle used to get to the station.",
        correctionExplanation: "駅 is the destination; 車 tells you the means of travel.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.84, manga: 0.93, travel: 0.92),
        strokes: bundledStrokeFallbacks(count: 7),
        audioChoices: ["くるま", "でんしゃ", "バス"],
        meaningChoices: ["car · vehicle", "on foot", "by train"]
    )

    static let electric = KanjiLesson(
        id: "electric-den",
        kanji: "電",
        meaning: "electricity",
        primaryReading: "でん",
        missionTitle: "Catch the next train",
        missionPrompt: "Read the first half of the word that tells you a train is arriving.",
        audioWord: "電車",
        audioReading: "でんしゃ",
        audioHint: "Listen for でん before the familiar しゃ.",
        compoundNote: "電 + 車 makes 電車: an electric vehicle, or train.",
        context: "次の電車が来ます。",
        contextTranslation: "The next train is coming.",
        meaningQuestion: "What idea does 電 add to 電車?",
        successExplanation: "電 contributes electricity to the word for train.",
        correctionExplanation: "車 contributes vehicle; 電 supplies the electric part of the compound.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.84, manga: 0.74, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 13),
        audioChoices: ["でんしゃ", "でんき", "じてんしゃ"],
        meaningChoices: ["electricity", "exit", "price"]
    )

    static let east = KanjiLesson(
        id: "east-higashi-tou",
        kanji: "東",
        meaning: "east",
        primaryReading: "ひがし · とう",
        missionTitle: "Orient the map",
        missionPrompt: "Use a direction word to recognize one of Japan’s most common place names.",
        audioWord: "東京",
        audioReading: "とうきょう",
        audioHint: "Hear とう before きょう in Tokyo.",
        compoundNote: "東 means east and uses the reading とう in 東京, Tokyo.",
        context: "東京駅は大きいです。",
        contextTranslation: "Tokyo Station is big.",
        meaningQuestion: "What direction does 東 mark on a sign?",
        successExplanation: "東 is the character for east, whether it appears alone or inside 東京.",
        correctionExplanation: "西 is west. 東 is the direction east.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.82, manga: 0.82, travel: 0.90),
        strokes: bundledStrokeFallbacks(count: 8),
        audioChoices: ["とうきょう", "きょうと", "とうほく"],
        meaningChoices: ["east", "west", "north"]
    )

    static let west = KanjiLesson(
        id: "west-nishi-sei",
        kanji: "西",
        meaning: "west",
        primaryReading: "にし · せい",
        missionTitle: "Take the west exit",
        missionPrompt: "Distinguish the correct station gate before you walk the wrong way.",
        audioWord: "西口",
        audioReading: "にしぐち",
        audioHint: "The first word is にし, then the gate reading ぐち.",
        compoundNote: "西 means west; 西口 is the west exit or west gate.",
        context: "西口はあちらです。",
        contextTranslation: "The west exit is over there.",
        meaningQuestion: "Which direction identifies the exit?",
        successExplanation: "西 identifies the exit on the west side.",
        correctionExplanation: "東口 is the east exit. 西口 is the west exit.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.82, manga: 0.72, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 6),
        audioChoices: ["にしぐち", "ひがしぐち", "でぐち"],
        meaningChoices: ["west", "east", "entrance"]
    )

    static let yen = KanjiLesson(
        id: "yen-en",
        kanji: "円",
        meaning: "yen · circle",
        primaryReading: "えん",
        missionTitle: "Read the price tag",
        missionPrompt: "Know the unit before you tap to pay at the station kiosk.",
        audioWord: "千円",
        audioReading: "せんえん",
        audioHint: "Listen for せん, then the compact えん.",
        compoundNote: "円 means circle and names Japan’s currency on every price tag.",
        context: "これは千円です。",
        contextTranslation: "This is 1,000 yen.",
        meaningQuestion: "What unit does 円 show on a price?",
        successExplanation: "円 is the unit of Japanese currency: yen.",
        correctionExplanation: "時 measures time, while 円 appears after an amount of money.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.82, manga: 0.68, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 4),
        audioChoices: ["せんえん", "ひゃくえん", "まんえん"],
        meaningChoices: ["yen · circle", "time · hour", "west"]
    )

    static let time = KanjiLesson(
        id: "time-toki-ji",
        kanji: "時",
        meaning: "time · hour",
        primaryReading: "とき · じ",
        missionTitle: "Make the connection",
        missionPrompt: "Read the departure time before your train leaves the platform.",
        audioWord: "三時",
        audioReading: "さんじ",
        audioHint: "Three beats: さん・じ, with a clear じ at the end.",
        compoundNote: "時 means time and becomes じ when you say an hour on the clock.",
        context: "電車は三時に出ます。",
        contextTranslation: "The train leaves at three o’clock.",
        meaningQuestion: "What does 時 express in 三時?",
        successExplanation: "時 marks the hour when the train departs.",
        correctionExplanation: "円 marks a price; 時 tells you when something happens.",
        district: "Station District",
        jlptBand: "N5",
        affinity: .init(jlpt: 0.96, manga: 0.94, travel: 1.0),
        strokes: bundledStrokeFallbacks(count: 10),
        audioChoices: ["さんじ", "にじ", "よじ"],
        meaningChoices: ["time · hour", "price", "direction"]
    )

    // The compact KanjiVG library supplies these lessons' real paths at
    // runtime. These minimal fallbacks keep catalogue metadata self-contained
    // if a development build is opened without its generated resource.
    private static func bundledStrokeFallbacks(count: Int) -> [StrokeTemplate] {
        (1...count).map { index in
            let x = 0.18 + Double(index) / Double(count + 1) * 0.64
            return stroke(
                index,
                [(x, 0.24), (x, 0.76)],
                StrokeTemplate.generatedGuidance
            )
        }
    }

    private static func stroke(_ id: Int, _ points: [(Double, Double)], _ hint: String) -> StrokeTemplate {
        StrokeTemplate(
            id: id,
            points: points.map { NormalizedPoint(x: $0.0, y: $0.1) },
            hint: hint
        )
    }
}

extension KanjiLesson {
    static let day = KanjiCatalog.day
}
