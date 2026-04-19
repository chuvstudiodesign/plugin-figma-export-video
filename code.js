const UI_SIZE = { width: 420, height: 620 };
const imageBytesCache = new Map();

figma.showUI(__html__, {
  width: UI_SIZE.width,
  height: UI_SIZE.height,
  themeColors: true,
});

void sendSelectionInfo();
figma.on("selectionchange", () => {
  void sendSelectionInfo();
});

figma.ui.onmessage = async (message) => {
  try {
    if (message.type === "export-video") {
      await exportSelection(message.payload || {});
    }
  } catch (error) {
    sendError(error instanceof Error ? error.message : String(error));
  }
};

async function sendSelectionInfo() {
  try {
    const node = getSingleSelection();
    if (!node) {
      figma.ui.postMessage({
        type: "selection-info",
        payload: {
          ready: false,
          reason: "Selecione exatamente 1 frame, grupo, componente ou instância.",
        },
      });
      return;
    }

    const analysis = await analyzeSelection(node);
    figma.ui.postMessage({
      type: "selection-info",
      payload: {
        ready: true,
        name: analysis.name,
        width: analysis.width,
        height: analysis.height,
        gifCount: analysis.gifCount,
        videoCount: analysis.videoCount,
        warnings: analysis.warnings,
      },
    });
  } catch (error) {
    sendError(error instanceof Error ? error.message : String(error));
  }
}

function getSingleSelection() {
  if (figma.currentPage.selection.length !== 1) {
    return null;
  }

  const node = figma.currentPage.selection[0];
  if (!("exportAsync" in node)) {
    return null;
  }
  return node;
}

async function analyzeSelection(root) {
  const summary = {
    name: root.name,
    width: Math.max(1, Math.round(root.width)),
    height: Math.max(1, Math.round(root.height)),
    gifCount: 0,
    videoCount: 0,
    warnings: [],
  };

  const warnings = new Set();
  const nodes = [root];
  while (nodes.length > 0) {
    const node = nodes.pop();
    if (!node || node.visible === false) {
      continue;
    }

    if (hasComplexTransform(node)) {
      warnings.add("Algumas rotações ou transforms complexos podem sair diferentes do layout original.");
    }

    const fills = getNodeFills(node);
    for (const paint of fills) {
      if (!paint || paint.visible === false) {
        continue;
      }
      if (paint.type === "VIDEO" && paint.videoHash) {
        summary.videoCount += 1;
        warnings.add("Vídeos nativos do Figma são exportados como frame estático, porque a API não expõe os bytes do vídeo.");
      }
      if (paint.type === "IMAGE" && paint.imageHash) {
        const bytes = await getImageBytes(paint.imageHash);
        if (isGifBytes(bytes)) {
          summary.gifCount += 1;
        }
      }
    }

    if (supportsChildren(node)) {
      for (let index = node.children.length - 1; index >= 0; index -= 1) {
        nodes.push(node.children[index]);
      }
    }
  }

  summary.warnings = Array.from(warnings);
  return summary;
}

async function exportSelection(settings) {
  const root = getSingleSelection();
  if (!root) {
    throw new Error("Selecione exatamente 1 elemento antes de exportar.");
  }

  const targetWidth = clampNumber(settings.width, 16, 4096, Math.round(root.width));
  const targetHeight = clampNumber(
    settings.height,
    16,
    4096,
    Math.max(1, Math.round((root.height / root.width) * targetWidth))
  );
  const fps = clampNumber(settings.fps, 1, 60, 30);
  const durationSeconds = clampNumber(settings.durationSeconds, 1, 60, 6);
  const scale = Math.max(targetWidth / root.width, targetHeight / root.height, 0.1);

  sendProgress("Preparando frame no Figma…", 0.05);

  const clone = root.clone();
  clone.name = `${root.name} / MP4 Export Temp`;
  clone.locked = true;
  clone.x = root.x + root.width + 2000;
  clone.y = root.y;

  try {
    const warnings = new Set();
    const layers = [];
    const stats = { exported: 0 };
    await collectLayers(clone, clone, scale, [], layers, warnings, stats);

    sendProgress("Enviando camadas para o encoder…", 0.7);

    figma.ui.postMessage({
      type: "render-package",
      payload: {
        name: root.name,
        width: targetWidth,
        height: targetHeight,
        fps,
        durationSeconds,
        layers,
        warnings: Array.from(warnings),
      },
    });
  } finally {
    clone.remove();
  }
}

