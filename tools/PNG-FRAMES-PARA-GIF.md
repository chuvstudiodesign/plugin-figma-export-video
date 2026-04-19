# PNG frames para GIF

Arquivo base:

- [tools/convert-png-frames-to-gif.sh](./convert-png-frames-to-gif.sh)

App macOS:

- `apps/PNG Frames to GIF.app`

## O que faz

- lê todos os `.png` de uma pasta
- ordena pelo nome
- monta um GIF em `60 FPS`
- usa paleta otimizada com `ffmpeg`
- usa dithering `sierra2_4a` para melhor qualidade visual

## Requisito

```bash
brew install ffmpeg
```

## Uso pelo Terminal

```bash
tools/convert-png-frames-to-gif.sh "/pasta/com/pngs" "/pasta/de/saida/animacao.gif"
```

## Como preparar os frames

- coloque todos os PNGs em uma pasta
- nomeie em ordem, por exemplo:
  - `0001.png`
  - `0002.png`
  - `0003.png`

A ordenação é feita pelo nome do arquivo.
