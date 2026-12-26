// Renders the evidence tags from conventions.md as labelled chips.
(() => {
  const TAGS = new Set(["Verified", "Spec", "Reported", "Chosen", "Unknown"]);
  const TRAILING_PUNCTUATION = /[.:]$/;

  for (const strong of document.querySelectorAll(".content main strong")) {
    const word = strong.textContent.trim().replace(TRAILING_PUNCTUATION, "");
    if (TAGS.has(word)) {
      strong.textContent = word;
      strong.classList.add("tag", `tag-${word.toLowerCase()}`);
    }
  }
})();
