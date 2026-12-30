import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["query", "item", "group", "empty", "hint", "emptyList"]

  connect() {
    this.filter()
  }

  filter() {
    const query = this.normalize(this.queryTarget.value)
    let hasResults = false

    this.itemTargets.forEach((item) => {
      const matches = this.normalize(item.dataset.searchText || "").includes(query)

      item.classList.toggle("filter-hidden", !matches)

      if (matches && !item.classList.contains("d-none")) {
        hasResults = true
      }
    })

    this.groupTargets.forEach((group) => {
      const title = group.querySelector(".action-plan-kanban-card__title")
      const matches = !query || this.normalize(title.textContent).includes(query) ||
        group.querySelector(".task-card:not(.filter-hidden):not(.d-none)") !== null
      group.classList.toggle("filter-hidden", !matches)
      if (matches) hasResults = true
    })

    const noMatches = query.length > 0 && !hasResults
    this.emptyTarget.classList.toggle("d-none", !noMatches)
    if (this.hasHintTarget) this.hintTarget.classList.toggle("d-none", noMatches)
    if (this.hasEmptyListTarget) this.emptyListTarget.classList.toggle("d-none", query.length > 0 || hasResults)
  }

  normalize(value) {
    return value
      .toString()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .toLowerCase()
      .trim()
  }
}
