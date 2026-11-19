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

    // Mode switch and repos window
    static let modeLabel = "Modo"
    static let notesMode = "Notas"
    static let reposMode = "Repos"
    static let noRepos = "Sem repositórios"
    static let noReposHint = "Usa o botão + para adicionar a pasta de um repositório."
    static let addRepo = "Adicionar repositório"
    static let removeRepo = "Remover da lista"
    static let chooseRepo = "Escolhe um repositório"
    static let folderNotFound = "Pasta não encontrada"
    static let openClaude = "Abrir Claude"
    static let launching = "A abrir o Claude…"
    static let importFailed = "Não foi possível abrir a pasta escolhida."
    static let repoListSaveFailed = "Não foi possível guardar a lista de repositórios."
    static let tmuxNotFoundPrefix = "tmux não encontrado. Procurado em: "
    static let automationDenied = "Não foi possível controlar o iTerm. Para permitir, vai a Definições do Sistema > Privacidade e Segurança > Automação > Agentic > iTerm."
    static let invalidSession = "O nome da sessão tmux não é válido."
    static let unknownRepo = "Este repositório já não está na lista."
    static let duplicateRepo = "Este repositório já está na lista."
    static let blankRepoName = "O nome do repositório está vazio."

    static func notADirectory(_ path: String) -> String {
        "Não é uma pasta: \(path)"
    }

    static func pathNotFound(_ path: String) -> String {
        "A pasta não existe: \(path)"
    }

    static func corruptRepoFile(_ path: String) -> String {
        "A lista de repositórios está corrompida e não foi alterada: \(path). Corrige ou apaga esse ficheiro à mão."
    }

    static func tmuxStepFailed(_ step: String, status: Int32, detail: String) -> String {
        let suffix = detail.isEmpty ? "" : ": \(detail)"
        return "O tmux falhou no passo \(step) (código \(status))\(suffix)"
    }

    static func tmuxNotExecutable(_ path: String) -> String {
        "Não foi possível executar o tmux em \(path)."
    }

    static func directoryNotFound(_ path: String) -> String {
        "A pasta do repositório não existe: \(path)"
    }

    static func unexpectedTmuxOutput(step: String) -> String {
        "O tmux respondeu de forma inesperada. Passo: \(step)."
    }

    static func scriptFailed(_ detail: String) -> String {
        "Não foi possível abrir a janela do iTerm: \(detail)"
    }

    static func repoStoreFailed(_ detail: String) -> String {
        "\(repoListSaveFailed) \(detail)"
    }
}
