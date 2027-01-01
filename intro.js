/* JOD X SHOP — lightweight intro controller
 * Visual markup, theme styling and New Year popup remain in index.html.
 * One controller owns intro timing, skip and the single close event.
 */
(function () {
  "use strict";

  var intro = document.getElementById("cinematicIntro");
  if (!intro) return;

  var skipButton = document.getElementById("skipIntro");
  var finished = !!window.__jodIntroWasClosed;
  var closing = false;
  var autoTimer = 0;
  var closeTimer = 0;
  var safetyTimer = 0;

  function clearTimers() {
    window.clearTimeout(autoTimer);
    window.clearTimeout(closeTimer);
    window.clearTimeout(safetyTimer);
  }

  function announceClosed() {
    if (finished) return;
    finished = true;
    window.__jodIntroWasClosed = true;
    clearTimers();
    intro.style.setProperty("display", "none", "important");
    intro.style.setProperty("pointer-events", "none", "important");
    window.dispatchEvent(new Event("jod:intro-closed"));
  }

  function closeIntro(immediate) {
    if (finished) return;
    if (closing && !immediate) return;
    closing = true;
    window.clearTimeout(autoTimer);
    window.clearTimeout(closeTimer);
    intro.classList.add("hide");
    intro.style.setProperty("pointer-events", "none", "important");

    if (immediate) {
      announceClosed();
      return;
    }

    closeTimer = window.setTimeout(announceClosed, 820);
  }

  function skipIntro(event) {
    if (event) {
      event.preventDefault();
      event.stopPropagation();
    }
    closeIntro(true);
  }

  window.jodIntroSkipNow = skipIntro;
  window.__jodIntroControllerReady = true;

  if (finished) return;

  function isAdminRoute() {
    return (window.location.hash || "").toLowerCase().indexOf("#admin") === 0;
  }

  if (isAdminRoute()) {
    closeIntro(true);
  } else {
    autoTimer = window.setTimeout(function () {
      closeIntro(false);
    }, 4600);

    /* Last-resort JS fallback: never leave the store covered indefinitely. */
    safetyTimer = window.setTimeout(function () {
      closeIntro(true);
    }, 6000);
  }

  if (skipButton) {
    skipButton.addEventListener("click", skipIntro, true);
    skipButton.addEventListener("keydown", function (event) {
      if (event.key === "Enter" || event.key === " ") skipIntro(event);
    }, true);
  }

  window.addEventListener("hashchange", function () {
    if (isAdminRoute()) closeIntro(true);
  });

  /* Preserve the existing admin preview hook without adding another controller. */
  window.jodAdminIntroPreview = function () {
    if (!intro || !finished) return;
    finished = false;
    window.__jodIntroWasClosed = false;
    closing = false;
    clearTimers();
    intro.classList.remove("hide");
    intro.style.setProperty("display", "grid", "important");
    intro.style.removeProperty("pointer-events");
    intro.style.removeProperty("opacity");
    intro.style.removeProperty("visibility");
    autoTimer = window.setTimeout(function () { closeIntro(false); }, 4600);
    safetyTimer = window.setTimeout(function () { closeIntro(true); }, 6000);
  };
})();
