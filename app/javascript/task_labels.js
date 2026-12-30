const colors = ["#ef4444", "#22c55e", "#3b82f6", "#eab308", "#a855f7"]

export async function createTaskLabel(actionPlanId, name) {
  const response = await fetch("/labels", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
    },
    body: JSON.stringify({
      label: {
        name: name.trim(),
        color: colors[Math.floor(Math.random() * colors.length)],
        action_plan_id: actionPlanId
      },
      reuse_existing: true
    })
  })
  const label = await response.json()
  if (!response.ok || !label.id) throw new Error(label.errors?.join(", ") || "Não foi possível criar a etiqueta.")

  window.dispatchEvent(new CustomEvent("task-label:created", { detail: label }))
  return label
}