async function collectLayers(node, root, scale, ancestorClips, layers, warnings, stats) {
  if (node.visible === false) {
    return;
  }

  const clipForChildren = getClipDefinition(node, root, scale);
  const nextAncestorClips = clipForChildren
    ? ancestorClips.concat([clipForChildren])
    : ancestorClips;

  if (shouldExportSelfLayer(node)) {
    const selfBytes = await exportNodeStaticLayer(node, scale);
    layers.push({
      kind: "static",
      id: node.id,
      x: getRelativeX(node, root, scale),
      y: getRelativeY(node, root, scale),
      width: Math.max(1, Math.round(node.width * scale)),
      height: Math.max(1, Math.round(node.height * scale)),
      rotation: getNodeRotation(node),
      ancestorClips: cloneSerializable(ancestorClips),
      bytes: selfBytes,
    });
    stats.exported += 1;
    sendProgress("Exportando camadas estáticas…", Math.min(0.65, 0.08 + stats.exported * 0.015));
  }

  const gifPaint = await getGifPaint(node);
  if (gifPaint) {
    const bytes = await getImageBytes(gifPaint.imageHash);
    layers.push({
      kind: "gif",
      id: `${node.id}-gif`,
      x: getRelativeX(node, root, scale),
      y: getRelativeY(node, root, scale),
      width: Math.max(1, Math.round(node.width * scale)),
      height: Math.max(1, Math.round(node.height * scale)),
      rotation: getNodeRotation(node),
      scaleMode: gifPaint.scaleMode || "FILL",
      scalingFactor: gifPaint.scalingFactor || 1,
      ancestorClips: cloneSerializable(ancestorClips),
      ownMask: getOwnMask(node, root, scale),
      bytes,
    });
  }

  const fills = getNodeFills(node);
  for (const paint of fills) {
    if (paint && paint.type === "VIDEO" && paint.visible !== false && paint.videoHash) {
      warnings.add("Vídeos nativos do Figma foram mantidos como frame estático por limitação da API.");
      break;
    }
  }

  if (!supportsChildren(node)) {
    return;
  }

  for (const child of node.children) {
    await collectLayers(child, root, scale, nextAncestorClips, layers, warnings, stats);
  }
}

async function exportNodeStaticLayer(node, scale) {
  const restore = [];
  const fills = getNodeFills(node);
  const filteredFills = [];
  let removedAnimatedFill = false;

  for (const paint of fills) {
    if (
      paint &&
      paint.visible !== false &&
      paint.type === "IMAGE" &&
      paint.imageHash &&
      isGifBytes(await getImageBytes(paint.imageHash))
    ) {
      removedAnimatedFill = true;
      continue;
    }
    filteredFills.push(paint);
  }

  if (removedAnimatedFill) {
    setNodeFills(node, filteredFills);
    restore.push(() => setNodeFills(node, fills));
  }

  if (supportsChildren(node) && node.children.length > 0) {
    const childVisibility = [];
    for (const child of node.children) {
      childVisibility.push({ child, visible: child.visible });
      child.visible = false;
    }
    restore.push(() => {
      for (const entry of childVisibility) {
        entry.child.visible = entry.visible;
      }
    });
  }

  try {
    return await node.exportAsync({
      format: "PNG",
      useAbsoluteBounds: true,
      constraint: {
        type: "SCALE",
        value: scale,
      },
    });
  } finally {
    for (let index = restore.length - 1; index >= 0; index -= 1) {
      restore[index]();
    }
  }
}

