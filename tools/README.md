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

## `start-auto-convert.command`

Watcher automatico para macOS.

### Como usar

1. Dê duplo clique em `start-auto-convert.command`.
2. Deixe o watcher aberto.
3. Coloque um `.png` animado ou `.gif` em `../auto-convert/input/`.
4. O `.mp4` vai aparecer em `../auto-convert/output/`.
5. O arquivo original vai para `../auto-convert/processed/`.
6. Se der erro, o original vai para `../auto-convert/failed/`.

### Requisitos

- `ffmpeg`
- `node`

### Pastas

- Entrada: [../auto-convert/input](../auto-convert/input)
- Saida: [../auto-convert/output](../auto-convert/output)
- Processados: [../auto-convert/processed](../auto-convert/processed)
- Falhas: [../auto-convert/failed](../auto-convert/failed)
