import AgenticCore

/// Every user-visible string of the app, in European Portuguese, defined once.
enum Strings {
    static let searchPrompt = "Pesquisar"
    static let newNote = "Nova nota"
    static let deleteNote = "Apagar nota"
    static let formatMenu = "Formatar"
    static let bold = "Negrito"
    /// Titles of levels 1, 2 and 3, in order.
    static let headingItems = ["Título 1", "Título 2", "Título 3"]
    static let noNotes = "Sem notas"
    static let noResults = "Sem resultados"
    static let chooseNote = "Escolhe ou cria uma nota"
    static let untitledNote = NoteRules.untitledTitle
    static let createFailed = "Não foi possível criar a nota."
    static let saveFailed = "Não foi possível guardar a nota. O texto continua no editor."
    static let deleteFailed = "Não foi possível apagar a nota."
    static let loadFailed = "Não foi possível abrir a nota."
    static let imageSaveFailed = "Não foi possível guardar a imagem."
    static let listFailed = "Não foi possível ler a pasta de notas."
    static let conflictBanner = "Esta nota foi alterada fora da app."
    static let keepMyVersion = "Manter a minha versão"
    static let useDiskVersion = "Usar a do disco"
    static let errorTitle = "Erro"
    static let okButton = "OK"
}
