import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "month", "year", "sector", "costCenter", "status", "results"]
  static values = { url: String }

  async generate() {
    if (this.buttonTarget.disabled) return
    this.buttonTarget.disabled = true
    this.statusTarget.textContent = "Analisando os dados do período…"
    this.resultsTarget.hidden = true
    this.resultsTarget.replaceChildren()

    try {
      const response = await fetch(this.urlValue, {
        method: "POST", credentials: "same-origin", cache: "no-store",
        headers: { "Accept": "application/json", "Content-Type": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
        body: JSON.stringify({ month: this.monthTarget.value, year: this.yearTarget.value,
          sector: this.sectorTarget.value, cost_center_id: this.costCenterTarget.value })
      })
      const data = await response.json()
      if (!response.ok) throw new Error(data.error || "Não foi possível gerar os insights.")

      this.render(data)
      this.statusTarget.textContent = data.note || "Insights gerados a partir dos dados autorizados deste período."
    } catch (error) {
      this.statusTarget.textContent = error.message || "Não foi possível gerar os insights. Tente novamente."
    } finally {
      this.buttonTarget.disabled = false
    }
  }

  render(data) {
    const list = document.createElement("ul")
    list.className = "invoice-insights-list"
    for (const insight of data.insights || []) {
      const item = document.createElement("li")
      const title = document.createElement("strong")
      title.textContent = `${insight.fact.subject}: `
      const metric = document.createElement("span")
      metric.textContent = insight.fact.unit === "BRL" ? this.currency(insight.fact.value) :
        `${Number(insight.fact.value).toLocaleString("pt-BR", { maximumFractionDigits: 2 })} km/L`
      const observation = document.createElement("p")
      observation.textContent = insight.observation
      item.append(title, metric, observation)
      if (insight.next_step) {
        const next = document.createElement("small")
        next.textContent = `Próxima conferência: ${insight.next_step}`
        item.append(next)
      }
      list.append(item)
    }
    this.resultsTarget.append(list)
    this.resultsTarget.hidden = list.children.length === 0
  }

  currency(value) {
    return Number(value).toLocaleString("pt-BR", { style: "currency", currency: "BRL" })
  }
}
