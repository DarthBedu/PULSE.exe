#!/usr/bin/env python3
"""Update agent_look.js with the 2D Skeletal Articulated Pixel-Art Battle Sheet Composer
that uses the actual high-detail Character Creator layers (comp.layers) with 3/4 East turn,
2-bone piecewise row-warped legs & boots, multi-shaded outlined 2-bone arms, and
Tron/Cybernetic weapons & VFX across all 26 frames.
"""

JS_BATTLE_SECTION = r"""  // ============================================================================
  // DYNAMIC CYBERNETIC / TRON / AI 26-FRAME BATTLE SPRITE SHEET COMPOSER
  // Builds a 3874 x 133 canvas (26 frames of 149 x 133, feet anchored at 75, 119)
  // directly from the Operator's created look using 2D skeletal articulation of
  // the high-detail character creator pixel-art layers!
  // ============================================================================
  const B_FW = 149, B_FH = 133, B_AX = 75, B_AY = 119, B_NF = 26;
  const C_OUTLINE     = [14, 12, 24, 255];
  const C_CYAN_BRIGHT = [232, 255, 255, 255];
  const C_CYAN_NEON   = [95, 245, 255, 255];
  const C_CYAN_MID    = [25, 190, 185, 255];
  const C_CYAN_DARK   = [12, 65, 88, 255];
  const C_RED_GLITCH  = [255, 68, 105, 255];

  function hexToRgba(h) {
    const v = hex(h || '#38aaab');
    return [(v >> 16) & 255, (v >> 8) & 255, v & 255, 255];
  }

  function bPutPx(buf, x, y, col) {
    x = Math.round(x) | 0; y = Math.round(y) | 0;
    if (x >= 0 && x < B_FW && y >= 0 && y < B_FH && col[3] > 0) {
      const i = (y * B_FW + x) * 4;
      buf[i] = col[0]; buf[i + 1] = col[1]; buf[i + 2] = col[2]; buf[i + 3] = col[3];
    }
  }

  function bDrawRect(buf, x, y, w, h, col) {
    const x0 = Math.round(x) | 0, y0 = Math.round(y) | 0;
    const x1 = x0 + (Math.round(w) | 0), y1 = y0 + (Math.round(h) | 0);
    for (let yy = y0; yy < y1; yy++) {
      for (let xx = x0; xx < x1; xx++) {
        bPutPx(buf, xx, yy, col);
      }
    }
  }

  function bDrawLine(buf, x0, y0, x1, y1, col) {
    x0 = Math.round(x0) | 0; y0 = Math.round(y0) | 0;
    x1 = Math.round(x1) | 0; y1 = Math.round(y1) | 0;
    const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0);
    const sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
    let err = dx + dy;
    for (;;) {
      bPutPx(buf, x0, y0, col);
      if (x0 === x1 && y0 === y1) break;
      const e2 = 2 * err;
      if (e2 >= dy) { err += dy; x0 += sx; }
      if (e2 <= dx) { err += dx; y0 += sy; }
    }
  }

  function bDrawCapsule(buf, x0, y0, x1, y1, r, colTop, colMid, colBot, outlineCol) {
    const oCol = outlineCol || C_OUTLINE;
    const ro = r + 1.0, ro2 = ro * ro, r2 = (r - 0.1) * (r - 0.1);
    const xmin = Math.floor(Math.min(x0, x1) - ro - 1);
    const xmax = Math.ceil(Math.max(x0, x1) + ro + 1);
    const ymin = Math.floor(Math.min(y0, y1) - ro - 1);
    const ymax = Math.ceil(Math.max(y0, y1) + ro + 1);
    const dx = x1 - x0, dy = y1 - y0, l2 = dx * dx + dy * dy;
    for (let yy = ymin; yy <= ymax; yy++) {
      for (let xx = xmin; xx <= xmax; xx++) {
        const t = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((xx - x0) * dx + (yy - y0) * dy) / l2));
        const px = x0 + t * dx, py = y0 + t * dy;
        const d2 = (xx - px) * (xx - px) + (yy - py) * (yy - py);
        if (d2 > r2 && d2 <= ro2) bPutPx(buf, xx, yy, oCol);
      }
    }
    for (let yy = ymin; yy <= ymax; yy++) {
      for (let xx = xmin; xx <= xmax; xx++) {
        const t = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((xx - x0) * dx + (yy - y0) * dy) / l2));
        const px = x0 + t * dx, py = y0 + t * dy;
        const d2 = (xx - px) * (xx - px) + (yy - py) * (yy - py);
        if (d2 <= r2) {
          const ny = yy - py;
          bPutPx(buf, xx, yy, ny < -0.55 ? colTop : (ny > 0.65 ? colBot : colMid));
        }
      }
    }
  }

  function bExtractAnatomyLayers(comp) {
    const N = 128;
    const body = comp.layers.body, outfit = comp.layers.outfit, face = comp.layers.face, hair = comp.layers.hair;
    const facePart = comp.face || {};
    const skin = (comp.T.skin || ['#f5c5ad', '#d88b7c', '#a04e51']).map(hexToRgba);
    const lashCol = hexToRgba(comp.lash || '#161023');

    // 1. Combined lower body + torso (body + outfit)
    const bo = new Uint8ClampedArray(body);
    for (let i = 0; i < outfit.length; i += 4) {
      if (outfit[i + 3] > 0) {
        bo[i] = outfit[i]; bo[i + 1] = outfit[i + 1]; bo[i + 2] = outfit[i + 2]; bo[i + 3] = outfit[i + 3];
      }
    }

    function buildHead(eyeMode) {
      const hc = new Uint8ClampedArray(N * N * 4);
      for (let y = 18; y < 47; y++) {
        for (let x = 44; x < 73; x++) {
          const i = (y * N + x) * 4;
          if (body[i + 3] > 0) {
            hc[i] = body[i]; hc[i + 1] = body[i + 1]; hc[i + 2] = body[i + 2]; hc[i + 3] = body[i + 3];
          }
        }
      }
      const fc = new Uint8ClampedArray(face);
      if (eyeMode === 'blink') {
        const eyes = facePart.eyes || [[51, 34, 5, 4], [62, 34, 5, 4]];
        for (const [ex, ey, ew, eh] of eyes) {
          for (let yy = ey; yy < ey + eh; yy++) {
            for (let xx = ex; xx < ex + ew; xx++) {
              if (yy >= 0 && yy < N && xx >= 0 && xx < N) {
                const idx = (yy * N + xx) * 4;
                fc[idx] = skin[0][0]; fc[idx + 1] = skin[0][1]; fc[idx + 2] = skin[0][2]; fc[idx + 3] = 255;
              }
            }
          }
          const lRow = facePart.lashRow || (ey + eh - 1);
          for (let xx = ex; xx < ex + ew; xx++) {
            if (lRow >= 0 && lRow < N && xx >= 0 && xx < N) {
              const idx = (lRow * N + xx) * 4;
              fc[idx] = lashCol[0]; fc[idx + 1] = lashCol[1]; fc[idx + 2] = lashCol[2]; fc[idx + 3] = 255;
            }
          }
        }
      }
      // Shift face +2px East inside the head dome for 3/4 East turn
      for (let y = 18; y < 46; y++) {
        for (let x = 44; x < 72; x++) {
          const si = (y * N + x) * 4;
          if (fc[si + 3] > 0 && x + 2 < N) {
            const di = (y * N + (x + 2)) * 4;
            if (hc[di + 3] > 0) {
              hc[di] = fc[si]; hc[di + 1] = fc[si + 1]; hc[di + 2] = fc[si + 2]; hc[di + 3] = fc[si + 3];
            }
          }
        }
      }
      if (eyeMode === 'visor') {
        const eyes = facePart.eyes || [[51, 34, 5, 4], [62, 34, 5, 4]];
        for (const [ex, ey, ew, eh] of eyes) {
          const px = Math.min(N - 1, ex + 2 + (ew >> 1));
          const py = Math.min(N - 1, ey + (eh >> 1));
          const di = (py * N + px) * 4;
          hc[di] = C_CYAN_BRIGHT[0]; hc[di + 1] = C_CYAN_BRIGHT[1]; hc[di + 2] = C_CYAN_BRIGHT[2]; hc[di + 3] = 255;
        }
      }
      // Overlay hair (y = 12..47) shifted +1px East on crown/fringe
      for (let y = 12; y < 47; y++) {
        for (let x = 36; x < 82; x++) {
          const si = (y * N + x) * 4;
          if (hair[si + 3] > 0) {
            const tx = x + (x >= 55 ? 1 : 0);
            if (tx >= 0 && tx < N) {
              const di = (y * N + tx) * 4;
              hc[di] = hair[si]; hc[di + 1] = hair[si + 1]; hc[di + 2] = hair[si + 2]; hc[di + 3] = hair[si + 3];
            }
          }
        }
      }
      return hc;
    }

    const heads = {
      normal: buildHead('normal'),
      blink:  buildHead('blink'),
      visor:  buildHead('visor')
    };

    const backHair = new Uint8ClampedArray(N * N * 4);
    for (let y = 45; y < 82; y++) {
      for (let x = 34; x < 82; x++) {
        const si = (y * N + x) * 4;
        if (hair[si + 3] > 0) {
          backHair[si] = hair[si]; backHair[si + 1] = hair[si + 1]; backHair[si + 2] = hair[si + 2]; backHair[si + 3] = hair[si + 3];
        }
      }
    }
    return { bo, heads, backHair };
  }

  function bDrawTronFloorPad(buf, cx, cy, phase, intense) {
    const rx = 26 + (intense ? 2 : 0);
    const ry = 6 + (intense ? 1 : 0);
    const pts = [
      [cx - rx, cy],
      [cx - (rx >> 1), cy - ry],
      [cx + (rx >> 1), cy - ry],
      [cx + rx, cy],
      [cx + (rx >> 1), cy + ry],
      [cx - (rx >> 1), cy + ry]
    ];
    const outerCol = intense ? C_CYAN_BRIGHT : C_CYAN_MID;
    const innerCol = intense ? C_CYAN_NEON : C_CYAN_DARK;
    for (let i = 0; i < 6; i++) {
      const p0 = pts[i], p1 = pts[(i + 1) % 6];
      bDrawLine(buf, p0[0], p0[1], p1[0], p1[1], ((i + phase) & 1) === 0 ? outerCol : innerCol);
      bDrawRect(buf, p0[0] - 1, p0[1] - 1, 3, 3, i === (phase % 6) ? C_CYAN_BRIGHT : C_CYAN_NEON);
    }
    for (const dx of [-14, 0, 14]) bPutPx(buf, cx + dx, cy, C_CYAN_BRIGHT);
  }

  function bDrawArticulatedLeg(buf, bo, isFront, hipX, hipY, kneeX, kneeY, footX, footY) {
    const N = 128;
    const xMin = isFront ? 59 : 48;
    const xMax = isFront ? 69 : 58;
    const srcCx = isFront ? 64 : 53;

    // 1. Thigh: (hipX, hipY) -> (kneeX, kneeY), srcY = 83..98
    const y0 = Math.round(hipY) | 0, y1 = Math.round(kneeY) | 0;
    const dy = Math.max(1, y1 - y0);
    for (let dstY = y0; dstY <= y1; dstY++) {
      const t = (dstY - y0) / dy;
      const srcY = Math.round(83 + t * 15) | 0;
      const curCx = Math.round(hipX + t * (kneeX - hipX)) | 0;
      for (let srcX = xMin; srcX <= xMax; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (bo[si + 3] > 0) {
          bPutPx(buf, curCx + (srcX - srcCx), dstY, [bo[si], bo[si + 1], bo[si + 2], bo[si + 3]]);
        }
      }
    }

    // 2. Shin: (kneeX, kneeY) -> (footX, footY - 6), srcY = 98..110
    const sy0 = Math.round(kneeY) | 0, sy1 = Math.round(footY - 6) | 0;
    const sdy = Math.max(1, sy1 - sy0);
    for (let dstY = sy0; dstY <= sy1; dstY++) {
      const t = (dstY - sy0) / sdy;
      const srcY = Math.round(98 + t * 12) | 0;
      const curCx = Math.round(kneeX + t * (footX - kneeX)) | 0;
      for (let srcX = xMin; srcX <= xMax; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (bo[si + 3] > 0) {
          bPutPx(buf, curCx + (srcX - srcCx), dstY, [bo[si], bo[si + 1], bo[si + 2], bo[si + 3]]);
        }
      }
    }

    // 3. Boot: srcY = 110..116 (7 rows)
    const bootCx = isFront ? 64 : 52;
    const bxMin = isFront ? 59 : 47;
    const bxMax = isFront ? 70 : 58;
    const rFootX = Math.round(footX) | 0;
    for (let by = 0; by < 7; by++) {
      const srcY = 110 + by;
      const dstY = (Math.round(footY - 6) | 0) + by;
      const toeShift = (by >= 3 && isFront) ? 1 : 0;
      for (let srcX = bxMin; srcX <= bxMax; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (bo[si + 3] > 0) {
          const col = [bo[si], bo[si + 1], bo[si + 2], bo[si + 3]];
          bPutPx(buf, rFootX + (srcX - bootCx) + toeShift, dstY, col);
          if (toeShift && srcX === bxMax - 1) {
            bPutPx(buf, rFootX + (srcX - bootCx) + 2, dstY, col);
          }
        }
      }
    }
  }

  function bDrawArticulatedAgent(buf, anat, look, T, frameIdx, p) {
    const N = 128;
    const { bo, heads, backHair } = anat;
    const skin = (T.skin || ['#f5c5ad', '#d88b7c', '#a04e51']).map(hexToRgba);
    const outfit = (T.outfit || ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023']).map(hexToRgba);
    const accent = (T.accent || ['#38aaab', '#317d89']).map(hexToRgba);

    const hipDx = p.hipDx || 0;
    const hipDy = p.hipDy || 0;
    const torsoLean = p.torsoLean !== undefined ? p.torsoLean : 2;
    const torsoSquash = p.torsoSquash || 0;
    const headDx = p.headDx || 0;
    const headDy = p.headDy || 0;
    const coatSway = p.coatSway || 0;
    const hairSway = p.hairSway || 0;

    const hipX = B_AX + hipDx;
    const hipY = B_AY - 34 + hipDy;
    const shX = hipX + torsoLean;
    const shY = hipY - 36 + torsoSquash;

    const rFootX = B_AX + (p.rFootDx !== undefined ? p.rFootDx : -11);
    const rFootY = B_AY + (p.rFootDy !== undefined ? p.rFootDy : -2);
    const rKneeX = B_AX + (p.rKneeDx !== undefined ? p.rKneeDx : -8);
    const rKneeY = B_AY - 17 + (p.rKneeDy !== undefined ? p.rKneeDy : (hipDy >> 1));

    const fFootX = B_AX + (p.fFootDx !== undefined ? p.fFootDx : 10);
    const fFootY = B_AY + (p.fFootDy !== undefined ? p.fFootDy : 0);
    const fKneeX = B_AX + (p.fKneeDx !== undefined ? p.fKneeDx : 12);
    const fKneeY = B_AY - 16 + (p.fKneeDy !== undefined ? p.fKneeDy : (hipDy >> 1));

    // 1. REAR ARM (behind torso)
    const rShX = shX - 6, rShY = shY + 6;
    const rElX = rShX + (p.rElDx !== undefined ? p.rElDx : -5);
    const rElY = rShY + (p.rElDy !== undefined ? p.rElDy : 9);
    const rHaX = rElX + (p.rHaDx !== undefined ? p.rHaDx : 7);
    const rHaY = rElY + (p.rHaDy !== undefined ? p.rHaDy : -2);

    bDrawCapsule(buf, rShX, rShY, rElX, rElY, 2.7, outfit[1], outfit[2], outfit[3]);
    bDrawCapsule(buf, rElX, rElY, rHaX, rHaY, 2.4, outfit[1], outfit[2], outfit[3]);
    bDrawRect(buf, rHaX - 2, rHaY - 2, 5, 5, C_OUTLINE);
    bDrawRect(buf, rHaX - 1, rHaY - 1, 3, 3, skin[1]);

    // 2. FLOWING BACK HAIR & COAT TAILS
    const headBaseX = shX + 1 + headDx;
    const headBaseY = shY + 1 + headDy;
    for (let srcY = 46; srcY < 80; srcY++) {
      const t = (srcY - 46) / 34.0;
      const sway = Math.round(hairSway * t) | 0;
      const dstY = headBaseY + (srcY - 46);
      for (let srcX = 36; srcX < 78; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (backHair[si + 3] > 0) {
          bPutPx(buf, headBaseX + (srcX - 58) + sway, dstY, [backHair[si], backHair[si + 1], backHair[si + 2], backHair[si + 3]]);
        }
      }
    }

    if (look.outfit === 'coat') {
      for (let srcY = 82; srcY < 106; srcY++) {
        const t = (srcY - 82) / 24.0;
        const sway = Math.round(coatSway * t) | 0;
        const dstY = (Math.round(hipY) | 0) + (srcY - 84);
        for (let srcX = 41; srcX < 76; srcX++) {
          if (srcX >= 48 && srcX < 68) continue;
          const si = (srcY * N + srcX) * 4;
          if (bo[si + 3] > 0) {
            bPutPx(buf, (Math.round(hipX) | 0) + (srcX - 58) + sway, dstY, [bo[si], bo[si + 1], bo[si + 2], bo[si + 3]]);
          }
        }
      }
    }

    // 3. REAR LEG
    bDrawArticulatedLeg(buf, bo, false, hipX - 5, hipY, rKneeX, rKneeY, rFootX, rFootY);

    // 4. FRONT LEG
    bDrawArticulatedLeg(buf, bo, true, hipX + 5, hipY, fKneeX, fKneeY, fFootX, fFootY);

    // 5. CORE TORSO & PELVIS (cleanly isolated from static hanging arms)
    const ty0 = Math.round(shY) | 0, ty1 = Math.round(hipY + 1) | 0;
    const tdy = Math.max(1, ty1 - ty0);
    for (let dstY = ty0; dstY <= ty1; dstY++) {
      const t = (dstY - ty0) / tdy;
      const srcY = Math.round(46 + t * 39) | 0;
      const curCx = Math.round(shX + t * (hipX - shX)) | 0;
      const txMin = srcY >= 75 ? 49 : 50;
      const txMax = srcY >= 75 ? 67 : 66;
      for (let srcX = txMin; srcX <= txMax; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (bo[si + 3] > 0) {
          const eastShift = (srcX >= 53 && srcX <= 64 && srcY < 76) ? 1 : 0;
          const col = (srcX === txMin || srcX === txMax) ? C_OUTLINE : [bo[si], bo[si + 1], bo[si + 2], bo[si + 3]];
          bPutPx(buf, curCx + (srcX - 58) + eastShift, dstY, col);
        }
      }
    }

    // Glowing Cybernetic Chest Reactor Conduit
    const coreX = (Math.round((shX + hipX) * 0.5) | 0) + 3;
    const coreY = (Math.round(shY) | 0) + 12;
    bDrawRect(buf, coreX - 1, coreY - 1, 4, 4, C_OUTLINE);
    bDrawRect(buf, coreX, coreY, 2, 2, (frameIdx % 2 === 0) ? C_CYAN_BRIGHT : C_CYAN_NEON);

    // 6. HEAD, FACE & HAIR (srcY = 12..46)
    const eyeState = p.eyeState || 'normal';
    const headCanvas = heads[eyeState] || heads.normal;
    for (let srcY = 12; srcY < 47; srcY++) {
      const dstY = (Math.round(headBaseY) | 0) - (46 - srcY);
      for (let srcX = 36; srcX < 82; srcX++) {
        const si = (srcY * N + srcX) * 4;
        if (headCanvas[si + 3] > 0) {
          bPutPx(buf, (Math.round(headBaseX) | 0) + (srcX - 58), dstY, [headCanvas[si], headCanvas[si + 1], headCanvas[si + 2], headCanvas[si + 3]]);
        }
      }
    }

    // 7. FRONT ARM (in front of torso)
    const fShX = shX + 6, fShY = shY + 6;
    const fElX = fShX + (p.fElDx !== undefined ? p.fElDx : 4);
    const fElY = fShY + (p.fElDy !== undefined ? p.fElDy : 9);
    const fHaX = fElX + (p.fHaDx !== undefined ? p.fHaDx : 9);
    const fHaY = fElY + (p.fHaDy !== undefined ? p.fHaDy : -3);

    bDrawCapsule(buf, fShX, fShY, fElX, fElY, 2.8, outfit[0], outfit[1], outfit[2]);
    bDrawLine(buf, fShX - 1, fShY - 2, fShX + 2, fShY - 1, accent[0]);
    bDrawCapsule(buf, fElX, fElY, fHaX, fHaY, 2.5, outfit[0], outfit[1], outfit[2]);
    bDrawLine(buf, fElX + 2, fElY, fHaX - 1, fHaY, accent[0]);
    bDrawRect(buf, fHaX - 2, fHaY - 2, 5, 5, C_OUTLINE);
    bDrawRect(buf, fHaX - 1, fHaY - 1, 3, 3, skin[0]);
    bPutPx(buf, fHaX, fHaY, accent[0]);

    return { shX, shY, hipX, hipY, headX: headBaseX, headY: headBaseY - 14, fHaX, fHaY, rHaX, rHaY };
  }

  function bDrawBusterCannon(buf, cx, cy, outfit, accent, firing) {
    const x0 = Math.round(cx - 6) | 0, y0 = Math.round(cy - 5) | 0;
    bDrawRect(buf, x0, y0, 20, 10, C_OUTLINE);
    bDrawRect(buf, x0 + 1, y0 + 1, 18, 2, outfit[0]);
    bDrawRect(buf, x0 + 1, y0 + 3, 18, 4, outfit[1]);
    bDrawRect(buf, x0 + 1, y0 + 7, 18, 2, outfit[3]);
    bDrawRect(buf, x0 + 2, y0 - 2, 7, 3, C_OUTLINE);
    bDrawRect(buf, x0 + 3, y0 - 1, 5, 1, accent[0]);
    bDrawRect(buf, x0 - 2, y0 + 1, 3, 8, C_OUTLINE);
    bDrawRect(buf, x0 - 1, y0 + 2, 2, 6, outfit[2]);
    for (const vx of [x0 + 4, x0 + 8, x0 + 12]) {
      bDrawRect(buf, vx, y0 + 3, 2, 4, firing ? C_CYAN_BRIGHT : C_CYAN_NEON);
    }
    bDrawRect(buf, x0 + 16, y0 - 1, 5, 12, C_OUTLINE);
    bDrawRect(buf, x0 + 17, y0, 3, 10, accent[0]);
    bDrawRect(buf, x0 + 18, y0 + 2, 2, 6, firing ? C_CYAN_BRIGHT : C_CYAN_NEON);
  }

  function composeBattle(look) {
    if (!ready) return null;
    look = normalize(look);
    const key = JSON.stringify(look);
    if (bcache.has(key)) return bcache.get(key);
    const comp = compose(look);
    if (!comp) return null;
    const T = comp.T;
    const anat = bExtractAnatomyLayers(comp);
    const outfit = (T.outfit || ['#5e6173', '#3e425d', '#302d49', '#201c39', '#161023']).map(hexToRgba);
    const accent = (T.accent || ['#38aaab', '#317d89']).map(hexToRgba);

    const sheet = document.createElement('canvas');
    sheet.width = B_FW * B_NF;
    sheet.height = B_FH;
    sheet.complete = true;
    const g = sheet.getContext('2d');

    function putFrame(idx, buf) {
      g.putImageData(new ImageData(buf, B_FW, B_FH), idx * B_FW, 0);
    }

    // -------------------------------------------------------------
    // 1. IDLE (Frames 0..7): Dynamic 3/4 Combat Guard + Holographic Command HUD
    // -------------------------------------------------------------
    const idleHipDy  = [0, 1, 2, 2, 1, 0, -1, 0];
    const idleLean   = [2, 2, 3, 3, 2, 1,  1, 2];
    const idleHeadDy = [0, 0, 1, 2, 2, 1,  0, 0];
    const idleCoat   = [-1, 0, 2, 3, 2, 0, -2, -1];
    const idleHair   = [0, 1, 2, 2, 1, 0, -1, 0];
    const idleArmDy  = [-4, -3, -2, -3, -4, -5, -5, -4];
    for (let i = 0; i < 8; i++) {
      const buf = new Uint8ClampedArray(B_FW * B_FH * 4);
      bDrawTronFloorPad(buf, B_AX, B_AY, i, false);
      const info = bDrawArticulatedAgent(buf, anat, look, T, i, {
        hipDy: idleHipDy[i],
        torsoLean: idleLean[i],
        headDy: idleHeadDy[i],
        coatSway: idleCoat[i],
        hairSway: idleHair[i],
        rFootDx: -11, rFootDy: -2, rKneeDx: -8,
        fFootDx: 10,  fFootDy: 0,  fKneeDx: 12 + (idleHipDy[i] > 0 ? 1 : 0),
        rElDx: -5, rElDy: 8, rHaDx: 7,  rHaDy: -2,
        fElDx: 4,  fElDy: 9, fHaDx: 10, fHaDy: idleArmDy[i],
        eyeState: i === 6 ? 'blink' : 'normal'
      });
      const hx = Math.round(info.fHaX + 7) | 0, hy = Math.round(info.fHaY - 2) | 0;
      bDrawLine(buf, info.fHaX + 2, info.fHaY, hx, hy - 4, C_CYAN_DARK);
      bDrawLine(buf, info.fHaX + 2, info.fHaY, hx, hy + 2, C_CYAN_DARK);
      bDrawLine(buf, hx, hy - 8, hx + 8, hy - 11, C_CYAN_NEON);
      bDrawLine(buf, hx, hy + 6, hx + 8, hy + 3, C_CYAN_NEON);
      bDrawLine(buf, hx, hy - 8, hx, hy + 6, C_CYAN_NEON);
      bDrawLine(buf, hx + 8, hy - 11, hx + 8, hy + 3, C_CYAN_BRIGHT);
      for (const rOff of [-4, 0, 4]) {
        bDrawLine(buf, hx + 2, hy + rOff - 1, hx + 6, hy + rOff - 3, rOff === 0 ? C_CYAN_BRIGHT : C_CYAN_MID);
      }
      for (let n = 0; n < 3; n++) {
        const ang = (i * Math.PI / 4) + (n * 2 * Math.PI / 3);
        const nx = Math.round(hx + 4 + Math.cos(ang) * 9) | 0;
        const ny = Math.round(hy - 2 + Math.sin(ang) * 8) | 0;
        bDrawRect(buf, nx - 1, ny - 1, 3, 3, C_OUTLINE);
        bPutPx(buf, nx, ny, n === (i % 3) ? C_CYAN_BRIGHT : C_CYAN_NEON);
      }
      putFrame(i, buf);
    }

    // -------------------------------------------------------------
    // 2. MOVE (Frames 8..10): Cyber-Dash / Tron Phase Warp
    // -------------------------------------------------------------
    const f8 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f8, B_AX, B_AY, 1, true);
    const ghost8 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawArticulatedAgent(ghost8, anat, look, T, 8, {
      hipDx: -10, hipDy: 5, torsoLean: 5, torsoSquash: 2, rFootDx: -22, fFootDx: 0
    });
    for (let y = 0; y < B_FH; y++) {
      for (let x = 0; x < B_FW; x++) {
        if (ghost8[(y * B_FW + x) * 4 + 3] > 0 && ((x + y) & 1) === 0) {
          bPutPx(f8, x, y, (y & 1) === 0 ? C_CYAN_DARK : C_CYAN_MID);
        }
      }
    }
    bDrawArticulatedAgent(f8, anat, look, T, 8, {
      hipDx: -2, hipDy: 5, torsoLean: 5, torsoSquash: 2,
      headDx: 2, headDy: 1, coatSway: -4, hairSway: -3,
      rFootDx: -15, rFootDy: -2, rKneeDx: -10, rKneeDy: 3,
      fFootDx: 8,   fFootDy: 0,  fKneeDx: 14,  fKneeDy: 3,
      rElDx: -7, rElDy: 6, rHaDx: -5, rHaDy: 5,
      fElDx: -5, fElDy: 7, fHaDx: 8,  fHaDy: 2,
      eyeState: 'visor'
    });
    putFrame(8, f8);

    const f9 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f9, B_AX, B_AY, 3, true);
    const pose9 = {
      hipDx: 8, hipDy: -3, torsoLean: 8, torsoSquash: 1,
      headDx: 3, headDy: 1, coatSway: -8, hairSway: -7,
      rFootDx: -20, rFootDy: -5, rKneeDx: -9, rKneeDy: -2,
      fFootDx: 12,  fFootDy: -7, fKneeDx: 19, fKneeDy: -5,
      rElDx: -8, rElDy: 4, rHaDx: -7, rHaDy: 4,
      fElDx: 7,  fElDy: 4, fHaDx: 10, fHaDy: -2,
      eyeState: 'visor'
    };
    const g9 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawArticulatedAgent(g9, anat, look, T, 9, pose9);
    for (const [shiftX, col] of [[-16, C_CYAN_DARK], [-8, C_CYAN_MID]]) {
      for (let y = 0; y < B_FH; y += 2) {
        for (let x = 0; x < B_FW; x++) {
          if (g9[(y * B_FW + x) * 4 + 3] > 0 && x + shiftX >= 0 && x + shiftX < B_FW) {
            bPutPx(f9, x + shiftX, y, col);
          }
        }
      }
    }
    bDrawArticulatedAgent(f9, anat, look, T, 9, pose9);
    for (const [ry, xs, xe, col] of [
      [B_AY - 78, B_AX - 36, B_AX - 8, C_CYAN_NEON],
      [B_AY - 64, B_AX - 42, B_AX - 10, C_CYAN_BRIGHT],
      [B_AY - 50, B_AX - 38, B_AX - 6, C_CYAN_NEON],
      [B_AY - 34, B_AX - 44, B_AX - 12, C_CYAN_MID],
      [B_AY - 18, B_AX - 34, B_AX - 8, C_CYAN_NEON]
    ]) {
      bDrawLine(f9, xs, ry, xe, ry, col);
      bDrawRect(f9, xs - 2, ry, 2, 2, C_CYAN_BRIGHT);
    }
    putFrame(9, f9);

    const f10 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f10, B_AX, B_AY, 5, true);
    bDrawArticulatedAgent(f10, anat, look, T, 10, {
      hipDx: 3, hipDy: 3, torsoLean: 4, torsoSquash: 1,
      headDx: 1, headDy: 1, coatSway: -4, hairSway: -3,
      rFootDx: -14, rFootDy: -2, rKneeDx: -8, rKneeDy: 2,
      fFootDx: 14,  fFootDy: 0,  fKneeDx: 16, fKneeDy: 2,
      rElDx: -6, rElDy: 8, rHaDx: 5,  rHaDy: -1,
      fElDx: 6,  fElDy: 7, fHaDx: 10, fHaDy: -3,
      eyeState: 'normal'
    });
    for (const [px, col] of [[B_AX - 18, C_CYAN_MID], [B_AX + 22, C_CYAN_MID], [B_AX + 3, C_CYAN_BRIGHT]]) {
      bDrawLine(f10, px, 14, px, B_AY + 2, col);
    }
    putFrame(10, f10);

    // -------------------------------------------------------------
    // 3. SHOOT (Frames 11..13): Arm-Mounted Cyber Buster Cannon
    // -------------------------------------------------------------
    const f11 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f11, B_AX, B_AY, 0, true);
    const info11 = bDrawArticulatedAgent(f11, anat, look, T, 11, {
      hipDx: 1, hipDy: 2, torsoLean: 3,
      headDx: 1, coatSway: -2, hairSway: -1,
      rFootDx: -13, rFootDy: -2, rKneeDx: -8,
      fFootDx: 11,  fFootDy: 0,  fKneeDx: 13,
      rElDx: 5, rElDy: 4, rHaDx: 9, rHaDy: -3,
      fElDx: 8, fElDy: 1, fHaDx: 10, fHaDy: 0,
      eyeState: 'visor'
    });
    const bx11 = Math.round(info11.fHaX) | 0, by11 = Math.round(info11.fHaY) | 0;
    bDrawBusterCannon(f11, bx11, by11, outfit, accent, false);
    const mx11 = bx11 + 20;
    for (let deg = 0; deg < 360; deg += 60) {
      const r1 = deg * Math.PI / 180, r2 = (deg + 60) * Math.PI / 180;
      bDrawLine(f11, mx11 + Math.cos(r1) * 7, by11 + Math.sin(r1) * 7,
                     mx11 + Math.cos(r2) * 7, by11 + Math.sin(r2) * 7, C_CYAN_NEON);
    }
    bDrawRect(f11, mx11 - 1, by11 - 1, 3, 3, C_CYAN_BRIGHT);
    putFrame(11, f11);

    const f12 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f12, B_AX, B_AY, 2, true);
    const info12 = bDrawArticulatedAgent(f12, anat, look, T, 12, {
      hipDx: -2, hipDy: 2, torsoLean: -2,
      headDx: -2, coatSway: 4, hairSway: 3,
      rFootDx: -14, rFootDy: -2, rKneeDx: -9,
      fFootDx: 10,  fFootDy: 0,  fKneeDx: 11,
      rElDx: 4, rElDy: 4, rHaDx: 8, rHaDy: -3,
      fElDx: 6, fElDy: 0, fHaDx: 9, fHaDy: 0,
      eyeState: 'visor'
    });
    const bx12 = Math.round(info12.fHaX) | 0, by12 = Math.round(info12.fHaY) | 0;
    bDrawBusterCannon(f12, bx12, by12, outfit, accent, true);
    const mx12 = bx12 + 17;
    for (const [r, col] of [[11, C_CYAN_MID], [8, C_CYAN_NEON], [5, C_CYAN_BRIGHT]]) {
      bDrawLine(f12, mx12 - r, by12, mx12, by12 - r, col);
      bDrawLine(f12, mx12, by12 - r, mx12 + r, by12, col);
      bDrawLine(f12, mx12 + r, by12, mx12, by12 + r, col);
      bDrawLine(f12, mx12, by12 + r, mx12 - r, by12, col);
    }
    bDrawRect(f12, mx12, by12 - 4, B_FW - mx12, 9, C_CYAN_DARK);
    bDrawRect(f12, mx12, by12 - 3, B_FW - mx12, 7, C_CYAN_NEON);
    bDrawRect(f12, mx12, by12 - 1, B_FW - mx12, 3, C_CYAN_BRIGHT);
    for (let gx = mx12 + 4; gx < B_FW - 2; gx += 7) {
      bDrawLine(f12, gx, by12 - 5, gx, by12 + 5, C_CYAN_BRIGHT);
    }
    putFrame(12, f12);

    const f13 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f13, B_AX, B_AY, 4, false);
    const info13 = bDrawArticulatedAgent(f13, anat, look, T, 13, {
      hipDx: 0, hipDy: 1, torsoLean: 1,
      coatSway: 1, hairSway: 1,
      rFootDx: -12, rFootDy: -2, rKneeDx: -8,
      fFootDx: 10,  fFootDy: 0,  fKneeDx: 12,
      rElDx: 3, rElDy: 5, rHaDx: 8, rHaDy: -2,
      fElDx: 7, fElDy: 2, fHaDx: 9, fHaDy: 0,
      eyeState: 'normal'
    });
    const bx13 = Math.round(info13.fHaX) | 0, by13 = Math.round(info13.fHaY) | 0;
    bDrawBusterCannon(f13, bx13, by13, outfit, accent, false);
    for (const [sx, sy, col] of [[bx13 + 18, by13 - 6, C_CYAN_BRIGHT], [bx13 + 22, by13 - 9, C_CYAN_NEON], [bx13 + 15, by13 - 10, C_CYAN_MID]]) {
      bDrawRect(f13, sx, sy, 2, 2, col);
    }
    putFrame(13, f13);

    // -------------------------------------------------------------
    // 4. CHARGE (Frames 14..19): AI Core Overclock & Gyroscopic Tensor Sphere
    // -------------------------------------------------------------
    const cHipDy = [3, 4, 4, 3, 2, 3];
    const cSway  = [-2, -4, -6, -7, -5, -3];
    for (let cIdx = 0; cIdx < 6; cIdx++) {
      const fIdx = 14 + cIdx;
      const buf = new Uint8ClampedArray(B_FW * B_FH * 4);
      bDrawTronFloorPad(buf, B_AX, B_AY, cIdx, true);
      const grRx = 30 + cIdx * 2, grRy = 8 + (cIdx >> 1);
      for (let deg = 0; deg < 360; deg += 15) {
        const rad = (deg + cIdx * 15) * Math.PI / 180;
        bPutPx(buf, B_AX + Math.cos(rad) * grRx, B_AY + Math.sin(rad) * grRy,
               (deg % 45 === 0) ? C_CYAN_BRIGHT : C_CYAN_MID);
      }
      const colsX = cIdx >= 2 ? [-24, -16, 16, 24] : [-18, 18];
      for (const gxOff of colsX) {
        const gx = B_AX + gxOff;
        for (let gy = 20; gy < B_AY - 4; gy += 6) {
          if (((gy + cIdx * 3 + gxOff) % 12) < 6) {
            bDrawRect(buf, gx, gy - (cIdx % 3), 2, 3, (((gy / 6) | 0) % 2 === 0) ? C_CYAN_NEON : C_CYAN_MID);
          }
        }
      }
      const infoC = bDrawArticulatedAgent(buf, anat, look, T, fIdx, {
        hipDy: cHipDy[cIdx],
        torsoLean: 2,
        headDy: 1,
        coatSway: cSway[cIdx],
        hairSway: cSway[cIdx],
        rFootDx: -13, rFootDy: -2, rKneeDx: -9,
        fFootDx: 11,  fFootDy: 0,  fKneeDx: 14,
        rElDx: 4, rElDy: 5, rHaDx: 11, rHaDy: -4 + (cIdx % 2),
        fElDx: 5, fElDy: 8, fHaDx: 10, fHaDy: -3 - (cIdx % 2),
        eyeState: 'visor'
      });
      const acx = B_AX + 1, acy = B_AY - 50;
      for (let deg = 0; deg < 360; deg += 12) {
        const r1 = (deg + cIdx * 30) * Math.PI / 180;
        const ax1 = acx + Math.cos(r1) * (20 + (cIdx % 2) * 2);
        const ay1 = acy + Math.sin(r1) * 34;
        if (Math.sin(r1) > -0.2) {
          bPutPx(buf, ax1, ay1, (deg % 36 === 0) ? C_CYAN_BRIGHT : C_CYAN_NEON);
        }
      }
      const ox = Math.round(infoC.fHaX + 7) | 0, oy = Math.round(infoC.fHaY - 2) | 0;
      const orbR = 6 + cIdx;
      for (let deg = 0; deg < 360; deg += 12) {
        const rad = (deg + cIdx * 25) * Math.PI / 180;
        bPutPx(buf, ox + Math.cos(rad) * orbR, oy + Math.sin(rad) * orbR,
               (deg % 48 === 0) ? C_CYAN_BRIGHT : C_CYAN_NEON);
        bPutPx(buf, ox + Math.cos(rad) * (orbR * 0.65), oy + Math.sin(rad * 2) * (orbR * 0.45), C_CYAN_MID);
      }
      const coreR = 2 + (cIdx >> 1);
      bDrawRect(buf, ox - coreR, oy - coreR, coreR * 2 + 1, coreR * 2 + 1, C_CYAN_NEON);
      bDrawRect(buf, ox - coreR + 1, oy - coreR + 1, coreR * 2 - 1, coreR * 2 - 1, C_CYAN_BRIGHT);
      putFrame(fIdx, buf);
    }

    // -------------------------------------------------------------
    // 5. SWORD (Frames 20..23): Hard-Light Tron Cyber-Katana Cleave
    // -------------------------------------------------------------
    const f20 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f20, B_AX, B_AY, 1, true);
    const info20 = bDrawArticulatedAgent(f20, anat, look, T, 20, {
      hipDx: -3, hipDy: 3, torsoLean: -2,
      headDx: 1, coatSway: 3, hairSway: 2,
      rFootDx: -13, rFootDy: -2, rKneeDx: -9,
      fFootDx: 8,   fFootDy: 0,  fKneeDx: 10,
      rElDx: -5, rElDy: 7, rHaDx: 6, rHaDy: 2,
      fElDx: -1, fElDy: -7, fHaDx: 3, fHaDy: -10,
      eyeState: 'visor'
    });
    const hx20 = Math.round(info20.fHaX) | 0, hy20 = Math.round(info20.fHaY) | 0;
    bDrawRect(f20, hx20 - 3, hy20 - 3, 7, 4, C_OUTLINE);
    bDrawLine(f20, hx20 - 3, hy20 - 2, hx20 + 3, hy20 - 2, accent[0]);
    bDrawLine(f20, hx20 - 2, hy20 - 3, hx20 - 11, 7, C_CYAN_DARK);
    bDrawLine(f20, hx20 - 1, hy20 - 3, hx20 - 10, 6, C_CYAN_MID);
    bDrawLine(f20, hx20 + 1, hy20 - 3, hx20 - 8,  6, C_CYAN_NEON);
    bDrawLine(f20, hx20,     hy20 - 3, hx20 - 9,  5, C_CYAN_BRIGHT);
    for (let k = 1; k < 6; k++) {
      const rx = Math.round(hx20 - k * 1.5) | 0, ry = Math.round(hy20 - 3 - k * 6) | 0;
      bDrawLine(f20, rx - 2, ry, rx + 2, ry, C_CYAN_BRIGHT);
    }
    putFrame(20, f20);

    const f21 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f21, B_AX + 4, B_AY, 3, true);
    const info21 = bDrawArticulatedAgent(f21, anat, look, T, 21, {
      hipDx: 8, hipDy: 5, torsoLean: 7, torsoSquash: 2,
      headDx: 2, headDy: 1, coatSway: -8, hairSway: -7,
      rFootDx: -15, rFootDy: -2, rKneeDx: -5, rKneeDy: 2,
      fFootDx: 17,  fFootDy: 0,  fKneeDx: 21, fKneeDy: 2,
      rElDx: -7, rElDy: 5, rHaDx: -6, rHaDy: 4,
      fElDx: 10, fElDy: 2, fHaDx: 11, fHaDy: 3,
      eyeState: 'visor'
    });
    const scx = Math.round(info21.shX + 8) | 0, scy = Math.round(info21.shY + 14) | 0;
    for (let deg = -78; deg <= 78; deg++) {
      const rad = deg * Math.PI / 180;
      const cAng = Math.cos(rad), sAng = Math.sin(rad);
      const norm = Math.abs(deg - 4) / 82.0;
      const thick = Math.max(2, Math.round(22 * (1.0 - norm * norm)) | 0);
      const rOuter = 48, rInner = rOuter - thick;
      for (let r = rInner; r <= rOuter; r++) {
        const px = scx + cAng * r, py = scy + sAng * (r * 1.1);
        if (r >= rOuter - 2) bPutPx(f21, px, py, C_CYAN_BRIGHT);
        else if (r >= rOuter - Math.max(3, thick >> 1)) bPutPx(f21, px, py, C_CYAN_NEON);
        else if (r >= rInner + 3) { if (((deg + r) & 1) === 0) bPutPx(f21, px, py, C_CYAN_MID); }
        else bPutPx(f21, px, py, C_CYAN_DARK);
      }
      if ((deg % 18) === 0 && thick > 6) {
        bDrawLine(f21, scx + cAng * rInner, scy + sAng * (rInner * 1.1),
                       scx + cAng * rOuter, scy + sAng * (rOuter * 1.1), C_CYAN_BRIGHT);
      }
    }
    const hx21 = Math.round(info21.fHaX) | 0, hy21 = Math.round(info21.fHaY) | 0;
    bDrawLine(f21, hx21, hy21 + 1, hx21 + 30, hy21 + 16, C_CYAN_MID);
    bDrawLine(f21, hx21, hy21,     hx21 + 31, hy21 + 15, C_CYAN_NEON);
    bDrawLine(f21, hx21, hy21 - 1, hx21 + 32, hy21 + 14, C_CYAN_BRIGHT);
    putFrame(21, f21);

    const f22 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f22, B_AX + 3, B_AY, 4, true);
    const info22 = bDrawArticulatedAgent(f22, anat, look, T, 22, {
      hipDx: 6, hipDy: 4, torsoLean: 5, torsoSquash: 1,
      headDx: 1, coatSway: -5, hairSway: -4,
      rFootDx: -14, rFootDy: -2, rKneeDx: -6,
      fFootDx: 15,  fFootDy: 0,  fKneeDx: 18,
      rElDx: -6, rElDy: 6, rHaDx: -4, rHaDy: 4,
      fElDx: 9,  fElDy: 3, fHaDx: 11, fHaDy: 0,
      eyeState: 'visor'
    });
    const hx22 = Math.round(info22.fHaX) | 0, hy22 = Math.round(info22.fHaY) | 0;
    bDrawRect(f22, hx22 - 1, hy22 - 3, 3, 7, C_OUTLINE);
    bDrawRect(f22, hx22, hy22 - 2, 2, 5, accent[0]);
    bDrawRect(f22, hx22 + 2, hy22 - 2, 32, 5, C_CYAN_MID);
    bDrawRect(f22, hx22 + 2, hy22 - 1, 35, 3, C_CYAN_NEON);
    bDrawLine(f22, hx22 + 2, hy22, hx22 + 39, hy22, C_CYAN_BRIGHT);
    const scx22 = Math.round(info22.shX + 8) | 0, scy22 = Math.round(info22.shY + 14) | 0;
    for (let deg = -68; deg < 72; deg += 6) {
      const rad = deg * Math.PI / 180;
      const px = scx22 + Math.cos(rad) * 47, py = scy22 + Math.sin(rad) * 51;
      if ((deg % 12) === 0) bDrawRect(f22, px - 1, py - 1, 2, 2, C_CYAN_BRIGHT);
      else bPutPx(f22, px, py, C_CYAN_NEON);
    }
    putFrame(22, f22);

    const f23 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f23, B_AX, B_AY, 5, false);
    const info23 = bDrawArticulatedAgent(f23, anat, look, T, 23, {
      hipDx: 2, hipDy: 1, torsoLean: 2,
      coatSway: -2, hairSway: -1,
      rFootDx: -11, rFootDy: -2, rKneeDx: -8,
      fFootDx: 11,  fFootDy: 0,  fKneeDx: 13,
      rElDx: -5, rElDy: 8, rHaDx: 6, rHaDy: -1,
      fElDx: 6,  fElDy: 7, fHaDx: 9, fHaDy: -3,
      eyeState: 'normal'
    });
    const hx23 = Math.round(info23.fHaX) | 0, hy23 = Math.round(info23.fHaY) | 0;
    for (const [dx, dy, col] of [[6, -3, C_CYAN_BRIGHT], [11, -5, C_CYAN_NEON], [16, -2, C_CYAN_MID], [9, 2, C_CYAN_DARK]]) {
      bDrawRect(f23, hx23 + dx, hy23 + dy, 2, 2, col);
    }
    putFrame(23, f23);

    // -------------------------------------------------------------
    // 6. HURT (Frames 24..25): Kinetic Knockback & Clean Chromatic Glitch
    // -------------------------------------------------------------
    const f24Raw = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawArticulatedAgent(f24Raw, anat, look, T, 24, {
      hipDx: -5, hipDy: 2, torsoLean: -5,
      headDx: -3, headDy: -1, coatSway: 6, hairSway: 5,
      rFootDx: -14, rFootDy: -2, rKneeDx: -10,
      fFootDx: 6,   fFootDy: -5, fKneeDx: 5, fKneeDy: -4,
      rElDx: -7, rElDy: 2,  rHaDx: -4, rHaDy: -5,
      fElDx: 4,  fElDy: -2, fHaDx: 7,  fHaDy: -6,
      eyeState: 'blink'
    });
    const f24 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f24, B_AX, B_AY, 0, false);
    for (let y = 0; y < B_FH; y++) {
      let shift = 0;
      if ((y >= 48 && y <= 51) || (y >= 76 && y <= 79)) shift = -2;
      else if ((y >= 62 && y <= 65) || (y >= 92 && y <= 94)) shift = 2;
      for (let x = 0; x < B_FW; x++) {
        const si = (y * B_FW + x) * 4;
        if (f24Raw[si + 3] > 0) {
          const nx = x + shift;
          if (nx >= 0 && nx < B_FW) {
            bPutPx(f24, nx, y, [f24Raw[si], f24Raw[si + 1], f24Raw[si + 2], f24Raw[si + 3]]);
          }
          if (shift < 0 && nx - 2 >= 0 && nx - 2 < B_FW && f24[(y * B_FW + nx - 2) * 4 + 3] === 0) {
            bPutPx(f24, nx - 2, y, C_RED_GLITCH);
          } else if (shift > 0 && nx + 2 >= 0 && nx + 2 < B_FW && f24[(y * B_FW + nx + 2) * 4 + 3] === 0) {
            bPutPx(f24, nx + 2, y, C_CYAN_NEON);
          }
        }
      }
    }
    for (const [fx, fy] of [[B_AX + 12, B_AY - 68], [B_AX + 16, B_AY - 48], [B_AX - 18, B_AY - 58]]) {
      bDrawRect(f24, fx, fy, 5, 2, C_RED_GLITCH);
      bDrawRect(f24, fx + 2, fy + 2, 4, 1, C_CYAN_BRIGHT);
    }
    putFrame(24, f24);

    const f25 = new Uint8ClampedArray(B_FW * B_FH * 4);
    bDrawTronFloorPad(f25, B_AX, B_AY, 2, false);
    bDrawArticulatedAgent(f25, anat, look, T, 25, {
      hipDx: -2, hipDy: 4, torsoLean: 3, torsoSquash: 1,
      headDx: 1, headDy: 1, coatSway: 2, hairSway: 1,
      rFootDx: -13, rFootDy: -2, rKneeDx: -9,
      fFootDx: 10,  fFootDy: 0,  fKneeDx: 13,
      rElDx: -5, rElDy: 8, rHaDx: 5, rHaDy: 0,
      fElDx: 5,  fElDy: 7, fHaDx: 8, fHaDy: -2,
      eyeState: 'normal'
    });
    for (const [fx, fy] of [[B_AX - 12, B_AY - 66], [B_AX + 14, B_AY - 46]]) {
      bDrawRect(f25, fx, fy, 3, 1, C_CYAN_NEON);
    }
    putFrame(25, f25);

    if (bcache.size > 20) bcache.delete(bcache.keys().next().value);
    bcache.set(key, sheet);
    return sheet;
  }

  function battleSheet(look) {
    return composeBattle(look || current());
  }"""

with open('agent_look.js', 'r', encoding='utf-8') as f:
    src = f.read()

start_marker = "  // ============================================================================\n  // DYNAMIC CYBERNETIC / TRON / AI 26-FRAME BATTLE SPRITE SHEET COMPOSER"
end_marker = "  function battleSheet(look) {\n    return composeBattle(look || current());\n  }"

i0 = src.find(start_marker)
i1 = src.find(end_marker)
assert i0 != -1 and i1 != -1, f"Markers not found: i0={i0}, i1={i1}"
i1 += len(end_marker)

new_src = src[:i0] + JS_BATTLE_SECTION + src[i1:]
with open('agent_look.js', 'w', encoding='utf-8') as f:
    f.write(new_src)

print("Successfully updated agent_look.js with articulated pixel-art battle sheet composer!")
