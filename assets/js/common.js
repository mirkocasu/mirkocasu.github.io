$(document).ready(function () {
  const getPublicationContainer = (trigger) => {
    const listItem = $(trigger).closest("li");
    if (listItem.length) {
      return listItem;
    }

    return $(trigger).closest(".row");
  };

  // add toggle functionality to abstract, award and bibtex buttons
  $(document).on("click", "a.abstract", function (event) {
    event.preventDefault();
    const container = getPublicationContainer(this);

    container.find(".abstract.hidden").toggleClass("open");
    container.find(".award.hidden.open").toggleClass("open");
    container.find(".bibtex.hidden.open").toggleClass("open");
  });
  $(document).on("click", "a.award", function (event) {
    event.preventDefault();
    const container = getPublicationContainer(this);

    container.find(".abstract.hidden.open").toggleClass("open");
    container.find(".award.hidden").toggleClass("open");
    container.find(".bibtex.hidden.open").toggleClass("open");
  });
  $(document).on("click", "a.bibtex", function (event) {
    event.preventDefault();
    const container = getPublicationContainer(this);

    container.find(".abstract.hidden.open").toggleClass("open");
    container.find(".award.hidden.open").toggleClass("open");
    container.find(".bibtex.hidden").toggleClass("open");
  });
  $("a").removeClass("waves-effect waves-light");

  // toggle truncated author lists without inline onclick handlers
  const toggleMoreAuthors = (el) => {
    const $el = $(el);
    const hideText = $el.attr("data-more-authors-hide");
    const showHtml = $el.attr("data-more-authors-show");
    if (!hideText || !showHtml) return;

    const expanded = $el.attr("aria-expanded") === "true";
    const nextText = expanded ? hideText : showHtml;
    const delay = Number($el.attr("data-more-authors-delay")) || 10;

    $el.attr("aria-expanded", String(!expanded));
    $el.attr("title", expanded ? `click to view ${hideText}` : "");
    $el.next(".more-authors-sr").attr("aria-hidden", String(!expanded));

    const prevTimer = $el.data("moreAuthorsTimer");
    if (prevTimer) clearInterval(prevTimer);

    let cursorPosition = 0;
    const timer = setInterval(() => {
      $el.html(nextText.substring(0, cursorPosition + 1));
      if (++cursorPosition >= nextText.length) {
        clearInterval(timer);
        $el.removeData("moreAuthorsTimer");
      }
    }, delay);
    $el.data("moreAuthorsTimer", timer);
  };

  $(document).on("click", "span.more-authors", function () {
    toggleMoreAuthors(this);
  });

  $(document).on("keydown", "span.more-authors", function (event) {
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      toggleMoreAuthors(this);
    }
  });

  // trigger popovers
  $('[data-toggle="popover"]').popover({
    trigger: "hover",
  });
});
