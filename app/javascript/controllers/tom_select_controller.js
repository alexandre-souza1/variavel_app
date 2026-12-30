import { Controller } from "@hotwired/stimulus"
import { createTaskLabel } from "task_labels"

export default class extends Controller {
  static values = {
    actionPlanId: Number
  }

  connect() {

    if (this.element.tomselect) return

    this.tom = new TomSelect(this.element, {
      placeholder: "Adicionar etiqueta...",
      valueField: "value",
      labelField: "text",
      searchField: "text",
      plugins: ['remove_button'], // 🔥 aqui
      options: Array.from(this.element.options, option => ({
        value: option.value,
        text: option.text.trim(),
        color: option.dataset.color
      })),

      render: {
        option_create: (data, escape) => {
          return `
            <div class="create">
              ➕ Adicionar "<strong>${escape(data.input)}</strong>"
            </div>
          `
        },

        option: (data, escape) => {
          return `
            <div class="d-flex align-items-center gap-2">
              <span class="action-plan-color-badge" style="--task-label-color: ${escape(this.badgeColor(data.color))}">${escape(data.text)}</span>
            </div>
          `
        },

        item: (data, escape) => {
          return `
            <div class="action-plan-color-badge" style="--task-label-color: ${escape(this.badgeColor(data.color))}">
              ${escape(data.text)}
            </div>
          `
        }
      },

      create: (input, callback) => {
        createTaskLabel(this.actionPlanIdValue, input)
          .then(label => callback({ value: label.id, text: label.name, color: label.color }))
          .catch(error => {
            alert(error.message)
            callback()
          })
      }
    })
    for (const name of ["input", "change"]) this.tom.control_input?.addEventListener(name, event => event.stopPropagation())
  }

  disconnect() { this.tom?.destroy() }

  badgeColor(color) {
    return /^#(?:[0-9a-f]{3}|[0-9a-f]{6})$/i.test(color || "") ? color : "#6b7280"
  }
}
