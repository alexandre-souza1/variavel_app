import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["review", "all", "indicator", "category", "count", "submit", "frame"]

  reviewTargetConnected() {
    this.refresh()
  }

  preview(event) {
    const select = event.currentTarget
    const frame = this.frameTarget
    frame.removeAttribute("src")
    frame.replaceChildren()
    if (!select.value) return

    const url = new URL(select.dataset.previewUrl, window.location.origin)
    url.searchParams.set("source_id", select.value)
    frame.textContent = "Carregando indicadores…"
    frame.src = url.href
  }

  changeSource(event) {
    if (!this.hasReviewTarget) return
    const review = this.reviewTarget
    review.hidden = event.target.value !== review.elements.source_id.value
  }

  toggleAll() {
    this.indicatorTargets.forEach(input => { input.checked = this.allTarget.checked })
  }

  refresh() {
    const items = this.indicatorTargets
    const selected = items.filter(input => input.checked).length
    this.countTarget.textContent = `${selected} de ${items.length} ${selected === 1 ? "selecionado" : "selecionados"}`
    this.allTarget.checked = selected === items.length
    this.allTarget.indeterminate = selected > 0 && selected < items.length
    if (this.hasSubmitTarget) this.submitTarget.disabled = selected === 0
    this.categoryTargets.forEach(category => {
      const select = category.querySelector("select")
      select.required = Boolean(category.querySelector("input:checked"))
      select.disabled = !select.required
    })
  }
}
