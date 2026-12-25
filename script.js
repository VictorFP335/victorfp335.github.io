/**
 * Portfólio — Victor Furumoto Puttomatti
 * Zero-dependency UI choreography & micro-interactions (Emil Kowalski principles)
 */
(() => {
  'use strict';

  const prefersReducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  const canHover = window.matchMedia('(hover: hover) and (pointer: fine)');

  /* ==========================================================================
     1. Floating Pill Navbar: Sliding Active Pill, Hover Glide & Scroll-Spy
     ========================================================================== */
  function initNavigation() {
    const navList = document.querySelector('[data-nav-list]');
    const activePill = document.querySelector('[data-nav-active]');
    const hoverPill = document.querySelector('[data-nav-hover]');
    const navLinks = Array.from(document.querySelectorAll('[data-nav-link]'));

    if (!navList || !activePill || navLinks.length === 0) return;

    const sectionMap = navLinks
      .map((link) => {
        const id = link.getAttribute('href');
        const section = id && id.startsWith('#') ? document.querySelector(id) : null;
        return section ? { link, section } : null;
      })
      .filter(Boolean);

    let currentActiveLink = navLinks.find((l) => l.classList.contains('is-active')) || navLinks[0];
    let programmaticScrollLockUntil = 0;

    function syncActivePill(link, immediate = false) {
      if (!link) return;
      if (immediate) {
        activePill.classList.remove('is-animated');
      }
      activePill.style.setProperty('--active-x', `${link.offsetLeft}px`);
      activePill.style.setProperty('--active-w', `${link.offsetWidth}px`);
      activePill.classList.add('is-ready');

      if (immediate) {
        void activePill.offsetWidth;
        requestAnimationFrame(() => {
          activePill.classList.add('is-animated');
        });
      }
    }

    function setActiveLink(link, immediate = false) {
      if (!link) return;
      if (currentActiveLink !== link) {
        navLinks.forEach((item) => {
          const isMatch = item === link;
          item.classList.toggle('is-active', isMatch);
          if (isMatch) {
            item.setAttribute('aria-current', 'true');
          } else {
            item.removeAttribute('aria-current');
          }
        });
        currentActiveLink = link;
      }
      syncActivePill(link, immediate);
    }

    // Initial measurement without slide-from-zero
    setActiveLink(currentActiveLink, true);

    // Click navigation with scroll-spy lock to avoid intermediate pill jitter
    navLinks.forEach((link) => {
      link.addEventListener('click', () => {
        programmaticScrollLockUntil = performance.now() + 680;
        setActiveLink(link);
      });
    });

    // Release lock immediately if user manually scrolls via wheel or touch
    const unlockScrollSpy = () => {
      programmaticScrollLockUntil = 0;
    };
    window.addEventListener('wheel', unlockScrollSpy, { passive: true });
    window.addEventListener('touchmove', unlockScrollSpy, { passive: true });

    // Vercel-style instant-entry + lateral-gliding hover pill
    if (hoverPill) {
      let isPointerInsideNav = false;

      navLinks.forEach((link) => {
        link.addEventListener('mouseenter', () => {
          if (!canHover.matches) return;

          hoverPill.style.setProperty('--hover-x', `${link.offsetLeft}px`);
          hoverPill.style.setProperty('--hover-w', `${link.offsetWidth}px`);

          if (!isPointerInsideNav) {
            hoverPill.classList.remove('is-gliding');
            void hoverPill.offsetWidth;
            hoverPill.classList.add('is-visible');
            isPointerInsideNav = true;
            requestAnimationFrame(() => {
              if (isPointerInsideNav) {
                hoverPill.classList.add('is-gliding');
              }
            });
          } else {
            hoverPill.classList.add('is-visible', 'is-gliding');
          }
        });
      });

      navList.addEventListener('mouseleave', () => {
        isPointerInsideNav = false;
        hoverPill.classList.remove('is-visible', 'is-gliding');
      });
    }

    // Deterministic Scroll-Spy via IntersectionObserver + viewport reading line
    function evaluateActiveSection() {
      if (performance.now() < programmaticScrollLockUntil) return;
      if (sectionMap.length === 0) return;

      const scrollBottom = window.scrollY + window.innerHeight;
      const docHeight = document.documentElement.scrollHeight;

      // At very bottom of page, activate last section (#contato)
      if (docHeight - scrollBottom <= 28) {
        setActiveLink(sectionMap[sectionMap.length - 1].link);
        return;
      }

      // Reading line at ~30% down from top of viewport
      const readingLine = window.innerHeight * 0.3;
      let candidate = sectionMap[0].link;

      for (const { link, section } of sectionMap) {
        const rect = section.getBoundingClientRect();
        if (rect.top <= readingLine) {
          candidate = link;
        } else {
          break;
        }
      }

      setActiveLink(candidate);
    }

    let scrollTicking = false;
    window.addEventListener(
      'scroll',
      () => {
        if (!scrollTicking) {
          scrollTicking = true;
          requestAnimationFrame(() => {
            evaluateActiveSection();
            scrollTicking = false;
          });
        }
      },
      { passive: true }
    );

    if ('IntersectionObserver' in window) {
      const spyObserver = new IntersectionObserver(
        () => {
          evaluateActiveSection();
        },
        {
          rootMargin: '-20% 0px -55% 0px',
          threshold: [0, 0.25, 0.6]
        }
      );
      sectionMap.forEach(({ section }) => spyObserver.observe(section));
    }

    evaluateActiveSection();

    return () => syncActivePill(currentActiveLink, true);
  }

  /* ==========================================================================
     2. Interactive Project Category Filter Tabs + Sliding Pill
     ========================================================================== */
  function initProjectFilters() {
    const tablist = document.querySelector('[data-filter-tabs]');
    const filterPill = document.querySelector('[data-filter-pill]');
    const grid = document.querySelector('[data-projects-grid]');

    if (!tablist || !filterPill || !grid) return;

    const tabs = Array.from(tablist.querySelectorAll('[data-filter]'));
    const cards = Array.from(grid.querySelectorAll('.project-card'));
    let activeTab = tabs.find((t) => t.classList.contains('is-active')) || tabs[0];

    function syncFilterPill(tab, immediate = false) {
      if (!tab) return;
      if (immediate) {
        filterPill.classList.remove('is-animated');
      }
      filterPill.style.setProperty('--filter-x', `${tab.offsetLeft}px`);
      filterPill.style.setProperty('--filter-w', `${tab.offsetWidth}px`);
      filterPill.classList.add('is-ready');

      if (immediate) {
        void filterPill.offsetWidth;
        requestAnimationFrame(() => {
          filterPill.classList.add('is-animated');
        });
      }
    }

    function applyFilter(selectedTab) {
      if (!selectedTab) return;
      const category = selectedTab.getAttribute('data-filter') || 'todos';
      activeTab = selectedTab;

      tabs.forEach((tab) => {
        const isSelected = tab === selectedTab;
        tab.classList.toggle('is-active', isSelected);
        tab.setAttribute('aria-selected', String(isSelected));
        tab.setAttribute('tabindex', isSelected ? '0' : '-1');
      });

      syncFilterPill(selectedTab);

      let visibleIndex = 0;
      cards.forEach((card) => {
        const cardCategory = card.getAttribute('data-category');
        const matches = category === 'todos' || cardCategory === category;

        card.classList.remove('is-entering');

        if (!matches) {
          card.hidden = true;
          card.style.removeProperty('--card-delay');
        } else {
          card.hidden = false;
          if (!prefersReducedMotion.matches) {
            const delayMs = Math.min(visibleIndex * 24, 144);
            card.style.setProperty('--card-delay', `${delayMs}ms`);
            void card.offsetWidth;
            card.classList.add('is-entering');
          }
          visibleIndex += 1;
        }
      });
    }

    cards.forEach((card) => {
      card.addEventListener('animationend', (event) => {
        if (event.animationName === 'card-filter-enter') {
          card.classList.remove('is-entering');
          card.style.removeProperty('--card-delay');
        }
      });
    });

    tabs.forEach((tab, index) => {
      tab.setAttribute('tabindex', tab === activeTab ? '0' : '-1');

      tab.addEventListener('click', () => {
        if (tab === activeTab) return;
        applyFilter(tab);
      });

      // Full WAI-ARIA keyboard navigation for tabs
      tab.addEventListener('keydown', (event) => {
        let targetIndex = null;
        if (event.key === 'ArrowRight') {
          targetIndex = (index + 1) % tabs.length;
        } else if (event.key === 'ArrowLeft') {
          targetIndex = (index - 1 + tabs.length) % tabs.length;
        } else if (event.key === 'Home') {
          targetIndex = 0;
        } else if (event.key === 'End') {
          targetIndex = tabs.length - 1;
        }

        if (targetIndex !== null) {
          event.preventDefault();
          const nextTab = tabs[targetIndex];
          nextTab.focus();
          applyFilter(nextTab);
        }
      });
    });

    syncFilterPill(activeTab, true);

    return () => syncFilterPill(activeTab, true);
  }

  /* ==========================================================================
     3. One-Click Email Copy + Icon Morph + Sonner-Style Toast
     ========================================================================== */
  function initEmailCopy() {
    const copyButtons = Array.from(document.querySelectorAll('[data-copy-email]'));
    const toastRegion = document.getElementById('toast-region');
    if (copyButtons.length === 0) return;

    let activeToast = null;
    let toastHideTimer = null;
    let toastRemoveTimer = null;
    const buttonResetTimers = new WeakMap();

    async function copyToClipboard(text) {
      if (navigator.clipboard && window.isSecureContext) {
        try {
          await navigator.clipboard.writeText(text);
          return true;
        } catch {
          // Fall through to legacy textarea fallback
        }
      }

      const textarea = document.createElement('textarea');
      textarea.value = text;
      textarea.setAttribute('readonly', '');
      textarea.style.position = 'fixed';
      textarea.style.top = '-9999px';
      textarea.style.opacity = '0';
      document.body.appendChild(textarea);
      textarea.select();

      let copied = false;
      try {
        copied = document.execCommand('copy');
      } catch {
        copied = false;
      }
      document.body.removeChild(textarea);
      return copied;
    }

    function showToast(email) {
      if (!toastRegion) return;

      clearTimeout(toastHideTimer);
      clearTimeout(toastRemoveTimer);

      if (activeToast && toastRegion.contains(activeToast)) {
        // Tactile micro-pulse when triggered while already open
        activeToast.classList.add('is-pulsing');
        setTimeout(() => {
          if (activeToast) activeToast.classList.remove('is-pulsing');
        }, 130);
      } else {
        toastRegion.innerHTML = '';
        const toast = document.createElement('div');
        toast.className = 'toast';
        toast.innerHTML = `
          <span class="toast-icon" aria-hidden="true">
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
              <polyline points="20 6 9 17 4 12"></polyline>
            </svg>
          </span>
          <div class="toast-content">
            <span class="toast-title">E-mail copiado para a área de transferência</span>
            <span class="toast-detail">${email}</span>
          </div>
        `;
        toastRegion.appendChild(toast);
        activeToast = toast;

        requestAnimationFrame(() => {
          requestAnimationFrame(() => {
            if (activeToast === toast) {
              toast.classList.add('is-visible');
            }
          });
        });
      }

      toastHideTimer = setTimeout(() => {
        if (!activeToast) return;
        const closingToast = activeToast;
        closingToast.classList.remove('is-visible');
        activeToast = null;

        toastRemoveTimer = setTimeout(() => {
          if (closingToast.parentNode === toastRegion) {
            toastRegion.removeChild(closingToast);
          }
        }, 240);
      }, 2800);
    }

    copyButtons.forEach((button) => {
      button.addEventListener('click', async () => {
        const email = button.getAttribute('data-copy-email');
        if (!email) return;

        const success = await copyToClipboard(email);
        if (!success) {
          window.location.href = `mailto:${email}`;
          return;
        }

        const labelEl = button.querySelector('.btn-label');
        const defaultLabel = labelEl?.getAttribute('data-default-label');
        const copiedLabel = labelEl?.getAttribute('data-copied-label');

        button.classList.add('is-copied');
        if (labelEl && copiedLabel) {
          labelEl.textContent = copiedLabel;
        }

        clearTimeout(buttonResetTimers.get(button));
        const resetTimer = setTimeout(() => {
          button.classList.remove('is-copied');
          if (labelEl && defaultLabel) {
            labelEl.textContent = defaultLabel;
          }
        }, 2200);
        buttonResetTimers.set(button, resetTimer);

        showToast(email);
      });
    });
  }

  /* ==========================================================================
     4. Non-Blocking Section Scroll-Reveal (Fires Once)
     ========================================================================== */
  function initScrollReveal() {
    const sections = Array.from(document.querySelectorAll('.reveal-section'));
    if (sections.length === 0) return;

    if (prefersReducedMotion.matches || !('IntersectionObserver' in window)) {
      sections.forEach((section) => section.classList.add('is-visible'));
      return;
    }

    const revealObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        });
      },
      {
        threshold: 0.08,
        rootMargin: '0px 0px -36px 0px'
      }
    );

    sections.forEach((section) => revealObserver.observe(section));
  }

  /* ==========================================================================
     5. Subtle Cursor-Following Card Surface Spotlight (Pointer Fine Only)
     ========================================================================== */
  function initCardSpotlight() {
    const cards = Array.from(document.querySelectorAll('.spotlight-card'));
    if (cards.length === 0) return;

    cards.forEach((card) => {
      let rafId = 0;

      card.addEventListener(
        'pointermove',
        (event) => {
          if (!canHover.matches || prefersReducedMotion.matches) return;
          if (rafId) cancelAnimationFrame(rafId);

          const clientX = event.clientX;
          const clientY = event.clientY;

          rafId = requestAnimationFrame(() => {
            const rect = card.getBoundingClientRect();
            card.style.setProperty('--mouse-x', `${(clientX - rect.left).toFixed(1)}px`);
            card.style.setProperty('--mouse-y', `${(clientY - rect.top).toFixed(1)}px`);
            rafId = 0;
          });
        },
        { passive: true }
      );
    });
  }

  /* ==========================================================================
     Bootstrap & Layout Re-Sync on Resize / Font Swap
     ========================================================================== */
  function boot() {
    const resyncNav = initNavigation();
    const resyncFilter = initProjectFilters();
    initEmailCopy();
    initScrollReveal();
    initCardSpotlight();

    const resyncAllPills = () => {
      if (typeof resyncNav === 'function') resyncNav();
      if (typeof resyncFilter === 'function') resyncFilter();
    };

    let resizeTimer = 0;
    window.addEventListener(
      'resize',
      () => {
        clearTimeout(resizeTimer);
        resizeTimer = setTimeout(resyncAllPills, 60);
      },
      { passive: true }
    );

    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(resyncAllPills).catch(() => {});
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot, { once: true });
  } else {
    boot();
  }
})();
