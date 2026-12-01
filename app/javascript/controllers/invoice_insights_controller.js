import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button", "month", "year", "sector", "costCenter", "status", "results", "content", "toggle", "chevron"]
  static values = { url: String }

  async generate() {
    if (this.buttonTarget.disabled) return
    this.contentTarget.hidden = false
    this.toggleTarget.setAttribute("aria-expanded", "true")
    this.chevronTarget.classList.replace("bi-chevron-down", "bi-chevron-up")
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

  toggle() {
    const expanded = this.toggleTarget.getAttribute("aria-expanded") !== "true"
    this.toggleTarget.setAttribute("aria-expanded", String(expanded))
    this.contentTarget.hidden = !expanded
    this.chevronTarget.classList.toggle("bi-chevron-down", !expanded)
    this.chevronTarget.classList.toggle("bi-chevron-up", expanded)
  }

  render(data) {
    const groups = new Map()
    for (const insight of data.insights || []) {
      const fact = insight.fact
      const heading = fact.section === "package" ? `Pacote · ${fact.goal_name}` : fact.category_name || fact.section
      if (!groups.has(heading)) groups.set(heading, [])
      groups.get(heading).push(insight)
    }
    this.resultsTarget.replaceChildren()
    if (data.model_label) {
      const modelNotice = document.createElement("p")
      modelNotice.className = "invoice-insights-model"
      modelNotice.textContent = data.fallback ?
        `Modelo usado: ${data.model_label} (fallback; preferência ${data.preferred_model_label} não respondeu nesta tentativa).` :
        `Modelo usado: ${data.model_label}.`
      this.resultsTarget.append(modelNotice)
    }
    for (const [heading, insights] of groups) {
      const section = document.createElement("section")
      section.className = "invoice-insights-group"
      const groupTitle = document.createElement("h3")
      groupTitle.textContent = heading
      const list = document.createElement("ul")
      list.className = "invoice-insights-list"
      section.append(groupTitle, list)
      this.resultsTarget.append(section)
      for (const insight of insights) {
      const item = document.createElement("li")
      const title = document.createElement("strong")
      title.textContent = insight.fact.subject || insight.fact.goal_name
      const metric = document.createElement("span")
      metric.className = "invoice-insights-metric"
      metric.textContent = this.comparison(insight.fact)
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
    }
    this.resultsTarget.hidden = groups.size === 0
  }

  currency(value) {
    return Number(value).toLocaleString("pt-BR", { style: "currency", currency: "BRL" })
  }

  comparison(fact) {
    if (fact.kind === "budget_goal") {
      const amount = `${this.currency(fact.spent)} de ${this.currency(fact.target)}`
      const status = fact.excess > 0 ? `estouro ${this.currency(fact.excess)}` : `${Number(fact.utilization_percentage).toLocaleString("pt-BR")}% da meta`
      return `${amount} · ${status}`
    }
    const current = fact.unit === "BRL" ? this.currency(fact.value) :
      `${Number(fact.value).toLocaleString("pt-BR", { maximumFractionDigits: 2 })} km/L`
    const average = fact.unit === "BRL" ? this.currency(fact.baseline_average) :
      `${Number(fact.baseline_average).toLocaleString("pt-BR", { maximumFractionDigits: 2 })} km/L`
    const variation = Number(fact.change_percentage).toLocaleString("pt-BR", { maximumFractionDigits: 1, signDisplay: "always" })
    const months = fact.baseline_months < 3 ? `, ${fact.baseline_months} meses com dados` : ""
    const baseline = `média dos 3 meses anteriores${months}: ${average}`
    if (fact.kind === "fuel_efficiency") {
      const consumption = Number(fact.consumption_change_percentage).toLocaleString("pt-BR", { maximumFractionDigits: 1, signDisplay: "always" })
      return `${current} · ${baseline} · consumo estimado ${consumption}%`
    }
    return `${current} · ${baseline} (${variation}%)`
  }
}
