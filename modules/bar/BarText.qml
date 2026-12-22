import qs.modules.common
import qs.modules.common.widgets

// Personalizado: StyledText con la tipografía propia de la barra (bar.fontFamily; vacío = la del sistema).
StyledText {
    readonly property string barFamily: Config.options?.bar?.fontFamily ?? ""
    defaultFont: barFamily
        || (shouldUseNumberFont ? Appearance.font.family.numbers : Appearance.font.family.main)
    // Los ejes por defecto son de Roboto Flex; en otra fuente alteran el grosor.
    font.variableAxes: barFamily || shouldUseNumberFont ? ({}) : Appearance.font.variableAxes.main
}
