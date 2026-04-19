# Frame to MP4 Exporter

Plugin local para Figma que exporta o elemento selecionado como um arquivo `.mp4`.

## O que ele faz

- Exporta `1` frame, grupo, componente ou instância selecionado.
- Permite escolher largura final do vídeo.
- Permite escolher `FPS` (`24`, `30`, `60` ou custom).
- Permite escolher duração do MP4.
- Faz loop automático de GIFs usados como fill dentro do frame.
- Se não houver GIF ou vídeo, ainda assim gera um MP4 estático.

## Limitação importante

Vídeos nativos inseridos no Figma hoje não têm os bytes expostos pela Plugin API da mesma forma que imagens/GIFs. Por isso:

- GIFs internos: animam normalmente no export.
- Vídeos internos do Figma: entram como frame estático no export atual.

Isso não é um bug do plugin; é uma limitação prática da API disponível hoje.

## Arquivos

- `manifest.json`: manifesto do plugin.
- `code.js`: lógica principal no sandbox do Figma.
- `ui.html`: interface e encoder MP4.
- `lib/mp4-muxer.js`: dependência local para muxar H.264 em MP4.

## Como instalar no Figma

1. Abra o Figma.
2. Vá em `Plugins > Development > Import plugin from manifest...`
3. Selecione o arquivo [manifest.json](./manifest.json).
4. Rode o plugin a partir de `Plugins > Development > Frame to MP4 Exporter`.

## Como usar

1. Selecione um único frame, grupo, componente ou instância.
2. Abra o plugin.
3. Ajuste largura, FPS e duração.
4. Clique em `Exportar MP4`.
5. O download do `.mp4` será iniciado pela UI do plugin.

## Observações técnicas

- O plugin usa `exportAsync` para rasterizar camadas estáticas.
- O MP4 é montado no `ui.html` usando `WebCodecs` + `mp4-muxer`.
- Camadas com GIF são desenhadas no canvas em loop durante a codificação.
- Transforms complexos e rotações mais elaboradas podem sair com pequenas diferenças visuais.
