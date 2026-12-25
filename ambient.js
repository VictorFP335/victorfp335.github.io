/**
 * Ambient Spatial Data & Light Field — Emil Kowalski Design Engineering
 * Zero-dependency, zero-per-frame-allocation interactive lattice & spring lens.
 */
(() => {
  'use strict';

  const TAU = Math.PI * 2;

  /* --------------------------------------------------------------------------
     Precomputed Style Palettes (Zero string allocations inside render loop)
     -------------------------------------------------------------------------- */
  const NEUTRAL_COUNT = 8;
  const ICE_COUNT = 10;
  const EMERALD_COUNT = 8;
  const TOTAL_DOT_BUCKETS = NEUTRAL_COUNT + ICE_COUNT + EMERALD_COUNT;

  const DOT_STYLES = new Array(TOTAL_DOT_BUCKETS);
  const DOT_RADII = new Float32Array(TOTAL_DOT_BUCKETS);

  // Buckets 0..7: Neutral architectural lattice dots (alpha 0.045 -> 0.245)
  for (let i = 0; i < NEUTRAL_COUNT; i++) {
    const t = i / (NEUTRAL_COUNT - 1);
    const alpha = (0.045 + t * 0.20).toFixed(3);
    DOT_STYLES[i] = `rgba(228, 228, 236, ${alpha})`;
    DOT_RADII[i] = 1.02 + t * 0.14;
  }

  // Buckets 8..17: Cool ice-blue energized / cursor-lens nodes (alpha 0.16 -> 0.56)
  for (let i = 0; i < ICE_COUNT; i++) {
    const t = i / (ICE_COUNT - 1);
    const alpha = (0.16 + t * 0.40).toFixed(3);
    const idx = NEUTRAL_COUNT + i;
    DOT_STYLES[idx] = `rgba(147, 197, 253, ${alpha})`;
    DOT_RADII[idx] = 1.12 + t * 0.54;
  }

  // Buckets 18..25: Subtle emerald signal pulse nodes (alpha 0.15 -> 0.48)
  for (let i = 0; i < EMERALD_COUNT; i++) {
    const t = i / (EMERALD_COUNT - 1);
    const alpha = (0.15 + t * 0.33).toFixed(3);
    const idx = NEUTRAL_COUNT + ICE_COUNT + i;
    DOT_STYLES[idx] = `rgba(52, 211, 153, ${alpha})`;
    DOT_RADII[idx] = 1.12 + t * 0.44;
  }

  // Soft outer halos for high-signal data pulse nodes (0..5 ice, 6..11 emerald)
  const HALO_HALF = 6;
  const TOTAL_HALO_BUCKETS = HALO_HALF * 2;
  const HALO_STYLES = new Array(TOTAL_HALO_BUCKETS);

  for (let i = 0; i < HALO_HALF; i++) {
    const t = i / (HALO_HALF - 1);
    const alphaIce = (0.025 + t * 0.085).toFixed(3);
    const alphaEm = (0.022 + t * 0.072).toFixed(3);
    HALO_STYLES[i] = `rgba(147, 197, 253, ${alphaIce})`;
    HALO_STYLES[HALO_HALF + i] = `rgba(52, 211, 153, ${alphaEm})`;
  }

  // Latent-space vector filaments inside cursor lens (6 alpha tiers)
  const FILAMENT_BUCKETS = 6;
  const MAX_SEGS_PER_BUCKET = 320;
  const FILAMENT_STYLES = new Array(FILAMENT_BUCKETS);

  for (let i = 0; i < FILAMENT_BUCKETS; i++) {
    const t = i / (FILAMENT_BUCKETS - 1);
    const alpha = (0.032 + t * 0.155).toFixed(3);
    FILAMENT_STYLES[i] = `rgba(147, 197, 253, ${alpha})`;
  }

  /* --------------------------------------------------------------------------
     Fast Deterministic 32-bit Spatial Hash & Math Helpers
     -------------------------------------------------------------------------- */
  function spatialHash(col, worldRow) {
    let h = (Math.imul(col + 4096, 374761393) + Math.imul(worldRow + 16384, 668265263)) | 0;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    return (h ^ (h >>> 16)) >>> 0;
  }

  function smoothstep(edge0, edge1, x) {
    const t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)));
    return t * t * (3 - 2 * t);
  }

  /* --------------------------------------------------------------------------
     Main Module: initAmbientBackground()
     -------------------------------------------------------------------------- */
  function initAmbientBackground() {
    const canvas = document.getElementById('ambient-canvas');
    if (!canvas || canvas.dataset.ambientInitialized === 'true') return;

    const ctx = canvas.getContext('2d', { alpha: true });
    if (!ctx) return;

    canvas.dataset.ambientInitialized = 'true';

    const reducedMotionQuery = window.matchMedia('(prefers-reduced-motion: reduce)');
    const finePointerQuery = window.matchMedia('(hover: hover) and (pointer: fine)');

    // Viewport & lattice geometry state
    let viewW = 0;
    let viewH = 0;
    let dpr = 1;
    let spacing = 29;
    let cols = 0;
    let rows = 0;
    let originX = 0;
    let originY = 0;
    let totalNodes = 0;

    // Pre-allocated typed buffers (reused across frames, zero GC churn)
    let capacity = 0;
    let screenX = new Float32Array(0);
    let screenY = new Float32Array(0);
    let lensInfluence = new Float32Array(0);
    let dotNext = new Int32Array(0);
    let haloNext = new Int32Array(0);
    let colMask = new Float32Array(0);
    let rowMask = new Float32Array(0);

    const dotHeads = new Int32Array(TOTAL_DOT_BUCKETS);
    const haloHeads = new Int32Array(TOTAL_HALO_BUCKETS);
    const segCounts = new Int32Array(FILAMENT_BUCKETS);
    const segData = new Float32Array(FILAMENT_BUCKETS * MAX_SEGS_PER_BUCKET * 4);

    // Spring-damped cursor lens state
    const LENS_RADIUS = 232;
    const LENS_RADIUS_SQ = LENS_RADIUS * LENS_RADIUS;
    const INV_LENS_RADIUS = 1 / LENS_RADIUS;

    const pointer = {
      x: -9999,
      y: -9999,
      targetX: -9999,
      targetY: -9999,
      energy: 0,
      hasPosition: false,
      inside: false,
      lastMoveTime: 0
    };

    // Smooth scroll parallax state
    let targetScrollY = window.scrollY || window.pageYOffset || 0;
    let smoothScrollY = targetScrollY;

    // Animation lifecycle state
    let rafId = 0;
    let isRunning = false;
    let startTimestamp = 0;
    let lastTimestamp = 0;

    function updateLayout() {
      viewW = window.innerWidth || document.documentElement.clientWidth || 1280;
      viewH = window.innerHeight || document.documentElement.clientHeight || 800;
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      spacing = viewW < 600 ? 32 : 29;

      canvas.width = Math.round(viewW * dpr);
      canvas.height = Math.round(viewH * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

      cols = Math.ceil(viewW / spacing) + 2;
      rows = Math.ceil(viewH / spacing) + 3;
      originX = Math.round((viewW - (cols - 1) * spacing) * 0.5);
      originY = -spacing;
      totalNodes = cols * rows;

      if (totalNodes > capacity) {
        capacity = Math.ceil(totalNodes * 1.2);
        screenX = new Float32Array(capacity);
        screenY = new Float32Array(capacity);
        lensInfluence = new Float32Array(capacity);
        dotNext = new Int32Array(capacity);
        haloNext = new Int32Array(capacity);
      }

      if (cols > colMask.length) {
        colMask = new Float32Array(cols + 8);
      }
      if (rows > rowMask.length) {
        rowMask = new Float32Array(rows + 8);
      }

      // Precompute horizontal peripheral feathering
      for (let c = 0; c < cols; c++) {
        const nx = (originX + c * spacing) / Math.max(1, viewW);
        const edgeX = smoothstep(-0.02, 0.16, nx) * smoothstep(1.02, 0.84, nx);
        colMask[c] = 0.28 + 0.72 * edgeX;
      }

      // Precompute subtle vertical architectural falloff
      for (let r = 0; r < rows; r++) {
        const ny = (originY + r * spacing) / Math.max(1, viewH);
        const topFade = smoothstep(-0.04, 0.08, ny);
        const bottomCalm = 1.0 - 0.34 * smoothstep(0.35, 1.05, ny);
        rowMask[r] = topFade * bottomCalm;
      }
    }

    function pushSegment(bucket, x1, y1, x2, y2) {
      const count = segCounts[bucket];
      if (count >= MAX_SEGS_PER_BUCKET) return;
      const offset = (bucket * MAX_SEGS_PER_BUCKET + count) * 4;
      segData[offset] = x1;
      segData[offset + 1] = y1;
      segData[offset + 2] = x2;
      segData[offset + 3] = y2;
      segCounts[bucket] = count + 1;
    }

    function addFilamentIfActive(idxA, idxB, weight) {
      const infB = lensInfluence[idxB];
      if (infB < 0.10) return;
      const strength = Math.sqrt(lensInfluence[idxA] * infB) * weight;
      if (strength < 0.12) return;

      const norm = Math.min(1, (strength - 0.12) / 0.76);
      const bucket = Math.min(FILAMENT_BUCKETS - 1, (norm * FILAMENT_BUCKETS) | 0);
      pushSegment(bucket, screenX[idxA], screenY[idxA], screenX[idxB], screenY[idxB]);
    }

    function renderFrame(elapsedSec, isStaticFrame) {
      ctx.clearRect(0, 0, viewW, viewH);

      dotHeads.fill(-1);
      haloHeads.fill(-1);

      const parallaxPx = smoothScrollY * 0.18;
      const scrollRowShift = Math.floor(parallaxPx / spacing);
      const parallaxRem = parallaxPx - scrollRowShift * spacing;

      const lensActive = !isStaticFrame && pointer.energy > 0.015 && pointer.hasPosition;
      const px = pointer.x;
      const py = pointer.y;
      const pEnergy = pointer.energy;

      const tWaveA = elapsedSec * 0.72;
      const tWaveB = elapsedSec * 0.54;
      const tPulse = elapsedSec * 0.88;

      // 1. Evaluate lattice coordinates, organic wave, signal pulses & cursor spring lens
      for (let r = 0; r < rows; r++) {
        const baseY = originY + r * spacing - parallaxRem;
        const worldRow = r + scrollRowShift;
        const rMask = rowMask[r];
        const rowOffset = r * cols;
        const rowWaveCos = Math.cos(worldRow * 0.21) * 1.25;

        for (let c = 0; c < cols; c++) {
          const idx = rowOffset + c;
          const baseX = originX + c * spacing;
          const spatialMask = colMask[c] * rMask;

          let drawX = baseX;
          let drawY = baseY;
          let inf = 0;

          // Spring lens radial displacement & luminance field
          if (lensActive) {
            const dx = baseX - px;
            const dy = baseY - py;
            if (dx > -LENS_RADIUS && dx < LENS_RADIUS && dy > -LENS_RADIUS && dy < LENS_RADIUS) {
              const distSq = dx * dx + dy * dy;
              if (distSq < LENS_RADIUS_SQ) {
                const dist = Math.sqrt(distSq);
                const t = 1 - dist * INV_LENS_RADIUS;
                const smoothT = t * t * (3 - 2 * t);
                inf = smoothT * pEnergy;

                if (dist > 0.5) {
                  // Smooth non-singular radial ripple (max ~2.4px, zero at center & rim)
                  const disp = (Math.sin(t * Math.PI) * 2.4 * pEnergy) / dist;
                  drawX += dx * disp;
                  drawY += dy * disp;
                }
              }
            }
          }

          screenX[idx] = drawX;
          screenY[idx] = drawY;
          lensInfluence[idx] = inf;

          // Multi-sine harmonic breathing wave
          const wave =
            0.5 +
            0.5 *
              (0.56 * Math.sin(c * 0.23 + tWaveA + rowWaveCos) +
                0.44 * Math.cos(worldRow * 0.25 - tWaveB + c * 0.11));

          // Deterministic high-signal data pulse nodes (~6.25% of grid)
          const hash = spatialHash(c, worldRow);
          let pulse = 0;
          let isEmeraldPulse = false;

          if ((hash & 1023) < 64) {
            const phase = ((hash >>> 13) & 1023) * 0.00614192;
            const rawSin = Math.sin(tPulse + phase);
            if (rawSin > 0.26) {
              const p = (rawSin - 0.26) / 0.74;
              pulse = p * p * (3 - 2 * p) * spatialMask;
              isEmeraldPulse = ((hash >>> 10) & 7) < 2;
            }
          }

          // Assign node to quantized batch bucket (zero string allocations)
          const colorInfluence = Math.max(inf, pulse);

          if (colorInfluence > 0.12) {
            if (isEmeraldPulse && pulse > inf) {
              const norm = Math.min(1, (pulse - 0.12) / 0.88);
              const b =
                NEUTRAL_COUNT +
                ICE_COUNT +
                Math.min(EMERALD_COUNT - 1, (norm * EMERALD_COUNT) | 0);
              dotNext[idx] = dotHeads[b];
              dotHeads[b] = idx;
            } else {
              const norm = Math.min(1, (colorInfluence - 0.12) / 0.88);
              const b = NEUTRAL_COUNT + Math.min(ICE_COUNT - 1, (norm * ICE_COUNT) | 0);
              dotNext[idx] = dotHeads[b];
              dotHeads[b] = idx;
            }

            // Enqueue subtle outer halo for gleaming signal nodes
            if (pulse > 0.24) {
              const hNorm = Math.min(1, (pulse - 0.24) / 0.76);
              const hTier = Math.min(HALO_HALF - 1, (hNorm * HALO_HALF) | 0);
              const hb = isEmeraldPulse ? HALO_HALF + hTier : hTier;
              haloNext[idx] = haloHeads[hb];
              haloHeads[hb] = idx;
            }
          } else {
            const neutralLevel = wave * spatialMask;
            if (neutralLevel > 0.08) {
              const norm = Math.min(1, (neutralLevel - 0.08) / 0.92);
              const b = Math.min(NEUTRAL_COUNT - 1, (norm * NEUTRAL_COUNT) | 0);
              dotNext[idx] = dotHeads[b];
              dotHeads[b] = idx;
            }
          }
        }
      }

      // 2. Render triangulated latent-space vector filaments inside cursor lens
      if (lensActive && pEnergy > 0.04) {
        segCounts.fill(0);

        const rowOriginY = originY - parallaxRem;
        const minCol = Math.max(0, Math.floor((px - LENS_RADIUS - originX) / spacing));
        const maxCol = Math.min(cols - 1, Math.ceil((px + LENS_RADIUS - originX) / spacing));
        const minRow = Math.max(0, Math.floor((py - LENS_RADIUS - rowOriginY) / spacing));
        const maxRow = Math.min(rows - 1, Math.ceil((py + LENS_RADIUS - rowOriginY) / spacing));

        for (let r = minRow; r <= maxRow; r++) {
          const worldRow = r + scrollRowShift;
          const rowOffset = r * cols;

          for (let c = minCol; c <= maxCol; c++) {
            const idx = rowOffset + c;
            if (lensInfluence[idx] < 0.10) continue;

            if (c + 1 <= maxCol) {
              addFilamentIfActive(idx, idx + 1, 1.0);
            }
            if (r + 1 <= maxRow) {
              addFilamentIfActive(idx, idx + cols, 1.0);
            }
            if (c + 1 <= maxCol && r + 1 <= maxRow) {
              // Deterministic alternating diagonal yields organic simplicial mesh
              if (((c + worldRow) & 1) === 0) {
                addFilamentIfActive(idx, idx + cols + 1, 0.76);
              } else if (lensInfluence[idx + cols] >= 0.10) {
                addFilamentIfActive(idx + cols, idx + 1, 0.76);
              }
            }
          }
        }

        ctx.lineWidth = 0.65;
        for (let fb = 0; fb < FILAMENT_BUCKETS; fb++) {
          const segCount = segCounts[fb];
          if (segCount === 0) continue;

          ctx.beginPath();
          const baseOffset = fb * MAX_SEGS_PER_BUCKET * 4;
          for (let s = 0; s < segCount; s++) {
            const off = baseOffset + s * 4;
            ctx.moveTo(segData[off], segData[off + 1]);
            ctx.lineTo(segData[off + 2], segData[off + 3]);
          }
          ctx.strokeStyle = FILAMENT_STYLES[fb];
          ctx.stroke();
        }
      }

      // 3. Render batched soft halos for gleaming data pulse nodes
      const haloRadius = 3.5;
      for (let hb = 0; hb < TOTAL_HALO_BUCKETS; hb++) {
        let nodeIdx = haloHeads[hb];
        if (nodeIdx === -1) continue;

        ctx.beginPath();
        while (nodeIdx !== -1) {
          const x = screenX[nodeIdx];
          const y = screenY[nodeIdx];
          ctx.moveTo(x + haloRadius, y);
          ctx.arc(x, y, haloRadius, 0, TAU);
          nodeIdx = haloNext[nodeIdx];
        }
        ctx.fillStyle = HALO_STYLES[hb];
        ctx.fill();
      }

      // 4. Render batched crisp lattice & energized nodes
      for (let b = 0; b < TOTAL_DOT_BUCKETS; b++) {
        let nodeIdx = dotHeads[b];
        if (nodeIdx === -1) continue;

        const radius = DOT_RADII[b];
        ctx.beginPath();
        while (nodeIdx !== -1) {
          const x = screenX[nodeIdx];
          const y = screenY[nodeIdx];
          ctx.moveTo(x + radius, y);
          ctx.arc(x, y, radius, 0, TAU);
          nodeIdx = dotNext[nodeIdx];
        }
        ctx.fillStyle = DOT_STYLES[b];
        ctx.fill();
      }
    }

    function tick(now) {
      if (!isRunning) return;

      if (!startTimestamp) startTimestamp = now;
      const dt = lastTimestamp ? Math.min(0.05, (now - lastTimestamp) * 0.001) : 0.016;
      lastTimestamp = now;

      // Frame-rate-independent exponential spring smoothing
      const scrollAlpha = 1 - Math.exp(-dt * 16);
      smoothScrollY += (targetScrollY - smoothScrollY) * scrollAlpha;

      let targetEnergy = 0;
      if (pointer.inside && finePointerQuery.matches) {
        targetEnergy = now - pointer.lastMoveTime < 1400 ? 1.0 : 0.54;
      }

      const posAlpha = 1 - Math.exp(-dt * 14);
      const energyAlpha = 1 - Math.exp(-dt * 7.5);

      if (pointer.hasPosition) {
        pointer.x += (pointer.targetX - pointer.x) * posAlpha;
        pointer.y += (pointer.targetY - pointer.y) * posAlpha;
      }
      pointer.energy += (targetEnergy - pointer.energy) * energyAlpha;

      renderFrame((now - startTimestamp) * 0.001, false);
      rafId = requestAnimationFrame(tick);
    }

    function startLoop() {
      if (reducedMotionQuery.matches) {
        stopLoop();
        smoothScrollY = targetScrollY;
        renderFrame(2.4, true);
        return;
      }
      if (isRunning || document.hidden) return;
      isRunning = true;
      lastTimestamp = 0;
      rafId = requestAnimationFrame(tick);
    }

    function stopLoop() {
      isRunning = false;
      if (rafId) {
        cancelAnimationFrame(rafId);
        rafId = 0;
      }
    }

    /* ------------------------------------------------------------------------
       Event Listeners (Passive, Zero-Blocking, Clean Lifecycle)
       ------------------------------------------------------------------------ */
    window.addEventListener(
      'pointermove',
      (event) => {
        if (!finePointerQuery.matches || reducedMotionQuery.matches) return;
        pointer.targetX = event.clientX;
        pointer.targetY = event.clientY;
        if (!pointer.hasPosition) {
          pointer.x = event.clientX;
          pointer.y = event.clientY;
          pointer.hasPosition = true;
        }
        pointer.inside = true;
        pointer.lastMoveTime = performance.now();
      },
      { passive: true }
    );

    document.documentElement.addEventListener(
      'mouseleave',
      () => {
        pointer.inside = false;
      },
      { passive: true }
    );

    window.addEventListener(
      'blur',
      () => {
        pointer.inside = false;
      },
      { passive: true }
    );

    window.addEventListener(
      'scroll',
      () => {
        targetScrollY = window.scrollY || window.pageYOffset || 0;
      },
      { passive: true }
    );

    let resizeTimer = 0;
    window.addEventListener(
      'resize',
      () => {
        clearTimeout(resizeTimer);
        resizeTimer = setTimeout(() => {
          updateLayout();
          if (reducedMotionQuery.matches) {
            smoothScrollY = targetScrollY;
            renderFrame(2.4, true);
          }
        }, 80);
      },
      { passive: true }
    );

    document.addEventListener('visibilitychange', () => {
      if (document.hidden) {
        stopLoop();
      } else {
        startLoop();
      }
    });

    const handleMotionPreferenceChange = () => {
      if (reducedMotionQuery.matches) {
        stopLoop();
        smoothScrollY = targetScrollY;
        renderFrame(2.4, true);
      } else {
        startLoop();
      }
    };

    if (typeof reducedMotionQuery.addEventListener === 'function') {
      reducedMotionQuery.addEventListener('change', handleMotionPreferenceChange);
    } else if (typeof reducedMotionQuery.addListener === 'function') {
      reducedMotionQuery.addListener(handleMotionPreferenceChange);
    }

    // Initial boot
    updateLayout();
    startLoop();
  }

  window.initAmbientBackground = initAmbientBackground;

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initAmbientBackground, { once: true });
  } else {
    initAmbientBackground();
  }
})();