async function getGifPaint(node) {
  const fills = getNodeFills(node);
  for (const paint of fills) {
    if (
      paint &&
      paint.visible !== false &&
      paint.type === "IMAGE" &&
      paint.imageHash
    ) {
      const bytes = await getImageBytes(paint.imageHash);
      if (isGifBytes(bytes)) {
        return paint;
      }
    }
  }
  return null;
}

function shouldExportSelfLayer(node) {
  if (node.type === "GROUP") {
    return false;
  }
  if (node.visible === false) {
    return false;
  }
  return true;
}

function supportsChildren(node) {
  return "children" in node && Array.isArray(node.children);
}

function getNodeFills(node) {
  if (!("fills" in node) || node.fills === figma.mixed || !Array.isArray(node.fills)) {
    return [];
  }
  return node.fills;
}

function setNodeFills(node, fills) {
  if ("fills" in node) {
    node.fills = fills;
  }
}

function getRelativeX(node, root, scale) {
  return (
    Math.round((node.absoluteTransform[0][2] - root.absoluteTransform[0][2]) * scale * 1000) / 1000
  );
}

function getRelativeY(node, root, scale) {
  return (
    Math.round((node.absoluteTransform[1][2] - root.absoluteTransform[1][2]) * scale * 1000) / 1000
  );
}

function getNodeRotation(node) {
  return "rotation" in node && typeof node.rotation === "number" ? node.rotation : 0;
}

function getClipDefinition(node, root, scale) {
  if (!("clipsContent" in node) || node.clipsContent !== true) {
    return null;
  }
  return {
    shape: getMaskShape(node),
    x: getRelativeX(node, root, scale),
    y: getRelativeY(node, root, scale),
    width: Math.max(1, Math.round(node.width * scale)),
    height: Math.max(1, Math.round(node.height * scale)),
    rotation: getNodeRotation(node),
    cornerRadius: getCornerRadius(node) * scale,
  };
}

function getOwnMask(node, root, scale) {
  return {
    shape: getMaskShape(node),
    x: getRelativeX(node, root, scale),
    y: getRelativeY(node, root, scale),
    width: Math.max(1, Math.round(node.width * scale)),
    height: Math.max(1, Math.round(node.height * scale)),
    rotation: getNodeRotation(node),
    cornerRadius: getCornerRadius(node) * scale,
  };
}

function getMaskShape(node) {
  if (node.type === "ELLIPSE") {
    return "ellipse";
  }
  return "rect";
}

function getCornerRadius(node) {
  if ("cornerRadius" in node && typeof node.cornerRadius === "number") {
    return node.cornerRadius;
  }
  return 0;
}

function hasComplexTransform(node) {
  const transform = node.absoluteTransform;
  return Math.abs(transform[0][1]) > 0.001 || Math.abs(transform[1][0]) > 0.001;
}

function isGifBytes(bytes) {
  return (
    bytes &&
    bytes.length >= 6 &&
    bytes[0] === 0x47 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x38 &&
    (bytes[4] === 0x37 || bytes[4] === 0x39) &&
    bytes[5] === 0x61
  );
}

async function getImageBytes(hash) {
  if (!imageBytesCache.has(hash)) {
    imageBytesCache.set(
      hash,
      (async () => {
        const image = figma.getImageByHash(hash);
        if (!image) {
          throw new Error(`Nao foi possivel carregar a imagem ${hash}.`);
        }
        return image.getBytesAsync();
      })()
    );
  }
  return imageBytesCache.get(hash);
}

function sendProgress(label, value) {
  figma.ui.postMessage({
    type: "progress",
    payload: {
      label,
      value: Math.max(0, Math.min(1, value)),
    },
  });
}

function sendError(message) {
  figma.ui.postMessage({
    type: "error",
    payload: { message },
  });
}

function clampNumber(value, min, max, fallback) {
  const number = Number(value);
  if (!Number.isFinite(number)) {
    return fallback;
  }
  return Math.min(max, Math.max(min, Math.round(number)));
}

function cloneSerializable(value) {
  return JSON.parse(JSON.stringify(value));
}
