# Como usar em outro Mac

Este projeto tem duas partes:

- o plugin do Figma
- o conversor local `APNG/GIF -> MP4`

## Onde está o conversor

Arquivo:

- [tools/convert-to-mp4.command](./tools/convert-to-mp4.command)

Esse arquivo roda fora do Figma, no macOS.

## O que precisa instalar

Em outro Mac, o principal requisito extra é o `ffmpeg`.

### Instalar Homebrew

Se o Mac ainda não tiver Homebrew, rode no Terminal:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### Instalar ffmpeg

Depois rode:

```bash
brew install ffmpeg
```

### Confirmar instalação

```bash
ffmpeg -version
```

Se aparecer a versão do `ffmpeg`, está pronto.

### Confirmar Node.js

```bash
node -v
```

Se nao existir, instale:

```bash
brew install node
```

## Como instalar o plugin no Figma

1. Abra o Figma.
2. Vá em `Plugins > Development > Import plugin from manifest...`
3. Selecione o arquivo `manifest.json` deste projeto.
4. Rode o plugin em `Plugins > Development`.

## Como usar o plugin

1. Selecione um frame, grupo, componente ou instância no Figma.
2. Abra o plugin.
3. Exporte normalmente.
4. Se o runtime do Figma não liberar MP4, ele pode gerar APNG.

## Como converter para MP4

Depois da exportação:

1. Vá na pasta `tools`.
2. Dê duplo clique em `convert-to-mp4.command`
   ou arraste o arquivo `.png` animado / `.gif` em cima dele.
3. O `.mp4` será salvo na mesma pasta do arquivo original.

Também funciona pelo Terminal:

```bash
tools/convert-to-mp4.command "/caminho/do/arquivo.png"
```

## Como usar o modo automatico

Arquivo:

- [tools/start-auto-convert.command](./tools/start-auto-convert.command)

Fluxo:

1. Dê duplo clique em `tools/start-auto-convert.command`.
2. Deixe a janela aberta.
3. Coloque o `.png` animado ou `.gif` em [auto-convert/input](./auto-convert/input).
4. O watcher gera o MP4 em [auto-convert/output](./auto-convert/output).
5. O original vai para [auto-convert/processed](./auto-convert/processed).
6. Se falhar, o original vai para [auto-convert/failed](./auto-convert/failed).

## Limitação importante

No seu ambiente atual do Figma, o runtime não expõe `WebCodecs` / `VideoEncoder`.
Por isso o plugin pode não gerar MP4 diretamente dentro do Figma.

Quando isso acontecer, o fluxo correto é:

1. Exportar o arquivo animado pelo plugin.
2. Usar `tools/convert-to-mp4.command`.
3. Receber o MP4 final fora do Figma.

## Backup criado

Foi criado um backup local desta versão em:

- `backup conversor mp4 funcional`
