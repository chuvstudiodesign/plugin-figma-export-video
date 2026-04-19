# Conversores locais

## `convert-to-mp4.command`

Conversor local para macOS que transforma um `.png` animado ou `.gif` em `.mp4`.

### Como usar

1. Instale o `ffmpeg`:
   `brew install ffmpeg`
2. Dê duplo clique em `convert-to-mp4.command` ou arraste um arquivo em cima dele.
3. O `.mp4` será salvo na mesma pasta do arquivo de entrada.

### Observações

- O conversor roda fora do Figma.
- Isso evita a limitação do runtime do plugin, que não expõe `WebCodecs` no seu ambiente atual.
- O script aceita `.png` animado e `.gif`.
