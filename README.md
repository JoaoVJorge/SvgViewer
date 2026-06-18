# SvgViewer

Visualizador de SVG para Windows.

- Abre uma pasta e mostra os SVGs em grade (miniaturas rasterizadas e centralizadas, com cache).
- Tema claro e escuro (botão na AppBar).
- Exporta PNGs (fundo transparente ou xadrez).
- Integração com o Windows: associação de `.svg` (duplo clique abre o app) e miniaturas no Explorer.

## Build

```sh
flutter pub get
dart run flutter_launcher_icons   # regenera o ícone a partir de assets/images
flutter build windows
```
