const fs = require("fs");
const fsp = require("fs/promises");
const path = require("path");
const { spawn } = require("child_process");

const rootDir = path.resolve(__dirname, "..");
const watchRoot = path.join(rootDir, "auto-convert");
const inputDir = path.join(watchRoot, "input");
const outputDir = path.join(watchRoot, "output");
const processedDir = path.join(watchRoot, "processed");
const failedDir = path.join(watchRoot, "failed");
const pollIntervalMs = 2000;
const allowedExtensions = new Set([".png", ".gif"]);

let isProcessing = false;

async function main() {
  await ensureDirectories();

  if (!(await hasFfmpeg())) {
    console.error("");
    console.error("ffmpeg nao encontrado.");
    console.error("Instale com:");
    console.error("  brew install ffmpeg");
    console.error("");
    process.exit(1);
  }

  console.log("");
  console.log("Watcher de conversao iniciado.");
  console.log(`Entrada:   ${inputDir}`);
  console.log(`Saida:     ${outputDir}`);
  console.log(`Processado:${processedDir}`);
  console.log(`Falhas:    ${failedDir}`);
  console.log("");
  console.log("Deixe arquivos .png animado ou .gif em 'input'.");
  console.log("Pressione Ctrl+C para parar.");
  console.log("");

  await scanAndProcess();
  setInterval(() => {
    void scanAndProcess();
  }, pollIntervalMs);
}

async function ensureDirectories() {
  await Promise.all([
    fsp.mkdir(inputDir, { recursive: true }),
    fsp.mkdir(outputDir, { recursive: true }),
    fsp.mkdir(processedDir, { recursive: true }),
    fsp.mkdir(failedDir, { recursive: true }),
  ]);
}

async function hasFfmpeg() {
  return new Promise((resolve) => {
    const child = spawn("ffmpeg", ["-version"], { stdio: "ignore" });
    child.on("error", () => resolve(false));
    child.on("exit", (code) => resolve(code === 0));
  });
}

async function scanAndProcess() {
  if (isProcessing) {
    return;
  }

  isProcessing = true;
  try {
    const entries = await fsp.readdir(inputDir, { withFileTypes: true });
    const files = entries
      .filter((entry) => entry.isFile())
      .map((entry) => entry.name)
      .filter((name) => !name.startsWith("."))
      .filter((name) => allowedExtensions.has(path.extname(name).toLowerCase()))
      .sort((a, b) => a.localeCompare(b));

    for (const fileName of files) {
      const inputPath = path.join(inputDir, fileName);
      const ready = await isFileStable(inputPath);
      if (!ready) {
        continue;
      }
      await convertOneFile(inputPath);
    }
  } catch (error) {
    console.error("Falha no watcher:", error instanceof Error ? error.message : String(error));
  } finally {
    isProcessing = false;
  }
}

async function isFileStable(filePath) {
  try {
    const first = await fsp.stat(filePath);
    await delay(700);
    const second = await fsp.stat(filePath);
    return first.size > 0 && first.size === second.size;
  } catch {
    return false;
  }
}

async function convertOneFile(inputPath) {
  const parsed = path.parse(inputPath);
  const outputPath = await uniquePath(outputDir, `${parsed.name}.mp4`);
  const processedPath = await uniquePath(processedDir, parsed.base);
  const failedPath = await uniquePath(failedDir, parsed.base);

  console.log(`Convertendo: ${parsed.base}`);
  try {
    await runFfmpeg(inputPath, outputPath);
    await fsp.rename(inputPath, processedPath);
    console.log(`OK -> ${path.basename(outputPath)}`);
  } catch (error) {
    try {
      await fsp.rename(inputPath, failedPath);
    } catch {
      // ignore secondary move errors
    }
    console.error(`Falhou: ${parsed.base}`);
    console.error(error instanceof Error ? error.message : String(error));
  }
  console.log("");
}

async function runFfmpeg(inputPath, outputPath) {
  const args = [
    "-y",
    "-i",
    inputPath,
    "-movflags",
    "+faststart",
    "-pix_fmt",
    "yuv420p",
    "-vf",
    "pad=ceil(iw/2)*2:ceil(ih/2)*2:color=black@0",
    outputPath,
  ];

  await new Promise((resolve, reject) => {
    const child = spawn("ffmpeg", args, { stdio: ["ignore", "pipe", "pipe"] });
    let stderr = "";

    child.stdout.on("data", () => {});
    child.stderr.on("data", (chunk) => {
      stderr += chunk.toString();
    });
    child.on("error", (error) => {
      reject(error);
    });
    child.on("exit", (code) => {
      if (code === 0) {
        resolve();
        return;
      }
      reject(new Error(stderr.trim() || `ffmpeg saiu com codigo ${code}`));
    });
  });
}

async function uniquePath(dir, fileName) {
  const parsed = path.parse(fileName);
  let candidate = path.join(dir, fileName);
  let index = 1;

  while (await exists(candidate)) {
    candidate = path.join(dir, `${parsed.name}-${index}${parsed.ext}`);
    index += 1;
  }
  return candidate;
}

async function exists(targetPath) {
  try {
    await fsp.access(targetPath, fs.constants.F_OK);
    return true;
  } catch {
    return false;
  }
}

function delay(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

void main();
